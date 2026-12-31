extends RefCounted
## Signs that float over the manor map. Each is a Button whose caption stays in
## `text` for the keyboard, screen readers and tests; the eye sees its pictures.
const UI = preload("res://scripts/raven/raven_ui.gd")
const ARROW = preload("res://assets/raven/ui/icons/arrow.svg")
const LOCK = preload("res://assets/raven/ui/icons/lock.svg")
const PIN = preload("res://assets/raven/ui/frames/pin.svg")
const STORY_SIZE := Vector2(132, 92)
const DOOR_SIZE := Vector2(108, 58)
const PIN_SIZE := Vector2(62, 75)
const DISC := 36.0


## A balloon with whoever or whatever waits there. Its tip is the button's bottom.
static func story(caption: String, picture: Texture2D, enabled: bool) -> Button:
	var button := _bare(caption, STORY_SIZE)
	var body := _body(button)
	var pin := UI.picture(PIN, PIN_SIZE)
	pin.name = "Pin"
	pin.size = PIN_SIZE
	pin.position = Vector2((STORY_SIZE.x - PIN_SIZE.x) * 0.5, STORY_SIZE.y - PIN_SIZE.y)
	body.add_child(pin)
	var inside := UI.picture(picture if enabled else LOCK, Vector2.ONE * 42.0)
	inside.size = Vector2.ONE * 42.0
	inside.position = Vector2(PIN_SIZE.x * 0.5 - 21.0, 11.0)
	if not enabled:
		inside.self_modulate = Color("#8a6a58")
	pin.add_child(inside)
	_caption(body, caption, 0.0, 15)
	return button


## A small arrow at a doorway with the name of the room behind it.
static func door(caption: String, enabled: bool) -> Button:
	var button := _bare(caption, DOOR_SIZE)
	var body := _body(button)
	var disc := UI.picture(load("res://assets/raven/ui/frames/disc.svg"), Vector2.ONE * DISC)
	disc.size = Vector2.ONE * DISC
	disc.position = Vector2((DOOR_SIZE.x - DISC) * 0.5, 0.0)
	body.add_child(disc)
	var arrow := UI.picture(ARROW if enabled else LOCK, Vector2.ONE * 20.0)
	arrow.name = "Arrow"
	arrow.size = Vector2.ONE * 20.0
	arrow.position = Vector2.ONE * (DISC - 20.0) * 0.5
	arrow.pivot_offset = arrow.size * 0.5
	disc.add_child(arrow)
	_caption(body, caption, DISC - 3.0, 14)
	return button


static func point(button: Button, direction: Vector2) -> void:
	var arrow := button.find_child("Arrow", true, false) as Control
	if arrow != null and not button.disabled and direction.length_squared() > 1.0:
		arrow.rotation = snappedf(direction.angle(), PI * 0.25)


static func _bare(caption: String, size: Vector2) -> Button:
	var button := Button.new()
	button.text = caption
	button.clip_text = true
	button.custom_minimum_size = size
	button.size = size
	button.add_theme_constant_override("outline_size", 0)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color.TRANSPARENT)
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return button


static func _body(button: Button) -> Control:
	var body := Control.new()
	body.name = "Body"
	body.size = button.size
	body.pivot_offset = Vector2(button.size.x * 0.5, button.size.y)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(body)
	button.button_down.connect(func() -> void: _squeeze(body, Vector2(1.08, 0.88), 0.06))
	button.button_up.connect(func() -> void: _squeeze(body, Vector2.ONE, 0.35))
	return body


static func _squeeze(body: Control, amount: Vector2, seconds: float) -> void:
	if not body.is_inside_tree():
		return
	var tween := body.create_tween()
	tween.tween_property(body, "scale", amount, seconds) \
		.set_trans(Tween.TRANS_ELASTIC if amount == Vector2.ONE else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


static func _caption(body: Control, caption: String, top: float, letters: int) -> void:
	var label := Label.new()
	label.name = "Caption"
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UI.TITLE_FONT)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", UI.DARK)
	label.add_theme_constant_override("outline_size", 7)
	var wide := UI.TITLE_FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x
	var room := body.size.x - 4.0
	label.add_theme_font_size_override("font_size", letters if wide <= room else maxi(11, int(letters * room / wide)))
	body.add_child(label)
	label.position = Vector2(0.0, top - 3.0)
	label.size = Vector2(body.size.x, 22.0)
