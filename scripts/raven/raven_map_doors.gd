extends Node2D
## Door leaves of the manor map. A leaf is a picture of the state that the save
## and the walking route already have; it never decides whether Evelyn may pass.
##
## The painting is a cutaway seen from above and from the south, so a leaf is a
## board standing on the floor line and raised by its height.
const THICKNESS := 7.0
const OPEN_ANGLE := deg_to_rad(80.0)
const SWING_SECONDS := 0.28
const OUTLINE := Color("#24130d")
const SIDE := Color("#5c2f1a")
const FACE := Color("#86492a")
const PANEL := Color("#6d3820")
const LIGHT := Color("#b8733f")
const BRASS := Color("#f0c468")

const PAINTING = preload("res://a_detailed_top_down_isometric_game_map_illustratio.png")

var spec: Dictionary = {}
var openness := 0.0
var _target := 0.0


func setup(door: Dictionary) -> void:
	spec = door
	name = str(door.id)
	_apply_depth()
	set_process(false)


func door_id() -> String:
	return str(spec.get("doorId", ""))


func center() -> Vector2:
	var total := Vector2.ZERO
	for leaf: Dictionary in spec.leaves:
		total += _vector(leaf.hinge) + _vector(leaf.closed) * float(spec.length) * 0.5
	return total / spec.leaves.size()


## Returns true when the leaf starts to move towards the open position.
func set_open(open: bool, animate: bool = true) -> bool:
	var target := 1.0 if open else 0.0
	if is_equal_approx(target, _target) and (animate or is_equal_approx(openness, target)):
		return false
	_target = target
	if animate:
		set_process(true)
	else:
		openness = target
		_apply_depth()
		queue_redraw()
	return open


func _process(delta: float) -> void:
	openness = move_toward(openness, _target, delta / SWING_SECONDS)
	_apply_depth()
	queue_redraw()
	if is_equal_approx(openness, _target):
		set_process(false)


## A shut leaf covers the wall art. An open one stands behind Evelyn (z 8).
func _apply_depth() -> void:
	z_index = 13 if openness < 0.5 or bool(spec.get("alwaysFront", false)) else 7


func _draw() -> void:
	if openness > 0.0:
		_draw_opening()
	for leaf: Dictionary in spec.leaves:
		_draw_leaf(leaf)


func _draw_opening() -> void:
	if spec.has("floorPatch"):
		var patch: Dictionary = spec.floorPatch
		draw_texture_rect_region(PAINTING, _rect(patch.rect), _rect(patch.source))
	elif bool(spec.get("alwaysFront", false)):
		var first := _vector(spec.leaves[0].hinge)
		var width := absf(_vector(spec.leaves[-1].hinge).x - first.x)
		draw_rect(Rect2(first - Vector2(0, float(spec.height)), Vector2(width, float(spec.height))), Color("#160b10"))
		draw_rect(Rect2(first - Vector2(0, 7), Vector2(width, 7)), Color("#6b3a20"))


func _draw_leaf(leaf: Dictionary) -> void:
	var angle := OPEN_ANGLE * smoothstep(0.0, 1.0, openness)
	var along := _vector(leaf.closed) * cos(angle) + _vector(leaf.open) * sin(angle)
	var hinge := _vector(leaf.hinge)
	var free := hinge + along * float(spec.length)
	var up := Vector2(0, -float(spec.height))
	var side := along.orthogonal() * THICKNESS * 0.5
	var body := PackedVector2Array()
	for foot: Vector2 in [hinge + side, hinge - side, free + side, free - side]:
		body.append(foot)
		body.append(foot + up)
	var hull := Geometry2D.convex_hull(body)
	draw_colored_polygon(hull, SIDE)
	# The board facing the viewer, with two panels and a handle at its free edge.
	if absf(free.x - hinge.x) > 4.0:
		var offset := Vector2(0, THICKNESS * 0.35)
		_quad(hinge + offset, free + offset, up, 0.0, 1.0, 0.0, 1.0, FACE)
		_quad(hinge + offset, free + offset, up, 0.14, 0.86, 0.10, 0.44, PANEL)
		_quad(hinge + offset, free + offset, up, 0.14, 0.86, 0.54, 0.90, PANEL)
		draw_line(hinge + offset + up, free + offset + up, LIGHT, 1.5, true)
		draw_circle(hinge.lerp(free, 0.88) + offset + up * 0.48, 2.0, BRASS)
	else:
		# Seen edge-on: planks, iron bands and a ring.
		var top := minf(hinge.y, free.y) + up.y * 0.35
		var bottom := maxf(hinge.y, free.y)
		var left := hinge.x - THICKNESS * 0.5 + 1.5
		draw_rect(Rect2(left, top, THICKNESS - 3.0, bottom - top), FACE)
		for share in [0.18, 0.82]:
			var y := lerpf(top, bottom, share)
			draw_line(Vector2(left - 1.0, y), Vector2(left + THICKNESS - 2.0, y), BRASS, 2.0)
		draw_circle(Vector2(hinge.x, lerpf(top, bottom, 0.55)), 2.2, BRASS)
	hull.append(hull[0])
	draw_polyline(hull, OUTLINE, 1.5, true)


func _quad(from: Vector2, to: Vector2, up: Vector2, left: float, right: float, low: float, high: float, color: Color) -> void:
	var a := from.lerp(to, left)
	var b := from.lerp(to, right)
	draw_colored_polygon(PackedVector2Array([a + up * low, b + up * low, b + up * high, a + up * high]), color)


func _rect(value: Array) -> Rect2:
	return Rect2(float(value[0]), float(value[1]), float(value[2]), float(value[3]))


func _vector(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))
