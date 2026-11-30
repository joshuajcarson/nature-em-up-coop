extends Node
## End-to-end UI tests, run headless by tools/check.sh:
##   godot --headless --path . -- --e2e=input     keyboard AND gamepad drive the menu and the game
##   godot --headless --path . -- --e2e=visible   everything the player should see is on screen
## Prints "E2E PASS <suite>" or "E2E FAIL <suite>: <reasons>" and exits 0 / 1.

const Session := preload("res://scripts/session/session.gd")

## Common desktop, laptop, Steam Deck and ultrawide sizes. Only the aspect ratio changes the
## 320x180-based layout, but the list doubles as documentation of what we promise to support.
const RESOLUTIONS := [
	Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1366, 768), Vector2i(1600, 900),
	Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(2560, 1440), Vector2i(3840, 2160),
	Vector2i(1024, 768), Vector2i(800, 600), Vector2i(1280, 1024), Vector2i(2560, 1080), Vector2i(3440, 1440),
]

## How each device presses things. Keyboard events carry both keycodes: the game's own actions
## bind physical keys, Godot's built-in ui_* actions bind logical ones.
const DEVICES := {
	"keyboard": {"down": KEY_DOWN, "right": KEY_RIGHT, "accept": KEY_ENTER, "move_right": KEY_D,
		"attack": KEY_J, "skill": KEY_K, "dash": KEY_SHIFT, "special": KEY_E},
	"gamepad": {"down": JOY_BUTTON_DPAD_DOWN, "right": JOY_BUTTON_DPAD_RIGHT, "accept": JOY_BUTTON_A,
		"move_right": "stick", "attack": JOY_BUTTON_A, "skill": JOY_BUTTON_X, "dash": JOY_BUTTON_B, "special": JOY_BUTTON_Y},
}

var main  # scripts/main.gd, set before add_child
var _device := ""
var _fails := []


func _ready() -> void:
	var suite: String = Game.args.e2e
	match suite:
		"input":
			for device in DEVICES:
				await _input_suite(device)
		"visible":
			await _visible_suite()
		_:
			_fails.append("unknown suite '%s'" % suite)
	if _fails.is_empty():
		print("E2E PASS ", suite)
	else:
		print("E2E FAIL %s: %d problem(s)" % [suite, _fails.size()])
		for f in _fails:
			print("  - ", f)
	get_tree().quit(0 if _fails.is_empty() else 1)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_fails.append(what)


## Physics ticks, not render frames: the player reads input in _physics_process, so a tap must span ticks.
func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


# ------------------------------------------------------------------ input: keyboard and gamepad

## Built per device: key codes and gamepad button numbers overlap, so the number alone can't tell them apart.
func _event(code, pressed: bool) -> InputEvent:
	if code is String:  # left stick, right
		var m := InputEventJoypadMotion.new()
		m.axis = JOY_AXIS_LEFT_X
		m.axis_value = 1.0 if pressed else 0.0
		return m
	if _device == "gamepad":
		var j := InputEventJoypadButton.new()
		j.button_index = code
		j.pressed = pressed
		return j
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.pressed = pressed
	return k


func _tap(code, hold := 2) -> void:
	Input.parse_input_event(_event(code, true))
	await _frames(hold)
	Input.parse_input_event(_event(code, false))
	await _frames(2)


func _focused() -> Control:
	return get_viewport().gui_get_focus_owner()


