# Graph Report - session-phone-accessibility-5a5efb  (2026-11-29)

## Corpus Check
- 20 files · ~22,597 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 527 nodes · 1084 edges · 28 communities (18 shown, 10 thin omitted)
- Extraction: 95% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 55 edges (avg confidence: 0.88)
- Token cost: 95,771 input · 0 output

## Community Hubs (Navigation)
- Art Pipeline (Forge cleanup & quantize)
- Sprite Drawing & Pose Skeletons
- Forge Control & Watchdog
- Site & Creature Lab
- Site Generator (Python)
- Check Script
- Godot CI Installer
- export.sh
- publish_dev_release.sh
- sweep.sh
- Forge skill (status/start/stop)
- CI Workflow Config
- Pages Workflow Config
- Vision Pages & Commit Links
- Nuclear Winter design
- Chemical Sludge design
- Roster Data & Characters
- HUD & Guidance
- Platforms & Steam
- Design Pillars
- Ability Visuals
- Retros log
- test_sheet.gd (sheet self-check)
- Game Autoload & Netcode
- E2E UI Tests & Auto-aim

## God Nodes (most connected - your core abstractions)
1. `Game autoload (game.gd)` - 25 edges
2. `E2E UI tests (e2e.gd)` - 20 edges
3. `Design doc` - 19 edges
4. `main()` - 17 edges
5. `esc()` - 14 edges
6. `Roster (roster.gd)` - 14 edges
7. `Roster.POLLUTION` - 14 edges
8. `session._host_tick()` - 13 edges
9. `Menu title/loadout/lobby screen (menu.gd)` - 12 edges
10. `Generating art with Forge (FORGE_SETUP)` - 12 edges

## Surprising Connections (you probably didn't know these)
- `Steam Deck Verified criteria checklist` --references--> `E2E UI tests (e2e.gd)`  [INFERRED]
  docs/PLATFORMS.md → tests/e2e.gd
- `Co-op direct connect (UDP 24680)` --conceptually_related_to--> `Game.host()`  [INFERRED]
  README.md → scripts/game.gd
- `Tunables live in scripts/roster.gd` --conceptually_related_to--> `Roster.POLLUTION`  [INFERRED]
  CLAUDE.md → scripts/roster.gd
- `Co-op networking: ENet now, GodotSteam later` --semantically_similar_to--> `Host-authoritative netcode convention`  [INFERRED] [semantically similar]
  docs/PLATFORMS.md → CLAUDE.md
- `Engineered Blight (area vision)` --references--> `Roster.POLLUTION`  [INFERRED]
  docs/vision/areas/blight.md → scripts/roster.gd

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Client ability request -> host validate -> cast -> resolve -> broadcast** — scripts_session_player_use, scripts_session_session_request_ability, scripts_session_session_to_host, scripts_session_session_req_ability, scripts_session_session_cast, scripts_session_session_resolve, scripts_session_world_cleanse, scripts_session_session_cleared [EXTRACTED 1.00]
- **Area pages implementing the signature threat rule** — docs_vision_readme_signature_threat_rule, docs_vision_areas_barren, docs_vision_areas_blight, docs_vision_areas_frost, docs_vision_areas_toxic [EXTRACTED 1.00]
- **Design pillars** — docs_design_always_a_win, docs_design_easy_to_play, docs_design_coop_first, docs_design_choose_where_to_go [EXTRACTED 1.00]
- **Host-to-everyone authority RPCs** — scripts_session_session_fx, scripts_session_session_cleared, scripts_session_session_enemy_dead, scripts_session_session_site_done, scripts_session_session_player_down, scripts_session_session_respawn, scripts_session_session_special_wait, scripts_session_session_special_done, scripts_session_session_snap, scripts_session_session_end [EXTRACTED 1.00]
- **Co-op lobby join and validation flow** — scripts_game_join, scripts_game_register, scripts_roster_valid_choice, scripts_game_publish_lobby, scripts_game_lobby_sync, scripts_menu_refresh_lobby [EXTRACTED 1.00]
- **Special charge and joint attack flow** — scripts_session_player_local_control, scripts_session_session_request_special, scripts_session_session_req_special, scripts_session_session_special_wait, scripts_session_session_fire_special, scripts_session_session_fire_joint, scripts_session_session_special_done [EXTRACTED 1.00]
- **Planned area bosses** — docs_vision_areas_blight_the_mother_strain, docs_vision_areas_frost_the_reactor_heart, docs_vision_areas_toxic_the_reservoir [INFERRED 0.85]
- **Automated test tooling from retros** — docs_process_retro_sweep_sh, docs_process_retro_screenshot_py, docs_platforms_ci_cd [INFERRED 0.85]
- **Dust Husk from creature folder to animated, grinding in-game enemy** — docs_vision_areas_barren_dust_husk, docs_forge_setup_creature_folder, scripts_sheet_load_creature, scripts_session_enemy_ready, scripts_session_enemy_animate_body, scripts_session_enemy_on_body_frame, scripts_session_enemy_step_sounds [INFERRED 0.85]
- **Forge art generation pipeline and its guardrails** — _claude_skills_forge_skill, docs_forge_setup, tools_forge, tools_art_forge_generate, docs_forge_setup_locked_style, docs_forge_setup_palette_snapping, docs_forge_setup_forge_log [INFERRED 0.85]
- **Roster as single source for game, menu and vision site** — scripts_roster, tools_site_export_data, scripts_menu, docs_vision_readme_page_format, claude_tunables_in_roster [INFERRED 0.85]
- **Keyboard/gamepad and resolution accessibility checks** — tests_e2e_input_suite, tests_e2e_visible_screens, tests_e2e_resolutions, docs_platforms_deck_verified [INFERRED 0.85]

