"""Build the GitHub Pages site from docs/vision/ (characters and areas) and the game's own data.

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
CONCEPT_ART = ROOT / "art" / "concept"  # vision-only enemies drawn by tools/art/make_placeholder_art.py
CREATURES = ROOT / "art" / "creatures"  # creature prototypes: creature.json + one sheet (png + Aseprite json) per animation
SPRITE_REF = re.compile(r"!\[([^\]]*)\]\(sprite:([a-z0-9_]+)\)")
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


## the maintainer's Godot (CLAUDE.md), tried after GODOT and `godot` on PATH
GODOT_FALLBACKS = [r"C:\bench\Godot\Godot_v4.5.1-stable_mono_win64_console.exe"]


def find_godot() -> str:
    for g in [os.environ.get("GODOT"), shutil.which("godot"), *GODOT_FALLBACKS]:
        if g and Path(g).exists():
            return g
    sys.exit("Godot not found: set GODOT to your Godot 4.5 executable, e.g.\n"
             '  $env:GODOT = "C:\\path\\to\\Godot_v4.5.1-stable_win64_console.exe"   (PowerShell)')


def export_data(path: str | None) -> dict:
    if path:
        return json.loads(Path(path).read_text(encoding="utf-8"))
    out = Path(tempfile.mkdtemp()) / "data.json"
    godot = find_godot()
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


def current_sheet(name: str) -> Path | None:
    """The sheet the game draws now: art/creatures/<id>/front (creatures) or walk_down (characters), else None."""
    for d in CREATURES.glob("*/"):
        if d.name.replace("_", "") == name.replace("_", ""):
            for tag in ("front", "walk_down"):
                if (d / f"{tag}.json").exists():
                    return d / f"{tag}.png"
    return None


def sheet_style(name: str) -> str:
    """CSS vars for a sprite's frame size, frame count and loop time (old 2-frame 16x16 placeholders by default)."""
    sheet = current_sheet(name)
    if not sheet:
        return ""
    frames = json.loads(sheet.with_suffix(".json").read_text(encoding="utf-8"))["frames"]
    frames = list(frames.values()) if isinstance(frames, dict) else frames
    f = frames[0]["frame"]
    return f";--w:{f['w']};--h:{f['h']};--n:{len(frames)};--d:{sum(x['duration'] for x in frames)}ms"


def sprite(name: str, scale: int, cls: str = "", prefix: str = "../", tag: str = "div") -> str:
    """Animated sprite sheet scaled crisply: the game's current sheet when there is one."""
    return (f'<{tag} class="sprite {cls}" style="--s:{scale}{sheet_style(name)};background-image:url({prefix}assets/sprites/{name}.png)" '
            f'role="img" aria-label="{esc(name)}"></{tag}>')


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


def multiplier(cls: dict, pid: str) -> float:
    return cls["strong"].get(pid, cls["weak"].get(pid, 1.0))


def strength(m: float) -> tuple[str, str]:
    return ("strong", "strong") if m > 1 else ("weak", "weak") if m < 1 else ("even", "")


def matchup(cls: dict, data: dict) -> str:
    cells = []
    for pid, p in data["pollution"].items():
        m = multiplier(cls, pid)
        kind, word = strength(m)
        cells.append(f"""<a class="match {kind}" href="../areas/{pid}.html">
  <img class="tile" src="../assets/tiles/{pid}.png" alt="">
  {sprite(p['enemy'], 3, 'mini')}
  <div><b>{esc(p['name'])}</b><span>x{m:g} {word}</span></div>
</a>""")
    return "".join(cells)


def nav(prefix: str, url: str) -> str:
    return (f'<nav><a class="home" href="{prefix}index.html">Nature-em-up</a>'
            f'<a href="{prefix}index.html#characters">Characters</a>'
            f'<a href="{prefix}index.html#areas">Areas</a>'
            f'<a href="{prefix}lab/index.html">Creature Lab</a>'
            f'<a href="{url}/releases/tag/dev-latest">Play the dev build</a><a href="{url}">GitHub</a></nav>')


