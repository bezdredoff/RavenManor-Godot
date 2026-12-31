extends Node2D
## A person on the manor map: a small drawn figure that turns, walks, breathes,
## blinks and waves. The node stands at the feet. It only shows what it is told;
## routes, rooms and the save belong to raven_gameplay_host.gd.
##
## Sheets come from scripts/raven/tools/map_cast. A row is a direction (towards the
## viewer, half right, right, half away, away); the left side is the mirror image.
## Whoever holds a thing has the first row alone.
const FOLDER := "res://assets/raven/chibi/map_cast/"
const CAST := preload("res://assets/raven/chibi/map_cast/cast.json")
## Pixels of the house from the soles to the top of the head.
const HEIGHT := 82.0
const ROWS := 5
const POINTING_LEFT := ["lucas_explain", "lucas_folder_present"]
const TURN_SPEED := 11.0
const FADE_SECONDS := 0.10
const IDLE_SECONDS := 3.4
const BLINK_SECONDS := 0.13
const GESTURE_SECONDS := 1.5
const SHADOW := Vector2(40, 17)

var still := false
var _idle: Texture2D
var _walk: Texture2D
var _gesture: Texture2D
var _rows := ROWS
var _pose: Sprite2D
var _ghost: Sprite2D
var _shadow: Sprite2D
var _scale := 1.0
## 0 looks at the viewer, PI / 2 to the right, PI away.
var _angle := 0.0
var _wanted := 0.0
var _row := 0
var _mirrored := false
## The one drawn view points to the left, an open hand for example.
var _points_left := false
var _phase := 0.0
var _walking := false
var _time := 0.0
var _next_blink := 2.0
var _waving := -1.0
var _fade := 0.0
var _hop := 1.0


## `sheet` names the files, "evelyn" or "ada_keys". Whoever holds a thing has no walk.
func dress(sheet: String, height: float = HEIGHT) -> void:
	_idle = load(FOLDER + sheet + "_idle.webp")
	if ResourceLoader.exists(FOLDER + sheet + "_walk.webp"):
		_walk = load(FOLDER + sheet + "_walk.webp")
		_gesture = load(FOLDER + sheet + "_gesture.webp")
	_rows = int(_idle.get_height() / cell().y)
	_points_left = sheet in POINTING_LEFT
	_mirrored = _points_left
	_scale = height / float(CAST.data.heightPx)
	_shadow = Sprite2D.new()
	_shadow.name = "Shadow"
	_shadow.texture = _soft_disc()
	_shadow.scale = SHADOW / 64.0
	_shadow.modulate = Color(0.07, 0.02, 0.05, 0.62)
	add_child(_shadow)
	_pose = _layer("Figure")
	_ghost = _layer("Ghost")
	_ghost.visible = false
	_time = randf() * IDLE_SECONDS
	_show()


static func cell() -> Vector2:
	return Vector2(float(CAST.data.cell[0]), float(CAST.data.cell[1]))


static func _soft_disc() -> Texture2D:
	var texture := GradientTexture2D.new()
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	texture.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.72), Color(1, 1, 1, 0)])
	return texture


func _layer(title: String) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = title
	sprite.centered = false
	sprite.region_enabled = true
	sprite.region_filter_clip_enabled = true
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.offset = -Vector2(float(CAST.data.feet[0]), float(CAST.data.feet[1]))
	add_child(sprite)
	return sprite


## Pixels of the house covered by one walk cycle of two steps.
func stride() -> float:
	return float(CAST.data.cyclePx) * _scale


## Steps so far in the current cycle: a foot meets the floor at 0 and at 0.5.
func phase() -> float:
	return _phase


func is_walking() -> bool:
	return _walking


func face(direction: Vector2) -> void:
	if direction.length_squared() > 0.0001:
		_wanted = atan2(direction.x, direction.y)


func face_viewer(aside: float = 0.0) -> void:
	_wanted = aside


