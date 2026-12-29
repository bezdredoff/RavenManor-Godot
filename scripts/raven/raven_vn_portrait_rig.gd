extends Control
## One character on the VN stage: idle breathing, entrance and change of pose.
## Adapted from UPDS-godot scripts/vn/portrait_motion_rig.gd (docs/changes/VN-RUNTIME-01-portrait-rig.md).
##
## The view owns position and size of this Control. All idle motion happens on a
## Node2D inside it: Godot rounds the position of a Control to whole pixels, and
## slow motion then moves in jerks. A Node2D keeps fractions of a pixel.

const BREATH_CYCLE_SECONDS := 2.8
const BREATH_AMPLITUDE := 0.018
const ENTER_SECONDS := 0.24
const ENTER_DISTANCE := 36.0
const FACE_SECONDS := 0.18

## The drawing shown now; the previous one may still be fading out above it.
var texture: Texture2D:
	get: return _art.texture

var _motion := Node2D.new()
var _art := TextureRect.new()
var _old_art: TextureRect
var _stage_shift := Vector2.ZERO
var _breath_seconds := 0.0
var _reduced_motion := false
var _stage_tween: Tween
var _face_tween: Tween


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
	_place()


## Comes in from its own side of the stage; a centred character only fades in.
## `side` is -1 for left, 0 for centre, 1 for right.
func enter(art: Texture2D, side: float) -> void:
	_art.texture = art
	if _reduced_motion:
		return
	_motion.modulate.a = 0.0
	_glide_from(Vector2(ENTER_DISTANCE * side, 0.0))


## Next line, same character: the old drawing fades out over the new one, so the
## body never turns see-through. Breathing goes on without a break.
func change_pose(art: Texture2D) -> void:
	if art == _art.texture:
		return
	_drop_old_art()
	if not _reduced_motion:
		_old_art = TextureRect.new()
		_setup_art(_old_art)
		_old_art.texture = _art.texture
		_old_art.size = size
		_motion.add_child(_old_art)
		_face_tween = create_tween()
		_face_tween.tween_property(_old_art, "modulate:a", 0.0, FACE_SECONDS)
		_face_tween.tween_callback(_drop_old_art)
	_art.texture = art


## The view has already put the character on its new place; `offset` leads back
## to the old one.
func move_from(offset: Vector2) -> void:
	if not _reduced_motion and not offset.is_zero_approx():
		_glide_from(_stage_shift + offset)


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
		_drop_old_art()
		_breath_seconds = 0.0
		_stage_shift = Vector2.ZERO
		_motion.modulate.a = 1.0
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


func _place() -> void:
	var lift := 0.0
	if not _reduced_motion:
		lift = 0.5 - 0.5 * cos(TAU * _breath_seconds / BREATH_CYCLE_SECONDS)
	_motion.position = _stage_shift + Vector2(0.0, -size.y * BREATH_AMPLITUDE * lift)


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
