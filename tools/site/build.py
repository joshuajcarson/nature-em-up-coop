"""Build the GitHub Pages site from docs/vision/ (the vision prose) and the game's own data.

    python tools/site/build.py                 # build into _site/ (runs Godot to export roster data)
    python tools/site/build.py --sync          # also rewrite each page's "Built in" list from commit trailers
    python tools/site/build.py --data d.json   # use an existing export instead of running Godot

Numbers, powers and sprites come from the game (scripts/roster.gd via tools/site/export_data.gd, art/),
so the site can't drift from what's built. Commits join an element through a message trailer:
    Vision: characters/mycelia, characters/solenne
Needs: Godot (GODOT env var, unless --data), pip install -r tools/site/requirements.txt, full git history.
"""
import argparse
import html
import json
import math
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import markdown
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
VISION = ROOT / "docs" / "vision"
ART = ROOT / "art" / "generated"
TILE_ORDER = ["dormant", "dormant2", "grass", "flowers", "water", "tree", "rock", "toxic", "blight", "frost", "barren", "grove"]
AIMED = {"line", "cone", "projectile"}
SLOT_LOOK = {"basic": "tints the body", "skill": "adds an orbiting mote", "special": "colours the ground ring"}
BLOCK = re.compile(r"(<!-- built-in:start -->\n)(.*?)(<!-- built-in:end -->)", re.S)
SHA = re.compile(r"/commit/([0-9a-f]{40})")


def git(*args: str) -> str:
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, encoding="utf-8").stdout


def repo_url() -> str:
    if os.environ.get("GITHUB_REPOSITORY"):
        return "https://github.com/" + os.environ["GITHUB_REPOSITORY"]
    url = git("remote", "get-url", "origin").strip()
    return re.sub(r"\.git$", "", re.sub(r"^git@github\.com:", "https://github.com/", url))


def export_data(path: str | None) -> dict:
    if path:
        return json.loads(Path(path).read_text(encoding="utf-8"))
    out = Path(tempfile.mkdtemp()) / "data.json"
    godot = os.environ.get("GODOT", "godot")
    subprocess.run([godot, "--headless", "--path", str(ROOT), "-s", "res://tools/site/export_data.gd", "--", str(out)],
                   check=True, capture_output=True, timeout=120)
    return json.loads(out.read_text(encoding="utf-8"))


def read_page(path: Path) -> dict:
    text = path.read_text(encoding="utf-8")
    m = re.match(r"---\n(.*?)\n---\n(.*)", text, re.S)
    if not m:
        sys.exit(f"{path}: missing front matter")
    meta = dict(line.split(":", 1) for line in m.group(1).splitlines() if ":" in line)
    meta = {k.strip(): v.strip() for k, v in meta.items()}
    return {"path": path, "meta": meta, "body": m.group(2), "key": f"{meta['kind']}s/{meta['id']}"}


def commits_for(page: dict) -> list[dict]:
    """Commits already listed on the page, plus every commit whose Vision trailer names this element."""
    block = BLOCK.search(page["body"])
    shas = SHA.findall(block.group(2)) if block else []
    log = git("log", "--format=%H%x1f%(trailers:key=Vision,valueonly,separator=%x2c)")
    for line in log.splitlines():
        sha, _, keys = line.partition("\x1f")
        if page["key"] in [k.strip() for k in keys.split(",")]:
            shas.append(sha)
    found = []
    for sha in dict.fromkeys(shas):
        info = git("show", "-s", "--format=%H%x1f%cs%x1f%s", sha).strip()
        full, date, subject = info.split("\x1f") if info else (sha, "", "(not in this clone's history)")
        found.append({"sha": full, "date": date, "subject": subject})
    return sorted(found, key=lambda c: c["date"])


def sync(page: dict, commits: list[dict], url: str) -> bool:
    lines = "".join(f"- [`{c['sha'][:7]}`]({url}/commit/{c['sha']}) {c['subject']}\n" for c in commits)
    new = BLOCK.sub(lambda m: m.group(1) + lines + m.group(3), page["body"], count=1)
    if new == page["body"]:
        return False
    text = page["path"].read_text(encoding="utf-8")
    page["path"].write_text(text.replace(page["body"], new), encoding="utf-8", newline="\n")
    return True


