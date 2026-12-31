extends Control
## What lies over the manor map: the room and the chapter above, the task with one
## green button below, and two round buttons while Evelyn walks. It only shows
## what raven_player_map.gd gives it and passes presses back.
signal menu_pressed
signal settings_pressed
signal go_pressed
signal resume_pressed
signal pause_pressed
signal cancel_pressed
## One of the things Evelyn has found: "eight-ball" or "tarot".
signal find_pressed(kind: String)

const UI = preload("res://scripts/raven/raven_ui.gd")
const Fortune = preload("res://scripts/raven/raven_fortune_screen.gd")
const PAUSE = preload("res://assets/raven/ui/icons/pause.svg")
const PLAY = preload("res://assets/raven/ui/icons/play.svg")
const STOP = preload("res://assets/raven/ui/icons/stop.svg")
const NUMERALS := ["", "I", "II", "III", "IV", "V", "VI"]
const WIDTH := 560.0
const EDGE := 10.0
const FACE := 92.0
const BUTTON := Vector2(136, 62)

var top: Control
var bottom: Control
var heading: Label
var status: Label
var objective: Label
var go_button: Button
var resume_button: Button
var pause_button: Button
var cancel_button: Button
var settings_button: Button
var menu_button: Button
var still := false
## Things Evelyn has found, below the round buttons.
var shelf: VBoxContainer
var _chapter: Label
var _bar: TextureProgressBar
var _candle: TextureRect
var _card: PanelContainer
var _face: TextureRect
var _face_plate: Control
var _task: Control
var _walk: HBoxContainer
var _insets := Vector4.ZERO
var _slide: Tween


func _init() -> void:
	name = "MapHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func build(insets: Vector4) -> void:
	_insets = insets
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_top()
	_build_bottom()
	fit()


func _build_top() -> void:
	top = Control.new()
	top.name = "Top"
	top.anchor_right = 1.0
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var plate := NinePatchRect.new()
	plate.name = "RoomPlate"
	plate.texture = load("res://assets/raven/ui/frames/panel_plum.svg")
	for side in ["left", "top", "right", "bottom"]:
		plate.set("patch_margin_" + side, 26)
	plate.position = Vector2(26, 3)
	plate.size = Vector2(196, 58)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(plate)
	heading = Label.new()
	heading.add_theme_font_override("font", UI.TITLE_FONT)
	heading.add_theme_font_size_override("font_size", 18)
	heading.position = Vector2(42, 6)
	heading.size = Vector2(144, 26)
	heading.clip_text = true
	plate.add_child(heading)
	# How far the chapter has gone. Its goal is a burning candle of the board.
	_bar = TextureProgressBar.new()
	_bar.name = "MapChapterProgress"
	_bar.nine_patch_stretch = true
	_bar.texture_under = load("res://assets/raven/ui/frames/bar_back.svg")
	_bar.texture_progress = load("res://assets/raven/ui/frames/bar_fill.svg")
	_bar.texture_progress_offset = Vector2(2, 2)
	for side in ["left", "right"]:
		_bar.set("stretch_margin_" + side, 8)
	_bar.position = Vector2(40, 33)
	_bar.size = Vector2(132, 16)
	_bar.step = 0.0
	_bar.max_value = 1.0
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(_bar)
	_candle = UI.picture(UI.CANDLE, Vector2(38, 38))
	_candle.size = Vector2(38, 38)
	_candle.position = Vector2(152, 17)
	plate.add_child(_candle)
	var medal := UI.picture(load("res://assets/raven/ui/frames/disc_wine.svg"), Vector2(64, 67))
	medal.size = Vector2(64, 67)
	top.add_child(medal)
	_chapter = Label.new()
	_chapter.name = "MapChapter"
	_chapter.add_theme_font_override("font", UI.TITLE_FONT)
	_chapter.add_theme_font_size_override("font_size", 25)
	_chapter.add_theme_color_override("font_color", Color.WHITE)
	_chapter.add_theme_color_override("font_outline_color", Color("#5c0f26"))
	_chapter.add_theme_constant_override("outline_size", 7)
	_chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chapter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_chapter.size = Vector2(64, 63)
	medal.add_child(_chapter)
	settings_button = _object("settings", func() -> void: settings_pressed.emit())
	menu_button = _object("home", func() -> void: menu_pressed.emit())
	shelf = VBoxContainer.new()
	shelf.name = "Finds"
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf.add_theme_constant_override("separation", 8)
	add_child(shelf)
	status = Label.new()
	status.name = "MapNews"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 15)
	var pill := UI.framed("pill", 16.0, 6.0)
	pill.content_margin_left = 14.0
	pill.content_margin_right = 14.0
	pill.content_margin_bottom = 8.0
	status.add_theme_stylebox_override("normal", pill)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(status)


