extends Control
## One character on the VN stage: idle life, blinking, talking, entrance, change of pose,
## reactions and small gestures.
## Adapted from UPDS-godot scripts/vn/portrait_motion_rig.gd (docs/changes/VN-RUNTIME-03-living-portraits.md).
##
## The view owns position and size of this Control. All motion happens on a Node2D
## inside it: Godot rounds the position of a Control to whole pixels, and slow motion
## then moves in jerks. Chest and head move in the shader, so the feet stay in place.

const PortraitShader = preload("res://scripts/raven/raven_vn_portrait.gdshader")

const CssMotion = preload("res://scripts/ui/css_motion.gd")

## Breathing exactly as in UPDS: the whole figure floats up and down as one piece, in
## step with everybody else on stage. The head and the chest get nothing of their own
## on top of it, or the calm wave turns into twitching.
const BREATH_CYCLE_SECONDS := 2.8
const BREATH_AMPLITUDE := 0.018
## How far a sigh moves the chest, in parts of the character height.
const CHEST_AMPLITUDE := 0.0042
const ENTER_SECONDS := 0.24
const ENTER_DISTANCE := 36.0
const FACE_SECONDS := 0.18
const BLINK_SECONDS := 0.12
const MOUTH_SECONDS := 0.05
const LONG_BLINK_SECONDS := 0.55
const FOCUS_SECONDS := 0.25
const LISTENER_TINT := Color(0.76, 0.74, 0.80)
const LISTENER_SCALE := 0.97
const GESTURE_SECONDS := 1.9
## Everything `react` understands. The first three are the reactions of UPDS.
const REACTIONS: Array[String] = ["hop", "shake", "lean", "nod", "recoil", "sigh", "droop",
	"glance", "straighten", "tilt", "sway", "long_blink"]

## The drawing shown now; the previous one may still be fading out above it.
var texture: Texture2D:
	get: return _art.texture

var _motion := Node2D.new()
var _art := TextureRect.new()
var _old_art: TextureRect
var _face: Dictionary = {}
var _stage_shift := Vector2.ZERO
var _react_shift := Vector2.ZERO
## Head shift of a reaction, part of the picture size.
var _react_head := Vector2.ZERO
var _react_breath := 0.0
var _focus_scale := 1.0
var _lean := 1.0
var _breath_seconds := fposmod(Time.get_ticks_msec() / 1000.0, BREATH_CYCLE_SECONDS)
var _blink_left := randf_range(1.2, 4.0)
var _lids_closed := false
var _talk_left := 0.0
var _mouth_left := 0.0
var _mouth_open := false
## 0 closed, 1 open. The lips take a moment to get there instead of snapping.
var _mouth := 0.0
var _listening := false
var _reduced_motion := false
var _stage_tween: Tween
var _face_tween: Tween
var _focus_tween: Tween
var _react_tween: Tween
var _gesture_tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_motion.name = "Motion"
	add_child(_motion)
	_art.name = "Art"
	_setup_art(_art)
	_motion.add_child(_art)
	resized.connect(_fit_art)


func _process(delta: float) -> void:
	if _reduced_motion:
		return
	_breath_seconds = fposmod(_breath_seconds + delta, BREATH_CYCLE_SECONDS)
	_blink(delta)
	_talk(delta)
	_mouth = move_toward(_mouth, 1.0 if _mouth_open else 0.0, delta / MOUTH_SECONDS)
	_place()


## Comes in from its own side of the stage; a centred character only fades in.
## `side` is -1 for left, 0 for centre, 1 for right. `face` is what
## `raven_vn_characters.gd` `face_for` returns.
func enter(art: Texture2D, side: float, face: Dictionary = {}) -> void:
	_show_drawing(art, face)
	if _reduced_motion:
		return
	_motion.modulate.a = 0.0
	_glide_from(Vector2(ENTER_DISTANCE * side, 0.0))


## Next line, same character: the old drawing fades out over the new one, so the
## body never turns see-through. Breathing goes on without a break.
func change_pose(art: Texture2D, face: Dictionary = {}) -> void:
	_stop_gesture()
	_swap(art, face)


## The view has already put the character on its new place; `offset` leads back
## to the old one.
func move_from(offset: Vector2) -> void:
	if not _reduced_motion and not offset.is_zero_approx():
		_glide_from(_stage_shift + offset)


## Who speaks stands in the light and a little nearer; the others step back.
func set_listening(listening: bool, at_once: bool = false) -> void:
	if listening == _listening and not at_once:
		return
	_listening = listening
	if _focus_tween != null:
		_focus_tween.kill()
	var tint := LISTENER_TINT if listening else Color.WHITE
	var focus := LISTENER_SCALE if listening else 1.0
	if at_once or _reduced_motion:
		_set_tint(tint)
		_set_focus(focus)
		return
	_focus_tween = create_tween().set_parallel()
	_focus_tween.tween_method(_set_tint, _art.self_modulate, tint, FOCUS_SECONDS)
	_focus_tween.tween_method(_set_focus, _focus_scale, focus, FOCUS_SECONDS) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Moves the lips for about as long as the words take.
