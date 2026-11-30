extends Node
## Visual tour for validation: starts a solo run, visits the grove and every area, and saves one screenshot each.
## Needs a real window (not --headless). Loaded by path from main.gd; tests/ isn't exported, so players can't reach it.
##   godot --path . -- --tour[=OUT_DIR] [--seed=N] [--showcase] [--class=solenne] [--tour_wait=45]
## OUT_DIR defaults to user://tour. Files: 00_grove.png, 01_<area>_<goal>.png, ...

var main  # scripts/main.gd, set before add_child


func _ready() -> void:
	var out: String = Game.args.tour
	out = "user://tour" if out == "true" else out
	out = ProjectSettings.globalize_path(out) if out.contains("://") else out
	DirAccess.make_dir_recursive_absolute(out)
	var wait := int(Game.args.get("tour_wait", "45"))  # physics ticks per stop: camera smoothing settles, creatures react
	Game.solo()
	Game.start_session()
	await _frames(10)
	var s = main.current
	var p = s.local_player()
	var stops := [["grove", s.world.grove_center + Vector2(0, 20)]]
	for site in s.world.sites:
		stops.append(["%s_%s" % [site.type, site.goal], site.center])
	var shots := 0
	for n in stops.size():
		p.position = stops[n][1]
		s.camera.reset_smoothing()
		await _frames(wait)
		await RenderingServer.frame_post_draw
		var path := "%s/%02d_%s.png" % [out, n, stops[n][0]]
		if get_viewport().get_texture().get_image().save_png(path) == OK:
			shots += 1
		else:
			push_error("tour: could not write " + path)
	print("TOUR %d/%d screenshots in %s (seed %d)" % [shots, stops.size(), out, s.run_seed])
	get_tree().quit(0 if shots == stops.size() else 1)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
