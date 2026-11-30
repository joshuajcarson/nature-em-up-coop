# Graph Report - session-phone-accessibility-5a5efb  (2026-11-29)

## Corpus Check
- 23 files · ~10,516 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 386 nodes · 748 edges · 23 communities (15 shown, 8 thin omitted)
- Extraction: 95% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 40 edges (avg confidence: 0.9)
- Token cost: 219,292 input · 0 output

## Community Hubs (Navigation)
- Site Generator (Python)
- Game Autoload & Netcode
- HUD & Guidance
- CI Workflow Config
- Player Control & Bot
- Forge Art Pipeline
- Pages Workflow Config
- E2E UI Tests & Auto-aim
- Roster Data & Joints
- Workflow Conventions
- Platforms & Steam
- Design Pillars
- Vision Pages & Commit Links
- Check Script
- Pollution & Enemies
- Ability Visuals
- Godot CI Installer
- export.sh
- publish_dev_release.sh
- sweep.sh
- Retros log
- Enemy client interpolation

## God Nodes (most connected - your core abstractions)
1. `Game autoload (game.gd)` - 25 edges
2. `E2E UI tests (e2e.gd)` - 20 edges
3. `Roster (roster.gd)` - 15 edges
4. `Design doc` - 13 edges
5. `Menu title/loadout/lobby screen (menu.gd)` - 13 edges
6. `session._host_tick()` - 13 edges
7. `e2e._input_suite` - 12 edges
8. `CLAUDE.md agent workflow` - 11 edges
9. `session._req_special() RPC` - 11 edges
10. `main()` - 10 edges

## Surprising Connections (you probably didn't know these)
- `Loadout leaves a mark on the character` --references--> `look.gd (loadout look)`  [INFERRED]
  docs/DESIGN.md → scripts/look.gd
- `Co-op networking: ENet now, GodotSteam later` --semantically_similar_to--> `Host-authoritative netcode convention`  [INFERRED] [semantically similar]
  docs/PLATFORMS.md → CLAUDE.md
- `Co-op direct connect (UDP 24680)` --conceptually_related_to--> `Game.host()`  [INFERRED]
  README.md → scripts/game.gd
- `Steam Deck Verified criteria checklist` --references--> `E2E UI tests (e2e.gd)`  [INFERRED]
  docs/PLATFORMS.md → tests/e2e.gd
- `Tunables live in roster.gd` --references--> `Roster (roster.gd)`  [EXTRACTED]
  CLAUDE.md → scripts/roster.gd

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Automated test tooling from retros** — claude_check_sh, docs_process_retro_sweep_sh, docs_process_retro_screenshot_py, docs_platforms_ci_cd [INFERRED 0.85]
- **Locked palette art pipeline** — docs_forge_setup_palette_json, tools_art_forge_generate, scripts_game_col [INFERRED 0.85]
- **Co-op lobby join and validation flow** — scripts_game_join, scripts_game_register, scripts_roster_valid_choice, scripts_game_publish_lobby, scripts_game_lobby_sync, scripts_menu_refresh_lobby [EXTRACTED 1.00]
- **Roster as single source for game, menu and vision site** — scripts_roster, tools_site_export_data, scripts_menu, docs_vision_readme_page_format, claude_tunables_in_roster [INFERRED 0.85]
- **Keyboard/gamepad and resolution accessibility checks** — claude_ui_keyboard_gamepad_fit, tests_e2e_input_suite, tests_e2e_visible_screens, tests_e2e_resolutions, docs_platforms_deck_verified [INFERRED 0.85]
- **Client ability request -> host validate -> cast -> resolve -> broadcast** — scripts_session_player_use, scripts_session_session_request_ability, scripts_session_session_to_host, scripts_session_session_req_ability, scripts_session_session_cast, scripts_session_session_resolve, scripts_session_world_cleanse, scripts_session_session_cleared [EXTRACTED 1.00]
- **Special charge and joint attack flow** — scripts_session_player_local_control, scripts_session_session_request_special, scripts_session_session_req_special, scripts_session_session_special_wait, scripts_session_session_fire_special, scripts_session_session_fire_joint, scripts_session_session_special_done [EXTRACTED 1.00]
- **Host-to-everyone authority RPCs** — scripts_session_session_fx, scripts_session_session_cleared, scripts_session_session_enemy_dead, scripts_session_session_site_done, scripts_session_session_player_down, scripts_session_session_respawn, scripts_session_session_special_wait, scripts_session_session_special_done, scripts_session_session_snap, scripts_session_session_end [EXTRACTED 1.00]

## Communities (23 total, 8 thin omitted)

### Community 0 - "Site Generator (Python)"
Cohesion: 0.08
Nodes (23): load_palette(), off_palette_pixels(), snap_to_palette(), ability_card(), build(), character_page(), check(), commits_for() (+15 more)

### Community 1 - "Game Autoload & Netcode"
Cohesion: 0.08
Nodes (48): Seeds meta progression and first clears, Co-op networking: ENet now, GodotSteam later, Controls (keyboard + gamepad), Game autoload (game.gd), Game.award(), Game.bind(), Game.col(), Game.drop() (+40 more)

