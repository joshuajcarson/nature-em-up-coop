"""Clean-up passes that make downscaled AI renders read as hand-made pixel art.

    python tools/art/cleanup.py in.png out.png [--outline]

- snap_perceptual: map every pixel to the nearest palette colour by OKLab distance, which matches how
  colours look far better than RGB distance (dark greens stay green instead of turning grey).
- drop_strays: remove opaque pixels with no opaque neighbour (floating noise from the downscale).
  Single pixels *inside* a sprite, such as eyes, are kept.
- outline: turn the sprite's outer edge into the palette's ink colour, the bold 1px outline of 16-bit art.
- make_seamless: cross-fade a texture with its half-offset copy so it tiles without visible seams.
"""
import argparse
from functools import cache

from PIL import Image, ImageChops

from palette import load_palette


def _oklab(rgb: tuple[int, int, int]) -> tuple[float, float, float]:
    def lin(c: int) -> float:
        c = c / 255.0
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    r, g, b = (lin(c) for c in rgb)
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


@cache
def _palette_lab() -> list[tuple[tuple[int, int, int], tuple[float, float, float]]]:
    return [(rgb, _oklab(rgb)) for rgb in load_palette().values()]


@cache
def _nearest(rgb: tuple[int, int, int]) -> tuple[int, int, int]:
    lab = _oklab(rgb)
    return min(_palette_lab(), key=lambda p: sum((a - b) ** 2 for a, b in zip(lab, p[1])))[0]


def snap_perceptual(img: Image.Image, alpha_cut: int = 128) -> Image.Image:
    src = img.convert("RGBA")
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    for y in range(src.height):
        for x in range(src.width):
            r, g, b, a = src.getpixel((x, y))
            if a >= alpha_cut:
                out.putpixel((x, y), _nearest((r, g, b)) + (255,))
    return out


def _opaque(img: Image.Image, x: int, y: int) -> bool:
    return 0 <= x < img.width and 0 <= y < img.height and img.getpixel((x, y))[3] > 0


def drop_strays(img: Image.Image) -> Image.Image:
    out = img.copy()
    for y in range(img.height):
        for x in range(img.width):
            if _opaque(img, x, y) and not any(_opaque(img, x + dx, y + dy)
                                              for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy):
                out.putpixel((x, y), (0, 0, 0, 0))
    return out


def outline(img: Image.Image, ink: str = "ink") -> Image.Image:
    """Opaque pixels touching transparency (or the image border) become ink."""
    color = load_palette()[ink] + (255,)
    out = img.copy()
    for y in range(img.height):
        for x in range(img.width):
            if _opaque(img, x, y) and not all(_opaque(img, x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), color)
    return out


def make_seamless(img: Image.Image) -> Image.Image:
    """Blend the texture with a copy shifted by half its size, weighting the shifted copy near the
    edges, so opposite edges match and it tiles. Run before downscaling."""
    src = img.convert("RGBA")
    w, h = src.size
    shifted = ImageChops.offset(src, w // 2, h // 2)
    mask = Image.new("L", (w, h))
    for y in range(h):
        for x in range(w):
            edge = min(x, w - 1 - x, y, h - 1 - y) / (min(w, h) / 2)  # 0 at the border, 1 in the middle
            mask.putpixel((x, y), int(255 * (1 - min(1.0, edge * 1.5))))
    return Image.composite(shifted, src, mask)


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("dst")
    ap.add_argument("--outline", action="store_true")
    a = ap.parse_args()
    out = drop_strays(snap_perceptual(Image.open(a.src)))
    (outline(out) if a.outline else out).save(a.dst)
    print("wrote", a.dst)


def halve(img: Image.Image, factor: int = 2) -> Image.Image:
    """Shrink pixel art by an integer factor without blending: each block becomes its most common opaque
    colour (transparent if the block is mostly empty), so outlines and colours stay crisp."""
    src = img.convert("RGBA")
    w, h = src.width // factor, src.height // factor
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y in range(h):
        for x in range(w):
            block = [src.getpixel((x * factor + i, y * factor + j)) for i in range(factor) for j in range(factor)]
            solid = [p for p in block if p[3]]
            if len(solid) * 2 >= len(block):
                out.putpixel((x, y), max(set(solid), key=solid.count))
    return out


def creature_palette(img: Image.Image, n: int = 12) -> list[tuple[int, int, int]]:
    """The n palette colours a reference image of a creature uses most. Snapping every frame of every
    animation to just these keeps a creature's colours identical from frame to frame."""
    from collections import Counter
    counts = Counter(p[:3] for p in snap_perceptual(img).get_flattened_data() if p[3])
    return [c for c, _ in counts.most_common(n)]


def snap_to(img: Image.Image, colors: list[tuple[int, int, int]]) -> Image.Image:
    """Map every opaque pixel to the nearest of `colors` by OKLab distance."""
    labs = [(c, _oklab(c)) for c in colors]
    memo: dict = {}
    out = img.convert("RGBA").copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a:
                if (r, g, b) not in memo:
                    lab = _oklab((r, g, b))
                    memo[(r, g, b)] = min(labs, key=lambda p: sum((u - v) ** 2 for u, v in zip(lab, p[1])))[0]
                px[x, y] = memo[(r, g, b)] + (255,)
    return out