func _object(object: String, action: Callable) -> Button:
	var button := Button.new()
	UI.make_object(button, object, 50.0)
	button.custom_minimum_size = Vector2(50, 52)
	button.size = Vector2(50, 52)
	button.pressed.connect(action)
	top.add_child(button)
	return button


func _build_bottom() -> void:
	bottom = Control.new()
	bottom.name = "Bottom"
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom)
	_task = Control.new()
	_task.name = "Task"
	_task.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_task.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_task)
	_card = PanelContainer.new()
	_card.name = "TaskCard"
	_card.anchor_right = 1.0
	var paper := UI.framed("panel_paper", 26.0, 13.0)
	paper.content_margin_left = FACE + 10.0
	paper.content_margin_right = 18.0
	_card.add_theme_stylebox_override("panel", paper)
	_task.add_child(_card)
	objective = Label.new()
	objective.name = "MapObjective"
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	objective.add_theme_font_size_override("font_size", 17)
	objective.add_theme_color_override("font_color", UI.INK)
	objective.add_theme_constant_override("line_spacing", -2)
	_card.add_child(objective)
	# Whoever gives the task looks out of the card.
	_face_plate = UI.picture(load("res://assets/raven/ui/frames/disc_paper.svg"), Vector2(FACE, FACE * 100.0 / 96.0))
	_face_plate.size = _face_plate.custom_minimum_size
	_task.add_child(_face_plate)
	_face = UI.bust("evelyn_round", Vector2.ONE * (FACE - 20.0))
	_face.name = "MapTaskFace"
	_face.size = _face.custom_minimum_size
	_face.position = Vector2(10, 10)
	_face_plate.add_child(_face)
	go_button = _green(func() -> void: go_pressed.emit())
	go_button.name = "MapGoToObjective"
	resume_button = _green(func() -> void: resume_pressed.emit())
	resume_button.visible = false
	_walk = HBoxContainer.new()
	_walk.name = "Walking"
	_walk.alignment = BoxContainer.ALIGNMENT_END
	_walk.add_theme_constant_override("separation", 10)
	_walk.anchor_right = 1.0
	_walk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(_walk)
	pause_button = _round(PAUSE, func() -> void: pause_pressed.emit())
	cancel_button = _round(STOP, func() -> void: cancel_pressed.emit())


func _green(action: Callable) -> Button:
	var button := Button.new()
	button.size = BUTTON
	button.custom_minimum_size = BUTTON
	button.add_theme_font_size_override("font_size", 25)
	UI.make_primary(button)
	UI.springy(button)
	button.pressed.connect(action)
	_task.add_child(button)
	return button


func _round(sign_icon: Texture2D, action: Callable) -> Button:
	var button := Button.new()
	UI.make_round(button, sign_icon, 56.0)
	button.pressed.connect(action)
	_walk.add_child(button)
	return button


## On a wide window the panels keep the width of a phone.
func fit() -> void:
	if top == null:
		return
	var screen := get_viewport_rect().size
	var side := maxf(EDGE, (screen.x - WIDTH) * 0.5)
	var room := screen.x - side * 2.0
	top.offset_left = side
	top.offset_right = -side
	top.offset_top = 8.0 + _insets.y
	top.offset_bottom = top.offset_top + 66.0
	for button: Button in [settings_button, menu_button]:
		button.size = button.custom_minimum_size
	settings_button.position = Vector2(room - 50.0, 4.0)
	menu_button.position = Vector2(room - 106.0, 4.0)
	shelf.size = Vector2(50.0, 0.0)
	shelf.position = Vector2(side + room - 50.0, top.offset_bottom + 46.0)
	var plate := top.get_node("RoomPlate") as Control
	plate.size.x = minf(212.0, room - 26.0 - 112.0)
	heading.size.x = plate.size.x - 52.0
	_bar.size.x = plate.size.x - 66.0
	_candle.position.x = plate.size.x - 46.0
	var narrow := screen.x < 360.0
	objective.add_theme_font_size_override("font_size", 15 if narrow else 17)
	status.size = Vector2(minf(330.0, room), 0.0)
	status.position = Vector2((screen.x - status.size.x) * 0.5, top.offset_bottom + 6.0)
	bottom.offset_left = side
	bottom.offset_right = -side
	bottom.offset_bottom = -EDGE - _insets.w
	_place_task()


