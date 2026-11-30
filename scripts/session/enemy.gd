extends Node2D
## A pollution creature. The host runs its AI (session.gd); clients only interpolate.

var id := 0
var type := "toxic"        # pollution type
var kind := "sludgeling"   # sprite name
var site := 0
var elite := false
var hp := 30.0
var max_hp := 30.0
var home := Vector2.ZERO
var hit_cd := 0.0
var wander := Vector2.ZERO
var wander_t := 0.0
var target_pos := Vector2.ZERO
var _sprite := Sprite2D.new()
var _anim := 0.0
var _step_sfx: AudioStreamPlayer2D  # footstep sound, for kinds that have one (STEP_SOUNDS)
var _last_pos := Vector2.ZERO
var _body: AnimatedSprite2D  # directional animated sprite, for kinds with a creature folder (CREATURES)
var _height := 16.0          # drawn height, for the health bar
var _face_left := false
var _attack_t := 0.0         # attack animation still playing (every peer)
# host-only move state (session.gd _enemy_ai)
var windup := 0.0            # winding up a hit; it lands when this runs out
var strike_at := 0               # peer the wind-up is aimed at
var move_cd := 0.0
var swoop_t := 0.0
var swoop_dir := Vector2.ZERO
var trail_t := 0.0

const Sheet := preload("res://scripts/sheet.gd")
## Kinds drawn from a creature prototype folder (art/creatures/<id>/, see the Creature Lab) instead of a placeholder.
const CREATURES := {"dusthusk": "res://art/creatures/dust_husk", "sludgeling": "res://art/creatures/sludgeling",
		"blightmoth": "res://art/creatures/blightmoth", "frostwraith": "res://art/creatures/frostwraith",
		"mortar_pit": "res://art/creatures/mortar_pit"}
## 4 frames each; left mirrors right (docs/FORGE_SETUP.md §5). Walkers also wind up and strike (attack_*).
const WALKER_ANIMS := ["front", "walk_right", "walk_up", "attack_right", "attack_down", "attack_up"]
const STILL_ANIMS := {"mortar_pit": ["front"]}  # stationary: front is its firing cycle
const STEP_FRAMES := {"front": [0], "walk_right": [2], "walk_up": [0]}  # where the iron leg comes down

## Kinds whose walk makes a sound on some steps (Roster.STEP_SOUND_CHANCE): the Dust Husk's scrap-iron leg grinds (docs/vision/areas/barren.md).
const STEP_SOUNDS := {"dusthusk": ["res://audio/sfx/husk_grind_1.wav", "res://audio/sfx/husk_grind_2.wav", "res://audio/sfx/husk_grind_3.wav"]}


func setup(enemy_id: int, spawn: Dictionary) -> void:
	id = enemy_id
	type = spawn.type
	kind = spawn.get("kind", Roster.POLLUTION[type].enemy)
	site = spawn.site
	elite = spawn.elite
	max_hp = Roster.MOVES.get(kind, {}).get("hp", Roster.POLLUTION[type].hp) * (Roster.ELITE.hp if elite else 1.0)
	hp = max_hp
	position = spawn.pos
	home = position
	target_pos = position