## Communities (28 total, 10 thin omitted)

### Community 1 - "Art Pipeline (Forge cleanup & quantize)"
Cohesion: 0.07
Nodes (26): drop_strays(), halve(), make_seamless(), outline(), snap_perceptual(), snap_to(), snap_to_palette(), _fit() (+18 more)

### Community 7 - "Sprite Drawing & Pose Skeletons"
Cohesion: 0.12
Nodes (12): parse(), speckle(), walk_frame(), draw(), blob(), main(), tiles(), idle_pose() (+4 more)

### Community 8 - "Forge Control & Watchdog"
Cohesion: 0.24
Nodes (15): home(), wd_file(), alive(), api(), ensure_watchdog(), forge_pids(), gpu(), main() (+7 more)

### Community 17 - "Site & Creature Lab"
Cohesion: 0.70
Nodes (4): draw(), sound(), step(), tick()

### Community 2 - "Site Generator (Python)"
Cohesion: 0.11
Nodes (30): ability_card(), area_page(), build(), built_html(), character_page(), check(), commits_for(), css() (+22 more)

### Community 16 - "Check Script"
Cohesion: 0.70
Nodes (4): e2e(), judge(), check.sh script, step()

### Community 4 - "Forge skill (status/start/stop)"
Cohesion: 0.07
Nodes (26): Dust Wasteland (barren area), Game.PORT (24680), enemy.gd (pollution creature), enemy.CREATURES (kind -> creature folder), enemy._ready(), enemy.STEP_SOUNDS (husk grind sfx), sheet.gd (Aseprite sheet -> SpriteFrames), Sheet.build() (+18 more)

### Community 5 - "CI Workflow Config"
Cohesion: 0.06
Nodes (36): if, runs-on, steps, timeout-minutes, cancel-in-progress, group, env, BUILD (+28 more)

### Community 6 - "Pages Workflow Config"
Cohesion: 0.06
Nodes (30): concurrency, cancel-in-progress, group, environment, runs-on, steps, timeout-minutes, env (+22 more)

### Community 14 - "Vision Pages & Commit Links"
Cohesion: 0.20
Nodes (10): Engineered Blight (area vision), Cleansing tiles, Blight Matriarch (elite), Great Spore Bloater (elite), Hedge Crawler, Spore Bloater, The Mother Strain (boss), Built in list sync (tools/site/build.py --sync) (+2 more)

### Community 13 - "Nuclear Winter design"
Cohesion: 0.19
Nodes (10): Nuclear Winter (area vision), Roster.POLLUTION, Class matchup multipliers, Blight Moth, Ash Revenant (elite), Fallout Hulk, Frost Wraith, Geiger Choir (elite) (+2 more)

