class_name Roster
## All gameplay data in one place: pollution types, classes, abilities, joint attacks.
## Tuning lives here so designers can edit numbers without touching logic.

const POLLUTION := {
	"toxic": {"name": "Chemical Sludge", "enemy": "sludgeling", "tile": 7, "speed": 30.0, "hp": 30.0, "flies": false,
		"extras": {"leaking_vat": 1, "drum_slinger": 1},
		"lore": "Spilled agro-chemicals and nerve-agent stockpiles soaked the lowlands."},
	"blight": {"name": "Engineered Blight", "enemy": "blightmoth", "tile": 8, "speed": 46.0, "hp": 22.0, "flies": true,
		"extras": {"spore_bloater": 2, "hedge_crawler": 1},
		"lore": "A crop-killing bioweapon that still drifts on the wind as spores."},
	"frost": {"name": "Nuclear Winter", "enemy": "frostwraith", "tile": 9, "speed": 38.0, "hp": 34.0, "flies": true,
		"extras": {"rad_tick": 5, "fallout_hulk": 1},
		"lore": "Ash-choked skies froze the uplands; the cold remembers the bombs."},
	"barren": {"name": "Dust Wasteland", "enemy": "dusthusk", "tile": 10, "speed": 34.0, "hp": 40.0, "flies": false,
		"extras": {"mortar_pit": 1, "spotter_drone": 1, "sweep_gun": 1, "flame_tractor": 1, "mine": 3},
		"lore": "Farmland stripped of soil by runaway heat and endless monoculture."},
}

## Run rules
const SITE_COUNT_MIN := 6         # sites per map, rolled from the seed; at least one of each pollution type
const SITE_COUNT_MAX := 12
const WALL_FREQUENCY := 0.05      # impassable regions (cliffs, forest, junkyards): lower = bigger blobs
const WALL_THRESHOLD := 0.2       # noise above this is a wall; higher = fewer walls
const WALL_EDGE_BAND := 12.0      # tiles from the map edge where walls thicken, so maps aren't rectangles
const WALL_EDGE_BIAS := 0.55
const WALL_CLEAR_RADIUS := 10.0   # tiles round the grove (the start) kept open
const PORTAL_RADIUS := 10.0       # px: stepping this close to a cleansed site's portal sends you to the grove
const GROVE_SITE_FRACTION := 0.5  # share of a map's sites (rounded up) that wakes the Rebirth Grove
const SITE_DONE_FRACTION := 0.15  # "clear" and "cap_leaks" goals: at most this share of the site's pollution left
const SPECIAL_CHANCE := 0.05      # per site: rolls its area's special mission instead of the default goal (one is guaranteed per map)
const ELITE_CHANCE := 0.05        # per creature: spawns as its bigger, tougher elite version (ELITE)
const SHOWCASE_SITES_PER_TYPE := 2  # --showcase: this many sites of every type, one default goal and one special each

