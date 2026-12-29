extends Node2D
## Someone who waits for Evelyn on the map: the accepted portrait in a gold
## ring over the spot where they stand. Nobody but Evelyn walks here.
signal chosen

const RING := 17.0
const HEIGHT := 40.0
const GOLD := Color("#d8b46a")
const SEGMENTS := 40


func setup(person: Dictionary) -> void:
	name = str(person.id)
	position = Vector2(float(person.position[0]), float(person.position[1]))
	var face: Array = person.face # Centre and radius in pixels of the portrait.
	var picture := Polygon2D.new()
	picture.position = Vector2(0, -HEIGHT)
	picture.texture = load(str(person.portrait))
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var outline := PackedVector2Array()
	var uv := PackedVector2Array()
	for index in SEGMENTS:
		var side := Vector2.from_angle(TAU * index / SEGMENTS)
		outline.append(side * RING)
		uv.append(Vector2(float(face[0]), float(face[1])) + side * float(face[2]))
	picture.polygon = outline
	picture.uv = uv
	add_child(picture)
	var touch := Button.new()
	touch.name = "Touch"
	touch.size = Vector2(48, 58)
	touch.position = Vector2(-24, -HEIGHT - 24)
	touch.focus_mode = Control.FOCUS_NONE
	touch.mouse_filter = Control.MOUSE_FILTER_PASS
	for state in ["normal", "hover", "pressed", "focus"]:
		touch.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	touch.pressed.connect(func() -> void: chosen.emit())
	add_child(touch)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 11.0, Color(0.05, 0.02, 0.05, 0.5))
	draw_set_transform(Vector2.ZERO)
	var centre := Vector2(0, -HEIGHT)
	draw_colored_polygon(PackedVector2Array([centre + Vector2(-9, 13), centre + Vector2(9, 13), Vector2(0, -2)]), GOLD)
	draw_circle(centre, RING + 3.5, Color("#1c1026"))
	draw_circle(centre, RING + 2.5, GOLD)
	draw_circle(centre, RING + 0.5, Color("#4a2a4e"))
