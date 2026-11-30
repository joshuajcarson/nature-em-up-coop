# Graph Report - session-phone-accessibility-5a5efb  (2026-11-29)

## Corpus Check
- 10 files · ~0 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 429 nodes · 819 edges · 24 communities (16 shown, 8 thin omitted)
- Extraction: 93% EXTRACTED · 6% INFERRED · 0% AMBIGUOUS · INFERRED: 53 edges (avg confidence: 0.9)
- Token cost: 86,739 input · 0 output

## Community Hubs (Navigation)
- Forge Art Pipeline
- Site Generator (Python)
- Check Script
- Godot CI Installer
- export.sh
- publish_dev_release.sh
- sweep.sh
- CI Workflow Config
- Pages Workflow Config
- Dust Wasteland design
- Engineered Blight design
- Nuclear Winter design
- Chemical Sludge design
- Game Autoload & Netcode
- HUD & Guidance
- Workflow Conventions
- Vision Pages & Commit Links
- Retros log
- Enemy client interpolation
- Game Autoload & Netcode
- E2E UI Tests & Auto-aim
- Platforms & Steam
- Design Pillars

## God Nodes (most connected - your core abstractions)
1. `Game autoload (game.gd)` - 25 edges
2. `E2E UI tests (e2e.gd)` - 20 edges
3. `Design doc` - 20 edges
4. `Roster.POLLUTION` - 16 edges
5. `Roster (roster.gd)` - 14 edges
6. `esc()` - 13 edges
7. `session._host_tick()` - 13 edges
8. `CLAUDE.md agent workflow` - 12 edges
9. `Vision pages index` - 12 edges
10. `Menu title/loadout/lobby screen (menu.gd)` - 12 edges

## Surprising Connections (you probably didn't know these)
- `Tunables live in scripts/roster.gd` --references--> `Roster.POLLUTION`  [INFERRED]
  CLAUDE.md → scripts/roster.gd
- `Dust Husk` --references--> `Roster.POLLUTION`  [INFERRED]
  docs/vision/areas/barren.md → scripts/roster.gd
- `Co-op direct connect (UDP 24680)` --conceptually_related_to--> `Game.host()`  [INFERRED]
  README.md → scripts/game.gd
- `Co-op networking: ENet now, GodotSteam later` --semantically_similar_to--> `Host-authoritative netcode via session.gd RPCs`  [INFERRED] [semantically similar]
  docs/PLATFORMS.md → CLAUDE.md
- `Steam Deck Verified criteria checklist` --references--> `E2E UI tests (e2e.gd)`  [INFERRED]
  docs/PLATFORMS.md → tests/e2e.gd

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Client ability request -> host validate -> cast -> resolve -> broadcast** — scripts_session_player_use, scripts_session_session_request_ability, scripts_session_session_to_host, scripts_session_session_req_ability, scripts_session_session_cast, scripts_session_session_resolve, scripts_session_world_cleanse, scripts_session_session_cleared [EXTRACTED 1.00]
- **Area pages implementing the signature threat rule** — docs_vision_readme_signature_threat_rule, docs_vision_areas_barren, docs_vision_areas_blight, docs_vision_areas_frost, docs_vision_areas_toxic [EXTRACTED 1.00]
- **Design pillars** — docs_design_always_a_win, docs_design_easy_to_play, docs_design_coop_first, docs_design_choose_where_to_go [EXTRACTED 1.00]
- **Host-to-everyone authority RPCs** — scripts_session_session_fx, scripts_session_session_cleared, scripts_session_session_enemy_dead, scripts_session_session_site_done, scripts_session_session_player_down, scripts_session_session_respawn, scripts_session_session_special_wait, scripts_session_session_special_done, scripts_session_session_snap, scripts_session_session_end [EXTRACTED 1.00]
- **Co-op lobby join and validation flow** — scripts_game_join, scripts_game_register, scripts_roster_valid_choice, scripts_game_publish_lobby, scripts_game_lobby_sync, scripts_menu_refresh_lobby [EXTRACTED 1.00]
- **Special charge and joint attack flow** — scripts_session_player_local_control, scripts_session_session_request_special, scripts_session_session_req_special, scripts_session_session_special_wait, scripts_session_session_fire_special, scripts_session_session_fire_joint, scripts_session_session_special_done [EXTRACTED 1.00]
- **Planned area bosses** — docs_vision_areas_barren_the_last_combine, docs_vision_areas_blight_the_mother_strain, docs_vision_areas_frost_the_reactor_heart, docs_vision_areas_toxic_the_reservoir [INFERRED 0.85]
- **Automated test tooling from retros** — claude_check_sh, docs_process_retro_sweep_sh, docs_process_retro_screenshot_py, docs_platforms_ci_cd [INFERRED 0.85]
- **Locked palette art pipeline** — docs_forge_setup_palette_json, tools_art_forge_generate, scripts_game_col [INFERRED 0.85]
- **Roster as single source for game, menu and vision site** — scripts_roster, tools_site_export_data, scripts_menu, docs_vision_readme_page_format, claude_tunables_in_roster [INFERRED 0.85]
- **Keyboard/gamepad and resolution accessibility checks** — tests_e2e_input_suite, tests_e2e_visible_screens, tests_e2e_resolutions, docs_platforms_deck_verified [INFERRED 0.85]

## Communities (24 total, 8 thin omitted)

### Community 1 - "Forge Art Pipeline"
Cohesion: 0.08
Nodes (20): parse(), speckle(), walk_frame(), snap_to_palette(), to_sprite(), main(), txt2img(), blob() (+12 more)

### Community 2 - "Site Generator (Python)"
Cohesion: 0.11
Nodes (27): ability_card(), area_page(), build(), built_html(), character_page(), check(), commits_for(), css() (+19 more)

