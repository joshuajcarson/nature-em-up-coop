# Retros

Log of repeated manual work and what was done about it. Newest first.
Cadence and method: see "Retro and process sessions" in [CLAUDE.md](../../CLAUDE.md).

## 2026-11-29: prototype session

**Repeated by hand → automated this session**

| Repeated action | Times | Now |
|---|---|---|
| Launch Godot headless with long path and flags, grep for errors | ~15 | `tools/check.sh` (palette + parse + solo bot + co-op bot, with timeouts) |
| Loop bot runs over seeds × classes to judge balance / find bugs | 5 | `tools/sweep.sh` |
| Record frames with `--write-movie`, stitch PNGs with ad-hoc Python | 5 | `tools/screenshot.py` |
| Start host + client by hand to test co-op | 3 | `--host` / `--join` test modes; `tools/run_coop_local.ps1` for manual play |
| Hung Godot runs after a parse error, killed by hand | 2 | Every scripted run now has a `timeout` |

**Bugs the automation caught**
- Map generation could wall off polluted cells behind trees or water, making runs unwinnable. Fixed: trails carved from the grove plus a reachability flood fill.
- Bot test runs were writing to the real player profile. Fixed: no saves when `--bot_seconds` is set.
- Art pipeline's white-key erased white details (eyes). Fixed: flood fill from corners, covered by `tests/test_art_pipeline.py`.

**Still manual / candidates for next retro**
- Godot path differs per machine. A `.env`-style local config or a project skill that finds Godot would remove the `GODOT=` prefix.
- graphify skips `.gd` files, so each graph build needs a manual detect-list patch (see CLAUDE.md). Candidate: a `tools/graph_detect_patch.py` or an upstream issue for GDScript support.
- Knowledge-graph refresh is a manual `/graphify --update`. Candidate: a git `pre-push` hook that runs the no-LLM `graphify update .` code refresh.
- ~~No CI yet.~~ Done: `.github/workflows/build.yml` runs the checks on every push and publishes Windows/Linux dev builds from `main`. macOS still to do (see docs/PLATFORMS.md).
- Session length tuning (target 15–45 min) has no metric beyond bot `time`. Candidate: sweep output as CSV with a time histogram.
