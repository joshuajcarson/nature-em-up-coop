---
id: toxic
kind: area
status: partial
tagline: The tanks are still leaking.
threat: Leaking sources that re-pollute cleansed ground
---
# Chemical Sludge

## The threat: it comes back

The lowlands are soaked in agro-chemicals and old nerve-agent stockpiles, and the containers that held
them are still leaking. Rusted drums and cracked vats sit in the middle of the sludge, and every few
seconds each one **pushes the spill back out** over nearby ground, including ground you just cleaned.

- **Cap the sources first.** A leaking drum or vat can be destroyed. Until it is, the sludge around it
  regrows, so cleansing near a live source is bailing out a boat with a hole in it.
- **Standing in sludge hurts.** Each second in it adds a stack of poison that slowly drains health and
  slows you a little; stepping onto clean ground lets the stacks fade.
- **The decision is the fun:** rush the source through the sludge and take the poison, or cleanse a safe
  path to it first and let it keep leaking a while longer.

## Obstacles

- **Leaking drums** (small, quick to break) and **vats** (big, armoured, leak in a wide ring).
- **Chemical barrels** that burst when hit, splashing sludge but also hurting creatures nearby. Useful if
  you set them off on purpose.
- **Fume vents** that puff a short-lived cloud on a steady rhythm.

## Creatures

- **Sludgelings** (built) crawl out of the spill. **Planned:** they split into two smaller ones the first
  time they die, so fighting them in the sludge snowballs.

## How to survive

Find the drums before you clean anything. Cleanse a path, break the source, then sweep the area once.
In co-op, one player breaks sources while the other keeps the path open.

## Tuning knobs (for when it's built)

Leak rate and radius per source, source health, poison per second and stack cap, the slow, barrel splash
radius, and how many sources a site gets.

## Built in

<!-- built-in:start -->
- [`51a9ff4`](https://github.com/joshuajcarson/nature-em-up-coop/commit/51a9ff43c80cb2350144f239d2af171d62c72303) Godot 4 co-op prototype: procedural area, two nature classes, online co-op, Forge art pipeline
- [`42b2a09`](https://github.com/joshuajcarson/nature-em-up-coop/commit/42b2a09fce24fcc588c25d387a1528d58bb60c78) Area vision: a signature threat for each area type, with pages on the site
<!-- built-in:end -->
