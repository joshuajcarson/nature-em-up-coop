"""Fail if any PNG under art/ (except raw Forge renders) uses a color outside art/palette.json. Run before committing art.

    python tools/art/check_palette.py
"""
import sys

from PIL import Image

from palette import ROOT, off_palette_pixels

bad = 0
RAW = ROOT / "art" / "forge_raw"  # unprocessed Forge renders (gitignored): off-palette by definition
for png in sorted((ROOT / "art").rglob("*.png")):
    if RAW in png.parents:
        continue
    n = off_palette_pixels(Image.open(png))
    if n:
        bad += 1
        print(f"OFF-PALETTE {png.relative_to(ROOT)}: {n} pixels (fix with tools/art/quantize.py)")
print("palette check:", "FAIL" if bad else "ok")
sys.exit(1 if bad else 0)
