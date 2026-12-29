extends Control
## The card before a level (what to gather) and after it (what it changed).
## Presentation only: a won level is already saved when its card appears.
signal closed

const UI = preload("res://scripts/raven/raven_ui.gd")
const CARD_WIDTH := 326.0
const BUST := Vector2(230, 178)
const PETALS := [Color("#b3264a"), Color("#d9b98a"), Color("#8a68b8")]
const COPY := {
	"ru": {"start": "Начать", "next": "Дальше", "won": "Готово!", "moves": "Ходов: %d", "left": "Осталось ходов: %d", "chapter": "Глава"},
	"be": {"start": "Пачаць", "next": "Далей", "won": "Гатова!", "moves": "Хадоў: %d", "left": "Засталося хадоў: %d", "chapter": "Раздзел"},
	"en": {"start": "Start", "next": "Continue", "won": "Done!", "moves": "Moves: %d", "left": "Moves left: %d", "chapter": "Chapter"},
}

var button: Button
var _card: PanelContainer
var _petals: Array[Dictionary] = []
var _rays := false
var _still := false


## goals: Array of {"icon": Texture2D, "count": int}.
func show_start(title: String, text: String, goals: Array, moves: int, locale: String, still: bool) -> void:
	var copy: Dictionary = COPY.get(locale, COPY.ru)
	var column := _build(title, text, "evelyn_calm", str(copy.start), still)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	column.add_child(row)
	var side := 84.0 if goals.size() < 3 else 68.0
	for goal: Dictionary in goals:
		var plate := TextureRect.new()
		plate.texture = load("res://assets/raven/ui/frames/disc.svg")
		plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plate.custom_minimum_size = Vector2(side, side)
		row.add_child(plate)
		var icon := TextureRect.new()
		icon.texture = goal.icon
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		plate.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(side * 0.09))
		var count := _label(str(goal.count), 24, Color("#fff3d2"), UI.TITLE_FONT)
		count.autowrap_mode = TextServer.AUTOWRAP_OFF
		var badge := UI.panel(UI.BURGUNDY, Color("#33091a"))
		badge.set_corner_radius_all(15)
		badge.content_margin_left = 9.0
		badge.content_margin_right = 9.0
		count.add_theme_stylebox_override("normal", badge)
		plate.add_child(count)
		count.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		count.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		count.grow_vertical = Control.GROW_DIRECTION_BEGIN
		count.offset_right = 9.0
		count.offset_bottom = 5.0
		count.offset_left = count.offset_right - count.get_minimum_size().x
		count.offset_top = count.offset_bottom - count.get_minimum_size().y
	column.add_child(_label(str(copy.moves) % moves, 17, Color("#6a4a3a")))


func show_win(title: String, chapter: int, candles: int, moves_left: int, locale: String, still: bool) -> void:
	var copy: Dictionary = COPY.get(locale, COPY.ru)
	_rays = true
	var column := _build(str(copy.won), title, "evelyn_calm", str(copy.next), still)
	if chapter > 0:
		column.add_child(_label("%s %s" % [copy.chapter, ["", "I", "II", "III", "IV", "V", "VI"][chapter]], 21, UI.INK_TITLE, UI.TITLE_FONT))
		column.add_child(UI.candles(candles, 5, 62.0))
	if moves_left > 0:
		column.add_child(_label(str(copy.left) % moves_left, 17, Color("#6a4a3a")))
	if not still:
		var random := RandomNumberGenerator.new()
		random.seed = 5
		for index in 44:
			_petals.append({"x": random.randf(), "y": random.randf_range(-1.1, 0.0), "speed": random.randf_range(0.16, 0.34),
				"sway": random.randf_range(0.0, TAU), "size": random.randf_range(4.0, 8.0), "color": PETALS[index % PETALS.size()]})
	set_process(not still)


