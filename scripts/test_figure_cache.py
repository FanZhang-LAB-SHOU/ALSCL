"""Exercise cold and warm website builds with duplicate source figures."""
import hashlib
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'website'))
import figures


class FigureCacheTests(unittest.TestCase):
    def test_duplicate_sources_share_one_conversion_per_width(self):
        with tempfile.TemporaryDirectory() as tmp:
            src, out, cache = (Path(tmp) / name for name in ('src', 'out', 'cache'))
            for folder in (src, out):
                (folder / 'sub').mkdir(parents=True)
            paths = ['a.png', 'sub/b.png', 'sub/c.png', 'd.png']
            for name in paths:
                Image.new('RGB', (64, 32), 'white').save(src / name)
            with patch.object(figures, 'WIDTHS', (32, 48)), \
                    patch.object(figures, 'smaller_copy', wraps=figures.smaller_copy) as convert:
                first = figures.make_copies(src, out, cache)
                self.assertEqual(convert.call_count, 2)
                self.assertEqual(set(first), set(paths))
                for name, variants in first.items():
                    self.assertEqual([v[1] for v in variants], [32, 48])
                    for target, width, version in variants:
                        self.assertEqual(target, name[:-4] + f'-{width}.webp')
                        data = (out / target).read_bytes()
                        self.assertEqual(version, hashlib.sha256(data).hexdigest()[:12])
                        (out / target).unlink()
                self.assertEqual(figures.make_copies(src, out, cache), first)
                self.assertEqual(convert.call_count, 2)
                Image.new('RGB', (64, 32), 'black').save(src / 'a.png')
                changed = figures.make_copies(src, out, cache)
                self.assertEqual(convert.call_count, 4)
                self.assertNotEqual(changed['a.png'], first['a.png'])
                self.assertEqual(changed['sub/b.png'], first['sub/b.png'])
                (src / 'a.png').unlink()
                figures.make_copies(src, out, cache)
                self.assertEqual(len(list(cache.iterdir())), 2)


if __name__ == '__main__':
    unittest.main()
