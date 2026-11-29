extends Node2D
## A character's sprite plus mild marks for its loadout, so every power choice shows on the body.
## Used in-game (player.gd) and on the loadout screen (menu.gd).
##   basic   -> a light tint toward the basic's colour
##   skill   -> a small mote orbiting the character
##   special -> a ground ring that pulses when the special is charged

var class_id := "mycelia"
var basic := ""
var skill := ""
var special := ""
var charged := false
var sprite := Sprite2D.new()
var _mote := Node2D.new()  # skill mark, a child so it draws above the sprite
var _t := 0.0


func _ready() -> void:
	sprite.hframes = 2
	sprite.offset = Vector2(0, -8)
	add_child(sprite)
	add_child(_mote)
	_mote.draw.connect(func(): _mote.draw_circle(Vector2.ZERO, 1.5, _col(skill)))
	set_choice(Roster.default_choice(class_id) if basic == "" else {"class": class_id, "basic": basic, "skill": skill, "special": special})


func set_choice(choice: Dictionary) -> void:
	class_id = choice["class"]
	basic = choice.basic
	skill = choice.skill
	special = choice.special
	sprite.texture = load("res://art/generated/%s.png" % Roster.CLASSES[class_id].sprite)
	sprite.self_modulate = Color.WHITE.lerp(_col(basic), 0.3)
	queue_redraw()


func _col(ability: String) -> Color:
	return Game.col(Roster.ABILITIES[ability].color)


func _process(delta: float) -> void:
	_t += delta
	_mote.position = Vector2(cos(_t * 2.5) * 9, -8 + sin(_t * 2.5) * 4)
	_mote.z_index = 0 if sin(_t * 2.5) > 0.0 else -1  # passes behind the body on the far side of the orbit
	_mote.queue_redraw()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 6, Color(Game.col("ink"), 0.45))
	var ring := 0.6 + (0.25 + 0.15 * sin(_t * 8.0) if charged else 0.0)
	draw_arc(Vector2.ZERO, 8, 0, TAU, 20, Color(_col(special), ring), 1.0 if not charged else 2.0)
	draw_set_transform(Vector2.ZERO)