### Community 2 - "HUD & Guidance"
Cohesion: 0.10
Nodes (42): Arrows (edge guidance), Arrows._draw(), Minimap (HUD class), Minimap._draw(), Minimap.refresh(), hud.on_cleared(), hud._process(), Ravenswatch-style edge-arrow guidance (+34 more)

### Community 3 - "CI Workflow Config"
Cohesion: 0.06
Nodes (36): if, runs-on, steps, timeout-minutes, cancel-in-progress, group, env, BUILD (+28 more)

### Community 4 - "Player Control & Bot"
Cohesion: 0.12
Nodes (31): player._aim(), player._bot_dir(), player._bot_wants(), player.cooldown_left(), Headless test bot (--bot_seconds), player._local_control(), player._physics_process(), player.remote_update() (+23 more)

### Community 5 - "Forge Art Pipeline"
Cohesion: 0.11
Nodes (18): Forge art generation guide, Asset rules (16x16, 2-frame sheets, palette only), art/forge_log.jsonl generation log, art/forge_style.json locked style, Draw by hand with palette.gpl + quantize.py, art/palette.json locked palette, Optional pixel-art LoRA, SDXL base 1.0 locked model (+10 more)

### Community 6 - "Pages Workflow Config"
Cohesion: 0.06
Nodes (30): concurrency, cancel-in-progress, group, environment, runs-on, steps, timeout-minutes, env (+22 more)

### Community 7 - "E2E UI Tests & Auto-aim"
Cohesion: 0.20
Nodes (21): Auto-aim every aimed attack, Roster.AIMED_SHAPES / AUTO_AIM_SLACK, E2E UI tests (e2e.gd), e2e._aim_check, e2e._audit, e2e._check, e2e._collect, e2e.DEVICES (+13 more)

### Community 8 - "Roster Data & Joints"
Cohesion: 0.26
Nodes (10): Joint attacks, Roster (roster.gd), Roster.ABILITIES, Roster.default_choice(), Roster.joint_for(), Roster.JOINTS, Roster.SLOTS, Roster.valid_choice() (+2 more)

### Community 9 - "Workflow Conventions"
Cohesion: 0.18
Nodes (7): CLAUDE.md agent workflow, tools/check.sh pre-commit check, CI/CD build.yml and dev releases, Retro 2026-11-29: prototype session, Map reachability flood-fill fix, tools/screenshot.py frame capture, tools/sweep.sh balance sweep

### Community 10 - "Platforms & Steam"
Cohesion: 0.20
Nodes (9): Platforms, Steam Deck and Steam release, Steam Deck Verified criteria checklist, Open source and free on Steam pattern, Platform targets (Windows, Linux, macOS todo, Deck, Web), Nature-em-up Coop README, Co-op direct connect (UDP 24680), dev-latest playtest build, How a run works (+1 more)

### Community 11 - "Design Pillars"
Cohesion: 0.22
Nodes (9): Design doc, Class matchup (strong x1.5-x2 / weak x0.5), Combo score multiplier (up to x4), Loadout leaves a mark on the character, Design pillars, Rebirth Grove win condition, Prototype roadmap (run length, juice, loadout depth, events, third class, Steam, macOS), To do: macOS builds (signing + notarization) (+1 more)

### Community 12 - "Vision Pages & Commit Links"
Cohesion: 0.36
Nodes (7): Mycelia (vision page), Solenne (vision page), Vision pages README, Linking commits via Vision: trailer and --sync, Vision page format (front matter, prose, Built in), Look.set_choice, Roster.CLASSES

### Community 13 - "Check Script"
Cohesion: 0.70
Nodes (4): e2e(), judge(), check.sh script, step()

### Community 14 - "Pollution & Enemies"
Cohesion: 0.50
Nodes (4): Pollution types (Chemical Sludge, Engineered Blight, Nuclear Winter, Dust Wasteland), Roster.POLLUTION, Enemy.setup, Enemy.speed / flies

## Knowledge Gaps
- **20 isolated node(s):** `Look.set_choice`, `Enemy client interpolation`, `Retros log`, `Enemy.setup`, `Enemy.speed / flies` (+15 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 93 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **8 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `CLAUDE.md agent workflow` connect `Workflow Conventions` to `Game Autoload & Netcode`, `E2E UI Tests & Auto-aim`, `Platforms & Steam`, `Design Pillars`, `Vision Pages & Commit Links`?**
  _High betweenness centrality (0.104) - this node is a cross-community bridge._
- **What connects `Look.set_choice`, `Enemy client interpolation`, `Retros log` to the rest of the system?**
  _20 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Site Generator (Python)` be split into smaller, more focused modules?**
  _Cohesion score 0.08350168350168351 - nodes in this community are weakly interconnected._
- **Why does `Vision pages README` connect `Vision Pages & Commit Links` to `Site Generator (Python)`?**
  _High betweenness centrality (0.100) - this node is a cross-community bridge._
- **Should `Game Autoload & Netcode` be split into smaller, more focused modules?**
  _Cohesion score 0.08326530612244898 - nodes in this community are weakly interconnected._
- **Why does `export_data._init` connect `Roster Data & Joints` to `Vision Pages & Commit Links`, `Pollution & Enemies`?**
  _High betweenness centrality (0.086) - this node is a cross-community bridge._
- **Should `HUD & Guidance` be split into smaller, more focused modules?**
  _Cohesion score 0.0975177304964539 - nodes in this community are weakly interconnected._