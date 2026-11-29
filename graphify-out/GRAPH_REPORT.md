# Graph Report - session-phone-accessibility-5a5efb  (2026-11-29)

## Corpus Check
- 21 files · ~7,410 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 266 nodes · 370 edges · 22 communities (10 shown, 12 thin omitted)
- Extraction: 89% EXTRACTED · 11% INFERRED · 0% AMBIGUOUS · INFERRED: 39 edges (avg confidence: 0.88)
- Token cost: 231,085 input · 0 output

## Community Hubs (Navigation)
- Player & HUD Runtime
- Netcode, Classes & Platforms
- CI Workflow Config
- Art Pipeline Test
- Project Conventions & Docs
- Run Rules & Process
- Forge Art Pipeline
- Placeholder Art Generator
- Seeded World Sync
- Check Script
- Godot CI Installer
- Licensing
- Export Script
- Dev Release Publisher
- Balance Sweep
- AI Art Disclosure
- Main Scene Switcher
- HUD Script
- Player Script

## God Nodes (most connected - your core abstractions)
1. `Session._host_tick()` - 10 edges
2. `Forge art generation guide` - 9 edges
3. `Retro 2026-11-29: prototype session` - 9 edges
4. `Session._resolve() hit resolution` - 9 edges
5. `Hud._process() status text` - 9 edges
6. `release` - 8 edges
7. `Headless test modes (--autotest/--host/--join)` - 8 edges
8. `Roster.CLASSES` - 8 edges
9. `Session._req_special() host RPC` - 8 edges
10. `main()` - 7 edges

## Surprising Connections (you probably didn't know these)
- `Nodes built in code (few .tscn)` --rationale_for--> `menu.gd (title/loadout/lobby screen)`  [INFERRED]
  CLAUDE.md → scripts/menu.gd
- `Test runs never write profile` --rationale_for--> `Game.award (meta progression)`  [INFERRED]
  CLAUDE.md → scripts/game.gd
- `Palette check (check_palette.py)` --conceptually_related_to--> `Game.col (palette lookup)`  [INFERRED]
  CLAUDE.md → scripts/game.gd
- `graphify GDScript detect gotcha` --conceptually_related_to--> `Retro 2026-11-29: prototype session`  [INFERRED]
  CLAUDE.md → docs/process/RETRO.md
- `Retro / process session` --conceptually_related_to--> `Retro 2026-11-29: prototype session`  [INFERRED]
  CLAUDE.md → docs/process/RETRO.md

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Locked palette art pipeline** — docs_forge_setup_palette_json, tools_art_forge_generate, scripts_game_col [INFERRED 0.85]
- **Co-op lobby join and validation flow** — scripts_game_set_choice, scripts_game_register, scripts_roster_valid_choice, scripts_game_publish_lobby, scripts_menu_refresh_lobby [EXTRACTED 1.00]
- **Loadout pick and display (class, slots, look)** — scripts_menu_pick_class, scripts_menu_refresh_choice, scripts_look_set_choice, scripts_roster_default_choice, scripts_roster_slots [EXTRACTED 1.00]
- **Automated test tooling from retros** — claude_check_sh, docs_process_retro_sweep_sh, docs_process_retro_screenshot_py, scripts_main_test_modes, docs_platforms_ci_cd [INFERRED 0.85]
- **Client ability request -> host validate -> cast -> resolve -> broadcast** — scripts_session_player_use, scripts_session_session_request_ability, scripts_session_session_to_host, scripts_session_session_req_ability, scripts_session_session_cast, scripts_session_session_resolve, scripts_session_world_cleanse, scripts_session_session_cleared [EXTRACTED 1.00]
- **Charged special / co-op joint attack flow** — scripts_session_session_request_special, scripts_session_session_req_special, scripts_session_session_partner_charged, scripts_session_session_special_wait, scripts_session_session_fire_joint, scripts_session_session_fire_special, scripts_session_session_special_done [EXTRACTED 1.00]
- **Headless bot test harness (--bot_seconds)** — scripts_session_player_bot_dir, scripts_session_player_bot_wants, scripts_session_session_bot_goal, scripts_session_session_enemy_near, scripts_session_world_path_next, scripts_session_world_nearest_polluted, scripts_session_session_bot_report [INFERRED 0.95]

