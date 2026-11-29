extends Node2D
## A pollution creature. The host runs its AI (session.gd); clients only interpolate.

const STATS := {
	"sludgeling": {"speed": 30.0, "hp": 30.0, "flies": false},
	"blightmoth": {"speed": 46.0, "hp": 22.0, "flies": true},
	"frostwraith": {"speed": 38.0, "hp": 34.0, "flies": true},
	"dusthusk": {"speed": 34.0, "hp": 40.0, "flies": false},
}

var id := 0
var type := "toxic"        # pollution type
var kind := "sludgeling"   # sprite / stats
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


func setup(enemy_id: int, spawn: Dictionary) -> void:
	id = enemy_id
	type = spawn.type
	kind = Roster.POLLUTION[type].enemy
	site = spawn.site
	elite = spawn.elite
	max_hp = STATS[kind].hp * (4.0 if elite else 1.0)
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


func speed() -> float:
	return STATS[kind].speed * (0.8 if elite else 1.0)


func flies() -> bool:
	return STATS[kind].flies


func _process(delta: float) -> void:
	if not multiplayer.is_server():
		position = position.lerp(target_pos, minf(1.0, delta * 12.0))
	_anim += delta * 4.0
	_sprite.frame = int(_anim) % 2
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
