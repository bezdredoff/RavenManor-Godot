extends "res://scripts/raven/raven_fortune_screen.gd"
## The eight ball: think of a question, shake the ball, read the answer in its
## window. A hand drags it, a phone is shaken itself, and a button does the same
## for a keyboard or a still hand. How long it was shaken changes nothing but the fun.
enum { WAITING, SHAKING, TURNING, ANSWERED }

const TEXT := {
	"ask": {"ru": "Задумайте вопрос, на который можно ответить «да» или «нет», и потрясите шар.",
		"be": "Задумайце пытанне, на якое можна адказаць «так» або «не», і патрасіце шар.",
		"en": "Think of a question that can be answered yes or no, then shake the ball."},
	"more": {"ru": "Ещё немного. Потрясите сильнее!", "be": "Яшчэ крыху. Патрасіце мацней!", "en": "A little more. Shake it harder!"},
	"wait": {"ru": "Шар думает…", "be": "Шар думае…", "en": "The ball is thinking…"},
	"again": {"ru": "Чтобы спросить ещё раз, снова потрясите шар.", "be": "Каб спытаць яшчэ раз, зноў патрасіце шар.",
		"en": "To ask again, shake the ball once more."},
	"shake": {"ru": "Потрясти", "be": "Патрэсці", "en": "Shake"},
}
const SHADER := preload("res://assets/raven/fortune/eight_ball.gdshader")
const MOODS := {"yes": Color("#2f6fe0"), "maybe": Color("#6a4fd0"), "no": Color("#3b4aa8")}
## The hand has to travel this far, in pixels, before the ball answers.
const ENOUGH := 900.0
const REACH := 84.0
const STIFF := 260.0
const DAMP := 13.0
## A phone shaken by a hand changes its acceleration faster than this, m/s².
const JOLT := 7.0
const CALM := 0.45
const RATTLE := 170.0
const SHOWN := Quaternion(Vector3.UP, PI)

var answer: Dictionary = {}
var _state := WAITING
var _ball: ColorRect
var _die: Control
var _answer: Label
var _hint: Label
var _plate: PanelContainer
var _shake_button: Button
var _back_button: Button
var _middle := Vector2.ZERO
var _offset := Vector2.ZERO
var _speed := Vector2.ZERO
var _pull := Vector2.ZERO
var _held := false
var _energy := 0.0
var _rattle := 0.0
var _quiet := 0.0
var _turn := Quaternion.IDENTITY
var _last_pull := Vector3.INF
## Seconds left of the shake that the button does itself.
var _by_itself := 0.0
var _rise: Tween
var _last := -1


func _ready() -> void:
	name = "RavenEightBall"
	rng.randomize()
	_build("eight-ball", "bedroom/night_livable")
	_ball = ColorRect.new()
	_ball.name = "Ball"
	var skin := ShaderMaterial.new()
	skin.shader = SHADER
	_ball.material = skin
	_ball.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_ball.gui_input.connect(_on_ball_input)
	page.add_child(_ball)
	_die = Control.new()
	_die.name = "Die"
	_die.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_die.modulate.a = 0.0
	_die.draw.connect(_draw_die)
	_ball.add_child(_die)
	_answer = _label("Answer", 17, Color.WHITE, UI.TITLE_FONT)
	_answer.add_theme_constant_override("line_spacing", -4)
	_die.add_child(_answer)
	_plate = PanelContainer.new()
	_plate.add_theme_stylebox_override("panel", UI.framed("panel_paper", 24.0, 18.0))
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(_plate)
	_hint = _label("Hint", 18, UI.INK)
	_hint.clip_text = true
	_hint.size_flags_vertical = Control.SIZE_FILL
	_hint.text = _in(TEXT.ask)
	_plate.add_child(_hint)
	_back_button = _button("Back", _in(COPY.back), go_back)
	page.add_child(_back_button)
	_shake_button = _button("Shake", _in(TEXT.shake), shake, true)
	page.add_child(_shake_button)
	_fit()
	_shake_button.grab_focus()