func _build(title: String, text: String, bust: String, action: String, still: bool) -> VBoxContainer:
	_still = still
	name = "RavenLevelCard"
	z_index = 60
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 0)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(stack)
	var short := get_viewport_rect().size.y < 620.0
	var head := UI.bust(bust, BUST * (0.62 if short else 1.0))
	head.name = "LevelCardBust"
	stack.add_child(head)
	_card = PanelContainer.new()
	_card.name = "LevelCard"
	_card.custom_minimum_size.x = minf(CARD_WIDTH, get_viewport_rect().size.x - 32.0)
	var paper := UI.framed("panel_paper", 24.0, 20.0)
	paper.content_margin_top = 44.0
	paper.content_margin_bottom = 22.0
	_card.add_theme_stylebox_override("panel", paper)
	stack.add_child(_card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	_card.add_child(column)
	column.add_child(_label(text, 19, UI.INK))
	# The ribbon and the button are laid over the edges of the paper.
	var over := Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(over)
	var ribbon := TextureRect.new()
	ribbon.texture = load("res://assets/raven/ui/frames/ribbon.svg")
	ribbon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(ribbon)
	ribbon.set_anchors_preset(Control.PRESET_CENTER_TOP)
	var half := minf(CARD_WIDTH, get_viewport_rect().size.x - 32.0) * 0.5
	ribbon.offset_left = -half - 4.0
	ribbon.offset_right = half + 4.0
	ribbon.offset_top = -66.0
	ribbon.offset_bottom = 0.0
	var heading := _label(title, 27, Color("#fff3d2"), UI.TITLE_FONT)
	heading.name = "LevelCardTitle"
	heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var width := UI.TITLE_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
	if width > half * 1.42:
		heading.add_theme_font_size_override("font_size", maxi(15, int(27.0 * half * 1.42 / width)))
	ribbon.add_child(heading)
	heading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heading.offset_bottom = -9.0
	# Added by the caller between the text and the button.
	button = Button.new()
	button.name = "LevelCardAction"
	button.text = action
	button.add_theme_font_size_override("font_size", 27)
	button.custom_minimum_size = Vector2(210, 58)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UI.make_primary(button)
	UI.springy(button)
	button.pressed.connect(_close)
	_place_button.call_deferred(column)
	if not still:
		modulate.a = 0.0
		stack.scale = Vector2.ONE * 0.86
		stack.resized.connect(func() -> void: stack.pivot_offset = stack.size * 0.5)
		var tween := create_tween().set_parallel()
		tween.tween_property(self, "modulate:a", 1.0, 0.16)
		tween.tween_property(stack, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return column


func _place_button(column: VBoxContainer) -> void:
	column.add_child(button)
	button.grab_focus()


func _label(text: String, font_size: int, color: Color, font: Font = UI.STORY_FONT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _close() -> void:
	button.disabled = true
	closed.emit()
	queue_free()


func _process(delta: float) -> void:
	for petal in _petals:
		petal.y = petal.y + petal.speed * delta
		petal.sway = petal.sway + delta * 1.7
		if petal.y > 1.05:
			petal.y = -0.05
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0d0614b8"))
	if not _rays:
		return
	var origin := Vector2(size.x * 0.5, size.y * 0.27)
	for index in 16:
		var angle := TAU * index / 16.0
		var far := size.y * 0.5
		var ray := PackedVector2Array([origin, origin + Vector2.from_angle(angle) * far, origin + Vector2.from_angle(angle + 0.17) * far])
		draw_polygon(ray, PackedColorArray([Color("#ffd98a3c"), Color("#ffd98a00"), Color("#ffd98a00")]))
	for petal in _petals:
		var at := Vector2(petal.x * size.x + sin(petal.sway) * 14.0, petal.y * size.y)
		var turn: Vector2 = Vector2.from_angle(petal.sway) * petal.size
		var side: Vector2 = turn.orthogonal() * 0.45
		draw_colored_polygon(PackedVector2Array([at - turn, at + side, at + turn, at - side]), petal.color)
