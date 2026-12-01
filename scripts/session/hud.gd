extends CanvasLayer
## Score, combo, health, skill cooldown, special charge, objective, minimap with site markers,
## edge arrows toward the event site / grove (Ravenswatch-style guidance), toasts, results.

var session

var _root := Control.new()
var _score := Label.new()
var _objective := Label.new()
var _status := Label.new()
var _toast := Label.new()
var _toast_t := 0.0
var _map: Minimap
var _arrows := Arrows.new()


func _ready() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Theme.new()
	_root.theme.default_font_size = 6
	add_child(_root)
	_arrows.session = session
	_arrows.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_arrows)
	for l in [_score, _objective, _status, _toast]:
		l.add_theme_color_override("font_outline_color", Game.col("ink"))
		l.add_theme_constant_override("outline_size", 3)
		_root.add_child(l)
	_score.position = Vector2(4, 2)
	_objective.position = Vector2(4, 12)
	_status.anchor_top = 1.0
	_status.anchor_bottom = 1.0
	_status.offset_left = 4
	_status.offset_top = -48
	_status.offset_bottom = -3
	_status.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_toast.anchor_right = 1.0
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_color_override("font_color", Game.col("pale_sun"))
	_toast.offset_top = 56  # below the minimap (top-right, 4..52) so long messages never cross it
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_map = Minimap.new()
	_map.name = "Minimap"
	_map.session = session
	_map.anchor_left = 1.0
	_map.anchor_right = 1.0
	_map.offset_left = -session.world.W * Minimap.ZOOM - 4
	_map.offset_top = 4
	_root.add_child(_map)


func _process(delta: float) -> void:
	var me = session.local_player()
	var t := int(session.elapsed)
	_score.text = "Score %d   x%.1f combo   %d:%02d" % [session.score, session.combo_mult(me.peer_id) if me else 1.0, t / 60, t % 60]
	if session.grove_open():
		_objective.text = "Rebirth Grove open: gather there to finish  ·  sites %d/%d" % [session.sites_done, session.world.sites.size()]
		_objective.add_theme_color_override("font_color", Game.col("lime"))
	else:
		_objective.text = "Cleanse polluted sites %d/%d to wake the Grove" % [session.sites_done, session.sites_needed]
	var here: int = session.world.cell_at(me.position) if me else -1
	var site_i: int = session.world.site_of[here] if here >= 0 else -1
	if site_i >= 0 and not session.world.sites[site_i].done:  # standing in a site: its goal is what matters now
		var s: Dictionary = session.world.sites[site_i]
		var info: Dictionary = Roster.GOAL_INFO[s.goal]
		_objective.text = "%s%s%s
%s" % ["SPECIAL: " if s.special else "", info.name,
			_progress(s) + session.goal_progress(site_i), info.desc]
	if me:
		var hp: float = session.hps.get(me.peer_id, 0.0)
		var lines := ["HP %d/%d%s" % [hp, Roster.CLASSES[me.class_id].hp, "   DOWN - regrowing..." if me.dead else ""]]
		var skill: String = me.choice.skill
		var cd: float = me.cooldown_left(skill)
		lines.append("%s: %s" % [Roster.ABILITIES[skill].name, "ready (K / X)" if cd <= 0.0 else "%.1fs" % cd])
		var charge: float = session.charge_of(me.peer_id)
		var bar := int(charge / Roster.CHARGE_MAX * 10.0)
		var ready := ""
		if charge >= Roster.CHARGE_MAX:
			ready = "  READY (E / Y)" + ("  partner ready too: press together!" if session.partner_charged(me.peer_id) else "")
		lines.append("%s [%s%s]%s" % [Roster.ABILITIES[me.choice.special].name, "#".repeat(bar), "-".repeat(10 - bar), ready])
		var cell: int = session.world.cell_at(me.position)
		var type: String = session.world.pollution_type(cell) if cell >= 0 and session.world.is_polluted(cell) else ""
		if type != "":
			var m := Roster.multiplier(me.class_id, type)
			lines.append("%s  %s" % [Roster.POLLUTION[type].name, "STRONG x%.1f" % m if m > 1 else ("weak x%.1f" % m if m < 1 else "")])
		_status.text = "\n".join(lines)
	_toast_t -= delta
	_toast.modulate.a = clampf(_toast_t, 0.0, 1.0)


func toast(text: String) -> void:
	_toast.text = text
	_toast_t = 3.5


func on_cleared(idx: PackedInt32Array) -> void:
	if _map:
		_map.refresh(idx)


