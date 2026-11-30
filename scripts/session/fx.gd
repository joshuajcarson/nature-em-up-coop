extends Node2D
## Short-lived ability visual, drawn with primitives in palette colors. Purely cosmetic:
## the host resolves the gameplay effect separately.

var shape := "circle"
var data := {}
var dir := Vector2.RIGHT
var color := Color.WHITE
var duration := 0.25
var _t := 0.0


func setup(ability: Dictionary, pos: Vector2, facing: Vector2) -> void:
	data = ability
	shape = ability.get("shape", "circle")
	position = pos
	dir = facing.normalized() if facing.length() > 0.01 else Vector2.DOWN
	color = Game.col(ability.get("color", "white"))
	match shape:
		"projectile":
			duration = ability.range / ability.speed
		"zone", "telegraph":
			duration = ability.duration
		"joint":
			duration = 0.8
	z_index = 5


func _process(delta: float) -> void:
	_t += delta
	if shape == "projectile":
		position += dir * data.speed * delta
	if _t >= duration:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var k := _t / duration
	var c := Color(color, 1.0 - k * 0.7)
	match shape:
		"circle":
			draw_circle(Vector2.ZERO, data.radius * (0.5 + k * 0.5), Color(c, c.a * 0.35))
			draw_arc(Vector2.ZERO, data.radius * (0.5 + k * 0.5), 0, TAU, 24, c, 2)
		"line":
			var end: Vector2 = dir * data.length
			draw_line(Vector2.ZERO, end, Color(c, c.a * 0.5), data.width)
			draw_line(Vector2.ZERO, end, c, 2)
		"cone":
			var half := deg_to_rad(data.angle / 2)
			var pts := PackedVector2Array([Vector2.ZERO])
			for i in 9:
				pts.append(dir.rotated(lerpf(-half, half, i / 8.0)) * data.radius * (0.6 + k * 0.4))
			draw_colored_polygon(pts, Color(c, c.a * 0.45))
		"projectile":
			draw_circle(Vector2.ZERO, 4, c)
			draw_circle(-dir * 5, 2.5, Color(c, c.a * 0.5))
		"zone":
			var pulse := 0.85 + 0.15 * sin(_t * 8.0)
			draw_circle(Vector2.ZERO, data.radius * pulse, Color(color, 0.18))
			draw_arc(Vector2.ZERO, data.radius * pulse, 0, TAU, 32, Color(color, 0.6), 1)
		"telegraph":  # a heavy hit lands here when it fills (docs/vision/areas/barren.md); each attack has its own shape
			match data.get("style", "circle"):
				"ring":  # a shockwave widening out from the creature; a gap (Spill Colossus) is the way out
					var half := deg_to_rad(data.get("gap", 0.0) / 2)
					var from := dir.angle() + half
					draw_arc(Vector2.ZERO, data.radius * k, from, from + TAU - half * 2, 32, Color(color, 0.4 + 0.6 * k), 2)
					draw_arc(Vector2.ZERO, data.radius, from, from + TAU - half * 2, 32, Color(color, 0.35), 1)
					if half > 0.0:  # the gap's edges, so it reads at a glance
						for a in [from, from + TAU - half * 2]:
							draw_line(Vector2.from_angle(a) * data.radius * 0.3, Vector2.from_angle(a) * data.radius, Color(color, 0.6), 1)
				"line":  # a lane that fills up its width
					var end: Vector2 = dir * data.length
					draw_line(Vector2.ZERO, end, Color(color, 0.2 + 0.4 * k), maxf(1.0, data.width * 2.0 * k))
					draw_line(Vector2.ZERO, end, color, 1)
				"cone":
					var half := deg_to_rad(data.angle / 2)
					var pts := PackedVector2Array([Vector2.ZERO])
					for i in 9:
						pts.append(dir.rotated(lerpf(-half, half, i / 8.0)) * data.radius)
					draw_colored_polygon(pts, Color(color, 0.15 + 0.4 * k))
					draw_polyline(pts + PackedVector2Array([Vector2.ZERO]), color, 1)
				_:  # outline to solid
					draw_circle(Vector2.ZERO, data.radius * k, Color(color, 0.25 + 0.35 * k))
					draw_arc(Vector2.ZERO, data.radius, 0, TAU, 32, color, 1)
		"joint":
			for r in 3:
				draw_arc(Vector2.ZERO, data.radius * clampf(k * 1.4 - r * 0.15, 0, 1), 0, TAU, 48, c, 3)
			draw_circle(Vector2.ZERO, data.radius * k, Color(c, 0.15 * (1 - k)))
