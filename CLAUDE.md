# Agent and contributor workflow

Godot 4.5 GDScript project. Read [README.md](README.md) for layout and commands, and
[docs/DESIGN.md](docs/DESIGN.md) for what the game is.

## Finding work

- [docs/ROADMAP.md](docs/ROADMAP.md) is the order of themes; GitHub issues are the tasks.
- No task given? Run `gh issue list --label ready`, take the highest-priority issue in the earliest roadmap theme,
  and say which one you picked. Close it from the PR with `Closes #N` in the description.
- Found follow-up work you won't do now? File it (`gh issue create`, with a `theme:` label, `ready` if it can be
  picked up as written) instead of leaving it in chat. Edit `docs/ROADMAP.md` only when a theme starts, ends or moves. Local Godot on the maintainer's machine:
`C:\bench\Godot\Godot_v4.5.1-stable_mono_win64_console.exe` (set as `GODOT` in `.claude/settings.json`; export it yourself outside Claude Code).
Art is hand-authored ASCII pixel art: use the `pixel-art` skill. **Forge is on hold until the maintainer says otherwise:**
don't start it or run `tools/art/forge_generate.py`, even for art requests (`docs/FORGE_SETUP.md` is kept for reference only).

## Conventions

- Tunables go in `scripts/roster.gd`, not scattered through logic.
- Nodes are built in code; avoid new `.tscn` files unless the editor genuinely helps (fewer merge conflicts).
- Netcode is host-authoritative. Anything that changes game state goes through a host RPC in `session.gd`.
  Clients request; the host validates (trust boundary) and broadcasts. The world is rebuilt from the seed on every peer.
- All new art is ASCII pixel art in `tools/art/pixel_character.py` (characters: four facings, walk, cast),
  `tools/art/draw_creature.py` (enemy creatures: `front`, plus `walk_right`/`walk_up` for walkers) or
  `tools/art/make_placeholder_art.py` (2-frame sprites, concept sprites, tiles), drawn with the palette letters in `KEY`.
  It must pass `tools/art/check_palette.py`; never edit `art/palette.json` in a feature change.
- Test runs (`--bot_seconds`, `--e2e`, `--tour`) must never write the player's profile.
- UI must work with keyboard **and** gamepad, and fit on screen at every size in `tests/e2e.gd` `RESOLUTIONS`.
  New screens or UI states get a step in `tests/e2e.gd` (`_input_suite` for controls, `_visible_screens` for layout).
  When translations are added, the visibility test runs once per loaded language automatically; keep it that way.

## Before every commit

```
GODOT=<godot> tools/check.sh --quick     # palette, parse, keyboard+gamepad and visibility e2e, solo bot win
```

Run the full `tools/check.sh` (adds a 2-peer co-op run) when touching netcode, and `tools/sweep.sh` when touching balance.
Use `python tools/screenshot.py out.png` to look at real frames when touching visuals or UI, or `-- --tour=DIR` (tests/tour.gd) for one shot per area.

## Vision pages and the site

`docs/vision/` holds one page per designed element (characters and areas now; enemies, secrets and more later). It is the source
of the GitHub Pages site (`tools/site/build.py`, deployed by `.github/workflows/pages.yml`). Rules:
- Numbers and power lists come from the game data, never typed into a vision page.
- Commits that implement an element carry a trailer, e.g. `Vision: characters/mycelia, characters/solenne`, in the
  message's last paragraph (git ignores trailers anywhere else), right above `Co-Authored-By:`.
- Every class and every area type (`POLLUTION`) in `scripts/roster.gd` needs a vision page; `tools/check.sh` fails otherwise.
- Every area has a signature threat that warns before it hurts and that cleansing weakens (`docs/vision/README.md`).
- At the end of a PR, run `python tools/site/build.py --sync` (rewrites the pages' "Built in" commit lists), and
  before any graphify update, so the graph's vision nodes reference those commits.

## Knowledge graph (graphify)

The graph lives in `graphify-out/` (`GRAPH_REPORT.md`, `graph.json`, `graph.html`; committed).
Use it first for architecture questions (`graphify query "..."`).

Update cadence, deliberately **not per PR** (extraction is the costliest routine step):
- **Weekly, or before an architecture question the graph can't answer:** run `/graphify . --update` (incremental)
  and commit `graphify-out/` on its own branch.
- **After big design/doc changes, at most monthly:** full `/graphify .` rebuild.
- Dispatch graphify's semantic-extraction subagents with `model: "sonnet"`; extraction doesn't need Opus.
- Skip it for typo, tuning-only, or art-only changes.
- **Gotcha:** graphify's detector does not recognise GDScript (`.gd`) and has no AST for it. After its detect step,
  append `scripts/**/*.gd` to the *document* list (semantic extraction) and drop the sprite PNGs from *image*, or the
  game code is missing from the graph. The no-LLM `graphify update .` only refreshes the Python tools.

## Token budget

The plan has a weekly limit, and every turn re-sends the whole conversation, so long sessions cost far more per step.
- **One session per feature or PR.** When the PR is up, stop. Don't start the next session yourself; the user starts it (keeps sessions flat, not nested).
- **Auto-merge is standing permission for this repo.** Right after opening a PR, run `gh pr merge --auto --merge`.
  A ruleset on `main` requires the `check` CI job, so GitHub merges only once CI passes. Never merge before CI
  passes, and don't wait on CI in the session: the app's CI monitor wakes you on failure.
- **Auto-fix is standing permission too.** In the same step, turn on the app's Auto-fix for the PR
  (`mcp__ccd_pr__set_monitor` with `auto_fix: true`), so CI failures, conflicts and review comments wake the session.
- Look code up, don't dump it: `graphify query`, `grep -n`, `sed -n a,bp`. Never `cat` a whole `.gd` file or `tools/site/build.py`.
- Trim long output (`| tail -30`); read an image only when a script can't decide (palette and frame checks first),
  preferably one contact sheet instead of several frames.
- Routine work (tuning, art loops, doc edits, reviews) runs well on Sonnet or lower effort; keep Opus for netcode
  and architecture.

## Retro and process sessions

Every ~5 feature sessions (or weekly), run a **process session** instead of a feature session:
1. Skim recent commits, `docs/process/RETRO.md`, and session transcripts for actions repeated by hand.
2. Convert each repeated action into the cheapest fitting tool: script in `tools/` > project skill > hook > agent.
3. Fix code-health items found along the way (dead code, duplicated logic, slow paths), each as its own `process:` or `refactor:` commit.
4. Prune the backlog: close stale or done issues, and check `docs/ROADMAP.md` still matches what's open.
5. Append a dated entry to `docs/process/RETRO.md`: what repeated, what was automated, what's still manual and why.
