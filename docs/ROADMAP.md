# Roadmap

The direction, in order. Themes only: actionable tasks are GitHub issues
(`gh issue list --label ready`), each tagged with its theme label. Numbers stay in
`scripts/roster.gd`, designs in `docs/DESIGN.md` and `docs/vision/`.

Update this file when a theme starts, finishes, or changes order (a one-line edit in the PR that does it).

## Now

1. **Run length** (`theme:run-length`): maps of 5–15 min, sessions of several maps for 15–45 min.
   Map first, then the session, in this order:
   1. Bigger maps with 6–12 sites, at least one of each pollution type; half of them (rounded up) wake the Rebirth Grove.
   2. Out-of-bounds regions: maps stop being squares.
   3. Site goals: every area has a default goal and a special mission (`docs/vision/areas/`), at least one special
      per map, so a site is more than "kill everything". In: Cap the Leaks, Spill Colossus (Chemical Sludge's boss special), Great Spore Bloater (Engineered Blight's), King of the Hill (Nuclear Winter's special,
      replacing the planned king-of-the-hill site), 5% elites. The other goals are issues; the specials replace the boss site.
   4. Map clock: cleansing a site adds time, a special site more; at zero the map ends with what you cleansed (still a win).
   5. Multi-map session: the Rebirth Grove leads to the next map, score carries over.
   6. Tune with `tools/sweep.sh` to 5–15 min per map and 15–45 min per session.
2. **Signature threats** (`theme:threats`): every area gets the threat from `docs/vision/README.md`
   that warns before it hurts and that cleansing weakens. Dust Wasteland's Mortar Pit is in; Nuclear Winter
   safe zones, Chemical Sludge leaking sources and Engineered Blight spore gusts are next.

## Next

3. **Juice** (`theme:juice`): hit-stop, screen shake, cleanse particles, SFX, SNES-style chiptune.
4. **Loadout depth** (`theme:loadout`): 3–4 slots (basic, skill, passive, movement), unlocked with Seeds.
5. **Events** (`theme:events`): 3–4 event kinds (escort a seed carrier, defend a sapling, timed purge).
6. **Third class** (`theme:classes`): tests pair-joint combinatorics. Candidates in `docs/DESIGN.md`.

## Later

7. **Meta progression** (`theme:meta`): area tiers, score-multiplier modifiers, special areas.
8. **New area types** (`theme:areas`): Acid Rain, Drowned Coast, Wildfire Scar, Plastic Tide.
9. **Platforms** (`theme:platforms`): Steam lobbies and invites (GodotSteam); macOS signed builds (`docs/PLATFORMS.md`).

## Done

- Prototype loop: procedural area, 2 classes with loadout options, co-op 1–4, joint attacks, Rebirth Grove win, Seeds.
- Creatures wind up and strike, each with a move of its own (PR #14).