## Each area's default goal and special mission (session.gd _goal_met). "" = no special built yet.
const GOALS := {
	"toxic": {"default": "cap_leaks", "special": "colossus"},
	"blight": {"default": "nests", "special": "great_bloater"},
	"frost": {"default": "shelter", "special": "hold"},
	"barren": {"default": "silence", "special": "keycard"},
}
## What the HUD tells you while you stand in a site with that goal.
const GOAL_INFO := {
	"clear": {"name": "Cleanse", "desc": "cleanse it and drive out every creature"},
	"cap_leaks": {"name": "Cap the Leaks", "desc": "break every vat and drum, then cleanse"},
	"colossus": {"name": "Spill Colossus", "desc": "kill the Colossus before it floods the site"},
	"great_bloater": {"name": "Great Spore Bloater", "desc": "pop the Great Bloater and every bloater it splits into"},
	"hold": {"name": "King of the Hill", "desc": "stand in the beacon while waves pour in"},
	"nests": {"name": "Burn the Nests", "desc": "break every moth nest before the swarm buries you"},
	"shelter": {"name": "Shelter Run", "desc": "cleanse each lit beacon's patch before it goes dark"},
	"silence": {"name": "Silence the Guns", "desc": "restore the marked ground under every gun, and wreck the tractor"},
	"keycard": {"name": "Keycard Run", "desc": "carry keycards to the switches to shut every flamethrower down"},
}
## Silence the Guns: machines with "mark" sink once every cell of the square this many tiles round their base is restored.
const MARK_COLOR := "red"
## Keycard Run: this many flamethrowers, each with a switch in front of it and a keycard lying nearby; px to pick up / use.
const KEYCARD := {"count": 2, "radius": 12.0}
## King of the Hill: standing in the beacon fills the timer, leaving it drains it; creatures pour in while it's held.
const HOLD := {"radius": 56.0, "time": 30.0, "drain": 0.5, "wave": 5.0, "wave_size": 3, "max_alive": 12}
## Burn the Nests: this many Moth Nests per site (MOVES.moth_nest has their spawn rate).
const NESTS := 3
## Shelter Run: beacons light one at a time; lighting one drops fallout on its patch, which must be cleansed
## (at most `left` of its cells still polluted) within `time` s. A beacon that goes dark relights later in the cycle.
const SHELTER := {"beacons": 3, "radius": 28.0, "time": 25.0, "left": 0.2}
const GROVE_GATHER_RADIUS := 44.0
const GROVE_GATHER_TIME := 2.0
const RESPAWN_TIME := 3.0
const COMBO_WINDOW := 2.5
const COMBO_CAP := 30
const COMBO_STEP := 0.1           # score multiplier = 1 + min(combo, COMBO_CAP) * COMBO_STEP
const STEP_SOUND_CHANCE := 1.0    # share of a creature's footfalls that make its step sound (a pack of Husks gets loud)

## Score, and the Seeds it turns into after a run
const SCORE := {"cell": 10, "kill": 50, "elite_kill": 300, "site": 500, "special_site": 1500, "joint": 300}
const SCORE_PER_SEED := 100
const FIRST_CLEAR_SEEDS := 50

## Player movement
const DASH_SPEED := 3.0
const DASH_TIME := 0.15
const DASH_COOLDOWN := 0.8

## Creatures (per-type speed/hp/flies live in POLLUTION)
const CONTACT_DAMAGE := 8.0
const ENEMY_HIT_COOLDOWN := 0.9
const ENEMY_AGGRO := 120.0
const ENEMY_LEASH := 48.0         # wanders back home past this distance
const ENEMY_REACH := 11.0         # contact distance
## Kinds drawn from a creature prototype folder (art/creatures/<id>/, see the Creature Lab) instead of a placeholder.
const CREATURES := {"dusthusk": "res://art/creatures/dust_husk", "sludgeling": "res://art/creatures/sludgeling",
		"blightmoth": "res://art/creatures/blightmoth", "frostwraith": "res://art/creatures/frostwraith",
		"mortar_pit": "res://art/creatures/mortar_pit", "spotter_drone": "res://art/creatures/spotter_drone",
		"leaking_vat": "res://art/creatures/leaking_vat", "drum_slinger": "res://art/creatures/drum_slinger",
		"spore_bloater": "res://art/creatures/spore_bloater", "hedge_crawler": "res://art/creatures/hedge_crawler",
		"rad_tick": "res://art/creatures/rad_tick", "fallout_hulk": "res://art/creatures/fallout_hulk",
		"sweep_gun": "res://art/creatures/sweep_gun", "flame_tractor": "res://art/creatures/flame_tractor", "flamethrower": "res://art/creatures/flamethrower",
		"mine": "res://art/creatures/mine",
		"spill_colossus": "res://art/creatures/spill_colossus",
		"great_bloater": "res://art/creatures/spore_bloater", "moth_nest": "res://art/creatures/moth_nest"}  # a Spore Bloater drawn `scale` times bigger
## 4 frames each; left mirrors right. Walkers also wind up and strike (attack_*).
const WALKER_ANIMS := ["front", "walk_right", "walk_up", "attack_right", "attack_down", "attack_up"]
const ANIMS := {"mortar_pit": ["front"], "spotter_drone": ["front"], "leaking_vat": ["front"], "sweep_gun": ["front"],
		"mine": ["front"], "moth_nest": ["front"], "flamethrower": ["front"]}  # front-only kinds; front is also their attack cycle
const STILL := ["mortar_pit", "leaking_vat", "sweep_gun", "mine", "moth_nest", "flamethrower"]  # stationary kinds (session.gd _still)

