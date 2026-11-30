extends Node2D
## A player character. The owning peer moves it (client-authoritative movement is fine for
## co-op); everyone else interpolates. Abilities are requested from the host, which resolves them.

var peer_id := 1
var choice := {}          # loadout {class, basic, skill, special}, set by session.gd
var class_id: String:
	get: return choice["class"]
var is_local := false
var bot := false          # test mode: drives itself
var dead := false
var facing := Vector2.DOWN
var moving := false

const Look := preload("res://scripts/look.gd")

var session               # set by session.gd
var _target_pos := Vector2.ZERO
var _cooldowns := {}
var _dash_time := 0.0
var _dash_cd := 0.0
var _send_timer := 0.0
var _look := Look.new()
var _bot_goal := Vector2.INF
var _chill_t := 0.0             # Frost Wraith's touch: slowed, tinted ice (every peer)
var _knock := Vector2.ZERO      # Dust Husk's shove, px/s, decaying (owning peer)
const KNOCK_DECAY := 8.0        # the shove covers about its speed / KNOCK_DECAY px


func _ready() -> void:
	_look.set_choice(choice)
	add_child(_look)
	_target_pos = position


func _draw() -> void:
	if is_local and session.players.size() > 1:
		draw_colored_polygon([Vector2(-2, -27), Vector2(2, -27), Vector2(0, -24)], Game.col("pale_sun"))


func _physics_process(delta: float) -> void:
	visible = not dead
	for k in _cooldowns:
		_cooldowns[k] = maxf(0.0, _cooldowns[k] - delta)
	_dash_cd = maxf(0.0, _dash_cd - delta)
	_chill_t = maxf(0.0, _chill_t - delta)
	_look.modulate = Game.col("ice") if _chill_t > 0.0 else Color.WHITE
	if is_local:
		if not dead:
			_local_control(delta)
		_send_timer -= delta
		if _send_timer <= 0.0:
			_send_timer = 0.05
			session.send_pos(position, facing, moving)
	else:
		position = position.lerp(_target_pos, minf(1.0, delta * 15.0))
	_look.animate(facing, moving)
	_look.charged = session.charge_of(peer_id) >= Roster.CHARGE_MAX
	_look.dash_ready = _dash_cd <= 0.0  # only counts down on the owning peer, so others always look ready


## Every peer: this character just used a power (session.gd _fx).
func cast(dir: Vector2) -> void:
	_look.cast(dir)


## Every peer: a creature's hit with an effect (session.gd _struck).
func struck(kind: String, push: Vector2) -> void:
	match kind:
		"frostwraith":
			_chill_t = Roster.MOVES.frostwraith.chill_time
		_:
			if Roster.MOVES.get(kind, {}).has("shove"):  # Dust Husk, Fallout Hulk
				_knock = push * Roster.MOVES[kind].shove * KNOCK_DECAY


func remote_update(pos: Vector2, dir: Vector2, is_moving: bool) -> void:
	_target_pos = pos
	facing = dir
	moving = is_moving


func teleport(pos: Vector2) -> void:
	position = pos
	_target_pos = pos


func _local_control(delta: float) -> void:
	var dir := _bot_dir(delta) if bot else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	moving = dir.length() > 0.1
	if moving:
		facing = dir.normalized()
	var speed: float = Roster.CLASSES[class_id].speed
	if _dash_time > 0.0:
		_dash_time -= delta
		speed *= Roster.DASH_SPEED
		dir = facing
	elif (Input.is_action_just_pressed("dash") and not bot) and _dash_cd <= 0.0:
		_dash_time = Roster.DASH_TIME
		_dash_cd = Roster.DASH_COOLDOWN
	if _chill_t > 0.0:
		speed *= Roster.MOVES.frostwraith.chill_speed
	var step := dir.limit_length(1.0) * speed * delta + _knock * delta
	_knock = _knock.lerp(Vector2.ZERO, minf(1.0, delta * KNOCK_DECAY))
	# axis-separated so you slide along walls
	if session.world.is_walkable(position + Vector2(step.x, 0)):
		position.x += step.x
	if session.world.is_walkable(position + Vector2(0, step.y)):
		position.y += step.y

	if _wants("attack"):
		_use(choice.basic)
	if _wants("skill"):
		_use(choice.skill)
	if _wants("special") and session.charge_of(peer_id) >= Roster.CHARGE_MAX and _cooldowns.get("special", 0.0) <= 0.0:
		_cooldowns["special"] = Roster.SPECIAL_SYNC_WINDOW + 0.4  # no resend while the host decides
		session.request_special(_aim(Roster.ABILITIES[choice.special]))


func _wants(action: String) -> bool:
	if bot:
		return _bot_wants(action)
	return Input.is_action_pressed(action) if action == "attack" else Input.is_action_just_pressed(action)


func _use(ability: String) -> void:
	if _cooldowns.get(ability, 0.0) > 0.0:
		return
	var ab: Dictionary = Roster.ABILITIES[ability]
	_cooldowns[ability] = ab.cooldown
	session.request_ability(ability, position, _aim(ab))


## Direction to cast `ab`: auto-aimed for directional abilities (and the character turns to face it).
func _aim(ab: Dictionary) -> Vector2:
	if ab.shape in Roster.AIMED_SHAPES:
		facing = session.aim(position, facing, ab)
	return facing


func cooldown_left(ability: String) -> float:
	return _cooldowns.get(ability, 0.0)


# --- bot used by headless tests: walk to the nearest live site, attack when close ---

func _bot_dir(_delta: float) -> Vector2:
	var goal: Vector2 = session.bot_goal(position)
	_bot_goal = goal
	if Game.args.has("trace") and Engine.get_physics_frames() % 300 == 0:
		var gi: int = session.world.cell_at(goal)
		print("TRACE t=%d pos=%s goal=%s goal_cell=%d tox=%.2f next=%s" % [session.elapsed, position, goal, session.world.cells[gi] if gi >= 0 else -1, session.world.toxicity[gi] if gi >= 0 else -1.0, session.world.path_next(position, goal)])
	if goal == Vector2.INF:
		return Vector2.ZERO
	var to := goal - position
	if to.length() > 1:
		facing = to.normalized()
	if to.length() < 12:
		return Vector2.ZERO
	return (session.world.path_next(position, goal) - position).normalized()


func _bot_wants(action: String) -> bool:
	match action:
		"attack":
			return session.enemy_near(position, 50) or (not session.grove_open() and position.distance_to(_bot_goal) < 28.0)
		"skill":
			return session.enemy_near(position, 40)
		"special":
			# in co-op, wait until a partner is charged too so tests exercise the joint attack
			var busy: bool = session.enemy_near(position, 60) or session.world.is_polluted(session.world.cell_at(position))
			return busy and (session.players.size() == 1 or session.partner_charged(peer_id))
	return false
