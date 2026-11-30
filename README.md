# Nature-em-up Coop

[![Build](https://github.com/joshuajcarson/nature-em-up-coop/actions/workflows/build.yml/badge.svg)](https://github.com/joshuajcarson/nature-em-up-coop/actions/workflows/build.yml)

A co-op, SNES-style action roguelite about restoring a ruined Earth. The old world ended
every way it could: nuclear winter, chemical spills, engineered blights, dust-bowl farmland.
You play spirits of nature (fungus, sunlight, and more to come) cleansing one area per run.

**Status: playable prototype.** One procedural area, two classes, online co-op for 1–4 players,
one joint attack, score and meta progression. See [docs/DESIGN.md](docs/DESIGN.md) for the full vision.

## Play

**See the vision and characters:** [joshuajcarson.github.io/nature-em-up-coop](https://joshuajcarson.github.io/nature-em-up-coop/)

**Try the latest dev build:** [download for Windows or Linux / Steam Deck](https://github.com/joshuajcarson/nature-em-up-coop/releases/tag/dev-latest).
Every passing push to `main` publishes one; the release page explains the unsigned-build warnings.

**From source:**

1. Install [Godot 4.5+](https://godotengine.org/download) (the standard build is fine; the .NET build works too).
2. Open `project.godot` in Godot and press **F5**, or from a terminal:

```
godot --path .
```

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | WASD / arrows | Left stick / d-pad |
| Basic attack (hold) | J / Space | A (bottom) |
| Skill | K | X (left) |
| Dash | Shift / L | B (right) |
| Special (charged; joint attack in co-op) | E / I | Y (top) |

**Co-op:** one player picks *Host co-op* (UDP port 24680; open or forward it for internet play),
the others type the host's IP and pick *Join*. To try it alone, run two copies:
`tools/run_coop_local.ps1` on Windows (or launch `godot --path .` twice).

## How a run works

- Pick a class and a basic attack (your loadout).
- The minimap and edge arrows show polluted sites. The blinking one is an event site (Seed Vault guarded by an elite).
- Cleanse tiles and defeat pollution creatures. Hits chain a **combo** (up to x4 score).
  Sites your class is **strong** against cleanse faster and score double, so choosing where to go matters.
- Your hits charge a **Special**. In co-op, if a partner is charged too, pressing Special waits a moment for them; both pressing together fires your pair's **joint attack** instead.
- Every aimed attack (lines, cones, bolts: basic, skill or special) auto-aims: at the nearest creature in reach first (they can hurt you), otherwise at the nearest polluted ground in reach.
- Cleanse half the sites (6-12 per map, every pollution type at least once) to wake the **Rebirth Grove** in the centre. Gather everyone there to win, or keep cleansing first for a higher score.
- Score converts to **Seeds** (meta currency). The first clear of each pollution type per class gives a bonus.

## Develop

| Task | Command |
|---|---|
| Full check (palette, parse, UI e2e, solo bot win, 2-peer co-op) | `GODOT=<path-to-godot> tools/check.sh` |
| UI end-to-end tests only | `godot --headless --path . --fixed-fps 60 -- --e2e=input` (or `--e2e=visible`, add `--verbose` to list what was checked) |
| Screenshot the grove and every area (needs a window) | `godot --path . --resolution 1280x800 -- --tour=shots --seed=2 --showcase` (defaults to `user://tour`) |
| Quick check (skip co-op) | `tools/check.sh --quick` |
| Regenerate placeholder art | `python tools/art/make_placeholder_art.py` |
| Regenerate character sheets (four facings, walk, cast) | `python tools/art/pixel_character.py` |
| Art pipeline self-test | `python tests/test_art_pipeline.py` |
| Reproduce a map | add `-- --seed=1234` to any run |
| See every area's default goal and special mission | add `-- --showcase` (host only; two sites per area) |

Layout: `scripts/roster.gd` holds every tunable (classes, abilities, pollution, joint attacks),
`scripts/session/` holds the run (world gen, host-authoritative netcode, players, enemies, HUD),
`art/palette.json` is the locked colour palette, and `tools/` holds scripts. Most nodes are built in code,
so there are few `.tscn` files to conflict on in git.

More docs: [platforms, Steam Deck and Steam release](docs/PLATFORMS.md) · [process and retros](docs/process/RETRO.md) · [agent workflow](CLAUDE.md)

## License

Code: MIT (see `LICENSE`). Art and audio: CC BY 4.0 (see `ASSETS-LICENSE`). The name and logo are not licensed.
