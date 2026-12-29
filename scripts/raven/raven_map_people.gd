extends Node2D
## Someone who waits for Evelyn on the map, standing at full height beside her.
## Nobody but Evelyn walks here; the figure only breathes a little.
signal chosen

## Figures share Evelyn's frame: 256x512 with the feet at (128, 480). Evelyn is
## 448 of these pixels and 62 pixels of the house tall.
const FRAME_FEET := Vector2(128, 480)
const SCALE := 62.0 / 448.0
const GOLD := Color("#d8b46a")
const BREATH_SECONDS := 3.6
const BREATH := 0.012
const BEHIND_ACTOR := 7 # Evelyn is drawn at 8, the door foreground at 12.
const BEFORE_ACTOR := 9

var _figure: Sprite2D
var _time := 0.0


func setup(person: Dictionary) -> void:
	name = str(person.id)
	position = Vector2(float(person.position[0]), float(person.position[1]))
	z_index = BEHIND_ACTOR
	# People do not breathe in step with each other.
	_time = position.x * 0.01
	_figure = Sprite2D.new()
	_figure.name = "Figure"
	_figure.texture = load(str(person.figure))
	_figure.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_figure.centered = false
	_figure.offset = -FRAME_FEET
	_figure.scale = Vector2.ONE * SCALE
	add_child(_figure)
	var touch := Button.new()
	touch.name = "Touch"
	touch.size = Vector2(48, 76)
	touch.position = Vector2(-24, -72)
	touch.focus_mode = Control.FOCUS_NONE
	touch.mouse_filter = Control.MOUSE_FILTER_PASS
	for state in ["normal", "hover", "pressed", "focus"]:
		touch.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	touch.pressed.connect(func() -> void: chosen.emit())
	add_child(touch)


## Whoever stands lower on the floor is nearer and covers the other.
func stand_with(actor_feet: Vector2, delta: float, reduced_motion: bool) -> void:
	z_index = BEFORE_ACTOR if position.y > actor_feet.y else BEHIND_ACTOR
	_time = 0.0 if reduced_motion else _time + delta
	var breath := 0.0 if reduced_motion else sin(TAU * _time / BREATH_SECONDS) * BREATH
	_figure.scale = Vector2(1.0, 1.0 + breath) * SCALE


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 12.0, Color(0.05, 0.02, 0.05, 0.45))
	draw_arc(Vector2.ZERO, 14.0, 0.0, TAU, 40, Color(GOLD, 0.75), 1.6, true)
	draw_set_transform(Vector2.ZERO)
