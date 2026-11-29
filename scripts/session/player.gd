extends Node2D
## A player character. The owning peer moves it (client-authoritative movement is fine for
## co-op); everyone else interpolates. Abilities are requested from the host, which resolves them.

var peer_id := 1
var class_id := "mycelia"
var basic_id := "spore_burst"
var skill_id := "mycelium_bloom"
var special_id := "great_decomposer"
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
var _anim := 0.0
var _send_timer := 0.0
var _look := Look.new()
var _bot_goal := Vector2.INF


func _ready() -> void:
	_look.class_id = class_id
	_look.basic = basic_id
	_look.skill = skill_id
	_look.special = special_id
	add_child(_look)
	_target_pos = position


func _draw() -> void:
	if is_local and session.players.size() > 1:
		draw_colored_polygon([Vector2(-2, -20), Vector2(2, -20), Vector2(0, -17)], Game.col("pale_sun"))


func _physics_process(delta: float) -> void:
	visible = not dead
	for k in _cooldowns:
		_cooldowns[k] = maxf(0.0, _cooldowns[k] - delta)
	_dash_cd = maxf(0.0, _dash_cd - delta)
	if is_local:
		if not dead:
			_local_control(delta)
		_send_timer -= delta
		if _send_timer <= 0.0:
			_send_timer = 0.05
			session.send_pos(position, facing, moving)
	else:
		position = position.lerp(_target_pos, minf(1.0, delta * 15.0))
	_anim += delta * (8.0 if moving else 0.0)
	_look.sprite.frame = int(_anim) % 2
	_look.sprite.flip_h = facing.x < -0.1
	_look.charged = session.charge_of(peer_id) >= Roster.CHARGE_MAX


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
		speed *= 3.0
		dir = facing
	elif (Input.is_action_just_pressed("dash") and not bot) and _dash_cd <= 0.0:
		_dash_time = 0.15
		_dash_cd = 0.8
	var step := dir.limit_length(1.0) * speed * delta
	# axis-separated so you slide along walls
	if session.world.is_walkable(position + Vector2(step.x, 0)):
		position.x += step.x
	if session.world.is_walkable(position + Vector2(0, step.y)):
		position.y += step.y

	if _wants("attack"):
		_use(basic_id)
	if _wants("skill"):
		_use(skill_id)
	if _wants("special") and session.charge_of(peer_id) >= Roster.CHARGE_MAX and _cooldowns.get("special", 0.0) <= 0.0:
		_cooldowns["special"] = Roster.SPECIAL_SYNC_WINDOW + 0.4  # no resend while the host decides
		session.request_special(position, session.aim(position, facing, 200.0))


func _wants(action: String) -> bool:
	if bot:
		return _bot_wants(action)
	return Input.is_action_pressed(action) if action == "attack" else Input.is_action_just_pressed(action)


func _use(ability: String) -> void:
	if _cooldowns.get(ability, 0.0) > 0.0:
		return
	var ab: Dictionary = Roster.ABILITIES[ability]
	_cooldowns[ability] = ab.cooldown
	var dir := facing
	if ability == basic_id and ab.shape in ["line", "cone", "projectile"]:
		dir = session.aim(position, facing, ab.get("length", ab.get("range", ab.get("radius", 40.0))) + Roster.AUTO_AIM_SLACK)
		facing = dir
	session.request_ability(ability, position, dir)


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
