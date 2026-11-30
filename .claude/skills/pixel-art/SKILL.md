---
name: pixel-art
description: Make or change any game art (characters, enemies, creatures, concept sprites, tiles, animations) as hand-authored, palette-locked ASCII pixel art. Use for every art request in this project; Forge is on hold until the maintainer says otherwise.
---

# Pixel art: the project's art method

Every sprite is ASCII drawn in a Python script, one character per pixel, mapped to the locked palette.
Deterministic, palette-safe by construction, fast to iterate, and one unified look. **Don't use Forge**
(`tools/forge.py`, `tools/art/forge_generate.py`) until the maintainer says otherwise.

## Where art lives

| What | Script | Output |
|---|---|---|
| Playable characters: four facings (right, mirrored for left; down; up), 4-frame walk and cast | `tools/art/pixel_character.py` (`CHARACTERS`) | `art/creatures/<class>/<tag>.png` + `.json` + `creature.json` |
| 2-frame 16x16 sprites (enemies, sprout), concept sprites, tiles | `tools/art/make_placeholder_art.py` (`SPRITES`, `CONCEPT_SPRITES`, `tiles()`) | `art/generated/`, `art/concept/` |

Palette letters are `KEY` in `make_placeholder_art.py` (`k` ink, `f` skin, `p`/`m` fungus purple/mauve, `y`/`Y` sun,
`w` white, `G` leaf, ...); `.` is transparent. Use only those letters; add none to `art/palette.json`.

## Drawing a character or creature

1. Add an entry to `CHARACTERS`: a 16x16 head-and-torso ASCII per facing (`side` faces right, `front`, `back`; the back
   view has no face), plus `sleeve`, `hand`, `leg` letters and two `glow` letters for the cast sparkle.
   Legs and arms are drawn per frame from `HIPS` and `SHOULDERS`, so animations stay on model.
2. `python tools/art/pixel_character.py`, then look at one zoomed contact sheet (scale 6, nearest neighbour) of all
   sheets rather than many single frames.
3. In game, `scripts/look.gd` loads `walk_*` / `cast_*` from `art/creatures/<CLASSES[c].sprite>/`; enemies with a
   creature folder are listed in `scripts/session/enemy.gd` `CREATURES`.
4. Preview with `python tools/lab.py` (Creature Lab) or `python tools/screenshot.py out.png -- --autotest --seed=3 --bot_seconds=600`.

## Rules

- Feet on the bottom row; a stopped character stands on frame 0, so frame 0 of a walk must read as standing.
- Keep the body centred in the frame so `flip_h` mirrors cleanly.
- `python tools/art/check_palette.py` must pass (`tools/check.sh` runs it); `tests/test_sheet.gd` checks every class
  has all six sheets.
- Commit the script change and its regenerated PNG/JSON together.
