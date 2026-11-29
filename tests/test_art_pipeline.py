"""Self-check for the art pipeline: a blown-up, noisy, white-background render of a sprite
must quantize back to the exact original pixels. Run: python tests/test_art_pipeline.py"""
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "art"))
from PIL import Image  # noqa: E402

from palette import ROOT, off_palette_pixels  # noqa: E402
from quantize import to_sprite  # noqa: E402

src = Image.open(ROOT / "art" / "generated" / "mycelia.png").crop((0, 0, 16, 16)).convert("RGBA")
big = Image.new("RGBA", (512, 512), (255, 255, 255, 255))
up = src.resize((256, 256), Image.Resampling.NEAREST)
big.paste(up, (128, 200), up)
rng = random.Random(0)
px = big.load()
for x in range(512):
    for y in range(512):
        r, g, b, a = px[x, y]
        n = rng.randint(-6, 6)  # render noise
        px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), a)
out = to_sprite(big, (16, 16), key_white=True)
assert off_palette_pixels(out) == 0, "output must be palette-locked"
# to_sprite re-centres the subject, so compare the content boxes
a_img, b_img = out.crop(out.getbbox()), src.crop(src.getbbox())
assert a_img.size == b_img.size, f"size {a_img.size} != {b_img.size}"
diff = sum(1 for a, b in zip(a_img.get_flattened_data(), b_img.get_flattened_data()) if (a[3] or b[3]) and a != b)
assert diff == 0, f"{diff} pixels differ from the original sprite"
print("art pipeline: ok")