func talk(seconds: float) -> void:
	_talk_left = 0.0 if _reduced_motion else seconds
	_mouth_left = 0.0


## Shows another drawing of the same character for a moment, such as tucking the hair.
func gesture(art: Texture2D, face: Dictionary) -> void:
	if _reduced_motion or art == null:
		return
	_stop_gesture()
	var back := _art.texture
	var back_face := _face
	_gesture_tween = create_tween()
	_gesture_tween.tween_interval(ENTER_SECONDS)
	_gesture_tween.tween_callback(_swap.bind(art, face))
	_gesture_tween.tween_interval(GESTURE_SECONDS)
	_gesture_tween.tween_callback(_swap.bind(back, back_face))


func react(kind: String) -> void:
	if _reduced_motion or not kind in REACTIONS:
		return
	_stop_reaction()
	if kind == "long_blink":
		_lids_closed = true
		_blink_left = LONG_BLINK_SECONDS
		return
	var t := create_tween()
	_react_tween = t
	# A hair of delay: the eye first finds who speaks, then sees the movement.
	t.tween_interval(0.12)
	match kind:
		"hop":
			_ease(t, "_react_shift:y", -size.y * 0.03, 0.12, Tween.EASE_OUT)
			_ease(t, "_react_shift:y", 0.0, 0.14, Tween.EASE_IN)
		"shake":
			for part: float in [1.0, -0.85, 0.6, -0.3, 0.0]:
				_ease(t, "_react_head:x", 0.0075 * part, 0.11)
		"lean":
			_ease(t, "_lean", 1.045, 0.25)
			t.tween_interval(0.5)
			_ease(t, "_lean", 1.0, 0.45)
		"nod":
			for part: float in [1.0, 0.0, 0.6, 0.0]:
				_ease(t, "_react_head:y", 0.0065 * part, 0.15)
		"recoil":
			var away := 1.0 if get_rect().get_center().x > _stage_width() * 0.5 else -1.0
			_ease(t, "_react_shift:x", away * size.y * 0.014, 0.1)
			_ease(t.parallel(), "_react_head", Vector2(away * 0.005, -0.004), 0.1)
			t.tween_interval(0.45)
			_ease(t, "_react_shift:x", 0.0, 0.4)
			_ease(t.parallel(), "_react_head", Vector2.ZERO, 0.4)
		"sigh":
			_ease(t, "_react_breath", 1.3, 0.55)
			_ease(t, "_react_breath", -0.7, 0.8)
			_ease(t.parallel(), "_react_head:y", 0.004, 0.8)
			_ease(t, "_react_breath", 0.0, 0.6)
			_ease(t.parallel(), "_react_head:y", 0.0, 0.6)
		"droop":
			_ease(t, "_react_head:y", 0.007, 0.5)
			_ease(t.parallel(), "_react_breath", -0.9, 0.5)
			t.tween_interval(1.0)
			_ease(t, "_react_head:y", 0.0, 0.7)
			_ease(t.parallel(), "_react_breath", 0.0, 0.7)
		"glance":
			_ease(t, "_react_head", Vector2(0.002, 0.0055), 0.28)
			t.tween_interval(0.7)
			_ease(t, "_react_head", Vector2.ZERO, 0.32)
		"straighten":
			_ease(t, "_react_breath", 1.0, 0.3)
			_ease(t.parallel(), "_react_head:y", -0.003, 0.3)
			t.tween_interval(0.6)
			_ease(t, "_react_breath", 0.0, 0.6)
			_ease(t.parallel(), "_react_head:y", 0.0, 0.6)
		"tilt":
			_ease(t, "_react_head", Vector2(0.006, 0.002), 0.3)
			t.tween_interval(0.8)
			_ease(t, "_react_head", Vector2.ZERO, 0.4)
		"sway":
			_ease(t, "_react_shift:x", size.y * 0.008, 0.5)
			t.tween_interval(0.5)
			_ease(t, "_react_shift:x", 0.0, 0.6)


func leave() -> void:
	if _reduced_motion:
		queue_free()
		return
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FACE_SECONDS)
	tween.tween_callback(queue_free)


## Reduced motion puts the character at rest at once.
func set_reduced_motion(reduced: bool) -> void:
	if reduced == _reduced_motion:
		return
	_reduced_motion = reduced
	if reduced:
		if _stage_tween != null:
			_stage_tween.kill()
		_finish_gesture()
		_drop_old_art()
		_stop_reaction()
		set_listening(_listening, true)
		_breath_seconds = 0.0
		_stage_shift = Vector2.ZERO
		_motion.modulate.a = 1.0
		_talk_left = 0.0
		_mouth_open = false
		_mouth = 0.0
		_lids_closed = false
	_place()


func _ease(tween: Tween, property: String, to: Variant, seconds: float, ease_kind := Tween.EASE_IN_OUT) -> void:
	tween.tween_property(self, property, to, seconds).set_trans(Tween.TRANS_SINE).set_ease(ease_kind)


func _stage_width() -> float:
	var stage := get_parent() as Control
	return stage.size.x if stage != null else size.x


