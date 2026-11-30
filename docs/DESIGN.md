# Design

## Pitch

Something terrible happened in Earth's past. Not one apocalypse but all of them: nuclear winter,
runaway climate change, engineered blights, chemical warfare, farmland stripped to dust. Life is
coming back, and you're the spirits of nature preparing the ground for it.

A co-op action roguelite with late-NES / early-SNES looks (16-bit palette, small chunky front-facing sprites, ring-menu-era
charm). **Every run is meant to end in a win.** Progress isn't about surviving; it's about restoring
harder places, more completely, with higher scores.

## Pillars

1. **Always a win, never a grind wall.** A run (15–45 min target) restores one area. Meta progression lets you win *harder*: later stages, nastier pollution, special areas.
2. **Easy to play, deep to master.** Move, attack, one skill, one charged special, dash. Every aimed attack auto-aims. Score-chasing adds the depth: route choice, combos, class matchups, joint attacks.
3. **Co-op first.** Every pair of classes has a joint attack. Classes cover each other's weaknesses.
4. **Choose where to go.** The map shows sites and events (Ravenswatch-style). Sites that suit your class score more.

## The run (session)

1. **Loadout:** pick a class and the powers it brings (basic attack variant now; more slots later).
2. **The area:** a procedural map of polluted sites, each one pollution type with matching creatures. One event site (Seed Vault + elite guardian).
3. **Cleansing:** abilities cleanse tiles (dead ground becomes grass and flowers) and hurt creatures. Hits chain combos (score multiplier up to x4).
4. **Class matchup:** each class is strong (x1.5–x2) or weak (x0.5) against pollution types, for cleansing, damage and score.
5. **Specials and joint attacks:** your hits charge a Special. Solo, it fires your chosen special. In co-op, if a partner is also charged, pressing waits briefly (`SPECIAL_SYNC_WINDOW`); both pressing together fires the pair's joint attack around each of them.
   Every loadout choice leaves a mild mark on the character: basic tints the sprite, skill adds an orbiting mote, special colours the ground ring (which pulses when charged).
6. **Finish:** cleanse N sites to wake the Rebirth Grove. Gather there to end the run. Ending later with more sites means more score.
7. **Rewards:** score becomes Seeds (meta currency). First clear of each pollution type per class gives a bonus.

## Classes

| Class | Theme | Strong | Weak | Basic (pick 1) | Skill (pick 1) | Special (pick 1) |
|---|---|---|---|---|---|---|
| Mycelia | Fungus, decomposition | Chemical Sludge x2, Dust Wasteland x1.5 | Nuclear Winter x0.5 | Spore Burst (ring) / Hyphae Lash (line) | Mycelium Bloom (zone) / Decay Wave (cone) | Great Decomposer (burst) / Spore Storm (zone) |
| Solenne | Sunlight | Nuclear Winter x2, Engineered Blight x1.5 | Chemical Sludge x0.5 | Sunbeam (bolt) / Solar Flare (cone) | Dawn Pulse (burst) / Solar Zenith (beam) | Supernova (burst) / Sunspear (beam) |

Planned: Fauna (animals, pack summons), Tide (water, pushes and spreads), Seasons (stance-switching),
Evolution (adapts to the last pollution touched), Pollinator, Lichen (slow, unkillable tank).

Joint attacks (in `scripts/roster.gd` `JOINTS`): Mycelia+Solenne = **Verdant Eclipse**,
same-class pairs = Fairy Ring / Twin Suns, any unlisted pair = Shared Renewal.

## Pollution types

| Type | Apocalypse | Creature | Signature threat (planned, see `docs/vision/areas/`) |
|---|---|---|---|
| Chemical Sludge | Agro-chemical and nerve-agent spills | Sludgeling | Leaking sources re-pollute cleansed ground |
| Engineered Blight | Crop-killing bioweapon spores | Blight Moth | Spore gusts infect you; infected players spread blight |
| Nuclear Winter | Ash-choked skies, frozen uplands | Frost Wraith | Radiation outside moving safe zones (always overlapping) |
| Dust Wasteland | Heat, monoculture, soil loss | Dust Husk | Stationary war machines with telegraphed heavy strikes |

Planned: Acid rain, Drowned coasts, Wildfire scars, Plastic tides (themes in `docs/vision/README.md`).

## Meta progression

- **Seeds** (score / 100, plus first-clear bonuses). Will buy loadout options, new classes, and area tiers.
- **First clears** per class per area type. Unlock special areas and cosmetics.
- Planned: area tiers (World 1–N), modifiers that raise score multipliers (Ravenswatch/Hades heat-style), special areas opened by top scores.

## Prototype status (what's in, what's next)

In: one procedural area (6 sites, 4 pollution types), 2 classes, each with 2 options per loadout slot (basic, skill, special), auto-aim, dash, combos,
class matchups, event site with elite, Rebirth Grove win, 1–4 player online co-op (host-authoritative),
joint attacks, minimap and edge arrows, results screen, Seeds and first clears saved locally, bots for automated tests.

Next, in order of what tests the concept most:
1. **Run length:** bot runs finish in ~1 min of game time. Bigger maps, more and harder sites, a mid-run escalation (pollution spreads back over time) and a boss site to reach 15–45 min.
2. **Juice:** hit-stop, screen shake, cleanse particles, SFX and music (SNES-style chiptune).
3. **Loadout depth:** 3–4 slots (basic, skill, passive, movement), unlocked with Seeds.
4. **Events:** 3–4 event kinds on the map (escort a seed carrier, defend a sapling, timed purge).
5. **Third class** to test pair-joint combinatorics.
6. **Steam layer:** GodotSteam lobbies and invites.
7. **macOS playtest builds:** needs Apple signing and notarization; see docs/PLATFORMS.md "To do: macOS builds".
