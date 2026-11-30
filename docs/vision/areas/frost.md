---
id: frost
kind: area
status: partial
tagline: The bombs are long gone. The radiation never left.
threat: Radiation everywhere except shifting safe zones
palette: night_blue, ash, frost, ice, white, rad_teal, pale_sun
---
# Nuclear Winter

## Look and feel

Frozen uplands under a low, ash-grey sky. **Ash falls like snow** and never stops, drifting across the
screen in slow diagonals. The ground is pale frost and dirty ice, broken by collapsed bunkers and
power pylons bent like grass. Radiation shows as a faint **teal shimmer** in the air. Safe zones are
the only warm things on the map: pools of **pale sunlight** with a soft glow at the edge.

- **Telegraph language:** a **teal shimmer that thickens** where radiation is about to spike, with a
  rising Geiger crackle. A new safe zone announces itself with a sunbeam breaking through the ash.
- **Sound:** wind, a distant creak of metal, and a Geiger counter whose clicks speed up the longer you
  stay outside a safe zone. It doubles as an audio warning.

## The threat: radiation

The whole site is hot. Outside a **safe zone** you take a steady trickle of radiation damage.

- **Safe zones move.** Each one lasts a while, then flickers and goes dark.
- **There is always somewhere to go.** A new safe zone appears, clearly marked, *before* the current
  one expires. You are never left with nowhere to stand, only with a decision about when to run.
- **Cleansed ground is safe ground.** Every tile you restore stops irradiating, so by the end you have
  carved your own safe territory out of the site.

## Enemies

### Frost Wraith

![Frost Wraith](sprite:frostwraith)

**Role:** the chaser. **Look:** a pale, hooded wisp of frozen breath with dark eyes. **Pattern:** drifts
straight through radiation unharmed and **pushes into your safe zone**, so you choose between fighting
in shelter and fleeing into the open. **Counter:** fight it inside the zone, or lure it out and lose it.
**Built (before safe zones):** it drifts through walls, frosts white as it winds up, and its touch **chills** you
(slowed, tinted ice), so outrunning it isn't an option: you turn and fight.

### Rad Ticks

![Rad Ticks](sprite:rad_tick)

**Role:** the swarm. **Look:** fingernail-sized teal bugs that glow brighter just before they jump.
**Pattern:** they come in clutches of five or six, **leap onto you and latch on**, and each one adds
radiation even inside a safe zone. **Counter:** dash to shake them off, then sweep them with an area attack.
**Built:** a clutch of five per site. A tick glows pale, leaps a short line, and latches on, hurting you every second; a dash outruns its grip and shakes it off.

### Fallout Hulk

![Fallout Hulk](sprite:fallout_hulk)

**Role:** the zone breaker. **Look:** a hulking figure in ash-caked armour with a glowing teal core in
its chest. **Pattern:** slow and heavily armoured, it carries a **visible radiation aura** that shrinks
any safe zone it walks into. It telegraphs a ground stomp with a widening teal ring. **Counter:** meet it
before it reaches your zone, or move to the next zone early and make it walk.
**Built (before safe zones):** it plods toward you and stomps: its armour flushes teal while a teal ring widens around it, then the stomp lands and shoves you away. No aura yet.

## Goals

**Default: Shelter Run.** Beacons light up one after another; cleanse each beacon's patch before it
goes dark. A first taste of the moving safe zones. **Built:** once you're in the site, beacons ringed
halfway out light one at a time; lighting one drops fallout back on its patch, and a teal arc drains while you
cleanse it. A beacon that goes dark relights later in the cycle; the site is done when every beacon was cleansed in
time. When the moving safe zones (the signature threat) arrive, they should reuse these beacons rather than add a second marker.

**Special: King of the Hill.** A beacon at the site's heart. Standing in it fills its timer, leaving
drains it, and while it's held Frost Wraiths pour in from the dark. Hold it to the end.
**Built:** a pale ring marks the beacon and a teal arc fills as it's held; waves come from outside
the ring while anyone stands in it.

## Obstacles

- **Ash drifts** slow you down, which matters when you're sprinting between zones.
- **Collapsed bunkers** block movement but often shelter the next safe zone.
- **Geiger hot spots:** small patches that tick much harder than the background.

## How to survive

Watch for the next sunbeam and leave a little early. Cleanse toward the next zone so the path becomes
safe behind you. Shake off Rad Ticks the moment they land, and keep the Hulk out of your shelter.

## Future: elites and bosses

Concepts for later, not part of the current three-enemy lineup.

- **Elite, Geiger Choir:** three Frost Wraiths circling a floating core, pulsing radiation in rhythm.
  The pulses are predictable; kill one wraith and the rhythm breaks into something harder to read.
- **Elite, Ash Revenant:** blinks from safe zone to safe zone, planting fallout that poisons each one it
  visits. Chase it or lose your shelters one by one.
- **Boss, The Reactor Heart:** a melted-down core in a crater. Safe zones rotate around it like the
  hands of a clock, and it vents radiation in spiral telegraphs. Cleanse the coolant channels around the
  crater to cool it and open its shell.

## Tuning knobs (for when it's built)

Radiation damage per second, safe-zone lifetime, overlap warning time, zone radius and count; Rad Tick
clutch size, leap range and radiation per tick; Hulk aura radius, zone-shrink rate and stomp warning.

## Built in

<!-- built-in:start -->
- [`51a9ff4`](https://github.com/joshuajcarson/nature-em-up-coop/commit/51a9ff43c80cb2350144f239d2af171d62c72303) Godot 4 co-op prototype: procedural area, two nature classes, online co-op, Forge art pipeline
- [`42b2a09`](https://github.com/joshuajcarson/nature-em-up-coop/commit/42b2a09fce24fcc588c25d387a1528d58bb60c78) Area vision: a signature threat for each area type, with pages on the site
- [`68f9b8c`](https://github.com/joshuajcarson/nature-em-up-coop/commit/68f9b8c886956c4222e94f692080dcd5454d6728) Area vision: three enemies per area, look and feel, future elites and bosses, concept sprites
- [`1de2a54`](https://github.com/joshuajcarson/nature-em-up-coop/commit/1de2a54fe6c177c0208e453432d51b0895991b90) art: Sludgeling, Blight Moth and Frost Wraith walk in four directions in game
- [`64834f2`](https://github.com/joshuajcarson/nature-em-up-coop/commit/64834f2f3529ec3c6f20fe0619fc60866fbeca9d) Creatures wind up, strike and each have a move of their own; Mortar Pit joins the Wasteland
- [`51c2a37`](https://github.com/joshuajcarson/nature-em-up-coop/commit/51c2a379c74635c862130e764503a172a5ff7e10) feat: nine planned enemies drawn and spawning, three or more per area
- [`aeb177a`](https://github.com/joshuajcarson/nature-em-up-coop/commit/aeb177a8891df3267b7c8f9957747cec58767c5f) feat: every site has its area's goal, a special mission per map, 5% elites
- [`a9c77d3`](https://github.com/joshuajcarson/nature-em-up-coop/commit/a9c77d3c89a9dbabb33094da5e2b1fbeeb5fe6de) feat: Burn the Nests and Shelter Run area goals
<!-- built-in:end -->
