extends SceneTree
## Self-check for site generation over many seeds: godot --headless --path . -s res://tests/test_sites.gd
## Exit code 0 = pass.

const World := preload("res://scripts/session/world.gd")
const R := preload("res://scripts/roster.gd")


func _init() -> void:
	var failed := []
	var counts := {}
	for seed_value in 200:
		var w := World.new()
		w.generate(seed_value)
		var n: int = w.sites.size()
		counts[n] = counts.get(n, 0) + 1
		var types := {}
		for s in w.sites:
			types[s.type] = true
		if n < R.SITE_COUNT_MIN or n > R.SITE_COUNT_MAX:
			failed.append("seed %d: %d sites" % [seed_value, n])
		elif types.size() < R.POLLUTION.size():
			failed.append("seed %d: only %s" % [seed_value, types.keys()])
		w.free()
	print("test_sites: ", "ok " + str(counts) if failed.is_empty() else "FAILED: " + ", ".join(failed.slice(0, 5)))
	quit(0 if failed.is_empty() else 1)
