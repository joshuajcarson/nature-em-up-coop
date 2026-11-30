extends SceneTree
## Dumps the game's design data (scripts/roster.gd) as JSON for the site generator, so the site
## always shows the numbers the game actually uses.
##   godot --headless --path . -s res://tools/site/export_data.gd -- out.json

const R := preload("res://scripts/roster.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("usage: -s res://tools/site/export_data.gd -- <out.json>")
		quit(1)
		return
	var data := {
		"slots": R.SLOTS, "classes": R.CLASSES, "abilities": R.ABILITIES, "pollution": R.POLLUTION,
		"joints": R.JOINTS, "default_joint": R.DEFAULT_JOINT, "charge_max": R.CHARGE_MAX,
		"elite": R.ELITE, "site_count": [R.SITE_COUNT_MIN, R.SITE_COUNT_MAX],
		"grove_site_fraction": R.GROVE_SITE_FRACTION,
	}
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	if f == null:
		push_error("cannot write " + args[0])
		quit(1)
		return
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	quit(0)
