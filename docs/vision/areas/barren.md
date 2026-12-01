---
id: barren
kind: area
status: partial
tagline: The war was fought over the last good fields. Its machines are still on guard.
threat: Stationary war machines with telegraphed, heavy strikes
palette: sand, straw, soil, bark, grey, grey_dark, red
---
# Dust Wasteland

## Look and feel

Endless dead farmland under a white-hot sky. Cracked **sand and straw** stretch in long furrows,
broken by fence lines, irrigation pipes and burned-out vehicles. The air **shimmers with heat**, and
dust storms roll across in brown walls. The war machines are dull grey and rust, dug into sandbags,
easy to spot once you know the shape of them. Cleansed ground turns dark and ploughed, then sprouts
neat green rows, as if the farm remembers.

- **Telegraph language:** a **red fill on the ground** that grows from outline to solid as a machine
  charges, with a rising mechanical whine. Red always means "a heavy hit lands here". It glows through
  dust storms, so the signal is never hidden.
- **Sound:** wind, grit, the creak of a weather vane, and machines cycling and clanking somewhere out of sight.

## The threat: the machines that stayed

The last wars were fought over farmland, and the armies left their equipment where it stood. Dug-in
emplacements still guard the dead fields. They **cannot move**, but they still fire, and when they hit,
they hit hard. Every attack is telegraphed, so a player who reads the ground takes almost no damage.
Restoring the soil around a machine's base makes it **sink into the new earth** and go quiet.

## Enemies

### War machines

![Mortar pit](sprite:mortar_pit) ![Sweep gun](sprite:sweep_gun) ![Flame tractor](sprite:flame_tractor) ![Mine](sprite:mine)

**Role:** the hazard. Each kind has one attack and one telegraph shape:

| Machine | Telegraph on the ground | What it does |
|---|---|---|
| Mortar pit | A circle at where you're standing now | Lobs a shell that lands a moment later |
| Sweep gun | A long line that rotates slowly | Fires a beam along the line when it fills |
| Flame tractor | A cone in front of it | A short, wide burst of fire |
| Mine row | Faint dots revealed when you get close | Each mine bursts a moment after you step near |

**Counter:** treat every red patch as a wall that hasn't arrived yet, and restore the soil around a
machine to sink it.
**Built:** all four. The sweep gun's lane points where you stood (it doesn't rotate yet); the flame tractor drives toward you and its cone points where you are; mines show as faint dots until you're close, then blink and burst. The pit and the gun sink once all their marked ground is restored (hits do nothing); mines sink when the tile under them is cleansed; the tractor has to be destroyed.

### Dust Husk

![Dust Husk](sprite:dusthusk)

**Role:** the herder. **Look:** a broken-down scarecrow of burlap sacks and dry straw under a wide straw hat,
patched together with farm scrap: one leg is a **rusted iron joint fitted on backwards**, so it walks with a
lurching, dragging limp. **Sound:** that leg **grinds and clanks as it limps** (built: `audio/sfx/husk_grind_*`),
which also warns you a Husk is coming before it is on screen. **Pattern:** shambles toward you and **pushes you
into firing lanes**; it is weak, but it makes you move where the machines want you. **Counter:** circle sideways
to the lanes, never along them.
**Built:** it rises and flushes rust-red as it winds up, and its hit **shoves** you back, toward the Mortar Pit's red circles.
The **Mortar Pit** is in: a red circle fills where you stood, then the shell lands; restoring its marked ground sinks it.

### Spotter Drone

![Spotter Drone](sprite:spotter_drone)

**Role:** the force multiplier. **Look:** an old surveillance drone, two rotors and a red lens.
**Pattern:** it hovers out of reach and **marks you with a thin red beam**. While you're marked, nearby
machines charge faster, so their telegraphs get shorter. **Counter:** kill spotters first. Breaking line
of sight behind a wreck also drops the mark.
**Built:** one hovers over every Dust Wasteland site, holding its distance from the nearest player and
beaming a mark on them; a marked player's Mortar Pit circles fill and refire faster. Line of sight doesn't break it yet.

## Goals

**Default: Silence the Guns.** Sink every gun and wreck the flame tractor. Each gun stands on **marked
ground**, a square of tiles outlined in pulsing red. Hitting a gun does nothing; restoring every marked
tile under it sinks it, so the fight is about reaching the marks under fire. Husks and drones can be
left alive.

