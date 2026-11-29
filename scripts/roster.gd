class_name Roster
## All gameplay data in one place: pollution types, classes, abilities, joint attacks.
## Tuning lives here so designers can edit numbers without touching logic.

const POLLUTION := {
	"toxic": {"name": "Chemical Sludge", "enemy": "sludgeling", "tile": 7,
		"lore": "Spilled agro-chemicals and nerve-agent stockpiles soaked the lowlands."},
	"blight": {"name": "Engineered Blight", "enemy": "blightmoth", "tile": 8,
		"lore": "A crop-killing bioweapon that still drifts on the wind as spores."},
	"frost": {"name": "Nuclear Winter", "enemy": "frostwraith", "tile": 9,
		"lore": "Ash-choked skies froze the uplands; the cold remembers the bombs."},
	"barren": {"name": "Dust Wasteland", "enemy": "dusthusk", "tile": 10,
		"lore": "Farmland stripped of soil by runaway heat and endless monoculture."},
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
## Basic attacks that aim (line, cone, projectile) lock onto the nearest creature within reach + this.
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