def page_html(title: str, body: str, prefix: str, url: str) -> str:
    return f"""<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>{esc(title)}</title><link rel="stylesheet" href="{prefix}assets/style.css"></head>
<body>{nav(prefix, url)}<main>{body}</main>
<footer>Generated from <code>docs/vision/</code> and the game's own data at
<a href="{url}/commit/{esc(git('rev-parse', 'HEAD').strip())}">{esc(git('rev-parse', '--short', 'HEAD').strip())}</a>.
Code MIT, art CC BY 4.0.</footer></body></html>"""


def prose_html(page: dict) -> str:
    """The page's vision prose, minus its title (the hero shows it) and its Built in list (rendered from git)."""
    prose = BLOCK.sub("", page["body"])
    prose = re.sub(r"\n## Built in\s*$", "", prose.strip())
    prose = re.sub(r"^# .*\n", "", prose)
    # ![Name](sprite:file) shows an animated sprite from art/generated or art/concept
    prose = SPRITE_REF.sub(lambda m: sprite(m.group(2), 5, "enemy-art", tag="span").replace(
        f'aria-label="{esc(m.group(2))}"', f'aria-label="{esc(m.group(1))}"'), prose)
    return f'<section class="prose">{markdown.markdown(prose, extensions=["extra"])}</section>'


def swatches(page: dict) -> str:
    names = [n.strip() for n in page["meta"].get("palette", "").split(",") if n.strip()]
    return '<div class="swatches">' + "".join(
        f'<span style="background:var(--{n.replace("_", "-")})" title="{esc(n)}"></span>' for n in names) + "</div>"


def built_html(page: dict, url: str) -> str:
    items = "".join(f'<li><a href="{url}/commit/{c["sha"]}"><code>{c["sha"][:7]}</code></a> '
                    f'<span class="date">{esc(c["date"])}</span> {esc(c["subject"])}</li>' for c in page["commits"])
    return (f'<section><h2>Built in</h2><p class="note">Commits that implemented this {esc(page["meta"]["kind"])} '
            f'(trailer <code>Vision: {esc(page["key"])}</code>).</p><ul class="commits">{items}</ul></section>')


def status_badge(page: dict) -> str:
    status = page["meta"].get("status", "planned")
    return f'<span class="badge {status}">{esc(status)}</span>'


def character_page(page: dict, data: dict, url: str) -> str:
    cid = page["meta"]["id"]
    cls = data["classes"][cid]
    max_hp = max(c["hp"] for c in data["classes"].values())
    max_speed = max(c["speed"] for c in data["classes"].values())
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
    body = f"""<header class="hero">
  {sprite(cls['sprite'], 12, 'big')}
  <div><p class="kicker">Character · {esc(cls['theme'])} {status_badge(page)}</p>
  <h1>{esc(cls['name'])}</h1><p class="tagline">{esc(page['meta'].get('tagline', ''))}</p>
  <p>{esc(cls['blurb'])}</p>
  <div class="stats"><label>Health <meter max="{max_hp}" value="{cls['hp']}"></meter> {cls['hp']}</label>
  <label>Speed <meter max="{max_speed}" value="{cls['speed']}"></meter> {cls['speed']:g}</label></div></div>
</header>
<section><h2>Against each area</h2><p class="note">Multiplies cleansing, damage and score on that ground.</p>
<div class="matchups">{matchup(cls, data)}</div></section>
<section><h2>Loadout</h2><p class="note">Two options per slot, chosen before each run. Each choice changes the character's look a little.</p>
<div class="slots">{slots}</div></section>
<section><h2>Joint attacks</h2><p class="note">In co-op, press Special together with a charged partner.</p><ul class="joints">{''.join(joints)}</ul></section>
{prose_html(page)}
{built_html(page, url)}"""
    return page_html(f"{cls['name']} · Nature-em-up", body, "../", url)


