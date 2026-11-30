# Roadmap

The direction, in order. Themes only: actionable tasks are GitHub issues
(`gh issue list --label ready`), each tagged with its theme label. Numbers stay in
`scripts/roster.gd`, designs in `docs/DESIGN.md` and `docs/vision/`.

Update this file when a theme starts, finishes, or changes order (a one-line edit in the PR that does it).

## Now

1. **Signature threats** (`theme:threats`): every area gets the threat from `docs/vision/README.md`
   that warns before it hurts and that cleansing weakens. Dust Wasteland's Mortar Pit is in; Nuclear Winter
   safe zones, Chemical Sludge leaking sources and Engineered Blight spore gusts are next.
2. **Run length** (`theme:run-length`): reach the 15–45 min target. Bigger maps, more and harder sites,
   pollution that spreads back mid-run, a boss site.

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
