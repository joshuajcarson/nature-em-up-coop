"""Turn any image (e.g. a Forge render) into game-ready pixel art.

    python tools/art/quantize.py in.png out.png --size 16x16 [--key-white]

Steps: optional background removal (white flood-filled from the corners), crop to content,
box-downscale to the target pixel grid, snap to the master palette.
"""
import argparse

from PIL import Image, ImageDraw

from palette import snap_to_palette


def to_sprite(img: Image.Image, size: tuple[int, int], key_white: bool) -> Image.Image:
    img = img.convert("RGBA")
    if key_white:
        # flood-fill the background from the corners so white *inside* the subject survives
        rgb = img.convert("RGB")
        hole = (255, 0, 255)
        for corner in [(0, 0), (img.width - 1, 0), (0, img.height - 1), (img.width - 1, img.height - 1)]:
            if min(rgb.getpixel(corner)) > 200:
                ImageDraw.floodfill(rgb, corner, hole, thresh=40)
        bg = Image.new("L", img.size)
        bg.putdata([0 if p == hole else 255 for p in rgb.get_flattened_data()])
        img.putalpha(Image.composite(img.getchannel("A"), bg, bg))
    bbox = img.getbbox()
    if bbox:
        img = img.crop(bbox)
    # keep aspect ratio inside the target box, centred, bottom-aligned (feet on the ground)
    scale = min(size[0] / img.width, size[1] / img.height)
    small = img.resize((max(1, round(img.width * scale)), max(1, round(img.height * scale))), Image.Resampling.BOX)
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    canvas.paste(small, ((size[0] - small.width) // 2, size[1] - small.height))
    return snap_to_palette(canvas)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--size", default="16x16")
    ap.add_argument("--key-white", action="store_true", help="treat near-white background as transparent")
    a = ap.parse_args()
    w, h = (int(v) for v in a.size.lower().split("x"))
    to_sprite(Image.open(a.src), (w, h), a.key_white).save(a.dst)
    print("wrote", a.dst)