# ------------------------------------------------------------------ rendering

def esc(s) -> str:
    return html.escape(str(s))


def css(palette: dict) -> str:
    vars_ = "\n".join(f"  --{k.replace('_', '-')}: {v};" for k, v in palette.items())
    return f":root {{\n{vars_}\n}}\n" + (Path(__file__).parent / "style.css").read_text(encoding="utf-8")


def sprite(name: str, scale: int, cls: str = "", prefix: str = "../") -> str:
    """Animated 2-frame sprite sheet (32x16) scaled crisply."""
    return (f'<div class="sprite {cls}" style="--s:{scale};background-image:url({prefix}assets/sprites/{name}.png)" '
            f'role="img" aria-label="{esc(name)}"></div>')


def shape_svg(ab: dict, color: str) -> str:
    """The ability's real footprint, drawn to scale (caster at the dot, facing right)."""
    reach = ab.get("length", ab.get("range", ab.get("radius", 40.0)))
    k = 34.0 / max(reach, 34.0)  # fit the reach into the 80x80 box
    c = f'var(--{color.replace("_", "-")})'
    shape = ab["shape"]
    if shape in ("circle", "zone"):
        r = ab["radius"] * k
        dash = ' stroke-dasharray="3 2"' if shape == "zone" else ""
        body = f'<circle cx="40" cy="40" r="{r:.1f}" fill="{c}" fill-opacity=".35" stroke="{c}" stroke-width="1.5"{dash}/>'
    elif shape == "cone":
        r, half = ab["radius"] * k, math.radians(ab["angle"] / 2)
        x1, y1 = 40 + r * math.cos(-half), 40 + r * math.sin(-half)
        x2, y2 = 40 + r * math.cos(half), 40 + r * math.sin(half)
        body = f'<path d="M40 40 L{x1:.1f} {y1:.1f} A{r:.1f} {r:.1f} 0 0 1 {x2:.1f} {y2:.1f} Z" fill="{c}" fill-opacity=".45" stroke="{c}"/>'
    else:  # line, projectile
        length = ab.get("length", ab.get("range", 60.0)) * k
        width = max(2.0, ab.get("width", ab.get("radius", 6.0) * 2) * k)
        body = f'<rect x="40" y="{40 - width / 2:.1f}" width="{length:.1f}" height="{width:.1f}" fill="{c}" fill-opacity=".45" stroke="{c}"/>'
        if shape == "projectile":
            body += f'<circle cx="{40 + length:.1f}" cy="40" r="{max(2.0, width / 2):.1f}" fill="{c}"/>'
    return (f'<svg class="shape" viewBox="0 0 80 80" aria-hidden="true">'
            f'<rect x="1" y="1" width="78" height="78" class="grid"/>{body}<circle cx="40" cy="40" r="2.5" class="caster"/></svg>')


def ability_card(ab_id: str, data: dict, slot: str) -> str:
    ab = data["abilities"][ab_id]
    facts = [f"damage {ab['damage']:g}", f"cleanse {ab['cleanse']:g}"]
    facts.append("needs a full charge" if slot == "special" else f"cooldown {ab['cooldown']:g}s")
    if ab["shape"] == "zone":
        facts.append(f"lasts {ab['duration']:g}s")
    badges = ['<span class="badge aim">auto-aims</span>'] if ab["shape"] in AIMED else []
    return f"""<article class="power" style="--c:var(--{ab['color'].replace('_', '-')})">
  {shape_svg(ab, ab['color'])}
  <div><h4>{esc(ab['name'])} {''.join(badges)}</h4>
  <p class="desc">{esc(ab['desc'])}</p>
  <p class="facts">{' · '.join(esc(f) for f in facts)}</p></div>
</article>"""


def matchup(cls: dict, data: dict) -> str:
    cells = []
    for pid, p in data["pollution"].items():
        m = cls["strong"].get(pid, cls["weak"].get(pid, 1.0))
        kind = "strong" if m > 1 else "weak" if m < 1 else "even"
        cells.append(f"""<div class="match {kind}">
  <img class="tile" src="../assets/tiles/{pid}.png" alt="">
  {sprite(p['enemy'], 3, 'mini')}
  <div><b>{esc(p['name'])}</b><span>x{m:g} {'strong' if m > 1 else 'weak' if m < 1 else ''}</span></div>
</div>""")
    return "".join(cells)