func _ready() -> void:
	var frames: SpriteFrames = Sheet.load_creature(CREATURES[kind], anims(kind)) if CREATURES.has(kind) else null
	if frames:
		_body = AnimatedSprite2D.new()
		_body.sprite_frames = frames
		var h := float(frames.get_frame_texture("front", 0).get_height())
		_body.offset = Vector2(0, -h / 2 + 1)  # feet on the ground point
		if elite:
			_body.scale = Vector2(1.5, 1.5)
			_body.modulate = Game.col("pale_sun").lerp(Color.WHITE, 0.5)
		_height = h * _body.scale.y
		_body.frame_changed.connect(_on_body_frame)
		add_child(_body)
		_body.play("front")
	else:  # placeholder: 2-frame 16x16 sheet
		_sprite.texture = load("res://art/generated/%s.png" % kind)
		_sprite.hframes = 2
		_sprite.offset = Vector2(0, -8)
		if elite:
			_sprite.scale = Vector2(2, 2)
			_sprite.modulate = Game.col("pale_sun").lerp(Color.WHITE, 0.5)
		_height = 16.0 * _sprite.scale.y
		add_child(_sprite)
	if STEP_SOUNDS.has(kind):
		var mix := AudioStreamRandomizer.new()  # a random variant and pitch per step, so it never loops audibly
		for path in STEP_SOUNDS[kind]:
			mix.add_stream(-1, load(path))
		mix.random_pitch = 1.15
		_step_sfx = AudioStreamPlayer2D.new()
		_step_sfx.stream = mix
		_step_sfx.volume_db = -10.0 if elite else -14.0
		_step_sfx.pitch_scale = 0.8 if elite else 1.0  # elites are bigger: a deeper grind
		_step_sfx.max_distance = 220.0
		add_child(_step_sfx)
	_last_pos = position


static func anims(of_kind: String) -> Array:
	return STILL_ANIMS.get(of_kind, WALKER_ANIMS)


func still() -> bool:
	return STILL_ANIMS.has(kind)


## Every peer: wind up toward `dir` (session.gd _enemy_attack); a stationary creature plays its firing cycle once.
func attack(dir: Vector2, time: float) -> void:
	_attack_t = time
	if not _body:
		return
	var anim := "front"
	if not still():
		anim = "attack_down"
		if absf(dir.x) >= absf(dir.y):
			anim = "attack_right"
			_face_left = dir.x < 0
		elif dir.y < 0:
			anim = "attack_up"
	_body.flip_h = _face_left and anim == "attack_right"
	_body.play(anim)
	_body.frame = 0


func speed() -> float:
	return Roster.POLLUTION[type].speed * (Roster.ELITE.speed if elite else 1.0)


func flies() -> bool:
	return Roster.POLLUTION[type].flies


func _process(delta: float) -> void:
	if not multiplayer.is_server():
		position = position.lerp(target_pos, minf(1.0, delta * 12.0))
	_attack_t -= delta
	if _body:
		if _attack_t <= 0.0:  # the attack plays its own animation
			_animate_body(position - _last_pos)
	else:
		var before := int(_anim) % 2
		_anim += delta * 4.0
		_sprite.frame = int(_anim) % 2
		if _step_sfx and before == 1 and _sprite.frame == 0 and position.distance_to(_last_pos) > 0.5 and randf() < Roster.STEP_SOUND_CHANCE:
			_step_sfx.play()  # the foot comes down, and only while actually walking
	_last_pos = position
	queue_redraw()


## Walks toward the direction of travel (front, back, or right; left mirrors right); stands on frame 0 when still.
func _animate_body(moved: Vector2) -> void:
	if moved.length() <= 0.05:
		if _body.is_playing():
			_body.stop()
			_body.frame = 0
		return
	var anim := "front"
	if absf(moved.x) >= absf(moved.y):
		anim = "walk_right"
		_face_left = moved.x < 0
	elif moved.y < 0:
		anim = "walk_up"
	_body.flip_h = _face_left and anim == "walk_right"
	if _body.animation != anim or not _body.is_playing():
		_body.play(anim)


func _on_body_frame() -> void:
	if _step_sfx and _body.is_playing() and _body.frame in STEP_FRAMES.get(String(_body.animation), []) 			and randf() < Roster.STEP_SOUND_CHANCE:
		_step_sfx.play()


func _draw() -> void:
	var r := 10.0 if elite else 6.0
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, r, Color(Game.col("ink"), 0.4))
	draw_set_transform(Vector2.ZERO)
	if hp < max_hp:
		var w := 20.0 if elite else 12.0
		var top := -_height - 3.0
		draw_rect(Rect2(-w / 2, top, w, 2), Game.col("ink"))
		draw_rect(Rect2(-w / 2, top, w * hp / max_hp, 2), Game.col("red"))
