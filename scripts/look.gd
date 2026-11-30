extends Node2D
## A character's animated sprite (four facings, walk and power-cast, from art/creatures/<sprite>/) plus mild marks for its loadout, so every power choice shows on the body.
## Used in-game (player.gd) and on the loadout screen (menu.gd).
##   basic   -> a light tint toward the basic's colour
##   skill   -> a small mote orbiting the character
##   special -> a ground ring that pulses when the special is charged, and dims while dash cools down

var choice := {}  # loadout {class, basic, skill, special}
var charged := false
var dash_ready := true  # the ground ring dims while dash is cooling down
var body := AnimatedSprite2D.new()
var _mote := Node2D.new()  # skill mark, a child so it draws above the sprite
var _t := 0.0
var _casting := false

const Sheet := preload("res://scripts/sheet.gd")
const ANIMS := ["walk_right", "walk_down", "walk_up", "cast_right", "cast_down", "cast_up"]


func _ready() -> void:
	body.animation_finished.connect(func(): _casting = false)  # only the cast animations don't loop
	add_child(body)
	add_child(_mote)
	_mote.draw.connect(func(): _mote.draw_circle(Vector2.ZERO, 1.5, _col(choice.skill)))


func set_choice(loadout: Dictionary) -> void:
	choice = loadout
	var frames := Sheet.load_creature("res://art/creatures/%s" % Roster.CLASSES[choice["class"]].sprite, ANIMS)
	for anim in ANIMS:
		frames.set_animation_loop(anim, anim.begins_with("walk"))
	body.sprite_frames = frames
	body.offset = Vector2(0, -frames.get_frame_texture("walk_down", 0).get_height() / 2.0 + 1)  # feet on the ground point
	_casting = false
	animate(Vector2.DOWN, false)
	body.self_modulate = Color.WHITE.lerp(_col(choice.basic), 0.3)
	queue_redraw()


## Walk (or stand) toward `facing`; a cast in progress plays out first.
func animate(facing: Vector2, moving: bool) -> void:
	if _casting:
		return
	var anim := "walk_" + _dir(facing)
	body.flip_h = facing.x < -0.1
	if String(body.animation) != anim or (moving and not body.is_playing()):
		body.play(anim)
	if not moving:
		body.stop()  # stand on the first frame


## Power-use animation toward `dir`.
func cast(dir: Vector2) -> void:
	_casting = true
	body.flip_h = dir.x < -0.1
	body.stop()
	body.play("cast_" + _dir(dir))


static func _dir(v: Vector2) -> String:
	if absf(v.x) >= absf(v.y):
		return "right"  # left is the mirror
	return "down" if v.y > 0 else "up"


func _col(ability: String) -> Color:
	return Game.col(Roster.ABILITIES[ability].color)


func _process(delta: float) -> void:
	_t += delta
	_mote.position = Vector2(cos(_t * 2.5) * 9, -10 + sin(_t * 2.5) * 4)
	_mote.z_index = 0 if sin(_t * 2.5) > 0.0 else -1  # passes behind the body on the far side of the orbit
	_mote.queue_redraw()
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.45))
	draw_circle(Vector2.ZERO, 6, Color(Game.col("ink"), 0.45))
	var ring := (0.6 + (0.25 + 0.15 * sin(_t * 8.0) if charged else 0.0)) * (1.0 if dash_ready else 0.35)
	draw_arc(Vector2.ZERO, 8, 0, TAU, 20, Color(_col(choice.special), ring), 1.0 if not charged else 2.0)
	draw_set_transform(Vector2.ZERO)
