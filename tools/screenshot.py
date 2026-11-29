"""Record real rendered frames with Godot's movie writer and save a contact sheet (opens a window briefly).

    python tools/screenshot.py out.png [--res 1280x800] [--frames 60,300,600] [--godot PATH] [-- game args]
    python tools/screenshot.py menu.png --frames 15
    python tools/screenshot.py run.png -- --autotest --seed=2 --bot_seconds=600

Default resolution is the Steam Deck's 1280x800.
"""
import argparse
import os
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]

ap = argparse.ArgumentParser()
ap.add_argument("out")
ap.add_argument("--res", default="1280x800")
ap.add_argument("--frames", default="60,300,600", help="frame numbers at 30 fps")
ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
argv = sys.argv[1:]
game_args = argv[argv.index("--") + 1:] if "--" in argv else []
a = ap.parse_args(argv[:argv.index("--")] if "--" in argv else argv)
frames = [int(f) for f in a.frames.split(",")]

with tempfile.TemporaryDirectory() as tmp:
    cmd = [a.godot, "--path", str(ROOT), "--resolution", a.res, "--write-movie", str(Path(tmp) / "f.png"),
           "--fixed-fps", "30", "--quit-after", str(max(frames) + 1), "--", *game_args]
    subprocess.run(cmd, timeout=300, capture_output=True)
    shots = [Image.open(Path(tmp) / f"f{n:08d}.png").convert("RGB") for n in frames if (Path(tmp) / f"f{n:08d}.png").exists()]
    if not shots:
        sys.exit("no frames captured (did the game quit early?)")
    w, h = shots[0].size
    sheet = Image.new("RGB", (w, h * len(shots)))
    for i, s in enumerate(shots):
        sheet.paste(s, (0, i * h))
    sheet.save(a.out)
    print(f"wrote {a.out} ({len(shots)} frames at {a.res})")
