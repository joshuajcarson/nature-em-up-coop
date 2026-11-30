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

## Kinds whose walk makes a sound on every step: the Dust Husk's scrap-iron leg grinds (docs/vision/areas/barren.md).
const STEP_SOUNDS := {"dusthusk": ["res://audio/sfx/husk_grind_1.wav", "res://audio/sfx/husk_grind_2.wav", "res://audio/sfx/husk_grind_3.wav"]}


func setup(enemy_id: int, spawn: Dictionary) -> void:
	id = enemy_id
	type = spawn.type
	kind = Roster.POLLUTION[type].enemy
	site = spawn.site
	elite = spawn.elite
	max_hp = Roster.POLLUTION[type].hp * (Roster.ELITE.hp if elite else 1.0)
	hp = max_hp
	position = spawn.pos
	home = position
	target_pos = position


func _ready() -> void:
	_sprite.texture = load("res://art/generated/%s.png" % kind)
	_sprite.hframes = 2
	_sprite.offset = Vector2(0, -8)
	if elite:
		_sprite.scale = Vector2(2, 2)
		_sprite.modulate = Game.col("pale_sun").lerp(Color.WHITE, 0.5)
	add_child(_sprite)
	if STEP_SOUNDS.has(kind):
		var mix := AudioStreamRandomizer.new()  # a random variant and pitch per step, so it never loops audibly
		for path in STEP_SOUNDS[kind]:
			mix.add_stream(-1, load(path))
		mix.random_pitch = 1.15
		_step_sfx = AudioStreamPlayer2D.new()
		_step_sfx.stream = mix
		_step_sfx.volume_db = -6.0 if elite else -10.0
		_step_sfx.pitch_scale = 0.8 if elite else 1.0  # elites are bigger: a deeper grind
		_step_sfx.max_distance = 220.0
		add_child(_step_sfx)
	_last_pos = position


func speed() -> float:
	return Roster.POLLUTION[type].speed * (Roster.ELITE.speed if elite else 1.0)


func flies() -> bool:
	return Roster.POLLUTION[type].flies


func _process(delta: float) -> void:
	if not multiplayer.is_server():
		position = position.lerp(target_pos, minf(1.0, delta * 12.0))
	var before := int(_anim) % 2
	_anim += delta * 4.0
	_sprite.frame = int(_anim) % 2
	if _step_sfx and before == 1 and _sprite.frame == 0 and position.distance_to(_last_pos) > 0.5:
		_step_sfx.play()  # the foot comes down, and only while actually walking
	_last_pos = position
	queue_redraw()


func _draw() -> void:
	var r := 10.0 if elite else 6.0
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, r, Color(Game.col("ink"), 0.4))
	draw_set_transform(Vector2.ZERO)
	if hp < max_hp:
		var w := 20.0 if elite else 12.0
		var top := -34.0 if elite else -19.0
		draw_rect(Rect2(-w / 2, top, w, 2), Game.col("ink"))
		draw_rect(Rect2(-w / 2, top, w * hp / max_hp, 2), Game.col("red"))