### Community 16 - "Check Script"
Cohesion: 0.70
Nodes (4): e2e(), judge(), check.sh script, step()

### Community 3 - "CI Workflow Config"
Cohesion: 0.06
Nodes (36): if, runs-on, steps, timeout-minutes, cancel-in-progress, group, env, BUILD (+28 more)

### Community 6 - "Pages Workflow Config"
Cohesion: 0.06
Nodes (30): concurrency, cancel-in-progress, group, environment, runs-on, steps, timeout-minutes, env (+22 more)

### Community 13 - "Dust Wasteland design"
Cohesion: 0.38
Nodes (7): Dust Wasteland (area vision), Command Bunker (elite), Dust Husk, Harvester Tank (elite), Spotter Drone, The Last Combine (boss), War machines (mortar pit, sweep gun, flame tractor, mine row)

### Community 15 - "Engineered Blight design"
Cohesion: 0.50
Nodes (5): Engineered Blight (area vision), Blight Matriarch (elite), Great Spore Bloater (elite), Spore Bloater, The Mother Strain (boss)

### Community 10 - "Nuclear Winter design"
Cohesion: 0.21
Nodes (12): Nuclear Winter (area vision), Roster.POLLUTION, Enemy.setup, Enemy.speed / flies, Class matchup multipliers, Blight Moth, Ash Revenant (elite), Fallout Hulk (+4 more)

### Community 12 - "Chemical Sludge design"
Cohesion: 0.29
Nodes (8): Chemical Sludge (area vision), Hedge Crawler, Drum Slinger, Leaking vats and drums, Sludgeling, Spill Colossus (elite), The Reservoir (boss), Vat Tender (elite)

### Community 5 - "Game Autoload & Netcode"
Cohesion: 0.11
Nodes (31): Mycelia (vision page), Solenne (vision page), Game.col(), Game.lobby (peer -> loadout), look.gd (loadout look), Look.set_choice, Menu title/loadout/lobby screen (menu.gd), Menu.button() (+23 more)

### Community 0 - "HUD & Guidance"
Cohesion: 0.06
Nodes (73): Arrows (edge guidance), Arrows._draw(), Minimap (HUD class), Minimap._draw(), Minimap.refresh(), hud.on_cleared(), hud._process(), hud._ready() (+65 more)

### Community 14 - "Vision Pages & Commit Links"
Cohesion: 0.33
Nodes (3): Cleansing tiles, Planned areas: Acid Rain, Drowned Coast, Wildfire Scar, Plastic Tide, Vision pages index

### Community 4 - "Game Autoload & Netcode"
Cohesion: 0.11
Nodes (33): Game autoload (game.gd), Game.award(), Game.bind(), Game.drop(), Game.host(), Game.is_online(), Game.join(), Game.kick() (+25 more)

### Community 7 - "E2E UI Tests & Auto-aim"
Cohesion: 0.22
Nodes (20): E2E UI tests (e2e.gd), e2e._aim_check, e2e._audit, e2e._check, e2e._collect, e2e.DEVICES, e2e._drawn_rect, e2e._event (+12 more)

### Community 8 - "Platforms & Steam"
Cohesion: 0.12
Nodes (15): CI/CD build.yml and dev releases, Steam Deck Verified criteria checklist, To do: macOS builds (signing + notarization), Open source and free on Steam pattern, Platform targets (Windows, Linux, macOS todo, Deck, Web), Retro 2026-11-29: prototype session, Map reachability flood-fill fix, tools/screenshot.py frame capture (+7 more)

### Community 9 - "Design Pillars"
Cohesion: 0.15
Nodes (9): Joint attacks (JOINTS), Pitch: spirits of nature restoring a post-apocalyptic Earth, Planned classes: Fauna, Tide, Seasons, Evolution, Pollinator, Lichen, Prototype status and next steps, Rebirth Grove, The run (session loop), Seed Vault event site with elite guardian, Seeds meta currency and first clears (+1 more)

## Ambiguous Edges - Review These
- `The Mother Strain (boss)` → `Seed Vault event site with elite guardian`  [AMBIGUOUS]
  docs/vision/areas/blight.md · relation: conceptually_related_to

## Knowledge Gaps
- **37 isolated node(s):** `Ravenswatch-style edge-arrow guidance`, `Draw by hand with palette.gpl + quantize.py`, `art/palette.json locked palette`, `Optional pixel-art LoRA`, `SDXL base 1.0 locked model` (+32 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 118 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **8 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `export_data._init` connect `Game Autoload & Netcode` to `Nuclear Winter design`?**
  _High betweenness centrality (0.212) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `Design doc` (e.g. with `Mycelia (vision page)` and `Solenne (vision page)`) actually correct?**
  _`Design doc` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Ravenswatch-style edge-arrow guidance`, `Draw by hand with palette.gpl + quantize.py`, `art/palette.json locked palette` to the rest of the system?**
  _37 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Forge Art Pipeline` be split into smaller, more focused modules?**
  _Cohesion score 0.08325624421831637 - nodes in this community are weakly interconnected._
- **Why does `export_data.gd (roster to JSON for site)` connect `Game Autoload & Netcode` to `Site Generator (Python)`?**
  _High betweenness centrality (0.194) - this node is a cross-community bridge._
- **Are the 10 inferred relationships involving `Roster.POLLUTION` (e.g. with `Tunables live in scripts/roster.gd` and `Class matchup multipliers`) actually correct?**
  _`Roster.POLLUTION` has 10 INFERRED edges - model-reasoned connections that need verification._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `The Mother Strain (boss)` and `Seed Vault event site with elite guardian`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._