"""Free interruption/status checks using a real bounded Godot process."""
import importlib.util
import json
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest.mock import patch
import sys

ROOT = Path(__file__).resolve().parents[1]


def module(name, relative):
    spec = importlib.util.spec_from_file_location(name, ROOT/relative)
    loaded = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(loaded)
    return loaded


trial = module('review_trial', 'tools/two_site_review/run.py')
trial.experiment_helper = module('review_helper', 'tools/commander_helper/helper.py')
runner = module('review_regression', 'tools/run_regression.py')


class ReviewTests(unittest.TestCase):
    def test_existing_evidence_blocks_before_network_or_metadata_changes(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            folder = root/'outputs'/trial.PLAN['name']
            folder.mkdir(parents=True)
            (folder/'budget-existing.json').write_text('{}')
            (folder/'plan.json').write_text('existing plan')
            for mode in ['--preflight','--paid']:
                with patch.object(trial,'ROOT',root), patch.object(sys,'argv',['review',mode]), patch.object(trial.preflight,'preflight') as api:
                    with self.assertRaisesRegex(SystemExit,'evidence/ledgers'):
                        trial.main()
                    api.assert_not_called()
                self.assertEqual((folder/'plan.json').read_text(),'existing plan')

    def test_simulation_draw_is_complete_but_wall_timeout_is_interrupted(self):
        content = 'RESULT_JSON {"match_id":"id","result":"timeout","model_errors":0}\n'
        self.assertEqual(trial.pilot_result(content,'model','id',0,1)['recording_status'],'complete')
        stopped = trial.pilot_result('','model','id',1,1500,timed_out=True)
        self.assertEqual(stopped['match_id'],'id')
        self.assertEqual(stopped['recording_status'],'interrupted')
        self.assertTrue(stopped['timed_out'])
        partial = trial.pilot_result('RESULT_JSON {"result":','model','id',1,1500,timed_out=True)
        self.assertEqual(partial['recording_status'],'interrupted')
        failed = trial.pilot_result('RESULT_JSON {"match_id":"id","model_errors":1}\n','model','id',0,1)
        self.assertEqual(failed['recording_status'],'failed')
        stale = trial.pilot_result('RESULT_JSON {"match_id":"previous"}\n','model','id',0,1)
        self.assertEqual(stale['recording_status'],'failed')

    def test_qwen_off_payload_and_acceptance_count(self):
        backend = trial.experiment_helper.OpenRouter('unused')
        backend.limits = {'effort': trial.QWEN_OFF['budget']['effort'], 'provider': 'CoreWeave',
                          'supported_parameters': ['reasoning']}
        body = json.loads(backend.payload('s', 'u'))
        self.assertEqual(body['reasoning'], {'enabled': False})
        self.assertEqual(body['provider']['only'], ['CoreWeave'])
        with tempfile.TemporaryDirectory() as directory:
            rows = [{'side': 'blue', 'status': 'accepted', 'reason': ''},
                    {'side': 'blue', 'status': 'rejected', 'reason': 'no gold'},
                    {'side': 'blue', 'status': 'rejected', 'reason': 'later', 'type': 'move'},
                    {'status': 'accepted', 'reason': ''}]
            (Path(directory)/'execution.jsonl').write_text(''.join(json.dumps(r)+chr(10) for r in rows))
            self.assertEqual(trial.acceptance(Path(directory)),
                             {'accepted': 1, 'rejected': 1, 'reasons': {'no gold': 1}})

    def test_status_updates_replace_atomically(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory)
            trial.save_status(path,{'recording_status':'running'})
            trial.save_status(path,{'recording_status':'interrupted'})
            self.assertEqual(json.loads((path/'recording-status.json').read_text())['recording_status'],'interrupted')
            self.assertFalse((path/'recording-status.tmp').exists())

    def test_completed_rows_survive_kill_while_waiting_for_next_provider(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root/'tests').mkdir()
            out = root/'logs'
            out.mkdir()
            (root/'project.godot').write_text('config_version=5\n[application]\nconfig/name="RecorderFlushTest"\n')
            shutil.copyfile(ROOT/'campaign/commander/recorder.gd',root/'recorder.gd')
            script = root/'tests/test_held_provider.gd'
            script.write_text('extends SceneTree\nconst Recorder = preload("res://recorder.gd")\n'
                'var recorder = Recorder.new()\nfunc _initialize():\n'
                '\tassert(recorder.open("held",{}))\n'
                '\tfor i in 2: recorder.write("decisions",{"decision":i,"payload":"x".repeat(200000)})\n'
                '\tprint("WAITING_FOR_PROVIDER")\n')
            result = runner.run_suite('test_held_provider',script,out,root=root,timeout=2)
            self.assertTrue(result['timed_out'])
            self.assertIn('WAITING_FOR_PROVIDER',(out/'test_held_provider.log').read_text())
            raw = (root/'data/matches/held/decisions.jsonl').read_bytes()
            self.assertTrue(raw.endswith(b'\n'))
            self.assertEqual([json.loads(line)['decision'] for line in raw.splitlines()],[0,1])


if __name__ == '__main__':
    unittest.main()
