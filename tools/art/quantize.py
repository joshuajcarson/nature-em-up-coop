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
    """Make the plain background transparent. The background colour is read from the corners (renders
    are often off-white or beige, not pure white) and flood-filled inward; then large enclosed patches of
    that same colour (the gap between legs, under an arm) go too. Small ones, like white eyes, stay."""
    img = img.convert("RGBA")
    rgb = img.convert("RGB")
    corners = [(0, 0), (img.width - 1, 0), (0, img.height - 1), (img.width - 1, img.height - 1)]
    light = [rgb.getpixel(c) for c in corners if sum(rgb.getpixel(c)) / 3 > 170]
    if not light:
        return img
    key = tuple(sum(c[i] for c in light) // len(light) for i in range(3))
    hole = (255, 0, 255)
    for c in corners:
        if sum(abs(a - b) for a, b in zip(rgb.getpixel(c), key)) < 60:
            ImageDraw.floodfill(rgb, c, hole, thresh=40)
    min_patch = img.width * img.height // 400  # enclosed background bigger than 0.25% of the image
    px = rgb.load()
    seen = set()
    for y in range(0, img.height, 2):
        for x in range(0, img.width, 2):
            if (x, y) in seen or px[x, y] == hole or sum(abs(a - b) for a, b in zip(px[x, y], key)) > 45:
                continue
            region, stack = [], [(x, y)]
            seen.add((x, y))
            while stack:
                cx, cy = stack.pop()
                region.append((cx, cy))
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < img.width and 0 <= ny < img.height and (nx, ny) not in seen \
                            and px[nx, ny] != hole and sum(abs(a - b) for a, b in zip(px[nx, ny], key)) <= 45:
                        seen.add((nx, ny))
                        stack.append((nx, ny))
            if len(region) >= min_patch:
                for p in region:
                    px[p] = hole
    bg = Image.new("L", img.size)
    bg.putdata([0 if p == hole else 255 for p in rgb.get_flattened_data()])
    img.putalpha(Image.composite(img.getchannel("A"), bg, bg))
    return img


def native_frames(cells: list[Image.Image], grid: int, outline: bool = False) -> list[Image.Image]:
    """Frames at the render's own pixel grid: pixel-art LoRAs draw on a grid `grid` times coarser than the
    image (8 for Pixel Art XL), so a nearest-neighbour shrink by exactly that recovers their pixels with no
    blur. Every frame keeps one shared crop so the animation doesn't jitter."""
    cells = [remove_white_bg(c) for c in cells]
    small = [c.resize((c.width // grid, c.height // grid), Image.Resampling.NEAREST) for c in cells]
    boxes = [s.getbbox() for s in small if s.getbbox()]
    if not boxes:
        return small
    union = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    out = [drop_strays(snap_perceptual(s.crop(union))) for s in small]
    return [add_outline(f) for f in out] if outline else out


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
