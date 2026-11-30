"""Rebuild the site and open the Creature Lab locally: the fast loop for showing a creature to a human.

    GODOT=<godot> python tools/lab.py          # build _site/, serve it on http://localhost:8765, open the lab
    python tools/lab.py --no-open              # same, without opening a browser

Workflow: draw or edit sheets in art/creatures/<id>/ (tools/art/pixel_character.py), run this, look, repeat.
Ctrl+C stops the server. Pushing to main publishes the same page on GitHub Pages (works on phones).
"""
import argparse
import functools
import http.server
import subprocess
import sys
import webbrowser
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ap = argparse.ArgumentParser()
ap.add_argument("--port", type=int, default=8765)
ap.add_argument("--no-open", action="store_true")
a = ap.parse_args()
if subprocess.run([sys.executable, str(ROOT / "tools" / "site" / "build.py")]).returncode:
    sys.exit("site build failed")
url = f"http://localhost:{a.port}/lab/index.html"
handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(ROOT / "_site"))
with http.server.ThreadingHTTPServer(("127.0.0.1", a.port), handler) as server:
    print(f"Creature Lab: {url}  (Ctrl+C to stop)")
    if not a.no_open:
        webbrowser.open(url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
