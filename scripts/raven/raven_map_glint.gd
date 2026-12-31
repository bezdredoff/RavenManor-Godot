extends Control
## A thing worth a look gives a short glint now and then instead of wearing a sign.
const EVERY := 3.4
const GLINT := 1.1
const LIGHT := Color("#fff2c4")

var still := false
var _time := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = light
	# Neighbours glint one after another.
	_time = fmod(global_position.x * 0.013 + global_position.y * 0.021, EVERY)
	set_process(not still)


func _process(delta: float) -> void:
	_time = fmod(_time + delta, EVERY)
	queue_redraw()


func _draw() -> void:
	var at := size * 0.5
	var beat := 0.55 if still else sin(PI * clampf(_time / GLINT, 0.0, 1.0))
	for step in 4:
		draw_circle(at, 13.0 - step * 3.0, Color(LIGHT, 0.045 + 0.05 * beat), true, -1.0, true)
	_star(at, 4.5 + 10.0 * beat, 0.35 * beat, 0.55 + 0.45 * beat)
	_star(at + Vector2(9, -7), 6.0 * clampf(beat * 1.6 - 0.6, 0.0, 1.0), 0.0, beat)


func _star(at: Vector2, reach: float, turn: float, strength: float) -> void:
	if reach < 1.0:
		return
	var points := PackedVector2Array()
	for index in 8:
		points.append(at + Vector2.from_angle(turn + index * PI * 0.25) * (reach if index % 2 == 0 else reach * 0.2))
	draw_colored_polygon(points, Color(LIGHT, strength))