func _lay_out() -> void:
	if _shake_button == null:
		return
	_place_buttons([_back_button, _shake_button])
	var paper := Vector2(minf(page.size.x - 32.0, 360.0), 122.0)
	_plate.size = paper
	_plate.position = Vector2((page.size.x - paper.x) * 0.5, _back_button.position.y - paper.y - 14.0)
	var top := _ribbon.position.y + _ribbon.size.y + 8.0
	var room := Vector2(page.size.x - 36.0, _plate.position.y - top - 16.0)
	var side := minf(minf(room.x, room.y), 380.0)
	_ball.size = Vector2(side, side)
	_ball.pivot_offset = _ball.size * 0.5
	_middle = Vector2(page.size.x * 0.5, top + room.y * 0.5 + 8.0)
	# The die is as large as the window lets it be.
	_die.size = _ball.size * 0.62
	_die.position = (_ball.size - _die.size) * 0.5
	_die.pivot_offset = _die.size * 0.5
	_answer.size = Vector2(_die.size.x * 0.49, _die.size.y * 0.38)
	_answer.position = Vector2((_die.size.x - _answer.size.x) * 0.5, _die.size.y * 0.27)
	_show_ball()


## What the button does: the same shaking without a hand.
func shake() -> void:
	if _state == TURNING:
		return
	if still:
		_begin_shaking()
		_reveal()
		return
	_begin_shaking()
	_by_itself = 1.1


func _on_ball_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _state != TURNING:
			_held = true
			_pull = Vector2.ZERO
		elif not event.pressed and _held:
			_held = false
			_pull = Vector2.ZERO
			_let_go()
	elif event is InputEventMouseMotion and _held:
		_pull = (_pull + event.relative).limit_length(REACH)
		if _state != SHAKING:
			_begin_shaking()
		_feel(event.relative.length())


func _begin_shaking() -> void:
	if _state == SHAKING:
		return
	_state = SHAKING
	_energy = 0.0
	_rattle = 0.0
	_quiet = 0.0
	if _rise != null:
		_rise.kill()
	if _die.modulate.a > 0.0:
		_rise = create_tween().set_parallel()
		_rise.tween_property(_die, "modulate:a", 0.0, 0.18)
		_rise.tween_property(_die, "scale", Vector2.ONE * 0.6, 0.18)


func _feel(amount: float) -> void:
	_quiet = 0.0
	_energy += amount
	_rattle += amount
	if _rattle > RATTLE:
		_rattle = 0.0
		audio.play_effect("slosh")


func _let_go() -> void:
	if _state != SHAKING:
		return
	if _energy >= ENOUGH:
		_reveal()
	else:
		_state = WAITING
		_hint.text = _in(TEXT.more)


func _process(delta: float) -> void:
	_feel_phone(delta)
	if _by_itself > 0.0:
		_by_itself -= delta
		var beat := _by_itself * 26.0
		_pull = Vector2(sin(beat), cos(beat * 0.73) * 0.55) * REACH
		_feel(1500.0 * delta)
		if _by_itself <= 0.0:
			_pull = Vector2.ZERO
			_reveal()
	# A soft spring: the ball lags behind the hand and swings back.
	var step := minf(delta, 0.033)
	_speed += ((_pull - _offset) * STIFF - _speed * DAMP) * step
	var moved := _speed * step
	_offset += moved
	if _state == SHAKING and moved.length() > 0.01:
		_turn = (Quaternion(Vector3(moved.y, moved.x, 0.0).normalized(), moved.length() * 0.011) * _turn).normalized()
	_show_ball()