def area_page(page: dict, data: dict, url: str) -> str:
    pid = page["meta"]["id"]
    p = data["pollution"][pid]
    who = []
    for cid, cls in data["classes"].items():
        m = multiplier(cls, pid)
        kind, word = strength(m)
        who.append(f'<a class="match {kind}" href="../characters/{cid}.html">{sprite(cls["sprite"], 3, "mini")}'
                   f'<div><b>{esc(cls["name"])}</b><span>x{m:g} {word}</span></div></a>')
    body = f"""<header class="hero">
  <div class="area-art"><img class="tile big-tile" src="../assets/tiles/{pid}.png" alt="">{sprite(p['enemy'], 8, 'big')}</div>
  <div><p class="kicker">Area {status_badge(page)}</p>
  <h1>{esc(p['name'])}</h1><p class="tagline">{esc(page['meta'].get('tagline', ''))}</p>
  <p>{esc(p['lore'])}</p>
  <p class="threat"><b>Signature threat:</b> {esc(page['meta'].get('threat', 'to be designed'))}</p>
  {swatches(page)}</div>
</header>
<section><h2>Who's good here</h2><p class="note">Each character's multiplier for cleansing, damage and score on this ground.</p>
<div class="matchups">{''.join(who)}</div></section>
{prose_html(page)}
{built_html(page, url)}"""
    return page_html(f"{p['name']} · Nature-em-up", body, "../", url)


def read_creatures() -> list[dict]:
    """Every art/creatures/<id>/ with a creature.json; each animation needs <tag>.png and <tag>.json beside it."""
    out = []
    for cj in sorted(CREATURES.glob("*/creature.json")):
        c = json.loads(cj.read_text(encoding="utf-8"))
        c["id"] = cj.parent.name
        c["anims"] = {}
        for tag, a in c.get("animations", {}).items():
            sheet = json.loads((cj.parent / f"{tag}.json").read_text(encoding="utf-8"))
            frames = sheet["frames"] if isinstance(sheet["frames"], list) else list(sheet["frames"].values())
            c["anims"][tag] = {"src": f"{c['id']}/{tag}.png", "frames": frames,
                               "sounds": {**a["sounds"], "files": [f"../assets/{f}" for f in a["sounds"]["files"]]} if a.get("sounds") else None}
        assert c["anims"], f"{cj}: list its animations under \"animations\" (tag: {{}} or {{sounds}})"
        out.append(c)
    return out


def lab_page(creatures: list[dict], url: str) -> str:
    cards = []
    for c in creatures:
        data = {"anims": c["anims"], "tile": f"../assets/tiles/{c.get('area', 'dormant')}.png"}
        strips = "".join(f'<figure><img class="strip" src="{esc(a["src"])}" alt="{esc(tag)} frames" '
                         f'style="width:{sum(f["frame"]["w"] for f in a["frames"]) * 4}px"><figcaption>{esc(tag)}</figcaption></figure>'
                         for tag, a in c["anims"].items())
        cards.append(f"""<article class="creature panel">
  <h2>{esc(c['name'])} <span class="badge {esc(c.get('status', 'prototype'))}">{esc(c.get('status', 'prototype'))}</span></h2>
  <p class="note">{f'Area: <a href="../areas/{esc(c["area"])}.html">{esc(c["area"])}</a> · ' if c.get('area') else ''}{esc(c.get('notes', ''))}</p>
  <canvas></canvas>
  <div class="controls">
    <label>Animation <select data-ui="anim"></select></label>
    <label>Zoom <select data-ui="zoom"><option>2</option><option>3</option><option selected>4</option><option>6</option><option>8</option></select></label>
    <label>Speed <select data-ui="speed"><option value="0.25">0.25x</option><option value="0.5">0.5x</option><option value="1" selected>1x</option><option value="2">2x</option></select></label>
    <label><input type="checkbox" data-ui="flip"> Face left</label>
    <label><input type="checkbox" data-ui="sound"> Sound</label>
    <button data-ui="prev">&lt;</button><button data-ui="play">Pause</button><button data-ui="next">&gt;</button>
  </div>
  <p class="note" data-ui="info"></p>
  <div class="strips">{strips}</div>
  <script type="application/json">{json.dumps(data)}</script>
</article>""")
    body = f"""<header class="hero"><div><p class="kicker">Prototypes</p><h1>Creature Lab</h1>
<p class="tagline">Creatures as they're being made: real sprites, real animation timing, real sounds.</p>
<p>Each creature lives in <code>art/creatures/&lt;id&gt;/</code>. Sheets are hand-drawn ASCII pixel art (<code>tools/art/pixel_character.py</code>);
then rebuild the site to see it here. Turn on Sound and click Play once (browsers need a click before audio).</p></div></header>
{''.join(cards) or '<p>No creature prototypes yet.</p>'}
<script src="../assets/lab.js"></script>"""
    return page_html("Creature Lab · Nature-em-up", body, "../", url)