const ELITE := {"hp": 4.0, "speed": 0.8, "damage": 2.0, "aggro": 160.0, "reach": 18.0}
const ATTACK_WINDUP := 0.4        # a creature winds up (its attack_* animation) before the hit lands; out of reach by then = dodged
const DODGE_SLACK := 1.3          # reach multiplier when the wind-up ends

## Each creature's own move (session.gd _enemy_ai), so creatures are more than skins over one chase-and-touch core.
const MOVES := {
	"sludgeling": {"trail": 0.5},  # seconds between re-polluting the cleansed tile of its own site it crawls over
	"blightmoth": {"pack": 3, "range": 72.0, "windup": 0.6, "dash": 170.0, "time": 0.45, "cooldown": 2.5},  # swoop: hover, pulse pink, dash in a line
	"frostwraith": {"chill_time": 2.0, "chill_speed": 0.5},  # its touch slows you to this share of your speed
	"dusthusk": {"shove": 48.0},   # px its hit knocks you back
	# hovers out of reach and marks you with a red beam; marked players get shorter Mortar Pit telegraphs and cooldowns
	"spotter_drone": {"hp": 18.0, "speed": 44.0, "flies": true, "hover": 60.0, "range": 110.0,
		"mark_time": 3.0, "cooldown": 4.5, "charge": 0.5},
	# Area attackers ("blast"): the ground warns in the attack's shape for `windup` s, then it lands (session.gd _telegraph).
	# Shapes: circle (filled; "aim" puts it under you, else round the creature), ring (widening shockwave), line, cone.
	"mortar_pit": {"hp": 60.0, "range": 150.0, "windup": 1.2, "cooldown": 3.5, "radius": 18.0, "damage": 16.0,
		"blast": "circle", "aim": true, "color": "red", "mark": 1, "immune": true},
	"sweep_gun": {"hp": 60.0, "range": 140.0, "windup": 1.3, "cooldown": 4.0, "length": 140.0, "width": 7.0, "damage": 16.0,
		"blast": "line", "color": "red", "mark": 1, "immune": true},
	"mine": {"hp": 10.0, "range": 14.0, "reveal": 56.0, "windup": 0.6, "cooldown": 99.0, "radius": 22.0, "damage": 18.0,
		"blast": "circle", "color": "red", "sinks": true, "pops": true},
	"flame_tractor": {"hp": 70.0, "speed": 18.0, "range": 40.0, "windup": 0.7, "cooldown": 2.6, "radius": 48.0, "angle": 70.0,
		"damage": 12.0, "blast": "cone", "color": "orange"},
	# Keycard Run guard: nothing hurts it; a keycard at its switch shuts it down
	"flamethrower": {"hp": 1.0, "range": 52.0, "windup": 0.9, "cooldown": 2.4, "radius": 56.0, "angle": 70.0,
		"damage": 14.0, "blast": "cone", "color": "orange", "immune": true},
	"leaking_vat": {"hp": 90.0, "range": 90.0, "windup": 1.4, "cooldown": 5.0, "radius": 36.0, "damage": 6.0,
		"blast": "circle", "color": "toxic", "repollute": true},
	# Chemical Sludge boss (the "colossus" special): a trail three tiles wide, and a slam whose sludge ring has a gap to dash
	# through (gap: degrees, a random side each slam). size scales its shadow and health bar.
	"spill_colossus": {"hp": 550.0, "speed": 14.0, "flies": false, "size": 2.2, "reach": 24.0, "trail": 0.3, "trail_width": 1,
		"range": 64.0, "windup": 1.5, "cooldown": 4.5, "radius": 84.0, "gap": 60.0, "damage": 18.0,
		"blast": "ring", "color": "toxic", "repollute": true},
	"drum_slinger": {"hp": 44.0, "speed": 22.0, "trail": 0.8, "flee": 80.0, "range": 110.0, "windup": 1.0, "cooldown": 3.0, "radius": 14.0,
		"damage": 8.0, "blast": "circle", "aim": true, "color": "lime", "repollute": true},
	"spore_bloater": {"hp": 26.0, "speed": 26.0, "flies": false, "range": 18.0, "windup": 0.9, "cooldown": 1.0, "burst": 0.5,
		"radius": 30.0, "damage": 14.0, "blast": "ring", "color": "pink", "pops": true},  # also bursts (after `burst` s) when killed
	# Engineered Blight boss (the "great_bloater" special): slams a wide spore ring and doesn't pop itself; killed, it splits
	# into `splits` Spore Bloaters that each burst in turn (`split_fuse` s apart), a chain reaction.
	"great_bloater": {"hp": 180.0, "speed": 20.0, "flies": false, "size": 3.0, "scale": 3.0, "reach": 20.0, "range": 34.0,
		"windup": 1.2, "cooldown": 2.5, "radius": 60.0, "damage": 18.0, "blast": "ring", "color": "pink",
		"splits": 4, "split_fuse": 0.4},
	"fallout_hulk": {"hp": 130.0, "speed": 20.0, "flies": false, "range": 30.0, "windup": 1.0, "cooldown": 3.0, "radius": 36.0,
		"damage": 14.0, "shove": 40.0, "blast": "ring", "color": "rad_teal"},
	# Burn the Nests: while a player is within `range`, hatches a Blight Moth pack every `cooldown` s, up to `max_alive` per site
	"moth_nest": {"hp": 80.0, "range": 160.0, "cooldown": 5.0, "max_alive": 12},
	"hedge_crawler": {"hp": 36.0, "speed": 30.0, "flies": false, "hedge": 0.9, "hedge_life": 7.0},  # thorn walls behind it
	# leaps (a short dash) and latches on: latch_damage every second until latch_time ends or a dash outruns `cling`
	"rad_tick": {"hp": 6.0, "speed": 56.0, "flies": false, "pack": 5, "range": 40.0, "windup": 0.35, "dash": 150.0, "time": 0.3,
		"cooldown": 2.5, "latch_time": 3.0, "latch_damage": 2.0, "cling": 100.0, "shake": 14.0},  # stationary; sinks when its tile is cleansed
}

