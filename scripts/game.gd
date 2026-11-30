extends Node
## Autoload "Game": input map, palette, meta-progression profile, and the co-op lobby.
## Lives at /root/Game on every peer, so lobby RPCs resolve to the same node everywhere.

signal lobby_changed
signal session_started(seed: int, players: Dictionary, showcase: bool)
signal net_message(text: String)
signal peer_left(id: int)

const PORT := 24680
const MAX_PLAYERS := 4
const PROFILE_PATH := "user://profile.json"

var palette := {}
var profile := {"seeds": 0, "best_score": 0, "runs": 0, "first_clears": {}}
var local_choice := Roster.default_choice("mycelia")
var lobby := {}  # peer_id -> {"class", "basic", "skill", "special"}
var args := {}   # user cmdline args after "--": --flag or --key=value
var in_session := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"
	_load_palette()
	_setup_input()
	load_profile()
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(func(): _register.rpc_id(1, local_choice))
	multiplayer.connection_failed.connect(func(): _drop("Could not reach host"))
	multiplayer.server_disconnected.connect(func(): _drop("Host disconnected"))


func col(name: String) -> Color:
	return palette.get(name, Color.MAGENTA)


func _load_palette() -> void:
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette.json"))
	if not data is Dictionary:
		push_error("art/palette.json missing: add art/*.json to the export filter (docs/PLATFORMS.md)")
		return
	for k in data.colors:
		palette[k] = Color(data.colors[k])


# --- input: keyboard + any gamepad (Xbox/PS/Switch/Steam Deck via SDL mappings) ---

func _setup_input() -> void:
	_bind("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_bind("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_bind("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_bind("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_bind("attack", [KEY_J, KEY_SPACE], [JOY_BUTTON_A])
	_bind("skill", [KEY_K], [JOY_BUTTON_X])
	_bind("dash", [KEY_L, KEY_SHIFT], [JOY_BUTTON_B])
	_bind("special", [KEY_I, KEY_E], [JOY_BUTTON_Y])
	# Godot's built-in ui_accept / ui_cancel have no gamepad buttons: menus need A to press and B to back out
	_bind("ui_accept", [], [JOY_BUTTON_A])
	_bind("ui_cancel", [], [JOY_BUTTON_B])


func _bind(action: String, keys: Array, buttons: Array, axis := -1, axis_dir := 0.0) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		InputMap.action_add_event(action, e)
	if axis >= 0:
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = axis_dir
		InputMap.action_add_event(action, e)


# --- meta progression ---

func load_profile() -> void:
	if FileAccess.file_exists(PROFILE_PATH):
		var data = JSON.parse_string(FileAccess.get_file_as_string(PROFILE_PATH))
		if data is Dictionary:
			profile.merge(data, true)


func save_profile() -> void:
	var f := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(profile, "\t"))


## Applies a finished session to the local profile; returns lines describing what was earned.
func award(score: int, class_id: String, cleansed_types: Array) -> Array:
	var lines := []
	var seeds := score / Roster.SCORE_PER_SEED
	for t in cleansed_types:
		var key := "%s:%s" % [class_id, t]
		if not profile.first_clears.has(key):
			profile.first_clears[key] = true
			seeds += Roster.FIRST_CLEAR_SEEDS
			lines.append("First clear: %s as %s (+%d seeds)" % [Roster.POLLUTION[t].name, Roster.CLASSES[class_id].name, Roster.FIRST_CLEAR_SEEDS])
	profile.seeds += seeds
	profile.runs += 1
	profile.best_score = max(profile.best_score, score)
	if not (args.has("bot_seconds") or args.has("e2e") or args.has("tour")):  # test runs must not touch the player's real progress
		save_profile()
	lines.push_front("Seeds earned: %d  (total %d)" % [seeds, profile.seeds])
	return lines


# --- lobby / networking (host-authoritative, 1-4 players) ---

func is_online() -> bool:
	return not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer)


func host() -> String:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_PLAYERS - 1)
	if err != OK:
		return "Could not host on port %d: %s" % [PORT, error_string(err)]
	multiplayer.multiplayer_peer = peer
	lobby = {1: local_choice.duplicate()}
	lobby_changed.emit()
	return ""


func join(address: String) -> String:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address.strip_edges(), PORT)
	if err != OK:
		return "Could not connect: %s" % error_string(err)
	multiplayer.multiplayer_peer = peer
	return ""


func solo() -> void:
	leave()
	lobby = {1: local_choice.duplicate()}


func leave() -> void:
	if is_online():
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	lobby = {}
	in_session = false


func set_choice(choice: Dictionary) -> void:
	local_choice = choice.duplicate()
	if multiplayer.is_server():
		if lobby.has(1):
			lobby[1] = local_choice.duplicate()
			_publish_lobby()
	elif is_online():
		_register.rpc_id(1, local_choice)


func start_session() -> void:
	if multiplayer.is_server():
		_start.rpc(int(args.get("seed", randi())), lobby, args.has("showcase"))


@rpc("any_peer", "reliable")
func _register(choice: Dictionary) -> void:
	# trust boundary: clients may send anything
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server():
		return
	if in_session or (not lobby.has(id) and lobby.size() >= MAX_PLAYERS):
		_kick.rpc_id(id, "That session already started" if in_session else "The party is full")
		# the client leaves by itself on _kick; this backstop drops it if it doesn't
		get_tree().create_timer(1.0).timeout.connect(func():
			if multiplayer.is_server() and id in multiplayer.get_peers():
				multiplayer.multiplayer_peer.disconnect_peer(id))
		return
	if not Roster.valid_choice(choice):
		return
	lobby[id] = {"class": choice["class"]}
	for slot in Roster.SLOTS:
		lobby[id][slot] = choice[slot]
	_publish_lobby()


@rpc("authority", "reliable")
func _kick(reason: String) -> void:
	_drop(reason)


func _publish_lobby() -> void:
	_lobby_sync.rpc(lobby)
	lobby_changed.emit()


@rpc("authority", "reliable")
func _lobby_sync(new_lobby: Dictionary) -> void:
	lobby = new_lobby
	lobby_changed.emit()


@rpc("authority", "call_local", "reliable")
func _start(seed_value: int, players: Dictionary, showcase: bool) -> void:
	lobby = players
	in_session = true
	session_started.emit(seed_value, players, showcase)


func _on_peer_disconnected(id: int) -> void:
	if multiplayer.is_server() and lobby.has(id):
		lobby.erase(id)
		_publish_lobby()
	peer_left.emit(id)


func _drop(reason: String) -> void:
	leave()
	net_message.emit(reason)