## The card is as tall as its words; the green button hangs over its lower edge.
func _place_task() -> void:
	if not is_inside_tree():
		return
	var room := get_viewport_rect().size.x - bottom.offset_left * 2.0
	var button_shown := go_button.visible or resume_button.visible
	var letters := objective.get_theme_font_size("font_size")
	var words := objective.get_theme_font("font").get_multiline_string_size(objective.text, HORIZONTAL_ALIGNMENT_LEFT,
		room - FACE - 28.0, letters).y - 2.0
	var paper := maxf(74.0, words + (56.0 if button_shown else 30.0)) if objective.visible else 0.0
	var tall := paper + (34.0 if button_shown else 0.0) if _task.visible else 58.0
	bottom.offset_top = bottom.offset_bottom - maxf(tall, 58.0)
	_card.visible = objective.visible
	_face_plate.visible = objective.visible
	_card.offset_top = 0.0
	_card.offset_bottom = paper
	_card.offset_left = 0.0
	_card.offset_right = 0.0
	objective.custom_minimum_size.y = 0.0
	(_card.get_theme_stylebox("panel") as StyleBoxTexture).content_margin_bottom = 40.0 if button_shown else 17.0
	_face_plate.position = Vector2(2.0, clampf((paper - FACE) * 0.5, -18.0, 12.0))
	for button: Button in [go_button, resume_button]:
		button.position = Vector2(room - BUTTON.x - 14.0, tall - BUTTON.y)
	_walk.offset_top = 0.0
	_walk.offset_bottom = 56.0


func show_task(text: String, face: Texture2D) -> void:
	objective.text = text
	objective.visible = not text.is_empty()
	_face.texture = face
	_place_task()


func show_progress(chapter: int, share: float) -> void:
	_chapter.text = NUMERALS[clampi(chapter, 0, 6)]
	if still or not is_inside_tree() or _bar.value == 0.0:
		_bar.value = share
	else:
		create_tween().tween_property(_bar, "value", share, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func show_finds(kinds: Array[String], locale: String) -> void:
	for kind in kinds:
		var button := shelf.get_node_or_null(NodePath(kind)) as Button
		if button == null:
			button = Button.new()
			button.name = kind
			UI.make_object(button, "book", 50.0)
			button.icon = Fortune.picture_of(kind)
			button.add_theme_constant_override("icon_max_width", 40)
			button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
			button.custom_minimum_size = Vector2(50, 52)
			button.pressed.connect(func() -> void: find_pressed.emit(kind))
			shelf.add_child(button)
		button.tooltip_text = Fortune.title_of(kind, locale)
		button.accessibility_name = button.tooltip_text


## The card steps aside while Evelyn walks and springs back when she stops.
func show_walking(moving: bool, can_go: bool) -> void:
	var was_task := _task.visible
	var had_button := go_button.visible or resume_button.visible
	go_button.visible = can_go and not resume_button.visible
	pause_button.visible = moving
	cancel_button.visible = moving
	settings_button.visible = not moving
	menu_button.visible = not moving
	shelf.visible = not moving
	_task.visible = not moving
	_walk.visible = moving
	if was_task == _task.visible and had_button == (go_button.visible or resume_button.visible):
		return
	_place_task()
	if not still and is_inside_tree() and was_task != _task.visible:
		_rise(_walk if moving else _task)


func show_paused(paused: bool) -> void:
	pause_button.icon = PLAY if paused else PAUSE


func _rise(panel: Control) -> void:
	if _slide != null:
		_slide.kill()
	for item: Control in [_walk, _task]:
		item.modulate.a = 1.0
		item.scale = Vector2.ONE
	panel.pivot_offset = Vector2(bottom.size.x * 0.5, 120.0)
	panel.scale = Vector2(0.94, 0.7)
	panel.modulate.a = 0.0
	_slide = create_tween().set_parallel()
	_slide.tween_property(panel, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_slide.tween_property(panel, "modulate:a", 1.0, 0.14)
