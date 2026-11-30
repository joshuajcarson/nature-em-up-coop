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
		elif not w.sites.any(func(s): return s.special):
			failed.append("seed %d: no special mission" % seed_value)
		elif w.sites.any(func(s): return s.goal != R.GOALS[s.type]["special" if s.special else "default"]):
			failed.append("seed %d: a site's goal doesn't match its area" % seed_value)
		w.free()
	for seed_value in 20:  # --showcase: two sites per area, one default goal and one special (where built)
		var w := World.new()
		w.generate(seed_value, true)
		for t in R.POLLUTION:
			var of_type := w.sites.filter(func(s): return s.type == t)
			var specials := of_type.filter(func(s): return s.special).size()
			if of_type.size() != R.SHOWCASE_SITES_PER_TYPE or specials != (1 if R.GOALS[t].special != "" else 0):
				failed.append("showcase seed %d: %s has %d sites, %d special" % [seed_value, t, of_type.size(), specials])
		w.free()
	print("test_sites: ", "ok " + str(counts) if failed.is_empty() else "FAILED: " + ", ".join(failed.slice(0, 5)))
	quit(0 if failed.is_empty() else 1)