def nav(prefix: str, url: str) -> str:
    return (f'<nav><a class="home" href="{prefix}index.html">Nature-em-up</a>'
            f'<a href="{prefix}index.html#characters">Characters</a>'
            f'<a href="{url}/releases/tag/dev-latest">Play the dev build</a><a href="{url}">GitHub</a></nav>')


def page_html(title: str, body: str, prefix: str, url: str) -> str:
    return f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(title)}</title><link rel="stylesheet" href="{prefix}assets/style.css"></head>
<body>{nav(prefix, url)}<main>{body}</main>
<footer>Generated from <code>docs/vision/</code> and the game's own data at
<a href="{url}/commit/{esc(git('rev-parse', 'HEAD').strip())}">{esc(git('rev-parse', '--short', 'HEAD').strip())}</a>.
Code MIT, art CC BY 4.0.</footer></body></html>"""


def character_page(page: dict, data: dict, commits: list[dict], url: str) -> str:
    cid = page["meta"]["id"]
    cls = data["classes"][cid]
    max_hp = max(c["hp"] for c in data["classes"].values())
    max_speed = max(c["speed"] for c in data["classes"].values())
    prose = BLOCK.sub("", page["body"])
    prose = re.sub(r"\n## Built in\s*$", "", prose.strip())
    prose = re.sub(r"^# .*\n", "", prose)  # the hero already shows the name
    slots = "".join(
        f'<section class="slot"><h3>{slot.title()} <small>pick one · {SLOT_LOOK[slot]}</small></h3>'
        + "".join(ability_card(a, data, slot) for a in cls[slot + "s"]) + "</section>"
        for slot in data["slots"])
    joints = []
    for other_id, other in data["classes"].items():
        key = "+".join(sorted([cid, other_id]))
        j = data["joints"].get(key, data["default_joint"])
        joints.append(f'<li>{sprite(other["sprite"], 3, "mini")}<span>with <b>{esc(other["name"])}</b></span>'
                      f'<b class="joint" style="color:var(--{j["color"].replace("_", "-")})">{esc(j["name"])}</b></li>')
    built = "".join(f'<li><a href="{url}/commit/{c["sha"]}"><code>{c["sha"][:7]}</code></a> '
                    f'<span class="date">{esc(c["date"])}</span> {esc(c["subject"])}</li>' for c in commits)
    status = page["meta"].get("status", "planned")
    body = f"""<header class="hero">
  {sprite(cls['sprite'], 12, 'big')}
  <div><p class="kicker">Character · {esc(cls['theme'])} <span class="badge {status}">{esc(status)}</span></p>
  <h1>{esc(cls['name'])}</h1><p class="tagline">{esc(page['meta'].get('tagline', ''))}</p>
  <p>{esc(cls['blurb'])}</p>
  <div class="stats"><label>Health <meter max="{max_hp}" value="{cls['hp']}"></meter> {cls['hp']}</label>
  <label>Speed <meter max="{max_speed}" value="{cls['speed']}"></meter> {cls['speed']:g}</label></div></div>
</header>
<section><h2>Against each pollution</h2><p class="note">Multiplies cleansing, damage and score on that ground.</p>
<div class="matchups">{matchup(cls, data)}</div></section>
<section><h2>Loadout</h2><p class="note">Two options per slot, chosen before each run. Each choice changes the character's look a little.</p>
<div class="slots">{slots}</div></section>
<section><h2>Joint attacks</h2><p class="note">In co-op, press Special together with a charged partner.</p><ul class="joints">{''.join(joints)}</ul></section>
<section class="prose">{markdown.markdown(prose, extensions=["extra"])}</section>
<section><h2>Built in</h2><p class="note">Commits that implemented this character (trailer <code>Vision: {esc(page['key'])}</code>).</p>
<ul class="commits">{built}</ul></section>"""
    return page_html(f"{cls['name']} · Nature-em-up", body, "../", url)


def index_page(pages: list[dict], data: dict, url: str) -> str:
    design = (ROOT / "docs" / "DESIGN.md").read_text(encoding="utf-8")
    pitch = re.search(r"## Pitch\n(.*?)\n## ", design, re.S).group(1).strip()
    cards = "".join(f"""<a class="card" href="characters/{p['meta']['id']}.html">
  {sprite(data['classes'][p['meta']['id']]['sprite'], 8, 'big', '')}
  <h3>{esc(data['classes'][p['meta']['id']]['name'])}</h3><p class="kicker">{esc(data['classes'][p['meta']['id']]['theme'])}</p>
  <p>{esc(p['meta'].get('tagline', ''))}</p></a>""" for p in pages)
    enemies = "".join(f'<figure>{sprite(p["enemy"], 4, "mini", "")}'
                      f'<figcaption>{esc(p["name"])}</figcaption></figure>' for p in data["pollution"].values())
    body = f"""<header class="hero home-hero"><div>
  <p class="kicker">A co-op restoration roguelite · SNES-style</p><h1>Nature-em-up</h1>
  <p class="tagline">Restore the Earth.</p>{markdown.markdown(pitch)}
  <p><a class="button" href="{url}/releases/tag/dev-latest">Play the latest dev build</a></p></div></header>
