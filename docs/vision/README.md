# Vision

What the game is meant to become, one page per element: characters now; levels, enemies,
secrets and more as they're designed. These pages are the source of the GitHub Pages site
(`tools/site/build.py`) and are read into the knowledge graph like any other doc.

## How a page works

- **Front matter** names the element: `id` (matches the game data, e.g. a class id in `scripts/roster.gd`),
  `kind` (`character`, later `level`, `enemy`, `secret`...) and `status` (`built`, `partial` or `planned`).
- **The prose** is the vision: lore, how it plays, its co-op role, and ideas marked *Planned*.
  Numbers and power lists are **not** written here; the site reads them from the game, so they can't drift.
- **Built in** lists the commits that implemented the element. Don't edit it by hand:
  `python tools/site/build.py --sync` rewrites it between the `built-in` markers.

## Linking commits to an element

Add a trailer to the commit message naming every element it touched:

```
Vision: characters/mycelia, characters/solenne
```

Git only reads trailers from the **last paragraph** of the message, so put it in the same block as
`Co-Authored-By:`, with no blank line between them.

`--sync` (and every site build) finds those commits with `git log` and lists them on the element's page,
linked to GitHub. Run `--sync` before the end-of-PR graphify update so the graph sees the new links.
Commits from before this convention were added to the lists once, by hand.

## Pages

- [Characters](characters/): [Mycelia](characters/mycelia.md), [Solenne](characters/solenne.md)
- [Areas](areas/): [Chemical Sludge](areas/toxic.md), [Engineered Blight](areas/blight.md),
  [Nuclear Winter](areas/frost.md), [Dust Wasteland](areas/barren.md)

## Areas share one rule: a signature threat

Every kind of area to revitalize has one threat that defines how it plays, on top of its creatures.
The threat is always **readable** (it warns before it hurts) and **answered by cleansing** (restored
ground weakens it), so restoring the land is also how you make it safe.

| Area | Signature threat | Cleansing answers it by |
|---|---|---|
| Nuclear Winter | Radiation everywhere except safe zones that move; a new zone always appears before the old one fades | Cleansed tiles stop irradiating |
| Dust Wasteland | Stationary war machines that telegraph heavy strikes on the ground | Restored soil sinks a machine and silences it |
| Chemical Sludge | Leaking drums and vats that push sludge back over cleansed ground | Destroy the sources, then cleansing sticks |
| Engineered Blight | Spore gusts on the wind that infect you and turn you into a carrier | Fresh growth cures infection |

## Every site has a goal

A site is not "kill everything". Each area has a **default goal** built from its threat and its
creatures, and a rarer **special mission** (a boss, an event or an odd rule) that every map has at
least once. The HUD names the goal while you stand in the site. Any creature can turn up as its
bigger **elite** version. Goals and their numbers live in `scripts/roster.gd` (`GOALS`, `GOAL_INFO`).
Run the game with `--showcase` for two sites of every area, one with each kind of goal.

Planned area types, same pattern:

- **Acid Rain:** storms roll in on a timer; get under cover (ruins, canopy you regrow) before they break.
- **Drowned Coast:** the tide rises and falls on a schedule, flooding low ground; restored dunes hold it back.
- **Wildfire Scar:** fire fronts spread across dry brush; burned-out ground is safe, and regrown wetland stops the spread.
- **Plastic Tide:** drifting debris fields push you around like currents; cleared water flows calm.
