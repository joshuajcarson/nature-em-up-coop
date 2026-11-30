"""Self-check for the art clean-up passes and animation framing: python tests/test_art_cleanup.py"""
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "art"))
from cleanup import drop_strays, make_seamless, outline, snap_perceptual  # noqa: E402
from forge_generate import sheet_json  # noqa: E402
from palette import load_palette  # noqa: E402
from quantize import to_frames  # noqa: E402

P = load_palette()
checks = {}

# perceptual snap: palette colours are fixed points; a slightly-off dark green stays a green
img = Image.new("RGBA", (2, 1))
img.putpixel((0, 0), P["leaf"] + (255,))
img.putpixel((1, 0), (P["leaf_dark"][0] + 6, P["leaf_dark"][1] - 5, P["leaf_dark"][2] + 4, 255))
snapped = snap_perceptual(img)
checks["palette colours snap to themselves"] = snapped.getpixel((0, 0))[:3] == P["leaf"]
checks["off-palette dark green stays green"] = snapped.getpixel((1, 0))[:3] in (P["leaf_dark"], P["leaf"], P["moss"])

# strays: a lone floating pixel goes, a single 'eye' pixel inside a body stays
img = Image.new("RGBA", (8, 8), (0, 0, 0, 0))
for x in range(2, 6):
    for y in range(2, 6):
        img.putpixel((x, y), P["skin"] + (255,))
img.putpixel((3, 3), P["white"] + (255,))
img.putpixel((7, 0), P["red"] + (255,))
clean = drop_strays(img)
checks["floating pixel removed"] = clean.getpixel((7, 0))[3] == 0
checks["eye pixel kept"] = clean.getpixel((3, 3))[:3] == P["white"]

# outline: the body's edge turns ink, its inside doesn't
lined = outline(clean)
checks["edge becomes ink"] = lined.getpixel((2, 2))[:3] == P["ink"]
checks["inside unchanged"] = lined.getpixel((3, 3))[:3] == P["white"] and lined.getpixel((4, 4))[:3] == P["skin"]

# frames: a subject moving right across a strip keeps that motion instead of being re-centred per frame
cells = []
for shift in (0, 40):
    c = Image.new("RGB", (200, 200), (255, 255, 255))
    for x in range(40 + shift, 100 + shift):
        for y in range(60, 180):
            c.putpixel((x, y), P["soil"])
    cells.append(c)
f0, f1 = to_frames(cells, (16, 16), key_white=True)
left = lambda f: min(x for x in range(16) for y in range(16) if f.getpixel((x, y))[3])
checks["strip frames keep the motion"] = left(f1) > left(f0)

# seamless: the left and right edges of the result match far better than the source's
src = Image.new("RGBA", (64, 64))
for x in range(64):
    for y in range(64):
        src.putpixel((x, y), (x * 4, 128, 255 - x * 4, 255))
seam = make_seamless(src)
edge_gap = lambda im: sum(abs(im.getpixel((0, y))[0] - im.getpixel((63, y))[0]) for y in range(64))
checks["seamless edges match"] = edge_gap(seam) < edge_gap(src) / 4

# sheet JSON: Aseprite array format the Godot loader reads
j = sheet_json("x.png", [Image.new("RGBA", (24, 32))] * 4, 8, "walk")
checks["sheet json"] = (len(j["frames"]) == 4 and j["frames"][3]["frame"]["x"] == 72 and j["frames"][0]["duration"] == 125
                        and j["meta"]["frameTags"][0] == {"name": "walk", "from": 0, "to": 3, "direction": "forward"})

failed = [k for k, ok in checks.items() if not ok]
print("art cleanup:", "ok" if not failed else "FAILED: " + ", ".join(failed))
sys.exit(1 if failed else 0)
