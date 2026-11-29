# Graph Report - session-phone-accessibility-5a5efb  (2026-11-29)

## Corpus Check
- Corpus is ~6,116 words - fits in a single context window. You may not need a graph.

## Summary
- 241 nodes · 464 edges · 12 communities (10 shown, 2 thin omitted)
- Extraction: 92% EXTRACTED · 8% INFERRED · 0% AMBIGUOUS · INFERRED: 36 edges (avg confidence: 0.89)
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- Session Runtime & HUD
- Forge Art Generation
- Lobby & Input (Game autoload)
- Gameplay Data & Enemies
- Dev Workflow & Checks
- Game Design Pillars
- Platforms & Steam Release
- Placeholder Art Generator
- Menu & Loadout UI
- Check Script
- Balance Sweep

## God Nodes (most connected - your core abstractions)
1. `Game autoload (game.gd)` - 31 edges
2. `Design doc` - 16 edges
3. `session.gd (host-authoritative run)` - 16 edges
4. `CLAUDE.md agent workflow` - 14 edges
5. `Nature-em-up Coop README` - 13 edges
6. `Menu._ready()` - 13 edges
7. `Roster gameplay data (roster.gd)` - 13 edges
8. `Main._ready()` - 12 edges
9. `Menu title/loadout/lobby screen (menu.gd)` - 12 edges
10. `Forge art generation guide` - 11 edges

## Surprising Connections (you probably didn't know these)
- `Host-authoritative netcode convention` --semantically_similar_to--> `Host-authoritative co-op model`  [INFERRED] [semantically similar]
  CLAUDE.md → docs/PLATFORMS.md
- `Online co-op (host/join, UDP 24680)` --semantically_similar_to--> `ENet direct connect (UDP 24680)`  [INFERRED] [semantically similar]
  README.md → docs/PLATFORMS.md
- `Harmony meter` --semantically_similar_to--> `Harmony meter`  [INFERRED] [semantically similar]
  README.md → docs/DESIGN.md
- `Rebirth Grove` --semantically_similar_to--> `Rebirth Grove`  [INFERRED] [semantically similar]
  README.md → docs/DESIGN.md
- `Seeds meta currency` --semantically_similar_to--> `Seeds meta currency`  [INFERRED] [semantically similar]
  README.md → docs/DESIGN.md

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Lobby to session start flow** — scripts_menu__ready, scripts_game_start_session, scripts_game__start, scripts_game_session_started, scripts_main__on_session_started, scripts_session_session_setup [EXTRACTED 1.00]
- **Host-authoritative netcode pattern** — claude_host_authoritative_netcode, docs_platforms_host_authoritative_model, scripts_game__register, scripts_game__lobby_sync, scripts_session_enemy__process [INFERRED 0.85]
- **Locked palette art pipeline** — docs_forge_setup_palette_json, claude_check_palette, tools_art_forge_generate, scripts_game__load_palette, scripts_game_col [INFERRED 0.85]
- **Ability request -> host resolve -> cleanse broadcast flow** — scripts_session_player__use, scripts_session_session_request_ability, scripts_session_session__to_host, scripts_session_session__req_ability, scripts_session_session__resolve, scripts_session_world_cleanse, scripts_session_session__cleared, scripts_session_world_apply_cleared, scripts_session_hud_on_cleared [EXTRACTED 1.00]
- **Headless bot test harness** — scripts_session_player__bot_dir, scripts_session_player__bot_wants, scripts_session_session_bot_goal, scripts_session_session_enemy_near, scripts_session_world_path_next, scripts_session_world_nearest_polluted, scripts_session_session__bot_report [INFERRED 0.85]
- **Site completion and Rebirth Grove win flow** — scripts_session_session__host_tick, scripts_session_session__site_done, scripts_session_session_grove_open, scripts_session_session__end, scripts_session_hud_show_results, scripts_game_award [EXTRACTED 1.00]

## Communities (12 total, 2 thin omitted)

### Community 0 - "Session Runtime & HUD"
Cohesion: 0.06
Nodes (47): hud.gd (HUD CanvasLayer), hud._process (score/objective/status text), Arrows (edge guidance arrows), Minimap (inner class), hud.on_cleared(), hud.show_results(), hud.toast(), player._bot_dir() (test bot pathing) (+39 more)