func wave() -> void:
	if _gesture != null and not still:
		_waving = 0.0


## A short bounce, for a tap or a greeting.
func hop() -> void:
	if still or not is_inside_tree():
		return
	var tween := create_tween()
	_hop = 0.90
	tween.tween_property(self, "_hop", 1.07, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "_hop", 1.0, 0.30).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Call once a frame with the pixels walked in it.
func animate(delta: float, walked: float, walking: bool) -> void:
	if walking != _walking:
		_keep_ghost()
		_walking = walking
		if walking:
			_phase = 0.06
			_waving = -1.0
	if walking and stride() > 0.0:
		_phase = fposmod(_phase + walked / stride(), 1.0)
	_time += delta
	_angle = rotate_toward(_angle, _wanted, TURN_SPEED * delta) if not still else _wanted
	_choose_row()
	if _waving >= 0.0:
		_waving += delta / GESTURE_SECONDS
		if _waving >= 1.0:
			_waving = -1.0
	_fade = maxf(0.0, _fade - delta / FADE_SECONDS)
	_show()


## The picture changes only after the figure has turned clearly past the border
## between two directions, so it never flickers on it.
func _choose_row() -> void:
	var mirrored := _angle < 0.0 if absf(_angle) > 0.12 and absf(_angle) < PI - 0.12 else _mirrored
	var step := PI / (ROWS - 1)
	var exact := absf(_angle) / step
	var row := _row
	if absf(exact - _row) > 0.62:
		row = roundi(exact)
	row = clampi(row, 0, _rows - 1)
	if row == _row and (mirrored == _mirrored or row in [0, ROWS - 1]):
		if _points_left and mirrored != _mirrored:
			_keep_ghost()
		_mirrored = mirrored
		return
	_keep_ghost()
	_row = row
	_mirrored = mirrored


func _keep_ghost() -> void:
	if still or _pose == null:
		return
	_ghost.texture = _pose.texture
	_ghost.region_rect = _pose.region_rect
	_ghost.scale = _pose.scale
	_fade = 1.0


func _show() -> void:
	var size := cell()
	var column := 0
	var row := _row
	var blend := 0.0
	var next := 0
	if _walking and _walk != null:
		_pose.texture = _walk
		column = int(_phase * int(CAST.data.walkFrames)) % int(CAST.data.walkFrames)
	elif _waving >= 0.0:
		_pose.texture = _gesture
		row = mini(_row, 1)
		column = mini(int(_waving * int(CAST.data.gestureFrames)), int(CAST.data.gestureFrames) - 1)
	else:
		_pose.texture = _idle
		var frames := int(CAST.data.idleFrames)
		if not still:
			if _time > _next_blink + BLINK_SECONDS:
				_next_blink = _time + randf_range(1.6, 4.6)
			if _time > _next_blink and _row < 3:
				column = frames
			else:
				var at := fposmod(_time / IDLE_SECONDS, 1.0) * frames
				column = int(at) % frames
				next = (column + 1) % frames
				blend = at - floorf(at)
	# Seen from the front or the back, or holding a thing, she is drawn one way only.
	var side := -1.0 if _mirrored and _row > 0 and _row < ROWS - 1 else 1.0
	if _points_left:
		side = 1.0 if _mirrored else -1.0
	_pose.region_rect = Rect2(Vector2(column, row) * size, size)
	_pose.scale = Vector2(side * (2.0 - _hop), _hop) * _scale if not still else Vector2(side, 1.0) * _scale
	# Either the last pose melts away or the next breath comes in.
	if _fade > 0.0:
		_ghost.visible = true
		_ghost.modulate.a = _fade
	else:
		_ghost.visible = blend > 0.0
		if _ghost.visible:
			_ghost.texture = _pose.texture
			_ghost.region_rect = Rect2(Vector2(next, row) * size, size)
			_ghost.scale = _pose.scale
			_ghost.modulate.a = blend
