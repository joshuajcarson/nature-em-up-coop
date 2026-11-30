---
id: barren
kind: area
status: partial
tagline: The war was fought over the last good fields. Its machines are still on guard.
threat: Stationary war machines with telegraphed, heavy strikes
---
# Dust Wasteland

## The threat: the machines that stayed

The last wars were fought over farmland, and the armies left their equipment where it stood. Dug-in
emplacements still guard the dead fields. They **cannot move**, but they still fire, and when they hit,
they hit hard.

- **Every attack is telegraphed.** Before a machine fires, its target area lights up on the ground and
  fills in as the shot charges. Step out before it fills and you take nothing. Stay in and it takes a big
  bite out of your health.
- **Reading the ground is the skill.** The dust storms and creatures are the noise; the warning markers
  are the signal. A player who reads them well takes almost no damage here.
- **They can be beaten.** A machine has armour and health. Restoring the soil around its base makes it
  sink into the new earth and go quiet, so cleansing is also how you disarm the field.

## The machines (planned)

| Machine | Telegraph on the ground | What it does |
|---|---|---|
| Mortar pit | A circle at where you're standing now | Lobs a shell that lands a moment later |
| Sweep gun | A long line that rotates slowly | A beam along the line when it fills |
| Flame tractor | A cone in front of it | A short, wide burst of fire |
| Mine row | Faint dots revealed when you get close | Each mine bursts a moment after you step near |

## Obstacles

- **Dust storms** roll across the site and hide the ground; telegraphs still glow through them.
- **Fence lines and furrows** channel movement, so the machines' firing lanes matter.
- **Wrecked vehicles** give cover from sweep guns.

## Creatures

- **Dust Husks** (built) shamble toward you, and their job is to herd you into firing lanes.

## How to survive

Treat every lit-up patch as a wall that hasn't arrived yet. Dash through, not into. In co-op, one player
can draw a mortar's attention while the other cleanses around its base to sink it.

## Tuning knobs (for when it's built)

Telegraph duration per machine, damage per hit, machine health and armour, how much cleansed ground sinks
a machine, and how many machines a site gets.

## Built in

<!-- built-in:start -->
- [`51a9ff4`](https://github.com/joshuajcarson/nature-em-up-coop/commit/51a9ff43c80cb2350144f239d2af171d62c72303) Godot 4 co-op prototype: procedural area, two nature classes, online co-op, Forge art pipeline
- [`42b2a09`](https://github.com/joshuajcarson/nature-em-up-coop/commit/42b2a09fce24fcc588c25d387a1528d58bb60c78) Area vision: a signature threat for each area type, with pages on the site
<!-- built-in:end -->