func show_results(r: Dictionary, lines: Array) -> void:
	for n in [_score, _objective, _status, _toast, _map, _arrows]:  # the results panel replaces the HUD
		n.hide()
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	panel.add_child(box)
	var t := int(r.time)
	var text := ["AREA RESTORED", "", "Score: %d" % r.score, "Time: %d:%02d" % [t / 60, t % 60],
		"Sites cleansed: %d / %d%s" % [r.sites, r.of, "  (+ Seed Vault)" if r.event else ""], ""]
	text.append_array(lines)
	for s in text:
		var l := Label.new()
		l.text = s
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	var b := Button.new()
	b.text = "Continue"
	b.pressed.connect(func(): session.exited.emit())
	box.add_child(b)
	_root.add_child(panel)
	b.grab_focus()


class Minimap extends Control:
	const TILE_COLORS := [  # one per world.gd tile enum value, same order
		"soil", "soil", "leaf", "leaf_light", "water", "leaf_dark", "grey", "toxic", "blight", "frost", "sand", "lime", "leaf_dark",
		"grey_dark", "ink"]
	const ZOOM := 2.0 / 3.0  # screen pixels per tile: keeps the 108x72 map as small as the old 72x48 one
	var session
	var _img: Image
	var _tex: ImageTexture
	var _blink := 0.0

	func _ready() -> void:
		var w = session.world
		_img = Image.create(w.W, w.H, false, Image.FORMAT_RGBA8)
		for i in w.cells.size():
			_img.set_pixel(i % w.W, i / w.W, Game.col(TILE_COLORS[w.cells[i]]))
		_tex = ImageTexture.create_from_image(_img)
		custom_minimum_size = Vector2(w.W, w.H) * ZOOM
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func refresh(idx: PackedInt32Array) -> void:
		var w = session.world
		for i in idx:
			_img.set_pixel(i % w.W, i / w.W, Game.col(TILE_COLORS[w.cells[i]]))
		_tex.update(_img)

	func _process(delta: float) -> void:
		_blink += delta
		queue_redraw()

	func _draw() -> void:
		var w = session.world
		draw_rect(Rect2(-1, -1, w.W * ZOOM + 2, w.H * ZOOM + 2), Game.col("ink"))
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, Vector2(w.W, w.H) * ZOOM), false)
		var s: float = ZOOM / w.T
		for site in w.sites:
			if site.special and not site.done and fmod(_blink, 0.8) < 0.5:
				draw_rect(Rect2(site.center * s - Vector2(3, 3), Vector2(6, 6)), Game.col("pale_sun"), false, 1.0)
		if session.grove_open():
			draw_arc(w.grove_center * s, 4, 0, TAU, 12, Game.col("lime"), 1.0)
		for p in session.players.values():
			draw_rect(Rect2(p.position * s - Vector2(1, 1), Vector2(2, 2)), Game.col("pale_sun" if p.is_local else "white"))


## Arrows at the screen edge pointing to off-screen points of interest.
class Arrows extends Control:
	var session

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var me = session.local_player()
		if me == null:
			return
		var targets := []
		for site in session.world.sites:
			if site.special and not site.done:
				targets.append([site.center, "pale_sun"])
		if session.grove_open():
			targets.append([session.world.grove_center, "lime"])
		var view := get_viewport_rect().size
		var cam_center: Vector2 = me.get_viewport().get_camera_2d().get_screen_center_position()
		for t in targets:
			var off: Vector2 = t[0] - cam_center
			if absf(off.x) < view.x / 2 - 8 and absf(off.y) < view.y / 2 - 8:
				continue
			var d := off.normalized()
			var scale := minf((view.x / 2 - 12) / maxf(absf(d.x), 0.001), (view.y / 2 - 12) / maxf(absf(d.y), 0.001))
			var tip := view / 2 + d * scale
			draw_colored_polygon([tip + d * 6, tip + d.orthogonal() * 4, tip - d.orthogonal() * 4], Game.col(t[1]))


## The site goal's progress shown after its name: King of the Hill's timer, Shelter Run's beacons.
func _progress(s: Dictionary) -> String:
	if s.goal == "hold":
		return "  ·  %d%%" % int(s.hold / Roster.HOLD.time * 100.0)
	if s.goal == "shelter":
		var lit := "  ·  %ds" % ceili(s.left) if s.lit >= 0 else ""
		return "  ·  beacons %d/%d%s" % [s.beacons.filter(func(b): return b.done).size(), s.beacons.size(), lit]
	return ""
