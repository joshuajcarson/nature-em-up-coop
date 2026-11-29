# Design

## Pitch

Something terrible happened in Earth's past. Not one apocalypse but all of them: nuclear winter,
runaway climate change, engineered blights, chemical warfare, farmland stripped to dust. Life is
coming back, and you're the spirits of nature preparing the ground for it.

A co-op action roguelite with SNES-era looks (lush 16-bit palette, chunky sprites, ring-menu-era
charm). **Every run is meant to end in a win.** Progress isn't about surviving; it's about restoring
harder places, more completely, with higher scores.

## Pillars

1. **Always a win, never a grind wall.** A run (15–45 min target) restores one area. Meta progression lets you win *harder*: later stages, nastier pollution, special areas.
2. **Easy to play, deep to master.** Move, attack, one skill, dash. Score-chasing adds the depth: route choice, combos, class matchups, joint attacks.
3. **Co-op first.** Every pair of classes has a joint attack. Classes cover each other's weaknesses.
4. **Choose where to go.** The map shows sites and events (Ravenswatch-style). Sites that suit your class score more.

## The run (session)

1. **Loadout:** pick a class and the powers it brings (basic attack variant now; more slots later).
2. **The area:** a procedural map of polluted sites, each one pollution type with matching creatures. One event site (Seed Vault + elite guardian).
3. **Cleansing:** abilities cleanse tiles (dead ground becomes grass and flowers) and hurt creatures. Hits chain combos (score multiplier up to x4).
4. **Class matchup:** each class is strong (x1.5–x2) or weak (x0.5) against pollution types, for cleansing, damage and score.
5. **Joint attacks:** co-op combos fill a shared Harmony meter. When it's full, two players together trigger their pair's joint attack.
6. **Finish:** cleanse N sites to wake the Rebirth Grove. Gather there to end the run. Ending later with more sites means more score.
7. **Rewards:** score becomes Seeds (meta currency). First clear of each pollution type per class gives a bonus.

## Classes

| Class | Theme | Strong | Weak | Basics (loadout) | Skill |
|---|---|---|---|---|---|
| Mycelia | Fungus, decomposition | Chemical Sludge x2, Dust Wasteland x1.5 | Nuclear Winter x0.5 | Spore Burst (ring) / Hyphae Lash (line) | Mycelium Bloom (lingering zone) |
| Solenne | Sunlight | Nuclear Winter x2, Engineered Blight x1.5 | Chemical Sludge x0.5 | Sunbeam (bolt) / Solar Flare (cone) | Dawn Pulse (big burst) |

Planned: Fauna (animals, pack summons), Tide (water, pushes and spreads), Seasons (stance-switching),
Evolution (adapts to the last pollution touched), Pollinator, Lichen (slow, unkillable tank).

Joint attacks (in `scripts/roster.gd` `JOINTS`): Mycelia+Solenne = **Verdant Eclipse**,
same-class pairs = Fairy Ring / Twin Suns, any unlisted pair = Shared Renewal.

## Pollution types

| Type | Apocalypse | Creature |
|---|---|---|
| Chemical Sludge | Agro-chemical and nerve-agent spills | Sludgeling |
| Engineered Blight | Crop-killing bioweapon spores | Blight Moth |
| Nuclear Winter | Ash-choked skies, frozen uplands | Frost Wraith |
| Dust Wasteland | Heat, monoculture, soil loss | Dust Husk |

Planned: Radiation zones, Plastic tides, Acid rain, Drowned coasts, Wildfire scars.

## Meta progression

- **Seeds** (score / 100, plus first-clear bonuses). Will buy loadout options, new classes, and area tiers.
- **First clears** per class per area type. Unlock special areas and cosmetics.
- Planned: area tiers (World 1–N), modifiers that raise score multipliers (Ravenswatch/Hades heat-style), special areas opened by top scores.

## Prototype status (what's in, what's next)

In: one procedural area (6 sites, 4 pollution types), 2 classes × 2 basics + 1 skill each, dash, combos,
class matchups, event site with elite, Rebirth Grove win, 1–4 player online co-op (host-authoritative),
joint attacks, minimap and edge arrows, results screen, Seeds and first clears saved locally, bots for automated tests.

Next, in order of what tests the concept most:
1. **Run length:** bot runs finish in ~1 min of game time. Bigger maps, more and harder sites, a mid-run escalation (pollution spreads back over time) and a boss site to reach 15–45 min.
2. **Juice:** hit-stop, screen shake, cleanse particles, SFX and music (SNES-style chiptune).
3. **Loadout depth:** 3–4 slots (basic, skill, passive, movement), unlocked with Seeds.
4. **Events:** 3–4 event kinds on the map (escort a seed carrier, defend a sapling, timed purge).
5. **Third class** to test pair-joint combinatorics.
6. **Steam layer:** GodotSteam lobbies and invites.
