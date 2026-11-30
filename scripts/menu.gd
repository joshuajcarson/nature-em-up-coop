extends Control
## Title / loadout / lobby screen. Fully navigable with a gamepad (d-pad + A/B) or keyboard.

const Look := preload("res://scripts/look.gd")

var message := ""

var _class_ids: Array = Roster.CLASSES.keys()
var _class_btns := {}   # class id -> Button (left list)
var _slot_btns := {}    # slot -> cycler Button (left)
var _power_lines := {}  # slot -> Label (right)
var _name: Label
var _blurb: Label
var _look := Look.new()
var _lobby_label: Label
var _start_btn: Button
var _msg: Label
var _addr: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	theme = Theme.new()
	theme.default_font_size = 6
	var bg := ColorRect.new()
	bg.color = Game.col("deep_purple")
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 1)
	center.add_child(root)
	root.add_child(_label("NATURE-EM-UP  ·  RESTORE THE EARTH", 12, "pale_sun"))

	# left: pick a spirit and its powers · right: the chosen spirit with every power it will bring
	var panels := HBoxContainer.new()
	panels.add_theme_constant_override("separation", 8)
	root.add_child(panels)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 1)
	left.custom_minimum_size.x = 120
	panels.add_child(left)
	left.add_child(_label("Spirit", 6, "grey_light", HORIZONTAL_ALIGNMENT_LEFT))
	for id in _class_ids:
		_class_btns[id] = _button(left, "", _pick_class.bind(id))
	left.add_child(_label("Powers", 6, "grey_light", HORIZONTAL_ALIGNMENT_LEFT))
	for slot in Roster.SLOTS:
		_slot_btns[slot] = _cycler(left, _cycle_slot.bind(slot))

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 0)
	right.custom_minimum_size.x = 170
	panels.add_child(right)
	var head := HBoxContainer.new()
	right.add_child(head)
	var portrait := Control.new()
	portrait.custom_minimum_size = Vector2(44, 48)
	_look.position = Vector2(22, 42)
	_look.scale = Vector2(2.5, 2.5)
	portrait.add_child(_look)
	head.add_child(portrait)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	head.add_child(info)
	_name = _label("", 8, "pale_sun", HORIZONTAL_ALIGNMENT_LEFT)
	info.add_child(_name)
	_blurb = _label("", 6, "lime", HORIZONTAL_ALIGNMENT_LEFT)
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_blurb.custom_minimum_size.x = 122
	info.add_child(_blurb)
	for slot in Roster.SLOTS:
		_power_lines[slot] = _label("", 6, "white", HORIZONTAL_ALIGNMENT_LEFT)
		right.add_child(_power_lines[slot])
	right.add_child(_label("Co-op: press Special together for a joint attack", 6, "grey", HORIZONTAL_ALIGNMENT_LEFT))
	# party and network messages use the right column's spare space, so the screen never grows taller
	_lobby_label = _label("", 6, "white", HORIZONTAL_ALIGNMENT_LEFT)
	_msg = _label(message, 6, "pink", HORIZONTAL_ALIGNMENT_LEFT)
	for l in [_lobby_label, _msg]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		right.add_child(l)

	var p := Game.profile
	root.add_child(_label("Seeds %d   ·   Best score %d   ·   First clears %d/%d" % [p.seeds, p.best_score, p.first_clears.size(), Roster.CLASSES.size() * Roster.POLLUTION.size()], 6, "straw"))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(buttons)
	_start_btn = _button(buttons, "Start session", Game.start_session)
	_start_btn.hide()
	_button(buttons, "Play solo", func(): Game.solo(); Game.start_session())
	_button(buttons, "Host co-op", _host)
	_button(buttons, "Quit", get_tree().quit)
	_button(buttons, "Join", _join)
	_addr = LineEdit.new()  # last in the row: a text field keeps left/right for its cursor
	_addr.text = "127.0.0.1"
	_addr.custom_minimum_size.x = 80
	buttons.add_child(_addr)

	root.add_child(_label("Menus: arrows/D-pad to move · Enter/A to select", 6, "grey_light"))
	root.add_child(_label("Move WASD/stick · Attack J/A · Skill K/X · Dash Shift/B · Special E/Y", 6, "grey"))

	Game.lobby_changed.connect(_refresh_lobby)
	_refresh_choice("")
	_class_btns[Game.local_choice["class"]].grab_focus()


