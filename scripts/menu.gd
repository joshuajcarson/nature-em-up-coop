extends Control
## Title / loadout / lobby screen. Fully navigable with a gamepad (d-pad + A/B) or keyboard.

var message := ""

var _class_ids: Array = Roster.CLASSES.keys()
var _class_btn: Button
var _basic_btn: Button
var _blurb: Label
var _portrait: TextureRect
var _lobby_label: Label
var _start_btn: Button
var _msg: Label
var _addr: LineEdit
var _menu_box: VBoxContainer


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

	var title := _label("NATURE-EM-UP  ·  RESTORE THE EARTH", 16, "pale_sun")
	root.add_child(title)
	root.add_child(_label("The old world burned, froze and poisoned itself. Bring it back.", 6, "grey_light"))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(row)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(32, 32)
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	row.add_child(_portrait)
	var picks := VBoxContainer.new()
	row.add_child(picks)
	_class_btn = _cycler(picks, _cycle_class)
	_basic_btn = _cycler(picks, _cycle_basic)
	_blurb = _label("", 6, "lime")
	root.add_child(_blurb)

	var p := Game.profile
	root.add_child(_label("Seeds %d   ·   Best score %d   ·   First clears %d/%d" % [p.seeds, p.best_score, p.first_clears.size(), Roster.CLASSES.size() * Roster.POLLUTION.size()], 6, "straw"))

	_menu_box = VBoxContainer.new()
	root.add_child(_menu_box)
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu_box.add_child(row2)
	_button(row2, "Play solo", func(): Game.solo(); Game.start_session())
	_button(row2, "Host co-op", _host)
	_addr = LineEdit.new()
	_addr.text = "127.0.0.1"
	_addr.custom_minimum_size.x = 80
	row2.add_child(_addr)
	_button(row2, "Join", _join)
	_button(row2, "Quit", get_tree().quit)

	_lobby_label = _label("", 6, "white")
	root.add_child(_lobby_label)
	_start_btn = _button(root, "Start session", Game.start_session)
	_start_btn.hide()
	_msg = _label(message, 6, "pink")
	root.add_child(_msg)
	root.add_child(_label("Move WASD/stick · Attack J/A · Skill K/X · Dash Shift/B · Joint E/Y", 6, "grey"))

	Game.lobby_changed.connect(_refresh_lobby)
	_refresh_choice()
	_class_btn.grab_focus()


func _label(text: String, size: int, color: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	b.custom_minimum_size.x = 150
	b.gui_input.connect(func(ev: InputEvent):
		for dir in [["ui_left", -1], ["ui_right", 1]]:
			if ev.is_action_pressed(dir[0]):
				cycle.call(dir[1])
				b.accept_event())
	return b


func _cycle_class(step: int) -> void:
	var i := (_class_ids.find(Game.local_choice["class"]) + step + _class_ids.size()) % _class_ids.size()
	var c: String = _class_ids[i]
	Game.set_choice(c, Roster.CLASSES[c].basics[0])
	_refresh_choice()


func _cycle_basic(step: int) -> void:
	var basics: Array = Roster.CLASSES[Game.local_choice["class"]].basics
	var i := (basics.find(Game.local_choice.basic) + step + basics.size()) % basics.size()
	Game.set_choice(Game.local_choice["class"], basics[i])
	_refresh_choice()


func _refresh_choice() -> void:
	var c: Dictionary = Roster.CLASSES[Game.local_choice["class"]]
	_class_btn.text = "<  %s · %s  >" % [c.name, c.theme]
	_basic_btn.text = "<  Basic: %s  >" % Roster.ABILITIES[Game.local_choice.basic].name
	var strong := ", ".join(c.strong.keys().map(func(k): return Roster.POLLUTION[k].name))
	var weak := ", ".join(c.weak.keys().map(func(k): return Roster.POLLUTION[k].name))
	_blurb.text = "%s\nStrong: %s   Weak: %s   Skill: %s" % [c.blurb, strong, weak, Roster.ABILITIES[c.skill].name]
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://art/generated/%s.png" % c.sprite)
	atlas.region = Rect2(0, 0, 16, 16)
	_portrait.texture = atlas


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
