extends RefCounted
## Builds SpriteFrames from a sprite sheet plus its JSON in Aseprite's export format (File > Export Sprite
## Sheet, "Array" or "Hash" frames, with tags), which tools/art/pixel_character.py also writes.
##   var frames := Sheet.load_frames("res://art/generated/husk.png")   # reads husk.json next to it
## Each frame tag becomes an animation (forward, reverse or pingpong); per-frame durations are kept.
## Without tags, every frame goes into one "default" animation.


static func load_frames(png_path: String) -> SpriteFrames:
	var json_path := png_path.get_basename() + ".json"
	var data = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if not data is Dictionary:
		push_error("sheet.gd: missing or invalid " + json_path)
		return null
	return build(load(png_path), data)


static func build(texture: Texture2D, data: Dictionary) -> SpriteFrames:
	var frames: Array = data.frames if data.frames is Array else data.frames.values()  # Aseprite "Array" vs "Hash"
	var tags: Array = data.get("meta", {}).get("frameTags", [])
	if tags.is_empty():
		tags = [{"name": "default", "from": 0, "to": frames.size() - 1, "direction": "forward"}]
	var out := SpriteFrames.new()
	if out.has_animation("default"):
		out.remove_animation("default")
	for tag in tags:
		var order := range(int(tag.from), int(tag.to) + 1)
		match tag.get("direction", "forward"):
			"reverse":
				order.reverse()
			"pingpong":
				order += range(int(tag.to) - 1, int(tag.from), -1)
		var shortest := 1000000.0
		for i in order:
			shortest = minf(shortest, float(frames[i].get("duration", 100)))
		out.add_animation(tag.name)
		out.set_animation_speed(tag.name, 1000.0 / shortest)  # base tick = the shortest frame
		out.set_animation_loop(tag.name, true)
		for i in order:
			var r: Dictionary = frames[i].frame
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(r.x, r.y, r.w, r.h)
			out.add_frame(tag.name, atlas, float(frames[i].get("duration", 100)) / shortest)
	return out


## Merges every <tag>.png + <tag>.json in a creature folder (art/creatures/<id>/) into one SpriteFrames,
## one animation per tag. Returns null if any sheet is missing, so callers can fall back to a placeholder.
static func load_creature(dir: String, tags: Array) -> SpriteFrames:
	var out := SpriteFrames.new()
	if out.has_animation("default"):
		out.remove_animation("default")
	for tag in tags:
		if not FileAccess.file_exists("%s/%s.json" % [dir, tag]):
			push_warning("sheet.gd: no %s/%s.json" % [dir, tag])
			return null
		var one := load_frames("%s/%s.png" % [dir, tag])
		if one == null:
			return null
		for anim in one.get_animation_names():
			out.add_animation(anim)
			out.set_animation_speed(anim, one.get_animation_speed(anim))
			out.set_animation_loop(anim, true)
			for i in one.get_frame_count(anim):
				out.add_frame(anim, one.get_frame_texture(anim, i), one.get_frame_duration(anim, i))
	return out
