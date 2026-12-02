"""Bounded batch path with a strictly synthetic transport injected by this test.

NODE_OPTIONS is injected only inside the subprocess mock, never by the batch.
No real credentials, provider access, or unattended Pi approval are involved.
"""
from importlib.machinery import SourceFileLoader
import json
import os
import sys
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from uuid import uuid4

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from council_receipts import canonical
from scoped_council import Invalid, verified_value

ROOT = Path(__file__).resolve().parents[1]
BATCH = SourceFileLoader('bounded_batch_for_test', str(ROOT / 'tools/wf-council-batch')).load_module()
SEATS = ['google-p/fixture-a', 'google-p/fixture-b']
POLICY = {'version': 2, 'local': {'providers': []},
          'scopes': {'work': {'levels': {'super': {'role': 'work-super'}}}},
          'roles': [{'name': 'work-super', 'models': SEATS}], 'accounts': {'google-p': {'scope': 'work'}}}
DECISION = {'recommendation': 'Use elapsed_ms.', 'agreements': ['Integer milliseconds.'],
            'dissent': ['One opinion preferred elapsedMs.'], 'uncertainties': ['Existing casing is unknown.']}


class BoundedBatch(unittest.TestCase):
    def setUp(self):
        t = tempfile.TemporaryDirectory(prefix='council-bounded-batch-')
        self.addCleanup(t.cleanup)
        self.root = Path(t.name).resolve()
        self.home = self.root / 'home'
        self.agent = self.root / 'agent'
        self.home.mkdir()
        self.agent.mkdir()
        self.batch = self.root / str(uuid4())
        self.policy = self.root / 'policy.json'
        self.policy.write_bytes(canonical(POLICY))
        models = {'providers': {'google-p': {'api': 'google-generative-ai',
            'baseUrl': 'https://generativelanguage.googleapis.com/v1beta', 'apiKey': '$FAKE_KEY',
            'models': [{'id': model.split('/', 1)[1], 'name': 'fixture', 'reasoning': False, 'input': ['text'],
                        'contextWindow': 128000, 'maxTokens': 16000,
                        'cost': {'input': 0, 'output': 0, 'cacheRead': 0, 'cacheWrite': 0}} for model in SEATS]}}}
        (self.agent / 'models.json').write_text(json.dumps(models), encoding='utf-8')
        cat = Path(os.environ['COUNCIL_TEST_AGENT_CAT']).resolve(strict=True)
        self.preload = str(cat / 'ext-pi/test/fixtures/council-transport-faux.mjs')
        self.env = {'PATH': os.environ['PATH'], 'WF_COUNCIL_MODE': 'bounded',
                    'WF_COUNCIL_RUNNER': str(Path(os.environ['WF_COUNCIL_TEST_WF']).resolve(strict=True)),
                    'WF_COUNCIL_BATCH_DIR': str(self.batch), 'WF_COUNCIL_ROSTER': str(self.policy),
                    'WF_COUNCIL_PI_NODE': str(Path(os.environ['COUNCIL_TEST_NODE']).resolve(strict=True)),
                    'WF_COUNCIL_PI_PACKAGE': str(Path(os.environ['COUNCIL_TEST_PI_PACKAGE']).resolve(strict=True)),
                    'WF_COUNCIL_PI_ADAPTER': str(cat / 'ext-pi/src/pi-child-acp.mjs'),
                    'WF_COUNCIL_PI_HOME': str(self.home), 'WF_COUNCIL_PI_AGENT_DIR': str(self.agent),
                    'WF_COUNCIL_CREDENTIAL_ENV': json.dumps({'google-p': ['FAKE_KEY']}),
                    'FAKE_KEY': 'fixture-not-a-key'}
        self.req = {'scope': 'work', 'seats': SEATS, 'question': 'Which fixture field?', 'synthesizer': SEATS[0]}

    def test_review_is_frozen_and_never_displays_credential_values(self):
        with patch.dict(os.environ, self.env, clear=True):
            review = BATCH.prepare(self.req)[0]
            self.assertEqual(review['mode'], 'bounded')
            self.assertEqual((review['providerCalls'], review['maxOutputTokens'], review['retries']), (3, 15000, 0))
            self.assertEqual(review['credentialEnvNames'], {'google-p': ['FAKE_KEY']})
            self.assertNotIn('fixture-not-a-key', canonical(review).decode())
            self.assertFalse(self.batch.exists())
            models = self.agent / 'models.json'
            models.write_text(models.read_text() + ' ', encoding='utf-8')
            with self.assertRaises(Invalid):
                BATCH.execute(review)
            self.assertFalse(self.batch.exists(), 'changed host configuration must refuse before launch')

    def test_bounded_coordinator_receipts_with_only_fake_provider_transport(self):
        original = BATCH.subprocess.run
        calls = []
        def run_with_fixture(argv, **kwargs):
            if '--adapter-arg' in argv and argv[argv.index('--adapter') + 1] == self.env['WF_COUNCIL_PI_NODE']:
                row, run_id = argv[3], argv[2]
                model = argv[argv.index('--model') + 1]
                self.assertEqual(kwargs['env'].get('FAKE_KEY'), 'fixture-not-a-key')
                self.assertEqual(json.loads(kwargs['env']['AGENT_CAT_COUNCIL_SECRET_ENV_NAMES']), ['FAKE_KEY'])
                self.assertNotIn('NODE_OPTIONS', kwargs['env'])
                case = {'reply': DECISION if row == 'council-synthesis' else
                        {'position': 'elapsed_ms' if model == SEATS[0] else 'elapsedMs',
                         'reasons': ['Synthetic opinion.'], 'caveats': []}}
                case_file = self.root / (run_id + '.json')
                case_file.write_bytes(canonical(case))
                kwargs['env'].update(NODE_OPTIONS='--import=' + self.preload,
                                     COUNCIL_TEST_CASE=str(case_file),
                                     COUNCIL_TEST_TRACE=str(Path(kwargs['cwd']) / 'trace.ndjson'))
                calls.append((row, model))
            return original(argv, **kwargs)
        with patch.dict(os.environ, self.env, clear=True), patch.object(BATCH.subprocess, 'run', side_effect=run_with_fixture):
            review = BATCH.prepare(self.req)[0]
            ref = BATCH.execute(review)
        result = verified_value(self.batch / 'runtime', self.batch.name, ref['reference'])
        self.assertEqual((result['status'], result['requested'], result['valid']), ('complete', 2, 2))
        self.assertEqual(result['decisions'], [DECISION])
        self.assertCountEqual(calls[:2], [('council-seat', SEATS[0]), ('council-seat', SEATS[1])])
        self.assertEqual(calls[2:], [('council-synthesis', SEATS[0])])
        traces = [json.loads(path.read_text()) for path in sorted(self.batch.glob('stages/*/scratch/trace.ndjson'))]
        self.assertEqual(traces, [{'request': 1, 'correctAccount': True}] * 3)
        for artifact in self.batch.rglob('*'):
            if artifact.is_file():
                self.assertNotIn(b'fixture-not-a-key', artifact.read_bytes(), f'fixture credential in {artifact.name}')

    def test_exact_four_seat_review_and_full_default_preserve_scope(self):
        seats = ['openai-codex-p/gpt-6.2-astra', 'claude-code-p/claude-fable-5-2',
                 'google-p/gemini-4-carbon', 'openrouter-p/moonshotai/kimi-k3.1-pro']
        factory = 'factory-p/kimi-k3.1-pro'
        full = seats + [factory]
        policy = {**POLICY, 'roles': [{'name': 'work-super', 'models': full}],
                  'accounts': {model.split('/')[0]: {'scope': 'work'} for model in full}}
        self.policy.write_bytes(canonical(policy))
        command = self.root / 'never-claude'
        command.write_text('#!/bin/sh\nexit 1\n', encoding='utf-8')
        command.chmod(0o700)
        env = {**self.env, 'WF_COUNCIL_CLAUDE_COMMAND': str(command),
               'WF_COUNCIL_EXCLUSIONS': json.dumps([factory])}
        req = {'scope': 'work', 'seats': seats,
               'question': 'For a public JSON API, should elapsed time be integer milliseconds or a string such as 1.2 s? Recommend one field name and one test. Keep it brief.',
               'synthesizer': seats[2]}
        with patch.dict(os.environ, env, clear=True), patch.object(BATCH.subprocess, 'run', side_effect=AssertionError('review launched a process')):
            review = BATCH.prepare(req)[0]
            self.assertEqual([route['modelId'] for route in review['seatRoutes']], seats)
            self.assertEqual(review['excluded'], [factory])
            self.assertEqual((review['providerCalls'], review['synthesisRoute']['modelId']), (5, seats[2]))
            self.assertTrue(review['claudeMayRefreshCredential'])
            self.assertEqual(review['seatRoutes'][2]['endpoint'],
                'https://generativelanguage.googleapis.com/v1beta/models/gemini-4-carbon:streamGenerateContent')
        with patch.dict(os.environ, {**env, 'WF_COUNCIL_EXCLUSIONS': '[]'}, clear=True):
            full_review = BATCH.prepare({**req, 'seats': full})[0]
            self.assertEqual(len(full_review['seatRoutes']), 5)
            self.assertEqual(full_review['seatRoutes'][-1], {'modelId': factory, 'api': None, 'endpoint': None})
            self.assertEqual(full_review['providerCalls'], 6)
        self.assertFalse(self.batch.exists())

    def test_reserved_or_missing_environment_names_refuse(self):
        for names in [{'google-p': ['NODE_OPTIONS']}, {'google-p': ['NOT_CONFIGURED']}, {'unknown-p': ['FAKE_KEY']}]:
            env = {**self.env, 'WF_COUNCIL_CREDENTIAL_ENV': json.dumps(names)}
            with patch.dict(os.environ, env, clear=True), self.assertRaises(Invalid):
                BATCH.prepare(self.req)


if __name__ == '__main__':
    unittest.main()
