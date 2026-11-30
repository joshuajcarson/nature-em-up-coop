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

Add a trailer to the commit message, one line per kind of element touched:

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