<section id="characters"><h2>Characters</h2><div class="cards">{cards}</div></section>
<section><h2>What you're cleaning up</h2><p class="note">Vision pages for creatures, levels and secrets are next.</p>
<div class="enemies">{enemies}</div></section>"""
    return page_html("Nature-em-up · Restore the Earth", body, "", url)


# ------------------------------------------------------------------ build + self-check

def build(out: Path, data: dict, pages: list[dict], url: str) -> None:
    if out.exists():
        shutil.rmtree(out)
    (out / "characters").mkdir(parents=True)
    (out / "assets" / "sprites").mkdir(parents=True)
    (out / "assets" / "tiles").mkdir(parents=True)
    palette = json.loads((ROOT / "art" / "palette.json").read_text(encoding="utf-8"))["colors"]
    (out / "assets" / "style.css").write_text(css(palette), encoding="utf-8")
    for png in ART.glob("*.png"):
        if png.name != "tiles.png":
            shutil.copy(png, out / "assets" / "sprites" / png.name)
    tiles = Image.open(ART / "tiles.png")
    for i, name in enumerate(TILE_ORDER):
        tiles.crop((i * 16, 0, i * 16 + 16, 16)).save(out / "assets" / "tiles" / f"{name}.png")
    for p in pages:
        (out / "characters" / f"{p['meta']['id']}.html").write_text(character_page(p, data, p["commits"], url), encoding="utf-8")
    (out / "index.html").write_text(index_page(pages, data, url), encoding="utf-8")
    (out / ".nojekyll").write_text("", encoding="utf-8")


def check(out: Path, data: dict, pages: list[dict]) -> list[str]:
    """Every character in the game has a page; every local link and image in the site resolves."""
    problems = []
    ids = {p["meta"]["id"] for p in pages}
    problems += [f"class '{c}' has no docs/vision/characters/{c}.md" for c in data["classes"] if c not in ids]
    problems += [f"vision page '{i}' names no class in scripts/roster.gd" for i in ids if i not in data["classes"]]
    for f in out.rglob("*.html"):
        text = f.read_text(encoding="utf-8")
        for ref in re.findall(r'(?:href|src)="([^"#]+)"', text) + re.findall(r"url\(([^)]+)\)", text):
            if not ref.startswith(("http:", "https:", "mailto:")) and not (f.parent / ref).resolve().exists():
                problems.append(f"{f.relative_to(out)}: broken link {ref}")
    return problems


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=str(ROOT / "_site"))
    ap.add_argument("--data", help="JSON from tools/site/export_data.gd (default: run Godot)")
    ap.add_argument("--sync", action="store_true", help="rewrite each page's Built in list from commit trailers")
    a = ap.parse_args()
    url = repo_url()
    data = export_data(a.data)
    pages = [read_page(p) for p in sorted((VISION / "characters").glob("*.md"))]
    for p in pages:
        p["commits"] = commits_for(p)
        if a.sync and sync(p, p["commits"], url):
            print(f"synced {p['path'].relative_to(ROOT)}")
    out = Path(a.out)
    build(out, data, pages, url)
    problems = check(out, data, pages)
    for msg in problems:
        print("SITE PROBLEM:", msg)
    print(f"site: {len(pages)} character pages -> {out}" if not problems else f"site: {len(problems)} problem(s)")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
