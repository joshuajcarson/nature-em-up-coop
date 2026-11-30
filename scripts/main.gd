extends Node
## Root: swaps between the menu and a session. Also drives headless test modes:
##   -- --autotest [--class=solenne] [--bot_seconds=20]   solo bot run
##   -- --host --bot_seconds=20                             host, auto-start when a 2nd player joins
##   -- --join=127.0.0.1 --bot_seconds=20                   join as a bot client
##   -- --e2e=input | --e2e=visible                         end-to-end UI tests (tests/e2e.gd)
##   -- --tour[=OUT_DIR] [--seed=N] [--showcase]           screenshot the grove and every area (tests/tour.gd)

const Menu := preload("res://scripts/menu.gd")
const Session := preload("res://scripts/session/session.gd")

var current: Node


func _ready() -> void:
	Game.session_started.connect(_on_session_started)
	Game.net_message.connect(show_menu)
	var a := Game.args
	if a.has("class"):
		Game.local_choice = Roster.default_choice(a["class"])
	for slot in Roster.SLOTS:  # test runs can pick any option: --basic= --skill= --special=
		var pick := Game.local_choice.duplicate()
		pick[slot] = a.get(slot, pick[slot])
		if Roster.valid_choice(pick):
			Game.local_choice = pick
	if a.has("autotest"):
		Game.solo()
		Game.start_session()
	elif a.has("host"):
		print(Game.host())
		Game.lobby_changed.connect(func():
			if Game.lobby.size() >= int(a.get("players", "2")) and current == null:
				Game.start_session())
	elif a.has("join"):
		print(Game.join(a["join"]))
	elif a.has("e2e"):
		var t: Node = load("res://tests/e2e.gd").new()  # loaded by path: tests/ isn't exported
		t.main = self
		add_child(t)
	elif a.has("tour"):
		var t: Node = load("res://tests/tour.gd").new()
		t.main = self
		add_child(t)
	else:
		show_menu("")


func show_menu(message: String) -> void:
	if Game.args.has("bot_seconds"):  # test runs never wait on a human
		print("NET: ", message)
		get_tree().quit(2)
		return
	_clear()
	var m := Menu.new()
	m.message = message
	current = m
	add_child(m)


func _on_session_started(seed_value: int, players: Dictionary, showcase: bool) -> void:
	_clear()
	var s := Session.new()
	s.name = "Session"  # same node path on every peer so RPCs resolve
	s.setup(seed_value, players, showcase)
	s.exited.connect(func():
		Game.leave()
		show_menu(""))
	current = s
	add_child(s)


func _clear() -> void:
	if current:
		current.queue_free()
		remove_child(current)
		current = null