## Communities (22 total, 12 thin omitted)

### Community 0 - "Player & HUD Runtime"
Cohesion: 0.05
Nodes (49): Arrows (edge guidance arrows), Hud._process() status text, Hud.toast(), Player._bot_dir(), Player._bot_wants(), Player._local_control(), Player._physics_process(), Player._use() (+41 more)

### Community 1 - "Netcode, Classes & Platforms"
Cohesion: 0.08
Nodes (35): Class matchup strong/weak, Mycelia (fungus class), Prototype roadmap (run length, juice, loadout depth...), Solenne (sunlight class), ENet direct connect (UDP 24680), GodotSteam networking (planned), Steam Deck Verified checklist, Keyboard and gamepad controls (+27 more)

### Community 2 - "CI Workflow Config"
Cohesion: 0.06
Nodes (36): if, runs-on, steps, timeout-minutes, cancel-in-progress, group, env, BUILD (+28 more)

### Community 3 - "Art Pipeline Test"
Cohesion: 0.11
Nodes (6): main(), txt2img(), load_palette(), off_palette_pixels(), snap_to_palette(), to_sprite()

### Community 4 - "Project Conventions & Docs"
Cohesion: 0.11
Nodes (18): CLAUDE.md agent workflow, Palette check (check_palette.py), Design doc, Specials and joint attacks, Platforms and Steam doc, To do: macOS signed builds, Retros log, README (+10 more)

### Community 5 - "Run Rules & Process"
Cohesion: 0.10
Nodes (20): tools/check.sh pre-commit check, graphify GDScript detect gotcha, Retro / process session, Combo score multiplier (up to x4), Pollution types (Sludge, Blight, Winter, Dust), Rebirth Grove finish, Seeds meta progression and first clears, CI/CD build.yml and dev releases (+12 more)

### Community 6 - "Forge Art Pipeline"
Cohesion: 0.17
Nodes (11): Forge art generation guide, Asset rules (16x16, 2-frame sheets, palette only), art/forge_log.jsonl generation log, art/forge_style.json locked style, Draw by hand with palette.gpl + quantize.py, art/palette.json locked palette, Optional pixel-art LoRA, SDXL base 1.0 locked model (+3 more)

### Community 7 - "Placeholder Art Generator"
Cohesion: 0.38
Nodes (6): blob(), main(), parse(), speckle(), tiles(), walk_frame()

### Community 8 - "Seeded World Sync"
Cohesion: 0.20
Nodes (7): Hud.on_cleared(), session.gd (Session), Session._cleared() RPC, Session._site_done() RPC, World.apply_cleared() (all peers), World._ensure_reachable(), World.generate() seeded map gen

### Community 9 - "Check Script"
Cohesion: 0.83
Nodes (3): judge(), check.sh script, step()

## Knowledge Gaps
- **32 isolated node(s):** `Draw by hand with palette.gpl + quantize.py`, `Optional pixel-art LoRA`, `SDXL base 1.0 locked model`, `art/palette.json locked palette`, `Palette check (check_palette.py)` (+27 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 93 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **12 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Fx.setup()` connect `Project Conventions & Docs` to `Seeded World Sync`, `Netcode, Classes & Platforms`?**
  _High betweenness centrality (0.172) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `Retro 2026-11-29: prototype session` (e.g. with `graphify GDScript detect gotcha` and `Retro / process session`) actually correct?**
  _`Retro 2026-11-29: prototype session` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Draw by hand with palette.gpl + quantize.py`, `Optional pixel-art LoRA`, `SDXL base 1.0 locked model` to the rest of the system?**
  _32 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Player & HUD Runtime` be split into smaller, more focused modules?**
  _Cohesion score 0.05388471177944862 - nodes in this community are weakly interconnected._
- **Why does `session.gd (Session)` connect `Seeded World Sync` to `Project Conventions & Docs`?**
  _High betweenness centrality (0.157) - this node is a cross-community bridge._
- **Should `Netcode, Classes & Platforms` be split into smaller, more focused modules?**
  _Cohesion score 0.07507507507507508 - nodes in this community are weakly interconnected._
- **Should `CI Workflow Config` be split into smaller, more focused modules?**
  _Cohesion score 0.06156156156156156 - nodes in this community are weakly interconnected._