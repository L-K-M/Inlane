extends Control
## The steel ball: up the shooter lane, over the arch and down to a table.

signal landed

const RADIUS := 22.0
const LANE := Vector2(1056, 1560)
const TOP := 150.0
## Seconds until the ball is at the top of the lane, over its table, and on it.
const UP := 0.38
const OVER := 0.62
const DOWN := 1.0

var flying := false
var _to := Vector2.ZERO
var _time := 0.0
var _steel := _polished()


func _init() -> void:
	visible = false


func shoot(to: Vector2) -> void:
	_to = to
	_time = 0.0
	flying = true
	visible = true
	queue_redraw()


## Ends the flight, wherever the ball is.
func stop() -> void:
	flying = false
	visible = false


func _process(delta: float) -> void:
	if not flying:
		return
	_time += delta
	if _time >= DOWN:
		stop()
		landed.emit()
	queue_redraw()


static func path(time: float, to: Vector2) -> Vector2:
	if time < UP:
		var left := 1.0 - time / UP
		return Vector2(LANE.x, lerpf(TOP, LANE.y, left * left))
	if time < OVER:
		var at := (time - UP) / (OVER - UP)
		var from := Vector2(LANE.x, TOP)
		var over := Vector2((LANE.x + to.x) / 2, -60)
		return from.lerp(over, at).lerp(over.lerp(Vector2(to.x, TOP), at), at)
	var fall := clampf((time - OVER) / (DOWN - OVER), 0.0, 1.0)
	return Vector2(to.x, TOP + (to.y - TOP) * Tween.interpolate_value(0.0, 1.0, fall, 1.0, Tween.TRANS_BOUNCE, Tween.EASE_OUT))


func _draw() -> void:
	var at := path(_time, _to)
	draw_circle(at + Vector2(6, 10), RADIUS, Color(0, 0, 0, 0.45), true, -1.0, true)
	draw_texture_rect(_steel, Rect2(at - Vector2.ONE * RADIUS, Vector2.ONE * RADIUS * 2), false)


## A ball lit from the upper left, in 64 x 64 pixels.
static func _polished() -> ImageTexture:
	const SIDE := 64
	var image := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var scale_ := RADIUS * 2 / SIDE
	var shine := Gradient.new()
	shine.set_color(0, Color("ffffff"))
	shine.set_color(1, Color("2a2c2e"))
	shine.add_point(0.45, Color("8f959b"))
	var light := Vector2(-7, -8)
	for y in SIDE:
		for x in SIDE:
			var at := (Vector2(x, y) + Vector2.ONE * 0.5) * scale_ - Vector2.ONE * RADIUS
			var color := shine.sample(at.distance_to(light) / (RADIUS + light.length()))
			color.a = clampf((RADIUS - at.length()) / scale_ + 0.5, 0.0, 1.0)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)