## A phone has its own way of being shaken.
func _feel_phone(delta: float) -> void:
	var now := Input.get_accelerometer()
	if now == Vector3.ZERO or _held or _by_itself > 0.0 or _state == TURNING:
		return
	var jolt := now - _last_pull if _last_pull != Vector3.INF else Vector3.ZERO
	_last_pull = now
	if jolt.length() > JOLT:
		_begin_shaking()
		_speed += Vector2(jolt.x, -jolt.y) * 46.0
		_feel(jolt.length() * 7.0)
	elif _state == SHAKING:
		_quiet += delta
		if _quiet > CALM:
			_let_go()


func _show_ball() -> void:
	_ball.position = _middle - _ball.size * 0.5 + _offset
	_ball.rotation = clampf(_speed.x * 0.00012, -0.16, 0.16)
	var skin := _ball.material as ShaderMaterial
	skin.set_shader_parameter("turn", Basis(_turn))
	skin.set_shader_parameter("stir", clampf(_speed.length() / 900.0, 0.0, 1.0))


func _reveal() -> void:
	_state = TURNING
	_shake_button.disabled = true
	_hint.text = _in(TEXT.wait)
	# Never the same answer twice in a row.
	var answers: Array = DATA.data.answers
	var chosen := rng.randi_range(0, answers.size() - 1)
	if chosen == _last:
		chosen = (chosen + 1) % answers.size()
	_last = chosen
	answer = answers[chosen]
	_answer.text = _in(answer.text)
	_fit_answer()
	_die.queue_redraw()
	if still:
		_turn = SHOWN
		_die.modulate.a = 1.0
		_die.scale = Vector2.ONE
		_die.rotation = 0.0
		_tell()
		return
	var from := _turn
	_die.scale = Vector2.ONE * 0.55
	_die.rotation = rng.randf_range(-0.7, 0.7)
	_rise = create_tween()
	_rise.tween_method(func(share: float) -> void: _turn = from.slerp(SHOWN, share), 0.0, 1.0, 0.9) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_rise.tween_interval(0.25)
	_rise.tween_callback(audio.play_effect.bind("hint"))
	_rise.tween_property(_die, "modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	_rise.parallel().tween_property(_die, "scale", Vector2.ONE, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_rise.parallel().tween_property(_die, "rotation", 0.0, 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_rise.tween_callback(_tell)


func _tell() -> void:
	_state = ANSWERED
	_shake_button.disabled = false
	_hint.text = "%s.\n%s" % [_in(answer.text), _in(TEXT.again)]


## The longest word has to fit between the slanted sides.
func _fit_answer() -> void:
	var letters := 24
	while letters > 9:
		var lines := UI.TITLE_FONT.get_multiline_string_size(_answer.text, HORIZONTAL_ALIGNMENT_CENTER, _answer.size.x, letters)
		var longest := 0.0
		for word in _answer.text.split(" "):
			longest = maxf(longest, UI.TITLE_FONT.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, letters).x)
		if lines.y <= _answer.size.y and longest <= _answer.size.x:
			break
		letters -= 1
	_answer.add_theme_font_size_override("font_size", letters)


## One face of the die that floats inside, its corners rounded by the water.
func _draw_die() -> void:
	var middle := _die.size * 0.5
	var color: Color = MOODS.get(str(answer.get("mood", "maybe")), MOODS.maybe)
	_die.draw_polyline(_face(middle, 0.6), Color(color.lightened(0.35), 0.35), 9.0, true)
	_die.draw_colored_polygon(_face(middle, 0.575).slice(0, -1), color)
	_die.draw_polyline(_face(middle, 0.575), color.lightened(0.45), 2.5, true)


func _face(middle: Vector2, share: float) -> PackedVector2Array:
	var reach := _die.size.x * share
	var bend := reach * 0.12
	var points := PackedVector2Array()
	for corner in 3:
		var out := PI * 0.5 + corner * TAU / 3.0
		var heart := middle + Vector2.from_angle(out) * (reach - bend * 2.0)
		for step in 9:
			points.append(heart + Vector2.from_angle(out + lerpf(-PI / 3.0, PI / 3.0, step / 8.0)) * bend)
	points.append(points[0])
	return points