func _input_suite(device: String) -> void:
	_device = device
	var keys: Dictionary = DEVICES[device]
	Game.local_choice = Roster.default_choice("mycelia")
	main.show_menu("")
	await _frames(3)
	_check(_focused() is Button, "%s: menu starts with a focused button" % device)

	# down to the second spirit and select it
	await _tap(keys.down)
	await _tap(keys.accept)
	_check(Game.local_choice["class"] == "solenne", "%s: down + accept selects the second spirit (got %s)" % [device, Game.local_choice["class"]])

	# down to the first power row and change it with right
	var before: String = Game.local_choice.basic
	await _tap(keys.down)
	await _tap(keys.right)
	_check(Game.local_choice.basic != before, "%s: right on a power row changes the power" % device)

	# keep pressing down until Play solo has focus, then press it
	for i in 8:
		var f := _focused()
		if f is Button and f.text == "Play solo":
			break
		await _tap(keys.down)
	var f := _focused()
	_check(f is Button and f.text == "Play solo", "%s: down reaches Play solo (focus on %s)" % [device, f.get("text") if f else "nothing"])
	await _tap(keys.accept)
	await _frames(5)
	var s = main.current
	_check(s is Session, "%s: accept on Play solo starts a run" % device)
	if not s is Session:
		return

	var p = s.local_player()
	await _frames(10)
	var x0: float = p.position.x
	Input.parse_input_event(_event(keys.move_right, true))
	await _frames(20)
	Input.parse_input_event(_event(keys.move_right, false))
	await _frames(2)
	_check(p.position.x > x0 + 5.0, "%s: move right moves the player (%.1f -> %.1f)" % [device, x0, p.position.x])

	await _tap(keys.attack)
	_check(p.cooldown_left(p.choice.basic) > 0.0, "%s: attack button fires the basic attack" % device)
	await _tap(keys.skill)
	_check(p.cooldown_left(p.choice.skill) > 0.0, "%s: skill button fires the skill" % device)
	await _tap(keys.dash)
	_check(p._dash_cd > 0.0, "%s: dash button dashes" % device)
	s.charges[p.peer_id] = Roster.CHARGE_MAX
	var specials: int = s.specials
	await _tap(keys.special)
	await _frames(3)
	_check(s.specials > specials, "%s: special button fires the charged special" % device)

	# auto-aim covers skills and specials too: a creature behind you turns the attack around
	await _aim_check(device, s, p, keys.skill, "skill", "solar_zenith", Vector2(-48, 0))
	await _aim_check(device, s, p, keys.special, "special", "sunspear", Vector2(0, -48))

	s.exited.emit()  # back to the menu, as the results screen's Continue does
	await _frames(3)


## Equip an aimed `ability` in `slot`, put a creature at `offset` (away from where the player faces),
## press the button, and check the attack (and the player) turned toward the creature.
func _aim_check(device: String, s, p, key, slot: String, ability: String, offset: Vector2) -> void:
	p.choice[slot] = ability
	p.facing = -offset.normalized().orthogonal()  # facing sideways, not at the target
	p._cooldowns.clear()
	s.charges[p.peer_id] = Roster.CHARGE_MAX
	var e = s.enemies.values()[0]
	e.position = p.position + offset
	e.target_pos = e.position
	await _tap(key)
	var want := offset.normalized()
	_check(p.facing.dot(want) > 0.95, "%s: %s %s auto-aims at a creature (facing %s, want %s)" % [device, slot, ability, p.facing, want])


# ------------------------------------------------------------------ visible: nothing off-screen or overlapping

func _visible_suite() -> void:
	var locales := TranslationServer.get_loaded_locales()
	if locales.is_empty():
		locales = PackedStringArray(["en"])  # once translations exist, every loaded language is checked
	for locale in locales:
		TranslationServer.set_locale(locale)
		for res in RESOLUTIONS:
			get_tree().root.size = res
			await _frames(2)  # the new size applies a frame later
			var tag := "%s %dx%d" % [locale, res.x, res.y]
			await _visible_screens(tag)


