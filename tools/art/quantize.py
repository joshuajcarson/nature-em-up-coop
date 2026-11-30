"""Turn any image (e.g. a Forge render) into game-ready pixel art.

    python tools/art/quantize.py in.png out.png --size 16x16 [--key-white] [--outline]

Steps: optional background removal (white flood-filled from the corners), crop to content,
box-downscale to the target pixel grid, snap to the master palette (perceptually), drop stray pixels,
optionally outline. to_frames does the same for an animation strip with one shared crop and scale.
"""
import argparse

from PIL import Image, ImageDraw

from cleanup import drop_strays, outline as add_outline, snap_perceptual


def remove_white_bg(img: Image.Image) -> Image.Image:
    """Flood-fill near-white from the corners to transparent, so white *inside* the subject survives."""
    img = img.convert("RGBA")
    rgb = img.convert("RGB")
    hole = (255, 0, 255)
    for corner in [(0, 0), (img.width - 1, 0), (0, img.height - 1), (img.width - 1, img.height - 1)]:
        if min(rgb.getpixel(corner)) > 200:
            ImageDraw.floodfill(rgb, corner, hole, thresh=40)
    bg = Image.new("L", img.size)
    bg.putdata([0 if p == hole else 255 for p in rgb.get_flattened_data()])
    img.putalpha(Image.composite(img.getchannel("A"), bg, bg))
    return img


def _fit(img: Image.Image, box: tuple[int, int, int, int] | None, size: tuple[int, int], outline: bool) -> Image.Image:
    """Crop to `box`, scale into `size` keeping aspect (centred, bottom-aligned: feet on the ground), clean up."""
    if box:
        img = img.crop(box)
    scale = min(size[0] / img.width, size[1] / img.height)
    small = img.resize((max(1, round(img.width * scale)), max(1, round(img.height * scale))), Image.Resampling.BOX)
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    canvas.paste(small, ((size[0] - small.width) // 2, size[1] - small.height))
    out = drop_strays(snap_perceptual(canvas))
    return add_outline(out) if outline else out


def to_sprite(img: Image.Image, size: tuple[int, int], key_white: bool, outline: bool = False) -> Image.Image:
    img = remove_white_bg(img) if key_white else img.convert("RGBA")
    return _fit(img, img.getbbox(), size, outline)


def to_frames(cells: list[Image.Image], size: tuple[int, int], key_white: bool, outline: bool = False) -> list[Image.Image]:
    """Frames of one animation: every cell gets the same crop and scale, so the subject doesn't jitter."""
    cells = [remove_white_bg(c) if key_white else c.convert("RGBA") for c in cells]
    boxes = [c.getbbox() for c in cells if c.getbbox()]
    if not boxes:
        return [Image.new("RGBA", size, (0, 0, 0, 0)) for _ in cells]
    union = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    return [_fit(c, union, size, outline) for c in cells]


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--size", default="16x16")
    ap.add_argument("--key-white", action="store_true", help="treat near-white background as transparent")
    ap.add_argument("--outline", action="store_true", help="add a 1px ink outline")
    a = ap.parse_args()
    w, h = (int(v) for v in a.size.lower().split("x"))
    to_sprite(Image.open(a.src), (w, h), a.key_white, a.outline).save(a.dst)
    print("wrote", a.dst)