### Community 1 - "Forge Art Generation"
Cohesion: 0.09
Nodes (13): Forge art generation guide, art/forge_log.jsonl generation log, art/forge_style.json locked style, Draw by hand with palette.gpl + quantize.py, Optional pixel-art LoRA, SDXL base 1.0 locked model, Stable Diffusion WebUI Forge, main() (+5 more)

### Community 2 - "Lobby & Input (Game autoload)"
Cohesion: 0.14
Nodes (30): Controls table (keyboard + gamepad), Game autoload (game.gd), Game._bind(), Game._drop(), Game._lobby_sync() RPC, Game._on_peer_disconnected(), Game._publish_lobby(), Game._ready() (+22 more)

### Community 3 - "Gameplay Data & Enemies"
Cohesion: 0.12
Nodes (22): Game.col(), Roster gameplay data (roster.gd), Roster.ABILITIES, Roster.DEFAULT_JOINT (Shared Renewal), Roster.joint_for(), Roster.JOINTS, Enemy pollution creature (enemy.gd), Enemy._draw() (+14 more)

### Community 4 - "Dev Workflow & Checks"
Cohesion: 0.11
Nodes (22): CLAUDE.md agent workflow, tools/art/check_palette.py palette gate, tools/check.sh pre-commit check, Retro / process session, tools/screenshot.py frame capture, tools/sweep.sh balance sweep, Harmony meter, Rebirth Grove (+14 more)

### Community 5 - "Game Design Pillars"
Cohesion: 0.13
Nodes (17): Design doc, Class matchup (strong/weak multipliers), First clears, Joint attacks, Mycelia class, Pollution types, Prototype roadmap (run length, juice, loadout...), Seeds meta currency (+9 more)

### Community 6 - "Platforms & Steam Release"
Cohesion: 0.15
Nodes (13): art/palette.json locked palette, Platforms, Steam Deck, Steam release, AI-generated art disclosure and copyright, Steam Deck Verified criteria, ENet direct connect (UDP 24680), Export filter art/*.json, GL Compatibility renderer, GodotSteam networking (+5 more)

### Community 7 - "Placeholder Art Generator"
Cohesion: 0.38
Nodes (6): blob(), main(), parse(), speckle(), tiles(), walk_frame()

### Community 8 - "Menu & Loadout UI"
Cohesion: 0.38
Nodes (11): Menu title/loadout/lobby screen (menu.gd), Menu._button(), Menu._cycle_basic(), Menu._cycle_class(), Menu._cycler(), Menu._host(), Menu._join(), Menu._label() (+3 more)

### Community 9 - "Check Script"
Cohesion: 0.83
Nodes (3): judge(), check.sh script, step()

## Ambiguous Edges - Review These
- `Game.award()` → `session.gd (host-authoritative run)`  [AMBIGUOUS]
  scripts/game.gd · relation: calls

## Knowledge Gaps
- **12 isolated node(s):** `Combo score multiplier`, `Event site (Seed Vault + elite)`, `Prototype roadmap (run length, juice, loadout...)`, `SDXL base 1.0 locked model`, `Draw by hand with palette.gpl + quantize.py` (+7 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 42 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Forge art generation guide` connect `Forge Art Generation` to `Dev Workflow & Checks`, `Platforms & Steam Release`?**
  _High betweenness centrality (0.320) - this node is a cross-community bridge._
- **Are the 5 inferred relationships involving `session.gd (host-authoritative run)` (e.g. with `Roster.joint_for()` and `Roster.multiplier()`) actually correct?**
  _`session.gd (host-authoritative run)` has 5 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Combo score multiplier`, `Event site (Seed Vault + elite)`, `Prototype roadmap (run length, juice, loadout...)` to the rest of the system?**
  _12 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Session Runtime & HUD` be split into smaller, more focused modules?**
  _Cohesion score 0.058069381598793365 - nodes in this community are weakly interconnected._
- **Why does `Nature-em-up Coop README` connect `Dev Workflow & Checks` to `Forge Art Generation`, `Lobby & Input (Game autoload)`, `Gameplay Data & Enemies`, `Game Design Pillars`, `Platforms & Steam Release`?**
  _High betweenness centrality (0.217) - this node is a cross-community bridge._
- **Should `Forge Art Generation` be split into smaller, more focused modules?**
  _Cohesion score 0.08780487804878048 - nodes in this community are weakly interconnected._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `Game.award()` and `session.gd (host-authoritative run)`?**
  _Edge tagged AMBIGUOUS (relation: calls) - confidence is low._