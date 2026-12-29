extends Node2D
## A soft ring of light on the floor where the story goes on.
const RADIUS := Vector2(46, 20)
const LIGHT := Color("#ffe2a6")

var place := Vector2.INF
var still := false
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
	var beat := 0.5 if still else 0.5 + 0.5 * sin(_time * 3.2)
	draw_set_transform(place, 0.0, Vector2(1.0, RADIUS.y / RADIUS.x))
	for step in 5:
		draw_circle(Vector2.ZERO, RADIUS.x * (1.0 - step * 0.16), Color(LIGHT, 0.05 + 0.03 * beat))
	draw_arc(Vector2.ZERO, RADIUS.x * (0.94 + 0.08 * beat), 0.0, TAU, 48, Color(LIGHT, 0.75 - 0.3 * beat), 3.0, true)
