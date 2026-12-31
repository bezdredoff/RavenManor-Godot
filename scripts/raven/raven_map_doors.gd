extends Node2D
## Door leaves of the manor map. A leaf is a picture of the state that the save
## and the walking route already have; it never decides whether Evelyn may pass.
##
## The painting is a cutaway seen from above and from the south, so a leaf is a
## board standing on the floor line and raised by its height.
const THICKNESS := 7.0
const BEHIND_HER := 7
const BEFORE_HER := 13
## Half of the space that her body needs in a doorway.
const DOORWAY := Vector2(16, 8)
const OPEN_ANGLE := deg_to_rad(80.0)
const SWING_SECONDS := 0.45
const OUTLINE := Color("#24130d")
const SIDE := Color("#5c2f1a")
const FACE := [Color("#b06a39"), Color("#7c4122")]
const PANEL := [Color("#683419"), Color("#8d4d2a")]
const LIGHT := Color("#e0a064")
const SHADE := Color("#3c1c10")
const BRASS := Color("#ffd257")

const Walls = preload("res://scripts/raven/raven_map_walls.gd")

var spec: Dictionary = {}
var openness := 0.0
var _target := 0.0
var _feet := Vector2.INF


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


## Evelyn (z 8) stands before a leaf when her feet are nearer to the viewer than
## the line on the floor where it stands, and behind it when they are farther.
func stand_with(feet: Vector2) -> void:
	_feet = feet
	_apply_depth()


func _apply_depth() -> void:
	z_index = BEHIND_HER if _is_before(_feet) else BEFORE_HER


func _is_before(feet: Vector2) -> bool:
	if feet == Vector2.INF:
		return false
	for leaf: Dictionary in spec.leaves:
		var hinge := _vector(leaf.hinge)
		var nearest := Geometry2D.get_closest_point_to_segment(feet, hinge, hinge + _along(leaf) * float(spec.length))
		if feet.y < nearest.y - 0.5:
			return false
	return true


## Whether somebody stands where the shut leaf would go through them.
func is_in_doorway(feet: Vector2) -> bool:
	return spec.leaves.any(func(leaf: Dictionary) -> bool:
		var hinge := _vector(leaf.hinge)
		var shut := Geometry2D.get_closest_point_to_segment(feet, hinge, hinge + _vector(leaf.closed) * float(spec.length))
		return absf(feet.x - shut.x) < DOORWAY.x and absf(feet.y - shut.y) < DOORWAY.y)


func _along(leaf: Dictionary) -> Vector2:
	var angle := OPEN_ANGLE * _swing()
	return _vector(leaf.closed) * cos(angle) + _vector(leaf.open) * sin(angle)


func _draw() -> void:
	if openness > 0.0:
		_draw_opening()
	for leaf: Dictionary in spec.leaves:
		_draw_leaf(leaf)


func _draw_opening() -> void:
	if spec.has("floorPatch"):
		var patch: Dictionary = spec.floorPatch
		Walls.cut(self, _rect(patch.rect), _rect(patch.source))
	elif bool(spec.get("alwaysFront", false)):
		var first := _vector(spec.leaves[0].hinge)
		var width := absf(_vector(spec.leaves[-1].hinge).x - first.x)
		draw_rect(Rect2(first - Vector2(0, float(spec.height)), Vector2(width, float(spec.height))), Color("#160b10"))
		draw_rect(Rect2(first - Vector2(0, 7), Vector2(width, 7)), Color("#6b3a20"))


## The leaf gives way at once and swings a little past its rest.
func _swing() -> float:
	if openness <= 0.0 or openness >= 1.0:
		return openness
	var rest := openness - 1.0
	return clampf(1.0 + 2.2 * rest * rest * rest + 1.2 * rest * rest, 0.0, 1.08)


func _draw_leaf(leaf: Dictionary) -> void:
	var along := _along(leaf)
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
		var from := hinge + offset
		var to := free + offset
		_quad(from, to, up, 0.0, 1.0, 0.0, 1.0, FACE)
		for board: Array in [[0.10, 0.42], [0.53, 0.90]]:
			_quad(from, to, up, 0.14, 0.86, board[0], board[1], PANEL)
			var low: Vector2 = up * board[0]
			var high: Vector2 = up * board[1]
			var left := from.lerp(to, 0.14)
			var right := from.lerp(to, 0.86)
			# A sunk panel: its upper edge lies in the shade, its lower one in the light.
			draw_polyline(PackedVector2Array([left + low, left + high, right + high]), SHADE, 1.2, true)
			draw_polyline(PackedVector2Array([left + low, right + low, right + high]), LIGHT, 1.0, true)
		draw_line(from + up, to + up, LIGHT, 1.6, true)
		var knob := hinge.lerp(free, 0.90) + offset + up * 0.47
		draw_circle(knob + Vector2(0.4, 1.0), 2.9, OUTLINE, true, -1.0, true)
		draw_circle(knob, 2.3, BRASS, true, -1.0, true)
		draw_circle(knob - Vector2(0.7, 0.8), 0.8, Color.WHITE, true, -1.0, true)
	else:
		# Seen edge-on: planks, iron bands and a ring.
		var top := minf(hinge.y, free.y) + up.y * 0.35
		var bottom := maxf(hinge.y, free.y)
		var left := hinge.x - THICKNESS * 0.5 + 1.5
		draw_rect(Rect2(left, top, THICKNESS - 3.0, bottom - top), FACE[1])
		for share in [0.18, 0.82]:
			var y := lerpf(top, bottom, share)
			draw_line(Vector2(left - 1.0, y), Vector2(left + THICKNESS - 2.0, y), BRASS, 2.0)
		draw_circle(Vector2(hinge.x, lerpf(top, bottom, 0.55)), 2.2, BRASS)
	hull.append(hull[0])
	draw_polyline(hull, OUTLINE, 1.5, true)


## The board is lit from the lamps above: `shades` run from its top to its foot.
func _quad(from: Vector2, to: Vector2, up: Vector2, left: float, right: float, low: float, high: float, shades: Array) -> void:
	var a := from.lerp(to, left)
	var b := from.lerp(to, right)
	draw_polygon(PackedVector2Array([a + up * low, b + up * low, b + up * high, a + up * high]),
		PackedColorArray([shades[1], shades[1], shades[0], shades[0]]))


func _rect(value: Array) -> Rect2:
	return Rect2(float(value[0]), float(value[1]), float(value[2]), float(value[3]))


func _vector(value: Array) -> Vector2:
	return Vector2(float(value[0]), float(value[1]))
