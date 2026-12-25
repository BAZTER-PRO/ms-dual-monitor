"""Regenerate the Microsoft Store listing art from the application logo.

Usage (Windows, needs Pillow):  python tools/store_art/build.py
"""
import argparse
import os
from pathlib import Path

from art import StoreArtBuilder
from catalog import ArtCatalog


def main():
    fonts = Path(os.environ.get("WINDIR", "C:/Windows")) / "Fonts"
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--bold-font", type=Path, default=fonts / "segoeuib.ttf")
    parser.add_argument("--text-font", type=Path, default=fonts / "segoeui.ttf")
    options = parser.parse_args()
    builder = StoreArtBuilder(ArtCatalog(options.root), options.bold_font, options.text_font)
    for path in builder.write_all():
        print(path.relative_to(options.root))


if __name__ == "__main__":
    main()
