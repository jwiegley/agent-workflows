"""Real coordinator/receipts with test-injected Pi ACP and synthetic transport.

This test replaces only the fixture adapter path in-process; it does not enable a
live batch mode or access real credentials. All provider traffic is fake.
"""
from importlib.machinery import SourceFileLoader
import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from uuid import uuid4

from scoped_council_test import ROSTER, WORK, position, request
from council_receipts import canonical
from scoped_council import verified_value

ROOT = Path(__file__).resolve().parents[1]
BATCH = SourceFileLoader('council_batch_for_test', str(ROOT / 'tools/wf-council-batch')).load_module()
DECISION = {'recommendation': 'Use elapsed_ms.', 'agreements': ['Integer milliseconds.'],
            'dissent': ['beta-p/b prefers elapsedMs.'], 'uncertainties': ['Existing casing is unknown.']}


class PiFixtureBatch(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix='council-pi-batch-')
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name).resolve()
        self.batch_dir = self.root / str(uuid4())
        self.policy = self.root / 'policy.json'
        self.policy.write_bytes(canonical(ROSTER))
        self.cases = self.root / 'cases.json'
        self.runner = str(Path(os.environ['WF_COUNCIL_TEST_WF']).resolve(strict=True))
        node = str(Path(os.environ['COUNCIL_TEST_NODE']).resolve(strict=True))
        pi = str(Path(os.environ['COUNCIL_TEST_PI_PACKAGE']).resolve(strict=True))
        cat = Path(os.environ['COUNCIL_TEST_AGENT_CAT']).resolve(strict=True)
        adapter = str(cat / 'ext-pi/src/pi-child-acp.mjs')
        preload = str(cat / 'ext-pi/test/fixtures/council-transport-faux.mjs')
        fallback = str(BATCH.FIXTURE)
        self.wrapper = self.root / 'synthetic-acp.py'
        self.wrapper.write_text(f'''#!/usr/bin/env python3
import json, os
from pathlib import Path
model = os.environ.get('WF_COUNCIL_EXPECT_MODEL')
if not model:
    os.execv({fallback!r}, [{fallback!r}])
provider, model_id = model.split('/', 1)
root = Path.cwd()
agent = root / 'synthetic-agent'
agent.mkdir()
config = {{'providers': {{provider: {{'api': 'google-generative-ai', 'baseUrl': 'https://generativelanguage.googleapis.com/v1beta',
    'apiKey': '$COUNCIL_FAKE_KEY', 'models': [{{'id': model_id, 'name': 'fixture', 'reasoning': False,
    'input': ['text'], 'contextWindow': 128000, 'maxTokens': 16000,
    'cost': {{'input': 0, 'output': 0, 'cacheRead': 0, 'cacheWrite': 0}}}}]}}}}}}
(agent / 'models.json').write_text(json.dumps(config), encoding='utf-8')
env = {{'PATH': os.environ['PATH'], 'HOME': os.environ['HOME'], 'LANG': 'en_US.UTF-8',
       'PI_CODING_AGENT_DIR': str(agent), 'PI_PACKAGE_DIR': {pi!r}, 'PI_OFFLINE': '1',
       'COUNCIL_FAKE_KEY': 'fixture-not-a-key', 'COUNCIL_TEST_CASE': os.environ['WF_COUNCIL_CASE'],
       'COUNCIL_TEST_TRACE': str(root / 'trace.ndjson'),
       'AGENT_CAT_COUNCIL_EXPECTED': json.dumps({{'provider': provider, 'id': model_id, 'api': 'google-generative-ai'}})}}
os.execve({node!r}, [{node!r}, '--import', {preload!r}, {adapter!r}], env)
''', encoding='utf-8')
        self.wrapper.chmod(0o700)
        self.env = {'PATH': os.environ['PATH'], 'WF_COUNCIL_RUNNER': self.runner, 'WF_COUNCIL_MODE': 'fixture',
                    'WF_COUNCIL_BATCH_DIR': str(self.batch_dir), 'WF_COUNCIL_ROSTER': str(self.policy),
                    'WF_COUNCIL_FIXTURE_TABLE': str(self.cases), 'WF_COUNCIL_EXCLUSIONS': json.dumps([WORK[2]])}
        self.req = request(seats=WORK[:2])

    def execute(self, seat_cases):
        self.cases.write_bytes(canonical({'version': 1, 'seats': seat_cases,
                                          'synthesis': {WORK[0]: {'reply': DECISION}}}))
        with patch.dict(os.environ, self.env, clear=True), patch.object(BATCH, 'FIXTURE', self.wrapper):
            review = BATCH.prepare(self.req)[0]
            self.assertFalse(self.batch_dir.exists(), 'review must not launch or create state')
            self.assertEqual((review['providerCalls'], review['generationLimitPerStage']), (0, 1))
            self.assertEqual(review['excluded'], [WORK[2]])
            ref = BATCH.execute(review)
        return verified_value(self.batch_dir / 'runtime', self.batch_dir.name, ref['reference'])

    def observations(self):
        return [json.loads(path.read_text()) for path in sorted(self.batch_dir.glob('stages/*/scratch/trace.ndjson'))]

    def test_two_opinions_and_dissent_reach_verified_aggregate(self):
        result = self.execute({WORK[0]: {'reply': position('elapsed_ms')}, WORK[1]: {'reply': position('elapsedMs')}})
        self.assertEqual((result['status'], result['requested'], result['valid']), ('complete', 2, 2))
        self.assertEqual(result['decisions'], [DECISION])
        self.assertEqual([seat['modelId'] for seat in result['seats']], WORK[:2])
        self.assertEqual(self.observations(), [{'request': 1, 'correctAccount': True}] * 3)

    def test_missing_seat_blocks_synthesis_without_an_extra_call(self):
        result = self.execute({WORK[0]: {'reply': position('elapsed_ms')}})
        self.assertEqual((result['status'], result['requested'], result['valid']), ('insufficient_evidence', 2, 1))
        self.assertEqual(result['decisions'], [])
        self.assertEqual(self.observations(), [{'request': 1, 'correctAccount': True}])


if __name__ == '__main__':
    unittest.main()