## Eyes shut for a moment, then stay open for a random while, as people do.
func _blink(delta: float) -> void:
	_blink_left -= delta
	if _blink_left > 0.0:
		return
	_lids_closed = not _lids_closed
	_blink_left = BLINK_SECONDS if _lids_closed else 0.16 if randf() < 0.12 else randf_range(2.4, 5.6)


func _talk(delta: float) -> void:
	if _talk_left <= 0.0:
		_mouth_open = false
		return
	_talk_left -= delta
	_mouth_left -= delta
	if _mouth_left <= 0.0:
		_mouth_open = not _mouth_open
		_mouth_left = randf_range(0.1, 0.2) if _mouth_open else randf_range(0.1, 0.26)


func _stop_reaction() -> void:
	if _react_tween != null:
		_react_tween.kill()
		_react_tween = null
	_react_shift = Vector2.ZERO
	_react_head = Vector2.ZERO
	_react_breath = 0.0
	_lean = 1.0


func _stop_gesture() -> void:
	if _gesture_tween != null:
		_gesture_tween.kill()
		_gesture_tween = null


## Lands on the drawing the line asked for, wherever the gesture was.
func _finish_gesture() -> void:
	if _gesture_tween != null and _gesture_tween.is_running():
		_gesture_tween.custom_step(ENTER_SECONDS + GESTURE_SECONDS + 1.0)
	_stop_gesture()


func _swap(art: Texture2D, face: Dictionary) -> void:
	if art == _art.texture and face == _face:
		return
	_drop_old_art()
	if not _reduced_motion:
		_old_art = TextureRect.new()
		_setup_art(_old_art)
		_old_art.texture = _art.texture
		_old_art.material = _art.material.duplicate()
		_old_art.size = _art.size
		_old_art.self_modulate = _art.self_modulate
		_motion.add_child(_old_art)
		_face_tween = create_tween()
		_face_tween.tween_property(_old_art, "modulate:a", 0.0, FACE_SECONDS)
		_face_tween.tween_callback(_drop_old_art)
	_show_drawing(art, face)
	_place()


func _show_drawing(art: Texture2D, face: Dictionary) -> void:
	_art.texture = art
	_face = face
	var shown := _art.material as ShaderMaterial
	shown.set_shader_parameter("faces", face.get("sheet"))
	for part: String in ["face", "lids", "mouth"]:
		var patch: Dictionary = face.get(part, {})
		shown.set_shader_parameter(part + "_at", patch.get("at", Vector4.ZERO))
		shown.set_shader_parameter(part + "_cut", patch.get("cut", Vector4.ZERO))


func _set_tint(tint: Color) -> void:
	_art.self_modulate = tint
	if _old_art != null:
		_old_art.self_modulate = tint


func _set_focus(focus: float) -> void:
	_focus_scale = focus
	_place()


func _glide_from(shift: Vector2) -> void:
	if _stage_tween != null:
		_stage_tween.kill()
	_set_stage_shift(shift)
	_stage_tween = create_tween()
	_stage_tween.tween_method(_set_stage_shift, shift, Vector2.ZERO, ENTER_SECONDS) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Also here, so that a move during the entrance does not stop the fade-in.
	_stage_tween.parallel().tween_property(_motion, "modulate:a", 1.0, ENTER_SECONDS)


func _set_stage_shift(shift: Vector2) -> void:
	_stage_shift = shift
	_place()


## 0 at the bottom, 1 at the top; CSS ease-in-out on the way up and on the way down.
func _breath_wave() -> float:
	var way := _breath_seconds / (BREATH_CYCLE_SECONDS * 0.5)
	return CssMotion.cubic_bezier(way if way <= 1.0 else 2.0 - way, 0.42, 0.0, 0.58, 1.0)


func _place() -> void:
	var breath := 0.0 if _reduced_motion else _breath_wave()
	_motion.position = _stage_shift + _react_shift + Vector2(0.0, -size.y * BREATH_AMPLITUDE * breath)
	var drawings: Array[TextureRect] = [_art]
	if _old_art != null:
		drawings.append(_old_art)
	for drawing in drawings:
		# Grows from the thighs, so the face comes nearer and the feet do not slide.
		drawing.pivot_offset = Vector2(size.x * 0.5, size.y * 0.6)
		drawing.scale = Vector2.ONE * _focus_scale * _lean
		var shown := drawing.material as ShaderMaterial
		shown.set_shader_parameter("lift", CHEST_AMPLITUDE * _react_breath)
		shown.set_shader_parameter("head", _react_head)
		shown.set_shader_parameter("lids", 1.0 if _lids_closed else 0.0)
		shown.set_shader_parameter("mouth", _mouth)


func _fit_art() -> void:
	_art.size = size
	if _old_art != null:
		_old_art.size = size
	_place()


func _drop_old_art() -> void:
	if _face_tween != null:
		_face_tween.kill()
		_face_tween = null
	if _old_art != null:
		_old_art.queue_free()
		_old_art = null


func _setup_art(rect: TextureRect) -> void:
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shown := ShaderMaterial.new()
	shown.shader = PortraitShader
	rect.material = shown