func _label(text: String, size: int, color: String, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Game.col(color))
	return l


func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


## A button that cycles options with left/right (stick or d-pad) or by pressing it.
func _cycler(parent: Node, cycle: Callable) -> Button:
	var b := _button(parent, "", func(): cycle.call(1))
	b.gui_input.connect(func(ev: InputEvent):
		for dir in [["ui_left", -1], ["ui_right", 1]]:
			if ev.is_action_pressed(dir[0]):
				cycle.call(dir[1])
				b.accept_event())
	return b


func _pick_class(id: String) -> void:
	if id != Game.local_choice["class"]:
		Game.set_choice(Roster.default_choice(id))
		_refresh_choice("")


func _cycle_slot(step: int, slot: String) -> void:
	var options: Array = Roster.CLASSES[Game.local_choice["class"]][slot + "s"]
	var choice: Dictionary = Game.local_choice.duplicate()
	choice[slot] = options[(options.find(choice[slot]) + step + options.size()) % options.size()]
	Game.set_choice(choice)
	_refresh_choice(slot)


## Redraws both panels; `changed` (a slot) flashes that power's line on the right.
func _refresh_choice(changed: String) -> void:
	var choice: Dictionary = Game.local_choice
	var c: Dictionary = Roster.CLASSES[choice["class"]]
	for id in _class_btns:
		var on: bool = id == choice["class"]
		_class_btns[id].text = "%s %s · %s" % [">" if on else "  ", Roster.CLASSES[id].name, Roster.CLASSES[id].theme]
		_class_btns[id].add_theme_color_override("font_color", Game.col("pale_sun" if on else "grey_light"))
	for slot in Roster.SLOTS:
		var ab: Dictionary = Roster.ABILITIES[choice[slot]]
		_slot_btns[slot].text = "<  %s: %s  >" % [slot.capitalize(), ab.name]
		var line: Label = _power_lines[slot]
		line.text = "%s  %s: %s" % [slot.capitalize(), ab.name, ab.desc]
		line.add_theme_color_override("font_color", Game.col(ab.color))
		if slot == changed:
			line.modulate = Color(2.5, 2.5, 2.5)
			create_tween().tween_property(line, "modulate", Color.WHITE, 0.5)
	_name.text = "%s · %s" % [c.name, c.theme]
	var strong := ", ".join(c.strong.keys().map(func(k): return Roster.POLLUTION[k].name))
	var weak := ", ".join(c.weak.keys().map(func(k): return Roster.POLLUTION[k].name))
	_blurb.text = "%s\nStrong: %s\nWeak: %s" % [c.blurb, strong, weak]
	_look.set_choice(choice)


func _host() -> void:
	_msg.text = Game.host()
	_refresh_lobby()


func _join() -> void:
	_msg.text = Game.join(_addr.text)
	if _msg.text == "":
		_msg.text = "Connecting to %s..." % _addr.text


func _refresh_lobby() -> void:
	if Game.lobby.is_empty():
		_lobby_label.text = ""
		return
	var names := []
	for id in Game.lobby:
		names.append("%s%s" % [Roster.CLASSES[Game.lobby[id]["class"]].name, " (host)" if id == 1 else ""])
	_lobby_label.text = "Party: " + ", ".join(names)
	var hosting := multiplayer.is_server()
	_start_btn.visible = hosting
	_msg.text = "Waiting for others to join... start any time" if hosting else "Joined! Waiting for host to start"
	if hosting:
		_start_btn.grab_focus()
