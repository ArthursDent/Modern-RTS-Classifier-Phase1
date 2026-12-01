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

    def test_difficulty_and_start_args_and_filenames(self):
        with tempfile.TemporaryDirectory() as temporary:
            folder = Path(temporary)
            seen = []
            process = Mock(returncode=0)
            process.poll.return_value = 0

            def launch(command, **kwargs):
                seen.append(command)
                out_arg = next(arg.split('=', 1)[1] for arg in command if arg.startswith('out='))
                Path(out_arg).write_text(json.dumps(dict(
                    red='armor', blue='turtle', result='blue',
                    difficulty={'red': 'hard', 'blue': 'hard'}, start_preset='start_4',
                )), encoding='utf-8')
                return process

            with patch.object(batch.subprocess, 'Popen', side_effect=launch):
                row = batch.run_match('fronts', 'armor', 'turtle', 60, 1, folder, False, 10,
                                      difficulty='hard', start='start_4')
            self.assertEqual(row['result'], 'blue')
            self.assertEqual(row['difficulty'], {'red': 'hard', 'blue': 'hard'})
            self.assertEqual(row['start_preset'], 'start_4')
            cmd = seen[0]
            self.assertIn('red_difficulty=hard', cmd)
            self.assertIn('blue_difficulty=hard', cmd)
            self.assertIn('start=start_4', cmd)
            self.assertTrue((folder / 'fronts-hard-start_4-armor-vs-turtle.json').exists())

    def test_main_cross_product_and_manifest_resume_guard(self):
        with tempfile.TemporaryDirectory() as temporary:
            folder = Path(temporary)
            calls = []

            def fake_run(map_name, red, blue, limit, seed, out_dir, resume, wall_timeout, difficulty='easy', start='start_1', red_flags='', blue_flags=''):
                calls.append((map_name, difficulty, start, red, blue, resume))
                return dict(map=map_name, red=red, blue=blue,
                            difficulty={'red': difficulty, 'blue': difficulty},
                            start_preset=start, result='red', rejected={'red': {}, 'blue': {}})

            args = ['--maps', 'original', 'fronts', '--red', 'armor', 'turtle', '--blue', 'armor', 'turtle',
                    '--difficulties', 'medium', 'hard', '--starts', 'start_1', 'start_4',
                    '--mirrors-only', '--limit', '30', '--jobs', '1', '--out', str(folder)]
            with patch.object(batch, 'run_match', side_effect=fake_run), \
                    patch.object(batch, 'fingerprint', return_value={'x': '1'}):
                self.assertEqual(batch.main(args), 0)
                self.assertEqual(len(calls), 16)  # 2 maps * 2 difficulties * 2 starts * 2 mirrors
                manifest = json.loads((folder / 'manifest.json').read_text(encoding='utf-8'))
                self.assertEqual(manifest['difficulties'], ['medium', 'hard'])
                self.assertEqual(manifest['starts'], ['start_1', 'start_4'])
                # Resume with identical settings succeeds.
                self.assertEqual(batch.main(args + ['--resume']), 0)
                # Resume with changed difficulties or starts is rejected.
                for bad in (['--difficulties', 'easy'], ['--starts', 'start_2']):
                    with self.assertRaises(SystemExit):
                        batch.main(args + bad + ['--resume'])

    def test_summary_includes_difficulty_and_start_breakdown(self):
        rows = [
            dict(map='fronts', red='armor', blue='turtle',
                 difficulty={'red': 'hard', 'blue': 'hard'}, start_preset='start_4',
                 result='red', rejected={'red': {'gold': 1}, 'blue': {}},
                 army_hp={'300': {'red': 1200, 'blue': 900}},
                 outpost_seconds={'red': 2400, 'blue': 1800}),
            dict(map='fronts', red='armor', blue='armor',
                 difficulty={'red': 'easy', 'blue': 'easy'}, start_preset='start_1',
                 result='time_limit', rejected={'red': {}, 'blue': {}}),
        ]
        text = batch.summary(rows)
        self.assertIn('## By difficulty and start', text)
        self.assertIn('| fronts | hard | start_4 | 1 | 1 | 0 | 0 | 0 |', text)
        self.assertIn('| fronts | easy | start_1 | 1 | 0 | 0 | 1 | 0 |', text)
        self.assertIn('| fronts | hard | start_4 | armor | 1/1 | 1/1 | 0/0 | 1 |', text)
        self.assertIn('## Scoring telemetry', text)
        self.assertIn('| fronts | hard | start_4 | armor | 1200 | - | - | 2400 |', text)

    def test_asymmetric_difficulty_pairs_and_head_to_head_summary(self):
        with tempfile.TemporaryDirectory() as temporary:
            folder = Path(temporary)
            seen = []
            process = Mock(returncode=0)
            process.poll.return_value = 0

            def launch(command, **kwargs):
                seen.append(command)
                out_arg = next(arg.split('=', 1)[1] for arg in command if arg.startswith('out='))
                Path(out_arg).write_text(json.dumps(dict(
                    red='armor', blue='armor', result='red',
                    difficulty={'red': 'hard', 'blue': 'easy'}, start_preset='start_1',
                    outpost_seconds={'red': 3100, 'blue': 2500},
                )), encoding='utf-8')
                return process

            with patch.object(batch.subprocess, 'Popen', side_effect=launch):
                row = batch.run_match('fronts', 'armor', 'armor', 60, 1, folder, False, 10,
                                      difficulty='hard', start='start_1', blue_difficulty='easy')
            self.assertEqual(row['difficulty'], {'red': 'hard', 'blue': 'easy'})
            self.assertIn('red_difficulty=hard', seen[0])
            self.assertIn('blue_difficulty=easy', seen[0])
            self.assertTrue((folder / 'fronts-hard_vs_easy-start_1-armor-vs-armor.json').exists())

        rows = [
            dict(map='fronts', red='armor', blue='armor',
                 difficulty={'red': 'hard', 'blue': 'easy'}, start_preset='start_1',
                 result='red', rejected={'red': {}, 'blue': {}},
                 outpost_seconds={'red': 3200, 'blue': 2400}),
            dict(map='fronts', red='armor', blue='armor',
                 difficulty={'red': 'easy', 'blue': 'hard'}, start_preset='start_1',
                 result='time_limit', rejected={'red': {}, 'blue': {}},
                 outpost_seconds={'red': 2600, 'blue': 3000}),
        ]
        text = batch.summary(rows)
        self.assertIn('## Difficulty head-to-head', text)
        self.assertIn('| fronts | hard vs easy | 2 | 1 | 0 | 1 | 3100 | 2500 |', text)
        self.assertIn('| ALL | hard vs easy | 2 | 1 | 0 | 1 | 3100 | 2500 |', text)


if __name__ == '__main__':
    unittest.main()
