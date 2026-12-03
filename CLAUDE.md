# Agent and contributor workflow

Godot 4.5 GDScript project. [README.md](README.md) has layout and commands; [docs/DESIGN.md](docs/DESIGN.md) says
what the game is (read it when a task touches gameplay). `GODOT` is set in `.claude/settings.json` (maintainer's path).

## Finding work

- [docs/ROADMAP.md](docs/ROADMAP.md) is the order of themes; GitHub issues are the tasks.
- No task given? `gh issue list --label ready`, take the highest-priority issue in the earliest roadmap theme, say
  which one, and close it from the PR with `Closes #N`.
- Follow-up you won't do now: `gh issue create` (with a `theme:` label, `ready` if pickable as written), not chat.
  Edit `docs/ROADMAP.md` only when a theme starts, ends or moves.

## Conventions

- Tunables go in `scripts/roster.gd`. Nodes are built in code; avoid new `.tscn` files.
- Netcode is host-authoritative: state changes go through a host RPC in `session.gd`; clients request, the host
  validates (trust boundary) and broadcasts. The world is rebuilt from the seed on every peer.
- Art: use the `pixel-art` skill. Never edit `art/palette.json` in a feature change. **Forge is on hold** until the
  maintainer says otherwise (only `python tools/forge.py status|stop` are allowed).
- Test runs (`--bot_seconds`, `--e2e`, `--tour`) must never write the player's profile.
- UI works with keyboard **and** gamepad and fits every size in `tests/e2e.gd` `RESOLUTIONS`; new screens or UI
  states get a step there (`_input_suite` for controls, `_visible_screens` for layout, run once per loaded language).

## Before every commit

`GODOT=<godot> tools/check.sh --quick` (palette, parse, e2e, solo bot win). Full `tools/check.sh` (adds 2-peer co-op)
when touching netcode; `tools/sweep.sh` when touching balance; `python tools/screenshot.py out.png` (or
`-- --tour=DIR`) to see real frames when touching visuals or UI.

## Vision pages (`docs/vision/`, source of the Pages site)

- Numbers and power lists come from game data, never typed into a page. Every class and area type needs a page
  (`tools/check.sh` enforces), and every area's signature threat follows `docs/vision/README.md`.
- Commits implementing an element end with a trailer in the last paragraph, right above `Co-Authored-By:`,
  e.g. `Vision: characters/mycelia, characters/solenne`.
- At the end of a PR (and before any graphify update), run `python tools/site/build.py --sync`.

## Tokens and PRs

- **One session per feature or PR.** When the PR is up, stop; the user starts the next session.
- **Standing permission:** right after opening a PR, run `gh pr merge --auto --merge` (CI gates the merge) and turn on
  Auto-fix (`mcp__ccd_pr__set_monitor`, `auto_fix: true`). Don't wait on CI in the session.
- Look code up, don't dump it: `graphify query "..."` first for architecture, then `grep -n`, `sed -n a,bp`. Never
  `cat` a whole `.gd` file or `tools/site/build.py`. Trim long output (`| tail -30`); view one contact sheet, not frames.
- Routine work (tuning, art loops, docs, reviews) runs on Sonnet or lower effort; keep Opus for netcode and architecture.
- Graph updates (weekly, not per PR) and their GDScript gotcha: [docs/process/GRAPHIFY.md](docs/process/GRAPHIFY.md).
- Every ~5 feature sessions (or weekly), run a process session instead: method in [docs/process/RETRO.md](docs/process/RETRO.md).