def index_page(pages: list[dict], data: dict, url: str) -> str:
    design = (ROOT / "docs" / "DESIGN.md").read_text(encoding="utf-8")
    pitch = re.search(r"## Pitch\n(.*?)\n## ", design, re.S).group(1).strip()
    chars = "".join(f"""<a class="card" href="characters/{p['meta']['id']}.html">
  {sprite(data['classes'][p['meta']['id']]['sprite'], 8, 'big', '')}
  <h3>{esc(data['classes'][p['meta']['id']]['name'])}</h3><p class="kicker">{esc(data['classes'][p['meta']['id']]['theme'])}</p>
  <p>{esc(p['meta'].get('tagline', ''))}</p></a>""" for p in pages if p["meta"]["kind"] == "character")
    areas = "".join(f"""<a class="card" href="areas/{p['meta']['id']}.html">
  <div class="area-art"><img class="tile" src="assets/tiles/{p['meta']['id']}.png" alt="">{sprite(data['pollution'][p['meta']['id']]['enemy'], 4, 'mini', '')}</div>
  <h3>{esc(data['pollution'][p['meta']['id']]['name'])}</h3>
  <p class="kicker">{esc(p['meta'].get('threat', ''))}</p><p>{esc(p['meta'].get('tagline', ''))}</p></a>""" for p in pages if p["meta"]["kind"] == "area")
    body = f"""<header class="hero home-hero"><div>
  <p class="kicker">A co-op restoration roguelite · SNES-style</p><h1>Nature-em-up</h1>
  <p class="tagline">Restore the Earth.</p>{markdown.markdown(pitch)}
  <p><a class="button" href="{url}/releases/tag/dev-latest">Play the latest dev build</a></p></div></header>
<section id="characters"><h2>Characters</h2><div class="cards">{chars}</div></section>
<section id="areas"><h2>Areas to revitalize</h2><p class="note">Every area has a signature threat that warns before it hurts, and restoring the ground weakens it.</p>
<div class="cards">{areas}</div></section>"""
    return page_html("Nature-em-up · Restore the Earth", body, "", url)


# ------------------------------------------------------------------ build + self-check

## kind -> (folder in docs/vision and on the site, game data each page must match, page renderer)
KINDS = {"character": ("characters", "classes", character_page), "area": ("areas", "pollution", area_page)}


