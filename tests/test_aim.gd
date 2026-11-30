extends SceneTree
## Self-check for ground auto-aim on a hand-made layout: godot --headless --path . -s res://tests/test_aim.gd
## Exit code 0 = pass.

const World := preload("res://scripts/session/world.gd")


func _init() -> void:
	var w := World.new()
	w.generate(3)
	w.cells.fill(World.DORMANT)
	var c := Vector2i(20, 20)
	var cell := func(v: Vector2i) -> int: return v.y * World.W + v.x
	var centre := func(v: Vector2i) -> Vector2: return (Vector2(v) + Vector2(0.5, 0.5)) * World.T
	w.cells[cell.call(c)] = World.TOXIC                     # the near pollution, east
	w.cells[cell.call(c + Vector2i(-6, 0))] = World.BLIGHT  # farther pollution, west
	var stand: Vector2 = centre.call(c + Vector2i(-2, 0))
	var checks := {
		"aims at the nearest polluted cell": w.nearest_polluted_within(stand, 40.0) == centre.call(c),
		"ignores pollution out of reach": w.nearest_polluted_within(stand, 20.0) == Vector2.INF,
		"skips the cell you stand in": w.nearest_polluted_within(centre.call(c), 40.0) == Vector2.INF,
	}
	# max-impact aim: a lone cell close by to the east vs a long strip farther off to the south
	w.cells.fill(World.DORMANT)
	var o := Vector2i(30, 20)
	w.cells[cell.call(o + Vector2i(2, 0))] = World.TOXIC
	for k in range(2, 8):
		w.cells[cell.call(o + Vector2i(0, k))] = World.FROST
	var from: Vector2 = centre.call(o)
	var lash := {"shape": "line", "length": 140.0, "width": 20.0}
	var fan := {"shape": "cone", "radius": 72.0, "angle": 80.0}
	var dir_lash: Vector2 = w.best_ground_dir(from, lash, Vector2.RIGHT)
	var dir_fan: Vector2 = w.best_ground_dir(from, fan, Vector2.RIGHT)
	checks["line aims down the long strip, not at the nearest cell"] = absf(dir_lash.angle_to(Vector2.DOWN)) < 0.1
	checks["cone picks the strip over the lone cell"] = absf(dir_fan.angle_to(Vector2.DOWN)) < deg_to_rad(40.0)
	checks["nothing in reach gives no direction"] = w.best_ground_dir(centre.call(o + Vector2i(40, 20)), lash, Vector2.RIGHT) == Vector2.ZERO
	var failed := checks.keys().filter(func(k): return not checks[k])
	print("test_aim: ", "ok" if failed.is_empty() else "FAILED: " + ", ".join(failed))
	w.free()
	quit(0 if failed.is_empty() else 1)
