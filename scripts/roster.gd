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
		"basics": ["spore_burst", "hyphae_lash"], "skill": "mycelium_bloom",
	},
	"solenne": {
		"name": "Solenne", "theme": "Sunlight", "sprite": "solenne",
		"blurb": "Radiant. Thaws winter, burns blight. Chemicals resist light.",
		"speed": 80.0, "hp": 90,
		"strong": {"frost": 2.0, "blight": 1.5}, "weak": {"toxic": 0.5},
		"basics": ["sunbeam", "solar_flare"], "skill": "dawn_pulse",
	},
}

## shape: circle (around caster), line, cone, projectile, zone (lingering circle)
const ABILITIES := {
	"spore_burst": {"name": "Spore Burst", "shape": "circle", "radius": 30.0, "damage": 12.0, "cleanse": 1.0, "cooldown": 0.45, "color": "mauve"},
	"hyphae_lash": {"name": "Hyphae Lash", "shape": "line", "length": 64.0, "width": 14.0, "damage": 11.0, "cleanse": 1.0, "cooldown": 0.4, "color": "fungus_purple"},
	"mycelium_bloom": {"name": "Mycelium Bloom", "shape": "zone", "radius": 44.0, "duration": 4.0, "tick": 0.5, "damage": 5.0, "cleanse": 0.6, "cooldown": 6.0, "color": "mauve"},
	"sunbeam": {"name": "Sunbeam", "shape": "projectile", "radius": 9.0, "speed": 240.0, "range": 150.0, "damage": 9.0, "cleanse": 0.8, "cooldown": 0.28, "color": "sun"},
	"solar_flare": {"name": "Solar Flare", "shape": "cone", "radius": 52.0, "angle": 80.0, "damage": 11.0, "cleanse": 1.0, "cooldown": 0.5, "color": "orange"},
	"dawn_pulse": {"name": "Dawn Pulse", "shape": "circle", "radius": 68.0, "damage": 22.0, "cleanse": 1.2, "cooldown": 7.0, "color": "pale_sun"},
}

## Every pair of classes gets a joint attack; unknown pairs fall back to DEFAULT_JOINT.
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