### Community 15 - "Chemical Sludge design"
Cohesion: 0.33
Nodes (7): Chemical Sludge (area vision), Drum Slinger, Leaking vats and drums, Sludgeling, Spill Colossus (elite), The Reservoir (boss), Vat Tender (elite)

### Community 11 - "Roster Data & Characters"
Cohesion: 0.22
Nodes (15): Mycelia (vision page), Solenne (vision page), Look.set_choice, Roster (roster.gd), Roster.ABILITIES, Roster.AIMED_SHAPES / AUTO_AIM_SLACK, Roster.CLASSES, Roster.default_choice() (+7 more)

### Community 0 - "HUD & Guidance"
Cohesion: 0.06
Nodes (74): Arrows (edge guidance), Arrows._draw(), Minimap (HUD class), Minimap._draw(), Minimap.refresh(), hud.on_cleared(), hud._process(), hud._ready() (+66 more)

### Community 10 - "Platforms & Steam"
Cohesion: 0.12
Nodes (15): CI/CD build.yml and dev releases, Steam Deck Verified criteria checklist, To do: macOS builds (signing + notarization), Open source and free on Steam pattern, Platform targets (Windows, Linux, macOS todo, Deck, Web), Retro 2026-11-29: prototype session, Map reachability flood-fill fix, tools/screenshot.py frame capture (+7 more)

### Community 12 - "Design Pillars"
Cohesion: 0.15
Nodes (9): Joint attacks (JOINTS), Pitch: spirits of nature restoring a post-apocalyptic Earth, Planned classes: Fauna, Tide, Seasons, Evolution, Pollinator, Lichen, Prototype status and next steps, Rebirth Grove, The run (session loop), Seed Vault event site with elite guardian, Seeds meta currency and first clears (+1 more)

### Community 3 - "Game Autoload & Netcode"
Cohesion: 0.09
Nodes (45): Game autoload (game.gd), Game.award(), Game.bind(), Game.col(), Game.drop(), Game.host(), Game.is_online(), Game.join() (+37 more)

### Community 9 - "E2E UI Tests & Auto-aim"
Cohesion: 0.25
Nodes (18): E2E UI tests (e2e.gd), e2e._aim_check, e2e._audit, e2e._check, e2e._collect, e2e.DEVICES, e2e._drawn_rect, e2e._event (+10 more)

## Ambiguous Edges - Review These
- `Seed Vault event site with elite guardian` → `The Mother Strain (boss)`  [AMBIGUOUS]
  docs/vision/areas/blight.md · relation: conceptually_related_to

## Knowledge Gaps
- **37 isolated node(s):** `Ravenswatch-style edge-arrow guidance`, `To do: macOS builds (signing + notarization)`, `Platform targets (Windows, Linux, macOS todo, Deck, Web)`, `Map reachability flood-fill fix`, `tools/screenshot.py frame capture` (+32 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 149 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **10 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `export_data._init` connect `Roster Data & Characters` to `Nuclear Winter design`?**
  _High betweenness centrality (0.234) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `Design doc` (e.g. with `Mycelia (vision page)` and `Solenne (vision page)`) actually correct?**
  _`Design doc` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `Ravenswatch-style edge-arrow guidance`, `To do: macOS builds (signing + notarization)`, `Platform targets (Windows, Linux, macOS todo, Deck, Web)` to the rest of the system?**
  _37 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Art Pipeline (Forge cleanup & quantize)` be split into smaller, more focused modules?**
  _Cohesion score 0.07259615384615385 - nodes in this community are weakly interconnected._
- **Why does `export_data.gd (roster to JSON for site)` connect `Roster Data & Characters` to `Site Generator (Python)`?**
  _High betweenness centrality (0.222) - this node is a cross-community bridge._
- **Should `Sprite Drawing & Pose Skeletons` be split into smaller, more focused modules?**
  _Cohesion score 0.12433862433862433 - nodes in this community are weakly interconnected._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `Seed Vault event site with elite guardian` and `The Mother Strain (boss)`?**
  _Edge tagged AMBIGUOUS (relation: conceptually_related_to) - confidence is low._