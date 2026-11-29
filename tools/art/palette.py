"""Shared palette helpers: load the master palette, snap images to it, check compliance."""
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PALETTE_FILE = ROOT / "art" / "palette.json"


def load_palette() -> dict[str, tuple[int, int, int]]:
    data = json.loads(PALETTE_FILE.read_text())
    out = {}
    for name, hexcode in data["colors"].items():
        rgb = tuple(int(hexcode[i:i + 2], 16) for i in (1, 3, 5))
        assert all(c % 8 == 0 for c in rgb), f"{name} {hexcode}: channels must be multiples of 8 (SNES 15-bit)"
        out[name] = rgb
    return out


def snap_to_palette(img: Image.Image, alpha_cut: int = 128) -> Image.Image:
    """Map every pixel to the nearest palette color; alpha becomes 0 or 255."""
    colors = list(load_palette().values())
    flat = [c for rgb in colors for c in rgb]
    pal_img = Image.new("P", (1, 1))
    pal_img.putpalette(flat + flat[:3] * (256 - len(colors)))
    rgba = img.convert("RGBA")
    snapped = rgba.convert("RGB").quantize(palette=pal_img, dither=Image.Dither.NONE).convert("RGBA")
    alpha = rgba.getchannel("A").point(lambda a: 255 if a >= alpha_cut else 0)
    snapped.putalpha(alpha)
    return snapped


def off_palette_pixels(img: Image.Image) -> int:
    allowed = set(load_palette().values())
    return sum(1 for r, g, b, a in img.convert("RGBA").getdata() if a and (r, g, b) not in allowed)


if __name__ == "__main__":
    # Export art/palette.gpl for pixel editors (Aseprite, LibreSprite, Pixelorama, GIMP).
    lines = ["GIMP Palette", "Name: rebirth-snes", "Columns: 8", "#"]
    lines += [f"{r:3d} {g:3d} {b:3d}\t{name}" for name, (r, g, b) in load_palette().items()]
    (ROOT / "art" / "palette.gpl").write_text("\n".join(lines) + "\n")
    print("wrote art/palette.gpl")
