"""The committed Microsoft Store listing art matches the catalog."""
import struct
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools" / "store_art"))

from catalog import ArtCatalog  # noqa: E402


def png_size(path):
    header = path.read_bytes()[:24]
    if header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR":
        raise AssertionError(f"{path.name} is not a PNG file")
    return struct.unpack(">II", header[16:24])


class StoreArt(unittest.TestCase):
    def setUp(self):
        self.catalog = ArtCatalog(ROOT)

    def test_logo_source_exists(self):
        self.assertTrue(self.catalog.source.is_file(), self.catalog.source)

    def test_every_image_has_its_catalog_size(self):
        for name, size in ArtCatalog.STORE_ART.items():
            with self.subTest(name=name):
                self.assertEqual(png_size(self.catalog.output / name), size)

    def test_no_stray_images_in_the_art_folder(self):
        found = {path.name for path in self.catalog.output.glob("*.png")}
        self.assertEqual(found, set(ArtCatalog.STORE_ART))

    def test_partner_center_sizes_are_present(self):
        sizes = set(ArtCatalog.STORE_ART.values())
        for required in [(71, 71), (150, 150), (300, 300), (1080, 1080), (2160, 2160), (720, 1080), (1440, 2160)]:
            self.assertIn(required, sizes)

    def test_title_and_tagline_are_set(self):
        self.assertTrue(self.catalog.settings["title"].strip())
        self.assertTrue(self.catalog.settings["tagline"].strip())


if __name__ == "__main__":
    unittest.main()
