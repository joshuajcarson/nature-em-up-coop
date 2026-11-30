# Agent and contributor workflow

Godot 4.5 GDScript project. Read [README.md](README.md) for layout and commands, and
[docs/DESIGN.md](docs/DESIGN.md) for what the game is. Local Godot on the maintainer's machine:
`C:\bench\Godot\Godot_v4.5.1-stable_mono_win64_console.exe` (export it as `GODOT` for the tools).
Local Forge for art generation: `C:\bench\image-gen` (or set `FORGE_HOME`). Use the `forge` skill
(`python tools/forge.py status|start|stop`) and stop Forge when an art session ends, since the GPU has 8 GB.

## Conventions

- Tunables go in `scripts/roster.gd`, not scattered through logic.
- Nodes are built in code; avoid new `.tscn` files unless the editor genuinely helps (fewer merge conflicts).
- Netcode is host-authoritative. Anything that changes game state goes through a host RPC in `session.gd`.
  Clients request; the host validates (trust boundary) and broadcasts. The world is rebuilt from the seed on every peer.
- Art must pass `tools/art/check_palette.py`. Generated art follows [docs/FORGE_SETUP.md](docs/FORGE_SETUP.md);
  never edit `art/forge_style.json` or `art/palette.json` in a feature change.
- Test runs (`--bot_seconds`, `--e2e`) must never write the player's profile.
- UI must work with keyboard **and** gamepad, and fit on screen at every size in `tests/e2e.gd` `RESOLUTIONS`.
  New screens or UI states get a step in `tests/e2e.gd` (`_input_suite` for controls, `_visible_screens` for layout).
  When translations are added, the visibility test runs once per loaded language automatically; keep it that way.

## Before every commit

```
GODOT=<godot> tools/check.sh --quick     # palette, parse, keyboard+gamepad and visibility e2e, solo bot win
```

Run the full `tools/check.sh` (adds a 2-peer co-op run) when touching netcode, and `tools/sweep.sh` when touching balance.
Use `python tools/screenshot.py out.png` to look at real frames when touching visuals or UI.

## Vision pages and the site

`docs/vision/` holds one page per designed element (characters and areas now; enemies, secrets and more later). It is the source
of the GitHub Pages site (`tools/site/build.py`, deployed by `.github/workflows/pages.yml`). Rules:
- Numbers and power lists come from the game data, never typed into a vision page.
- Commits that implement an element carry a trailer, e.g. `Vision: characters/mycelia, characters/solenne`, in the
  message's last paragraph (git ignores trailers anywhere else), right above `Co-Authored-By:`.
- Every class and every area type (`POLLUTION`) in `scripts/roster.gd` needs a vision page; `tools/check.sh` fails otherwise.
- Every area has a signature threat that warns before it hurts and that cleansing weakens (`docs/vision/README.md`).
- At the end of a PR, run `python tools/site/build.py --sync` (rewrites the pages' "Built in" commit lists) before
  the graphify update, so the graph's vision nodes reference those commits.

## Knowledge graph (graphify)

The graph lives in `graphify-out/` (`GRAPH_REPORT.md`, `graph.json`, `graph.html`; committed).
Use it first for architecture questions (`graphify query "..."`).

Update cadence, deliberately **not per commit**:
- **End of each feature branch / PR:** run `/graphify . --update` (incremental; only changed files are re-extracted) and commit `graphify-out/` with the PR.
- **After big design/doc changes, or weekly at most:** full `/graphify .` rebuild.
- Skip it for typo, tuning-only, or art-only changes.
- **Gotcha:** graphify's detector does not recognise GDScript (`.gd`) and has no AST for it. After its detect step,
  append `scripts/**/*.gd` to the *document* list (semantic extraction) and drop the sprite PNGs from *image*, or the
  game code is missing from the graph. The no-LLM `graphify update .` only refreshes the Python tools.

## Retro and process sessions

Every ~5 feature sessions (or weekly), run a **process session** instead of a feature session:
1. Skim recent commits, `docs/process/RETRO.md`, and session transcripts for actions repeated by hand.
2. Convert each repeated action into the cheapest fitting tool: script in `tools/` > project skill > hook > agent.
3. Fix code-health items found along the way (dead code, duplicated logic, slow paths), each as its own `process:` or `refactor:` commit.
4. Append a dated entry to `docs/process/RETRO.md`: what repeated, what was automated, what's still manual and why.