## strong/weak multiply both cleansing and damage against that pollution type.
const CLASSES := {
	"mycelia": {
		"name": "Mycelia", "theme": "Fungus", "sprite": "mycelia",
		"blurb": "Decomposer. Eats toxins, rebuilds soil. Hates the cold.",
		"speed": 72.0, "hp": 110,
		"strong": {"toxic": 2.0, "barren": 1.5}, "weak": {"frost": 0.5},
		"basics": ["spore_burst", "hyphae_lash"], "skills": ["mycelium_bloom", "decay_wave"],
		"specials": ["great_decomposer", "spore_storm"],
	},
	"solenne": {
		"name": "Solenne", "theme": "Sunlight", "sprite": "solenne",
		"blurb": "Radiant. Thaws winter, burns blight. Chemicals resist light.",
		"speed": 80.0, "hp": 90,
		"strong": {"frost": 2.0, "blight": 1.5}, "weak": {"toxic": 0.5},
		"basics": ["sunbeam", "solar_flare"], "skills": ["dawn_pulse", "solar_zenith"],
		"specials": ["supernova", "sunspear"],
	},
}

## Loadout slots; each class lists two options per slot (CLASSES[c][slot + "s"]).
const SLOTS := ["basic", "skill", "special"]

## Specials cost a full charge (CHARGE_MAX) instead of a cooldown. Charge comes from your own hits.
const CHARGE_MAX := 100.0
const CHARGE_PER_HIT := 1.5
## In co-op, a special waits this long for a charged partner to press too; both pressing = joint attack.
const SPECIAL_SYNC_WINDOW := 0.6
## Every ability with a direction (basic, skill or special) auto-aims at a target within its reach + this.
const AIMED_SHAPES := ["line", "cone", "projectile"]
const AUTO_AIM_SLACK := 24.0