**Special: Keycard Run.** Flamethrowers that nothing can hurt guard the site, each one over a switch.
Keycards lie in the open; walk over one to pick it up (it rides above your head, so your partner can
see who has it) and carry it to a switch to shut that flamethrower down. Go down and you drop it.
Done when every flamethrower is off.

## Obstacles

- **Dust storms** roll across the site and hide the ground; telegraphs still glow through them.
- **Fence lines and furrows** channel movement, so the machines' firing lanes matter.
- **Wrecked vehicles** give cover from sweep guns and spotter beams.

## How to survive

Clear the spotters, then pick machines off one at a time by restoring the ground around them. Dash
through red, never into it. In co-op, one player draws fire while the other sinks the machine.

## Future: elites and bosses

Concepts for later, not part of the current three-enemy lineup.

- **Elite, Command Bunker:** a stationary bunker that **synchronises the machines around it** into
  volleys, with a visible countdown over each telegraph. Silence it first and the field falls out of step.
- **Elite, Harvester Tank:** the only machine that moves, crawling along a furrow on a lane that lights
  up ahead of it and crushing anything in the way. Sink its lane's soil to bog it down.
- **Boss, The Last Combine:** a giant war-combine. It sweeps its blades down crop rows (lane
  telegraphs), seeds mines behind it, and calls in mortar barrages. Restore the field one sector at a
  time to stall its engine and expose the cab.

## Tuning knobs (for when it's built)

Telegraph time and damage per machine; machine health, armour and how much restored soil sinks one;
Spotter mark range and how much faster machines charge while you're marked; machines per site.

## Built in

<!-- built-in:start -->
- [`51a9ff4`](https://github.com/joshuajcarson/nature-em-up-coop/commit/51a9ff43c80cb2350144f239d2af171d62c72303) Godot 4 co-op prototype: procedural area, two nature classes, online co-op, Forge art pipeline
- [`42b2a09`](https://github.com/joshuajcarson/nature-em-up-coop/commit/42b2a09fce24fcc588c25d387a1528d58bb60c78) Area vision: a signature threat for each area type, with pages on the site
- [`68f9b8c`](https://github.com/joshuajcarson/nature-em-up-coop/commit/68f9b8c886956c4222e94f692080dcd5454d6728) Area vision: three enemies per area, look and feel, future elites and bosses, concept sprites
- [`97c015f`](https://github.com/joshuajcarson/nature-em-up-coop/commit/97c015f4a54b0d902504117300c6a39795543353) Dust Husk in the game: animated four-direction sprite with grinding steps
- [`e965de1`](https://github.com/joshuajcarson/nature-em-up-coop/commit/e965de195f5f232f4581e4b4cd70754285cbe159) Creature frames share one palette; Dust Husk walks in four directions
- [`4ba86be`](https://github.com/joshuajcarson/nature-em-up-coop/commit/4ba86bec363e051a6b34705be07c50236db01654) Creature Lab: rapid creature prototyping with real sprites, animation timing and sounds; Dust Husk walk and idle
- [`3b6feef`](https://github.com/joshuajcarson/nature-em-up-coop/commit/3b6feef5828c590a17a3dccfddcb86ed716a598f) Dust Husk: broken-down scrap-iron leg design with a grinding step sound; 36 px sprite tools
- [`64834f2`](https://github.com/joshuajcarson/nature-em-up-coop/commit/64834f2f3529ec3c6f20fe0619fc60866fbeca9d) Creatures wind up, strike and each have a move of their own; Mortar Pit joins the Wasteland
- [`f76f820`](https://github.com/joshuajcarson/nature-em-up-coop/commit/f76f820a96b436b66f9706b0cf8d597d6799cb11) feat: Spotter Drone hovers over Dust Wasteland sites and marks players for the Mortar Pits
- [`51c2a37`](https://github.com/joshuajcarson/nature-em-up-coop/commit/51c2a379c74635c862130e764503a172a5ff7e10) feat: nine planned enemies drawn and spawning, three or more per area
- [`f2cd8c5`](https://github.com/joshuajcarson/nature-em-up-coop/commit/f2cd8c56e5f8cf93037519f42ff0717b87610b70) feat: Dust Wasteland goals, Silence the Guns and Keycard Run
<!-- built-in:end -->