func _visible_screens(tag: String) -> void:
	Game.local_choice = Roster.default_choice("mycelia")
	main.show_menu("")
	await _frames(3)
	_audit(tag + " menu", 15)

	# lobby with a full party and a long network message, the menu's tallest state
	var party := {}
	for id in Game.MAX_PLAYERS:
		party[id + 1] = Roster.default_choice(Roster.CLASSES.keys()[id % Roster.CLASSES.size()])
	Game.lobby = party
	Game.lobby_changed.emit()
	main.current._msg.text = "Could not connect: the host did not answer in time"
	await _frames(2)
	_audit(tag + " menu+lobby", 18)
	Game.lobby = {}

	# a run, pushed into its busiest HUD state: special ready, standing on pollution, a long toast
	Game.solo()
	Game.start_session()
	await _frames(5)
	var s = main.current
	var p = s.local_player()
	var spot: Vector2 = s.world.nearest_polluted(p.position)
	if spot != Vector2.INF:
		p.teleport(spot)
	s.charges[p.peer_id] = Roster.CHARGE_MAX
	s.combos[p.peer_id] = Roster.COMBO_CAP
	s.score = 999999
	s.hud.toast("The Rebirth Grove has awakened. Gather there to finish, or keep cleansing for score.")
	await _frames(3)
	_audit(tag + " hud", 5)

	var hill: Dictionary = s.world.sites.filter(func(x): return x.special)[0]  # every map has a special
	hill.goal = "hold"  # the longest site goal: a special mission with its progress
	hill.hold = Roster.HOLD.time * 0.99
	p.teleport(hill.center)
	await _frames(3)
	_audit(tag + " hud special goal", 5)
	hill.goal = "shelter"  # the longest goal description, with beacon progress
	hill.beacons = [{"pos": hill.center, "done": false}, {"pos": hill.center, "done": true}, {"pos": hill.center, "done": false}]
	hill.lit = 0
	hill.left = Roster.SHELTER.time
	await _frames(3)
	_audit(tag + " hud shelter goal", 5)

	p.teleport(s.world.grove_center)  # off the sites, so the grove-open objective shows
	s.sites_done = s.world.sites.size()  # grove-open objective is the longest one
	await _frames(2)
	_audit(tag + " hud grove-open", 4)

	var lines := ["Seeds earned: 9999  (total 99999)"]
	for t in Roster.POLLUTION:
		lines.append("First clear: %s as %s (+%d seeds)" % [Roster.POLLUTION[t].name, Roster.CLASSES["solenne"].name, Roster.FIRST_CLEAR_SEEDS])
	s.hud.toast("")
	s.hud.show_results({"score": 999999, "time": 2700.0, "sites": 6, "of": 6, "event": true}, lines)
	await _frames(3)
	_audit(tag + " results", 10)
	s.exited.emit()
	await _frames(3)


## Every visible text and widget must sit fully inside the visible area, and no two may overlap.
## `expect` is a floor on what must be found, so an audit that sees nothing can't pass by accident.
func _audit(where: String, expect: int) -> void:
	var view := get_viewport().get_visible_rect()
	var items := []  # [node, rect]
	_collect(get_tree().root, items)
	if Game.args.has("verbose"):
		print("%s: %d items: %s" % [where, items.size(), ", ".join(items.map(func(it): return _name(it[0]).left(18).replace(char(10), " ")))])
	_check(items.size() >= expect, "%s: found only %d visible items, expected at least %d" % [where, items.size(), expect])
	for it in items:
		var r: Rect2 = it[1]
		if not view.grow(0.5).encloses(r):
			_fails.append("%s: '%s' is cut off (%s outside %s)" % [where, _name(it[0]), r, view])
	for i in items.size():
		for j in range(i + 1, items.size()):
			var a: Control = items[i][0]
			var b: Control = items[j][0]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var overlap: Rect2 = items[i][1].intersection(items[j][1])
			if overlap.get_area() > 1.0:
				_fails.append("%s: '%s' overlaps '%s'" % [where, _name(a), _name(b)])


func _collect(n: Node, out: Array) -> void:
	if n is CanvasItem and not n.is_visible_in_tree():
		return
	if n is Control and _shown(n):
		var r := _drawn_rect(n)
		if r.has_area():
			out.append([n, r])
	for c in n.get_children():
		_collect(c, out)


## Text, buttons, inputs, pictures and the minimap count; layout containers and full-screen
## backgrounds or overlays do not.
func _shown(c: Control) -> bool:
	var view := get_viewport().get_visible_rect().size
	if c is Container or c is ColorRect or (c.size.x >= view.x and c.size.y >= view.y):  # layout, backgrounds, overlays
		return false
	var a := 1.0
	var n: Node = c
	while n is CanvasItem:
		a *= n.modulate.a
		n = n.get_parent()
	if a < 0.05:
		return false
	if c is Label:
		return c.text.strip_edges() != ""
	return c is BaseButton or c is LineEdit or c is TextureRect or (c.get_class() == "Control" and c.get_script() != null)  # e.g. the minimap


## A label's real ink is its characters, not its (often full-width) box.
func _drawn_rect(c: Control) -> Rect2:
	var xf := c.get_global_transform()
	if c is Label:
		var r := Rect2()
		var first := true
		for i in c.text.length():
			if c.text[i] in [" ", "\n", "\t"]:
				continue
			var b: Rect2 = xf * c.get_character_bounds(i)
			if b.has_area():
				r = b if first else r.merge(b)
				first = false
		return r
	return c.get_global_rect()


func _name(c: Control) -> String:
	var t = c.get("text")
	return t.left(40) if t is String and t != "" else c.get_class() + ":" + c.name
