extends SceneTree
## Self-check for scripts/sheet.gd: godot --headless --path . -s res://tests/test_sheet.gd  (exit 0 = pass)

const Sheet := preload("res://scripts/sheet.gd")


func _init() -> void:
	var tex := ImageTexture.create_from_image(Image.create(96, 32, false, Image.FORMAT_RGBA8))
	var frames := []
	for i in 4:
		frames.append({"filename": "f%d" % i, "frame": {"x": i * 24, "y": 0, "w": 24, "h": 32}, "duration": 200 if i == 3 else 100})
	var data := {"frames": frames, "meta": {"frameTags": [
		{"name": "walk", "from": 0, "to": 3, "direction": "forward"},
		{"name": "bob", "from": 0, "to": 2, "direction": "pingpong"},
	]}}
	var sf: SpriteFrames = Sheet.build(tex, data)
	var hashed := data.duplicate(true)
	hashed.frames = {"a": frames[0], "b": frames[1]}
	hashed.meta = {}
	var plain: SpriteFrames = Sheet.build(tex, hashed)
	var checks := {
		"tags become animations": sf.has_animation("walk") and sf.has_animation("bob") and not sf.has_animation("default"),
		"walk has 4 frames": sf.get_frame_count("walk") == 4,
		"pingpong plays back": sf.get_frame_count("bob") == 4,  # 0 1 2 1
		"frame regions": (sf.get_frame_texture("walk", 2) as AtlasTexture).region == Rect2(48, 0, 24, 32),
		"durations kept": is_equal_approx(sf.get_animation_speed("walk"), 10.0) and is_equal_approx(sf.get_frame_duration("walk", 3), 2.0),
		"hash frames, no tags -> default": plain.has_animation("default") and plain.get_frame_count("default") == 2,
		"every enemy creature loads": _creatures_ok(),
		"every class has facing + cast sheets": _classes_ok(),
	}
	var failed := checks.keys().filter(func(k): return not checks[k])
	print("test_sheet: ", "ok" if failed.is_empty() else "FAILED: " + ", ".join(failed))
	quit(0 if failed.is_empty() else 1)


func _creatures_ok() -> bool:
	var enemy := preload("res://scripts/session/enemy.gd")
	var folders: Dictionary = enemy.CREATURES
	for kind in Roster.POLLUTION.values().map(func(p): return p.enemy) + ["mortar_pit"]:
		if not folders.has(kind):
			return false
	for kind in folders:
		var tags: Array = enemy.STILL_ANIMS.get(kind, enemy.WALKER_ANIMS)  # enemy.anims(), which needs the Game autoload
		var sf: SpriteFrames = Sheet.load_creature(folders[kind], tags)
		if sf == null:
			return false
		for t in tags:
			if not sf.has_animation(t) or sf.get_frame_count(t) != 4:
				return false
		var h := sf.get_frame_texture("front", 0).get_height()
		if h < 8 or h > 48:
			return false
	return Sheet.load_creature("res://art/creatures/dust_husk", ["nope"]) == null


func _classes_ok() -> bool:
	var anims := ["walk_right", "walk_down", "walk_up", "cast_right", "cast_down", "cast_up"]  # look.gd ANIMS (it needs the Game autoload)
	for c in Roster.CLASSES:
		var sf: SpriteFrames = Sheet.load_creature("res://art/creatures/%s" % Roster.CLASSES[c].sprite, anims)
		if sf == null or anims.any(func(a): return sf.get_frame_count(a) != 4):
			return false
	return true
