extends Node2D
## A soft ring of light on the floor where the story goes on.
const RADIUS := Vector2(34, 16)
const LIGHT := Color("#ffe2a6")

var place := Vector2.INF
var still := false
var scale_down := 1.0
var _time := 0.0


func show_at(at: Vector2) -> void:
	place = at
	visible = at != Vector2.INF
	set_process(visible and not still)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	if place == Vector2.INF:
		return
	draw_set_transform(place, 0.0, Vector2(1.0, RADIUS.y / RADIUS.x) * scale_down)
	# A soft pool of light, and rings that run outwards from it one after another.
	for step in 6:
		draw_circle(Vector2.ZERO, RADIUS.x * (0.9 - step * 0.14), Color(LIGHT, 0.055))
	for ring in 2:
		var run := 0.55 if still else fposmod(_time * 0.55 + ring * 0.5, 1.0)
		var fade := sin(run * PI)
		draw_arc(Vector2.ZERO, RADIUS.x * (0.35 + 0.65 * run), 0.0, TAU, 40, Color(LIGHT, 0.55 * fade), 2.6 - 1.4 * run, true)
