"""Exercise all six strategies on both sides through each map's batch entry point."""
import importlib.util
import contextlib
import io
import json
from pathlib import Path
import time
import unittest

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location('strategy_batch', ROOT / 'tools/strategy_batch.py')
batch = importlib.util.module_from_spec(spec)
spec.loader.exec_module(batch)


class StrategyMaps(unittest.TestCase):
    def test_all_maps_and_sides(self):
        output_root = ROOT / 'outputs/strategy-batch'
        output_root.mkdir(parents=True, exist_ok=True)
        temporary = output_root / ('smoke-' + str(time.time_ns()))
        temporary.mkdir()
        with self.subTest(output=str(temporary)):
            args = ['--maps', *batch.MAPS, '--mirrors-only', '--limit', '20', '--jobs', '3', '--out', str(temporary)]
            self.assertEqual(batch.main(args), 0, temporary)
            rows = json.loads((Path(temporary) / 'results.json').read_text())
            self.assertEqual(len(rows), 18)
            for row in rows:
                with self.subTest(map=row['map'], strategy=row['red']):
                    self.assertEqual(row['result'], 'time_limit')
                    self.assertNotEqual(row['workbook'], '')
                    for side in ['red', 'blue']:
                        self.assertGreaterEqual(row['decisions'][side], 2)
                        if row['map'] != 'fronts':
                            self.assertGreater(row['accepted'][side], 0)
                            first = row['timeline'][0][side]
                            self.assertGreaterEqual(first['army'].get('bulldozer', 0), 1)
                            self.assertIn('refinery', first['buildings'])
                    if row['map'] == 'two_site':
                        self.assertEqual(row['site_steps']['blue_south'], row['site_steps']['red_south'])
            # Reuse successful results without launching another match.
            self.assertEqual(batch.main(args + ['--resume']), 0)
            manifest = Path(temporary) / 'manifest.json'
            saved = manifest.read_text()
            changed = json.loads(saved)
            changed['seed'] = 999
            manifest.write_text(json.dumps(changed))
            with self.assertRaises(SystemExit), contextlib.redirect_stderr(io.StringIO()):
                batch.main(args + ['--resume'])
            manifest.write_text(saved)


if __name__ == '__main__':
    unittest.main()
