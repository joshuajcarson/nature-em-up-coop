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
	var failed := checks.keys().filter(func(k): return not checks[k])
	print("test_aim: ", "ok" if failed.is_empty() else "FAILED: " + ", ".join(failed))
	w.free()
	quit(0 if failed.is_empty() else 1)
