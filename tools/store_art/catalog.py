"""Names and pixel sizes of the Microsoft Store listing art (no third-party imports)."""
import json
from pathlib import Path


class ArtCatalog:
    """Store listing images and the settings they are generated from."""

    STORE_ART = {
        "AppTile_71x71.png": (71, 71),
        "AppTile_150x150.png": (150, 150),
        "AppTile_300x300.png": (300, 300),
        "BoxArt_1080x1080.png": (1080, 1080),
        "BoxArt_2160x2160.png": (2160, 2160),
        "PosterArt_720x1080.png": (720, 1080),
        "PosterArt_1440x2160.png": (1440, 2160),
    }

    def __init__(self, root):
        self.root = Path(root)
        self.settings = json.loads((Path(__file__).with_name("config.json")).read_text(encoding="utf-8"))

    @property
    def source(self):
        return self.root / self.settings["source"]

    @property
    def output(self):
        return self.root / self.settings["output"]