## shape: circle (around caster), line, cone, projectile, zone (lingering circle).
## color is the ability's effect colour and its mild mark on the character (see look.gd).
const ABILITIES := {
	"spore_burst": {"name": "Spore Burst", "desc": "ring of spores around you", "shape": "circle", "radius": 30.0, "damage": 12.0, "cleanse": 1.0, "cooldown": 0.45, "color": "mauve"},
	"hyphae_lash": {"name": "Hyphae Lash", "desc": "long aimed whip", "shape": "line", "length": 64.0, "width": 14.0, "damage": 11.0, "cleanse": 1.0, "cooldown": 0.4, "color": "lime"},
	"mycelium_bloom": {"name": "Mycelium Bloom", "desc": "lingering cleansing zone", "shape": "zone", "radius": 44.0, "duration": 4.0, "tick": 0.5, "damage": 5.0, "cleanse": 0.6, "cooldown": 6.0, "color": "mauve"},
	"decay_wave": {"name": "Decay Wave", "desc": "wide rotting fan ahead", "shape": "cone", "radius": 72.0, "angle": 120.0, "damage": 18.0, "cleanse": 1.4, "cooldown": 6.0, "color": "moss"},
	"great_decomposer": {"name": "Great Decomposer", "desc": "huge burst, eats everything near", "shape": "circle", "radius": 96.0, "damage": 50.0, "cleanse": 3.0, "color": "fungus_purple"},
	"spore_storm": {"name": "Spore Storm", "desc": "long storm that follows the ground", "shape": "zone", "radius": 72.0, "duration": 5.0, "tick": 0.4, "damage": 12.0, "cleanse": 1.5, "color": "leaf"},
	"sunbeam": {"name": "Sunbeam", "desc": "fast aimed bolt", "shape": "projectile", "radius": 9.0, "speed": 240.0, "range": 150.0, "damage": 9.0, "cleanse": 0.8, "cooldown": 0.28, "color": "sun"},
	"solar_flare": {"name": "Solar Flare", "desc": "short aimed fan of fire", "shape": "cone", "radius": 52.0, "angle": 80.0, "damage": 11.0, "cleanse": 1.0, "cooldown": 0.5, "color": "red"},
	"dawn_pulse": {"name": "Dawn Pulse", "desc": "big burst around you", "shape": "circle", "radius": 68.0, "damage": 22.0, "cleanse": 1.2, "cooldown": 7.0, "color": "pale_sun"},
	"solar_zenith": {"name": "Solar Zenith", "desc": "long piercing beam", "shape": "line", "length": 140.0, "width": 20.0, "damage": 20.0, "cleanse": 1.2, "cooldown": 6.0, "color": "white"},
	"supernova": {"name": "Supernova", "desc": "blinding blast around you", "shape": "circle", "radius": 100.0, "damage": 55.0, "cleanse": 3.0, "color": "orange"},
	"sunspear": {"name": "Sunspear", "desc": "colossal beam, crosses the map", "shape": "line", "length": 220.0, "width": 32.0, "damage": 60.0, "cleanse": 3.0, "color": "pink"},
}

## Co-op: two players pressing Special together fire their pair's joint attack instead.
## Every pair of classes gets one; unknown pairs fall back to DEFAULT_JOINT.
const JOINTS := {
	"mycelia+solenne": {"name": "Verdant Eclipse", "radius": 120.0, "damage": 60.0, "cleanse": 4.0, "color": "lime"},
	"mycelia+mycelia": {"name": "Fairy Ring", "radius": 100.0, "damage": 50.0, "cleanse": 4.0, "color": "mauve"},
	"solenne+solenne": {"name": "Twin Suns", "radius": 100.0, "damage": 70.0, "cleanse": 3.0, "color": "sun"},
}
const DEFAULT_JOINT := {"name": "Shared Renewal", "radius": 96.0, "damage": 45.0, "cleanse": 3.0, "color": "white"}


static func joint_for(class_a: String, class_b: String) -> Dictionary:
	var pair := [class_a, class_b]
	pair.sort()
	return JOINTS.get("+".join(pair), DEFAULT_JOINT)


static func multiplier(class_id: String, pollution: String) -> float:
	var c: Dictionary = CLASSES[class_id]
	return c.strong.get(pollution, c.weak.get(pollution, 1.0))


## How far an ability reaches from its caster.
static func reach(ab: Dictionary) -> float:
	return ab.get("length", ab.get("range", ab.get("radius", 40.0)))


## Default loadout for a class: the first option in every slot.
static func default_choice(class_id: String) -> Dictionary:
	var d := {"class": class_id}
	for slot in SLOTS:
		d[slot] = CLASSES[class_id][slot + "s"][0]
	return d


## Trust boundary for lobby choices sent by clients.
static func valid_choice(choice) -> bool:
	if not (choice is Dictionary and choice.get("class") is String and CLASSES.has(choice["class"])):
		return false
	for slot in SLOTS:
		if not choice.get(slot) in CLASSES[choice["class"]][slot + "s"]:
			return false
	return true
