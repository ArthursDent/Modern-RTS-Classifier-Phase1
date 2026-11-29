"""Failure and resume checks without launching Godot."""
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import Mock, patch

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('strategy_batch', ROOT / 'tools/strategy_batch.py')
batch = importlib.util.module_from_spec(spec)
spec.loader.exec_module(batch)


class StrategyBatch(unittest.TestCase):
    def test_script_error_stops_match(self):
        with tempfile.TemporaryDirectory() as temporary:
            folder = Path(temporary)
            process = Mock(returncode=-1)
            process.poll.return_value = None

            def launch(command, **kwargs):
                kwargs['stdout'].write('SCRIPT ERROR: controlled fixture\n')
                kwargs['stdout'].flush()
                return process

            with patch.object(batch.subprocess, 'Popen', side_effect=launch), \
                    patch.object(batch, '_terminate_tree') as terminate, patch.object(batch.time, 'sleep'):
                row = batch.run_match('original', 'air', 'air', 20, 1, folder, False, 10)
            self.assertEqual(row['result'], 'error')
            self.assertEqual(row['error'], 'Godot script error')
            terminate.assert_called_once_with(process)

    def test_interrupted_json_is_rerun(self):
        with tempfile.TemporaryDirectory() as temporary:
            folder = Path(temporary)
            output = folder / 'original-air-vs-air.json'
            output.write_text('{')
            (folder / 'original-air-vs-air.log').write_text('Interrupted')
            process = Mock(returncode=0)
            process.poll.return_value = 0

            def launch(command, **kwargs):
                output.write_text(json.dumps(dict(red='air', blue='air', result='time_limit')))
                return process

            with patch.object(batch.subprocess, 'Popen', side_effect=launch) as launched:
                row = batch.run_match('original', 'air', 'air', 20, 1, folder, True, 10)
            self.assertEqual(row['result'], 'time_limit')
            launched.assert_called_once()

    def test_mirrors_do_not_enter_win_rate(self):
        rows = [dict(map='original', red='air', blue='air', result='red'),
                dict(map='original', red='air', blue='armor', result='blue')]
        self.assertIn('| original | air | 0/1 | 1/2 | 0/1 | 0 |', batch.summary(rows))


if __name__ == '__main__':
    unittest.main()
