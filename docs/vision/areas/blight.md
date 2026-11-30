---
id: blight
kind: area
status: partial
tagline: It was made to kill crops. It never learned to stop.
threat: Wind-borne spores that infect you and make you spread the blight
palette: deep_purple, leaf_dark, blight, pink, mauve, fungus_purple
---
# Engineered Blight

## Look and feel

Fields of wilted, bruise-coloured crops under a dim violet dusk. Everything the blight touches turns
**magenta and limp**: stalks bent double, leaves spotted pink. **Spore gusts** streak across the map as
drifting pink motes, and the grass bends in the wind's direction a moment before each gust. Thorn
hedges in dark green and purple wall off old field boundaries. Cleansed ground springs back bright
green, with a scatter of flowers.

- **Telegraph language:** **drifting pink particles** that show the next gust's direction and width a few
  seconds early. Things about to burst or harden (bloaters, fresh hedges) **pulse pink** first.
- **Sound:** rustling, a soft rhythmic "breathing" of the spore pods, and wind chimes that ring before a gust.

## The threat: infection on the wind

The blight is a bioweapon built to wipe out harvests. The wind carries its spores in **visible gusts**
that sweep the site in one direction, then change.

- **Getting caught builds infection.** Fully infected, you become a **carrier**: your attacks cleanse
  less, and you leave blighted ground behind you as you walk until you're cured.
- **Fresh growth cures you.** Standing on restored ground drains the meter, and so does a partner's
  skill landing on you.

## Enemies

### Blight Moth

![Blight Moth](sprite:blightmoth)

**Role:** the swarm. **Look:** crimson moths with spotted wings. **Pattern:** they **ride the gusts**,
fast with the wind and slow against it, so the wind decides when a swarm reaches you. **Counter:** fight
with the wind at your back, where they crawl toward you.
**Built (before the wind):** they come in packs and **swoop**: a moth stops, pulses pink, then dashes in a straight
line and overshoots. Sidestep the line when it pulses.

### Spore Bloater

![Spore Bloater](sprite:spore_bloater)

**Role:** the walking bomb. **Look:** a fat, spotted pink pod on stubby legs. **Pattern:** it waddles
toward you and, when killed, **bursts into an infection cloud**. It swells and pulses pink just before
it pops. **Counter:** kill it from range, or while you're standing on fresh growth so the cloud can't
take hold.
**Built:** two waddle around every site. Close to you it swells pink while a pink ring widens around it, then pops; killing it sets off the same ring a moment later. Fresh growth doesn't stop the cloud yet.

### Hedge Crawler

![Hedge Crawler](sprite:hedge_crawler)

**Role:** the wall builder. **Look:** a creeping thorn bush with pink barbs. **Pattern:** as it crawls
it **grows thorn hedges behind it**, sealing paths and cutting you off from your fresh growth. New hedge
glows pink for a moment before it hardens. **Counter:** kill it before it closes a route, and cut back
through soft hedge while it is still glowing.
**Built:** it grows thorn hedge on cleansed ground of its own site behind it; the hedge blocks movement and withers after a few seconds. You can't cut through it yet.

## Goals

**Default: Burn the Nests.** Moth nests keep spawning swooping packs, fast enough that you can't
clear the swarm first. Choose between fighting what's on you and breaking the nests that make more.
**Built:** a ring of Moth Nests (blight cocoons on dead stumps) hatches a Blight Moth pack every few seconds
while anyone is near, up to a cap per site. The site is done when every nest is broken; moths still flying go with it.

**Special: Great Spore Bloater.** A bloater three times the size that splits into normal bloaters
when it dies, each bursting into an infection cloud. Herd it onto fresh growth before you pop it.

**Built:** a Spore Bloater three times the size waits at the heart of the site and slams out a wide
pink spore ring when you get close. Kill it and it splits into a ring of Spore Bloaters that burst one
after another, a chain reaction; get clear or dash through the gaps between the clouds. The site is
done when it and every bloater in it are gone.

## Obstacles

- **Spore pods** burst into a small cloud when touched or hit.
- **Windbreaks:** ruined silos and tree stumps that block gusts. Standing in their shadow is safe.

## How to survive

Restore a patch of fresh ground early as your cure point. Watch the drifting motes, fight with your back
to a windbreak, pop bloaters from range, and never let a Hedge Crawler wall you away from your cure point.

## Future: elites and bosses

Concepts for later, not part of the current three-enemy lineup.

- **Elite, Great Spore Bloater:** a bloater three times the size. Killing it **splits it into normal
  Spore Bloaters**, which each burst into infection clouds when killed, so careless play sets off a
  chain reaction. Herd it onto fresh growth before you pop it.
- **Elite, Blight Matriarch:** a moth queen that **turns the wind** with each wingbeat and releases a new
  swarm on every gust.
- **Boss, The Mother Strain:** a giant engineered flower rooted in the old seed bank. It grows hedge mazes
  across the arena, sends infection waves out on the wind, and only opens its petals to expose its core
  when it is surrounded by fresh growth.

## Tuning knobs (for when it's built)

Gust frequency, width, speed and warning time; infection fill and drain rates and carrier penalties;
bloater cloud radius and swell warning; hedge growth rate, soft time and regrowth; Great Bloater split count.

## Built in

<!-- built-in:start -->
- [`51a9ff4`](https://github.com/joshuajcarson/nature-em-up-coop/commit/51a9ff43c80cb2350144f239d2af171d62c72303) Godot 4 co-op prototype: procedural area, two nature classes, online co-op, Forge art pipeline
- [`42b2a09`](https://github.com/joshuajcarson/nature-em-up-coop/commit/42b2a09fce24fcc588c25d387a1528d58bb60c78) Area vision: a signature threat for each area type, with pages on the site
- [`68f9b8c`](https://github.com/joshuajcarson/nature-em-up-coop/commit/68f9b8c886956c4222e94f692080dcd5454d6728) Area vision: three enemies per area, look and feel, future elites and bosses, concept sprites
- [`1de2a54`](https://github.com/joshuajcarson/nature-em-up-coop/commit/1de2a54fe6c177c0208e453432d51b0895991b90) art: Sludgeling, Blight Moth and Frost Wraith walk in four directions in game
- [`64834f2`](https://github.com/joshuajcarson/nature-em-up-coop/commit/64834f2f3529ec3c6f20fe0619fc60866fbeca9d) Creatures wind up, strike and each have a move of their own; Mortar Pit joins the Wasteland
- [`51c2a37`](https://github.com/joshuajcarson/nature-em-up-coop/commit/51c2a379c74635c862130e764503a172a5ff7e10) feat: nine planned enemies drawn and spawning, three or more per area
- [`f725326`](https://github.com/joshuajcarson/nature-em-up-coop/commit/f725326ea425a47ca1e825b4417a74e62eaf638b) feat: Great Spore Bloater, Engineered Blight's boss special
- [`a9c77d3`](https://github.com/joshuajcarson/nature-em-up-coop/commit/a9c77d3c89a9dbabb33094da5e2b1fbeeb5fe6de) feat: Burn the Nests and Shelter Run area goals
<!-- built-in:end -->
