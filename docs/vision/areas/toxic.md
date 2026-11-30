---
id: toxic
kind: area
status: partial
tagline: The tanks are still leaking.
threat: Leaking sources that re-pollute cleansed ground
palette: soil_dark, grey_dark, sludge, toxic, lime, orange
---
# Chemical Sludge

## Look and feel

Low, wet ground under a sickly yellow-green haze. Black-brown mud is streaked with **sludge** that
glistens and bubbles; fumes curl up from it in slow wisps. Rusted drums and vats lean at angles, their
**orange hazard stripes** the only bright colour that isn't poison. Cleansed ground here comes back as
dark, rich soil first, then moss, as if the land is relieved.

- **Telegraph language:** a **bubbling green ring** that fills from the edge inward, with a wet gurgle.
  Anything sludge-based warns this way, so players learn one shape for "a splash is coming".
- **Sound:** slow, viscous drips, a low drone, the occasional metallic groan of a vat.

## The threat: it comes back

The lowlands are soaked in agro-chemicals and old nerve-agent stockpiles, and the containers that held
them are still leaking. Every few seconds each leaking source **pushes the spill back out** over nearby
ground, including ground you just cleaned.

- **Cap the sources first.** Until a source is destroyed, the sludge around it regrows, so cleansing
  near a live source is bailing out a boat with a hole in it.
- **Standing in sludge hurts.** Each second in it adds a stack of poison that slowly drains health and
  slows you a little; stepping onto clean ground lets the stacks fade.

## Enemies

### Leaking vats and drums

![Leaking vat](sprite:leaking_vat)

**Role:** the source. **Look:** grey drums and squat vats with orange hazard bands, a green dribble
running down one side. **Pattern:** every few seconds a vat pulses: a bubbling ring shows the area
about to be re-polluted, then the sludge surges out. Drums are small and leak in a tight ring; vats are
armoured and leak wide. **Counter:** break drums on the way past; commit to vats as a team.
**Built (vats only, no drums yet):** one vat stands at every site. It boils bubbles out of its lid while a green circle fills around its base, then the surge hurts and turns cleansed ground in the circle back to sludge.

### Sludgeling

![Sludgeling](sprite:sludgeling)

**Role:** the slow crawler. **Look:** a squat, glossy blob of sludge with two white eyes. **Pattern:**
it crawls toward you and **drags a trail of sludge** over every tile it crosses, re-polluting ground
you've cleaned. Slow, but it never stops. **Counter:** kill it on clean ground, or pull it in a tight
loop so its trail stays small.
**Built:** its trail re-pollutes cleansed tiles of its own site as it crawls; it rises and glows lime before it splashes you.

### Drum Slinger

![Drum Slinger](sprite:drum_slinger)

**Role:** the slow artillery. **Look:** a bigger sludge creature carrying a dented drum overhead.
**Pattern:** it **lobs globs of sludge** at where you are standing: a bubbling ring marks the landing
spot about a second before it splashes and leaves a puddle. It also **drags a sludge trail** as it
walks. **Counter:** keep moving to make it miss, and close in; it is slow and weak up close.
**Built:** it trails sludge and lobs a glob at where you stand (a lime circle fills, then it splashes); the splash re-pollutes cleansed ground. It doesn't lead its throw yet.

## Goals

**Default: Cap the Leaks.** Break every vat and drum, then cleanse what's left. Sludgelings can be
left alive; the sources can't. Cleansing near a live source is wasted work, so the goal teaches the
threat.
**Built:** a site is done once its vats and Drum Slingers are gone and its ground is clean; stray
Sludgelings melt away. Drum Slingers **back away from you** and head for the clean ground of their
site to foul it again, so you have to chase them down.

**Special: Spill Colossus.** A boss fight, not just a bigger enemy: a giant sludgeling whose trail is
three tiles wide, slamming out rings of sludge with a gap you dash through. Kill it before it floods
the site.

![Spill Colossus](sprite:spill_colossus)

**Built:** it heaves across the site re-polluting a three-tile swath behind it. Get close and its whole
body glows lime while a sludge ring widens around it, open on one side; stand in the gap or outside
the ring when it lands, or take the hit and see the ground under the ring turn back to sludge. The site
is done when it dies.

## Obstacles

- **Chemical barrels** burst when hit, splashing sludge but also hurting creatures nearby.
- **Fume vents** puff a short-lived cloud on a steady rhythm.

## How to survive

Find the drums and vats before you clean anything. Cleanse a path, break the source, then sweep the
area once. Kill Sludgelings on clean ground, and never stand still near a Drum Slinger.

## Future: elites and bosses

Concepts for later, not part of the current three-enemy lineup.

- **Elite, Vat Tender:** hauls a cracked vat on its back and **re-opens drums you destroyed**, so it is
  always the first target.
- **Boss, The Reservoir:** a tank farm at the bottom of the lowlands. Its valves open in a telegraphed
  sequence, flooding lanes of the arena one after another, while drums bob in the tide. Cap its outflow
  pipes one by one to drain it.

## Tuning knobs (for when it's built)

Leak interval, radius and source health; poison per second, stack cap and slow; Sludgeling trail width;
Drum Slinger throw interval, warning time, splash radius and puddle lifetime; sources per site.

## Built in

<!-- built-in:start -->
- [`51a9ff4`](https://github.com/joshuajcarson/nature-em-up-coop/commit/51a9ff43c80cb2350144f239d2af171d62c72303) Godot 4 co-op prototype: procedural area, two nature classes, online co-op, Forge art pipeline
- [`42b2a09`](https://github.com/joshuajcarson/nature-em-up-coop/commit/42b2a09fce24fcc588c25d387a1528d58bb60c78) Area vision: a signature threat for each area type, with pages on the site
- [`68f9b8c`](https://github.com/joshuajcarson/nature-em-up-coop/commit/68f9b8c886956c4222e94f692080dcd5454d6728) Area vision: three enemies per area, look and feel, future elites and bosses, concept sprites
- [`1de2a54`](https://github.com/joshuajcarson/nature-em-up-coop/commit/1de2a54fe6c177c0208e453432d51b0895991b90) art: Sludgeling, Blight Moth and Frost Wraith walk in four directions in game
- [`64834f2`](https://github.com/joshuajcarson/nature-em-up-coop/commit/64834f2f3529ec3c6f20fe0619fc60866fbeca9d) Creatures wind up, strike and each have a move of their own; Mortar Pit joins the Wasteland
- [`51c2a37`](https://github.com/joshuajcarson/nature-em-up-coop/commit/51c2a379c74635c862130e764503a172a5ff7e10) feat: nine planned enemies drawn and spawning, three or more per area
- [`aeb177a`](https://github.com/joshuajcarson/nature-em-up-coop/commit/aeb177a8891df3267b7c8f9957747cec58767c5f) feat: every site has its area's goal, a special mission per map, 5% elites
- [`01f5530`](https://github.com/joshuajcarson/nature-em-up-coop/commit/01f55305215233de03d2aedfb76db430d0669725) feat: Spill Colossus, Chemical Sludge's boss special
<!-- built-in:end -->
