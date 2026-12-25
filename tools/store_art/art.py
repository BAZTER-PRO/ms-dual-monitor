"""Draws the Microsoft Store listing art from the application logo."""
from PIL import Image, ImageDraw, ImageFont

from catalog import ArtCatalog


class StoreArtBuilder:
    """Composes tiles, box art and posters from one logo image."""

    def __init__(self, catalog, title_font, text_font):
        self.catalog = catalog
        self.settings = catalog.settings
        self.title_font = str(title_font)
        self.text_font = str(text_font)
        self.logo = self._load_logo()

    def _load_logo(self):
        logo = Image.open(self.catalog.source).convert("RGBA")
        radius = self.settings.get("plate_radius")
        if radius:
            mask = Image.new("L", logo.size, 0)
            ImageDraw.Draw(mask).rounded_rectangle((0, 0, logo.width - 1, logo.height - 1),
                                                   radius=int(logo.width * radius), fill=255)
            logo.putalpha(mask)
        return logo

    def _background(self, size):
        width, height = size
        top, bottom = self.settings["background_top"], self.settings["background_bottom"]
        column = Image.new("RGB", (1, height))
        for y in range(height):
            ratio = y / max(height - 1, 1)
            column.putpixel((0, y), tuple(round(a + (b - a) * ratio) for a, b in zip(top, bottom)))
        return column.resize(size).convert("RGBA")

    def _mark(self, side):
        return self.logo.resize((side, side), Image.LANCZOS)

    def tile(self, side):
        canvas = self._background((side, side))
        mark_side = round(side * self.settings["tile_logo_scale"])
        offset = (side - mark_side) // 2
        canvas.alpha_composite(self._mark(mark_side), (offset, offset))
        return canvas.convert("RGB")

    def poster(self, size):
        width, height = size
        canvas = self._background(size)
        mark_side = int(width * 0.50)
        mark_top = int(height * (0.24 if height > width else 0.14))
        canvas.alpha_composite(self._mark(mark_side), ((width - mark_side) // 2, mark_top))
        draw = ImageDraw.Draw(canvas)
        title_top = mark_top + mark_side + int(width * 0.07)
        self._centred(draw, self.settings["title"], ImageFont.truetype(self.title_font, int(width * 0.08)),
                      width, title_top, tuple(self.settings["title_colour"]))
        self._centred(draw, self.settings["tagline"], ImageFont.truetype(self.text_font, int(width * 0.038)),
                      width, title_top + int(width * 0.125), tuple(self.settings["tagline_colour"]))
        return canvas.convert("RGB")

    @staticmethod
    def _centred(draw, value, font, width, top, colour):
        box = draw.textbbox((0, 0), value, font=font)
        draw.text(((width - (box[2] - box[0])) / 2 - box[0], top), value, font=font, fill=colour)

    def write_all(self):
        self.catalog.output.mkdir(parents=True, exist_ok=True)
        written = []
        for name, size in ArtCatalog.STORE_ART.items():
            image = self.tile(size[0]) if name.startswith("AppTile") else self.poster(size)
            path = self.catalog.output / name
            image.save(path, format="PNG", optimize=True)
            written.append(path)
        return written