def build(out: Path, data: dict, pages: list[dict], url: str) -> None:
    if out.exists():
        shutil.rmtree(out)
    for folder, _, _ in KINDS.values():
        (out / folder).mkdir(parents=True)
    (out / "assets" / "sprites").mkdir(parents=True)
    (out / "assets" / "tiles").mkdir(parents=True)
    palette = json.loads((ROOT / "art" / "palette.json").read_text(encoding="utf-8"))["colors"]
    (out / "assets" / "style.css").write_text(css(palette), encoding="utf-8")
    for png in [*ART.glob("*.png"), *CONCEPT_ART.glob("*.png")]:
        if png.name != "tiles.png":
            shutil.copy(current_sheet(png.stem) or png, out / "assets" / "sprites" / png.name)
    for d in CREATURES.glob("*/"):  # creatures drawn only in art/creatures, with no placeholder sprite (bosses)
        sprites = out / "assets" / "sprites"
        if current_sheet(d.name) and not (sprites / f"{d.name}.png").exists() and not (sprites / f"{d.name.replace('_', '')}.png").exists():
            shutil.copy(current_sheet(d.name), sprites / f"{d.name}.png")
    tiles = Image.open(ART / "tiles.png")
    for i, name in enumerate(TILE_ORDER):
        tiles.crop((i * 16, 0, i * 16 + 16, 16)).save(out / "assets" / "tiles" / f"{name}.png")
    for p in pages:
        folder, _, render = KINDS[p["meta"]["kind"]]
        (out / folder / f"{p['meta']['id']}.html").write_text(render(p, data, url), encoding="utf-8")
    (out / "index.html").write_text(index_page(pages, data, url), encoding="utf-8")
    creatures = read_creatures()
    (out / "lab").mkdir()
    shutil.copy(Path(__file__).parent / "lab.js", out / "assets" / "lab.js")
    for c in creatures:
        shutil.copytree(CREATURES / c["id"], out / "lab" / c["id"], ignore=shutil.ignore_patterns("*.import", "creature.json"))
        for a in c["anims"].values():
            for f in (a["sounds"] or {}).get("files", []):
                src = ROOT / f.removeprefix("../assets/")
                (out / "assets" / src.relative_to(ROOT)).parent.mkdir(parents=True, exist_ok=True)
                shutil.copy(src, out / "assets" / src.relative_to(ROOT))
    (out / "lab" / "index.html").write_text(lab_page(creatures, url), encoding="utf-8")
    (out / ".nojekyll").write_text("", encoding="utf-8")


def check(out: Path, data: dict, pages: list[dict]) -> list[str]:
    """Every class and area type in the game has a page, every page names one, and every local link resolves."""
    problems = []
    palette = json.loads((ROOT / "art" / "palette.json").read_text(encoding="utf-8"))["colors"]
    for p in pages:
        bad = [n.strip() for n in p["meta"].get("palette", "").split(",") if n.strip() and n.strip() not in palette]
        problems += [f"{p['key']}: palette colour '{n}' isn't in art/palette.json" for n in bad]
    for kind, (folder, key, _) in KINDS.items():
        ids = {p["meta"]["id"] for p in pages if p["meta"]["kind"] == kind}
        problems += [f"{key} '{i}' has no docs/vision/{folder}/{i}.md" for i in data[key] if i not in ids]
        problems += [f"vision page {folder}/{i} names nothing in roster.gd {key}" for i in ids if i not in data[key]]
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
    pages = [read_page(p) for folder, _, _ in KINDS.values() for p in sorted((VISION / folder).glob("*.md"))]
    for p in pages:
        if p["meta"].get("kind") not in KINDS:
            sys.exit(f"{p['path']}: kind must be one of {', '.join(KINDS)}")
        p["commits"] = commits_for(p)
        if a.sync and sync(p, p["commits"], url):
            print(f"synced {p['path'].relative_to(ROOT)}")
    out = Path(a.out)
    build(out, data, pages, url)
    problems = check(out, data, pages)
    for msg in problems:
        print("SITE PROBLEM:", msg)
    counts = ", ".join(f"{sum(p['meta']['kind'] == k for p in pages)} {f}" for k, (f, _, _) in KINDS.items())
    print(f"site: {counts} -> {out}" if not problems else f"site: {len(problems)} problem(s)")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    main()
