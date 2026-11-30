---
id: frost
kind: area
status: partial
tagline: The bombs are long gone. The radiation never left.
threat: Radiation everywhere except shifting safe zones
---
# Nuclear Winter

## The threat: radiation

The whole site is hot. Outside a **safe zone** you take a steady trickle of radiation damage, all the
time. Safe zones are pockets the fallout never settled into: the lee of a collapsed bunker, a patch of
clean snow under an overpass, the inside of a lead-lined shelter.

- **Safe zones move.** Each one lasts a while, then flickers and goes dark.
- **There is always somewhere to go.** A new safe zone appears, clearly marked, *before* the current one
  expires. The overlap is the rule that keeps this fair: you are never left with nowhere to stand, only
  with a decision about when to run and which way.
- **Cleansed ground is safe ground.** Every tile you restore stops irradiating. Early on you hop between
  zones; by the end you have carved your own safe territory out of the site. Progress is visible and felt.

## Obstacles

- **Ash drifts** slow you down, which matters when you're sprinting between zones.
- **Collapsed bunkers** block movement but often shelter the next safe zone.
- **Geiger hot spots:** small patches that tick much harder than the background; the minimap shows them.

## Creatures

- **Frost Wraiths** (built) drift through radiation untouched. Their job in this design is pressure:
  they push into your safe zone and force a choice between fighting in shelter and fleeing into the open.
- **Planned elite, "Fallout Hulk":** slow and armoured, it carries a radiation aura that shrinks any safe
  zone it walks into.

## How to survive

Watch the marker for the next zone and leave a little early. Cleanse toward the next zone rather than
away from it, so the path becomes safe behind you. In co-op, one player holds the zone while the other
clears the way to the next.

## Tuning knobs (for when it's built)

Radiation damage per second, safe-zone lifetime, overlap warning time, zone radius, how many zones exist
at once, and whether cleansed tiles count as safe immediately or after a short delay.

## Built in

<!-- built-in:start -->
- [`51a9ff4`](https://github.com/joshuajcarson/nature-em-up-coop/commit/51a9ff43c80cb2350144f239d2af171d62c72303) Godot 4 co-op prototype: procedural area, two nature classes, online co-op, Forge art pipeline
- [`42b2a09`](https://github.com/joshuajcarson/nature-em-up-coop/commit/42b2a09fce24fcc588c25d387a1528d58bb60c78) Area vision: a signature threat for each area type, with pages on the site
<!-- built-in:end -->
