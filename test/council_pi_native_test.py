"""Native wf to Pi ACP using only synthetic auth and a fake provider transport."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time
import unittest


class PiNativeStage(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory(prefix='council-pi-native-')
        self.addCleanup(scratch.cleanup)
        self.root = Path(scratch.name).resolve()
        agent = self.root / 'agent'
        agent.mkdir()
        self.scratch = self.root / 'scratch'
        self.scratch.mkdir()
        self.trace = self.root / 'trace.ndjson'
        models = {'providers': {
            'google': {'api': 'google-generative-ai', 'baseUrl': 'https://generativelanguage.googleapis.com/v1beta',
                       'models': [{'id': 'fixture-model', 'name': 'fixture', 'reasoning': False, 'input': ['text'],
                                   'contextWindow': 128000, 'maxTokens': 16000,
                                   'cost': {'input': 0, 'output': 0, 'cacheRead': 0, 'cacheWrite': 0}}]},
            'google-p': {'accountOf': 'google', 'env': {'GEMINI_API_KEY': 'fixture-not-a-key'}},
        }}
        (agent / 'models.json').write_text(json.dumps(models), encoding='utf-8')
        self.wf = str(Path(os.environ['WF_COUNCIL_TEST_WF']).resolve(strict=True))
        self.node = str(Path(os.environ['COUNCIL_TEST_NODE']).resolve(strict=True))
        pi = str(Path(os.environ['COUNCIL_TEST_PI_PACKAGE']).resolve(strict=True))
        agent_cat = Path(os.environ['COUNCIL_TEST_AGENT_CAT']).resolve(strict=True)
        self.adapter = str(agent_cat / 'ext-pi/src/pi-child-acp.mjs')
        self.preload = str(agent_cat / 'ext-pi/test/fixtures/council-transport-faux.mjs')
        self.env = {'PATH': os.environ['PATH'], 'HOME': str(self.root), 'XDG_CONFIG_HOME': str(self.root),
                    'PI_CODING_AGENT_DIR': str(agent), 'PI_PACKAGE_DIR': pi, 'PI_OFFLINE': '1', 'PI_TELEMETRY': '0',
                    'LANG': 'en_US.UTF-8', 'COUNCIL_FAKE_KEY': 'fixture-not-a-key', 'COUNCIL_TEST_TRACE': str(self.trace),
                    'AGENT_CAT_COUNCIL_EXPECTED': json.dumps({'provider': 'google-p', 'id': 'fixture-model',
                                                              'api': 'google-generative-ai'})}

    def run_stage(self, model):
        argv = [self.wf, 'run', 'council-seat', '--engine', 'acp', '--adapter', self.node,
                '--adapter-arg', '--import', '--adapter-arg', self.preload, '--adapter-arg', self.adapter,
                '--scratch', str(self.scratch), '--timeout', '10000', '--model', model,
                '--input-arg', 'question=non-sensitive fixture']
        return subprocess.run(argv, env=self.env, cwd=self.root, capture_output=True, text=True, timeout=30, check=False)

    def test_one_exact_stage_succeeds_through_real_pi_runtime(self):
        p = self.run_stage('google-p/fixture-model')
        self.assertEqual(p.returncode, 0, 'bounded synthetic stage did not complete')
        self.assertIn('Use elapsed_ms.', p.stdout)
        self.assertEqual([json.loads(line) for line in self.trace.read_text().splitlines()], [{'request': 1, 'correctAccount': True}])

    def test_changed_account_is_refused_before_any_request(self):
        p = self.run_stage('google-j/fixture-model')
        self.assertNotEqual(p.returncode, 0)
        self.assertFalse(self.trace.exists(), 'unapproved route reached fake transport')

    def test_killed_wf_closes_claude_adapter_and_detached_worker(self):
        agent = self.root / 'agent'
        account = self.root / 'account'
        account.mkdir()
        (agent / 'models.json').write_text(json.dumps({'providers': {
            'claude-code-p': {'accountOf': 'claude-code', 'env': {'PI_CLAUDE_CODE_CONFIG_DIR': str(account)}}}}), encoding='utf-8')
        (agent / 'models-store.json').write_text(json.dumps({'claude-code-p': {'models': [{
            'type': 'chat', 'id': 'claude-fable-5-2', 'name': 'fixture', 'provider': 'claude-code',
            'api': 'claude-code-stream-json', 'baseUrl': 'process://claude-code', 'reasoning': False,
            'input': ['text'], 'contextWindow': 200000, 'maxTokens': 16000,
            'cost': {'input': 0, 'output': 0, 'cacheRead': 0, 'cacheWrite': 0}}]}}), encoding='utf-8')
        cat = Path(os.environ['COUNCIL_TEST_AGENT_CAT']).resolve(strict=True)
        env = self.env | {'PI_CLAUDE_CODE_COMMAND': str(cat / 'ext-pi/test/fixtures/council-claude-faux.mjs'),
            'AGENT_CAT_COUNCIL_CLAUDE_PROVIDER': os.environ['COUNCIL_TEST_CLAUDE_PROVIDER'],
            'AGENT_CAT_COUNCIL_EXPECTED': json.dumps({'provider': 'claude-code-p', 'id': 'claude-fable-5-2', 'api': 'claude-code-stream-json'}),
            'COUNCIL_TEST_CLAUDE_HOLD': '1', 'COUNCIL_TEST_TRACE_ADAPTER': '1'}
        preload = cat / 'ext-pi/test/fixtures/council-claude-network.mjs'
        argv = [self.wf, 'run', 'council-seat', '--engine', 'acp', '--adapter', self.node,
                '--adapter-arg', '--import', '--adapter-arg', str(preload), '--adapter-arg', self.adapter,
                '--scratch', str(self.scratch), '--timeout', '10000', '--model', 'claude-code-p/claude-fable-5-2',
                '--input-arg', 'question=non-sensitive fixture']
        process = subprocess.Popen(argv, env=env, cwd=self.root, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        try:
            rows = []
            for _ in range(500):
                if self.trace.exists():
                    rows = [json.loads(line) for line in self.trace.read_text().splitlines()]
                    if any(row.get('kind') == 'upstream' for row in rows):
                        break
                time.sleep(.02)
            self.assertTrue(any(row.get('kind') == 'upstream' for row in rows), 'held fake Claude upstream did not start')
            pids = [row['pid'] for row in rows if row.get('kind') in ('adapter', 'worker')]
            self.assertEqual(len(pids), 2)
            process.kill()
            process.wait(timeout=5)
            for pid in pids:
                gone = False
                for _ in range(500):
                    try:
                        os.kill(pid, 0)
                    except ProcessLookupError:
                        gone = True
                        break
                    time.sleep(.02)
                self.assertTrue(gone, 'adapter and detached Claude worker must exit after wf dies')
            rows = [json.loads(line) for line in self.trace.read_text().splitlines()]
            self.assertTrue(any(row.get('kind') == 'upstream-cancelled' for row in rows))
        finally:
            if process.poll() is None:
                process.kill()
                process.wait(timeout=5)


if __name__ == '__main__':
    unittest.main()
