extends RefCounted
## Small helpers shared by the player screens. Colours and frames come from the
## project theme (assets/raven/ui/raven_theme.tres).
const DIALOG_WIDTH := 330.0
const SCREEN_MARGIN := 40.0
const WINDOW_PADDING := 10
const CANDLE = preload("res://assets/raven/match3/gothic/candle.webp")
const PORTRAIT_RATIO := 256.0 / 208.0
const WINDOW_COLOR := Color("#452a68")
# One set of rules for every player screen (GAME-UI-05). Every surface is a dark
# outline, a coloured rim and a bright glossy face, drawn by tools/ui_frames.py.
# Green: the one step that moves the story on. Violet: any other action. Cream in
# a wooden rim: everything read. Wine red: ribbons and counts. An action that has
# a picture is that thing itself. Nunito carries all text; the gothic lettering
# belongs to the logo.
const RADIUS := 14
const PLUM := Color("#38205af2")
const EDGE := Color("#a582d4")
const BURGUNDY := Color("#c42c50")
const TITLE_COLOR := Color("#ffe9b0")
const TEXT_COLOR := Color("#fff7e5")
const INK := Color("#4a2a1c")
const INK_TITLE := Color("#8c2040")
const DARK := Color("#1e0d35")
const TITLE_FONT := preload("res://assets/raven/ui/fonts/title_font.tres")
const STORY_FONT := preload("res://assets/raven/ui/fonts/Nunito-Bold.ttf")
const LAB_QUERY := "lab"


## A long message must wrap inside the phone screen instead of widening the
## dialog past both edges.
static func popup_message(dialog: AcceptDialog) -> void:
	dialog.dialog_autowrap = true
	var screen := dialog.get_parent().get_viewport().get_visible_rect().size
	var width := int(minf(DIALOG_WIDTH, screen.x - SCREEN_MARGIN))
	# The hidden dialog may already have grown to its unwrapped text width.
	dialog.size = Vector2i(width, 0)
	dialog.popup_centered(Vector2i(width, 0))


## Fill a plain Window. Unlike a container, it neither lays out its children nor
## paints a background behind them.
static func window_column(window: Window) -> VBoxContainer:
	var paper := ColorRect.new()
	paper.color = WINDOW_COLOR
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.add_child(paper)
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	window.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, WINDOW_PADDING)
	return column


## A frame with gilded corner ornament. It needs at least 110 px on each side.
static func ornate_frame(kind: String, padding: float = 0.0, outset: float = 0.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load("res://assets/raven/ui/frames/frame_%s.svg" % kind)
	style.set_texture_margin_all(54.0)
	style.set_content_margin_all(padding)
	style.set_expand_margin_all(outset)
	return style


## Every flat surface of the interface has the same corners and hairline.
static func panel(fill: Color = PLUM, border: Color = EDGE, padding: float = 0.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(RADIUS)
	style.set_content_margin_all(padding)
	return style


## A stretched picture from assets/raven/ui/frames: `margin` is its fixed corner.
static func framed(frame: String, margin: float, padding: float) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load("res://assets/raven/ui/frames/%s.svg" % frame)
	style.set_texture_margin_all(margin)
	style.set_content_margin_all(padding)
	return style


## The one action on the screen that moves the story on.
static func make_primary(button: Button, primary: bool = true) -> void:
	button.theme_type_variation = &"PrimaryButton" if primary else &""


static func object_picture(object: String) -> Texture2D:
	return load("res://assets/raven/ui/objects/%s.webp" % object)


## A round action: the thing itself on a dark disc and its name below.
static func make_object(button: Button, object: String, size: float, font_size: int = 16) -> void:
	button.icon = object_picture(object)
	button.expand_icon = false
	button.add_theme_constant_override("icon_max_width", int(size))
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.add_theme_constant_override("h_separation", 0)
	button.add_theme_constant_override("outline_size", 7)
	button.add_theme_color_override("font_outline_color", DARK)
	button.add_theme_font_size_override("font_size", font_size)
	button.custom_minimum_size = Vector2(maxf(size, 44.0), maxf(size, 44.0) + (font_size * 1.3 if not button.text.is_empty() else 0.0))
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var disc := button.get_node_or_null("Disc") as TextureRect
	if disc == null:
		disc = TextureRect.new()
		disc.name = "Disc"
		disc.texture = load("res://assets/raven/ui/frames/disc.svg")
		disc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		disc.show_behind_parent = true
		button.add_child(disc)
		springy(button)
	disc.set_anchors_preset(Control.PRESET_CENTER_TOP)
	disc.offset_left = -size * 0.5
	disc.offset_right = size * 0.5
	disc.offset_top = 0.0
	disc.offset_bottom = size * 100.0 / 96.0


## A round action with a plain white sign: pause, stop, settings.
static func make_round(button: Button, sign_icon: Texture2D, size: float, face: String = "disc") -> void:
	button.icon = sign_icon
	button.expand_icon = true
	button.text = ""
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(size, size)
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var style := StyleBoxTexture.new()
		style.texture = load("res://assets/raven/ui/frames/%s.svg" % face)
		style.set_content_margin_all(size * 0.27)
		if state == "pressed":
			style.modulate_color = Color(0.86, 0.86, 0.86)
		button.add_theme_stylebox_override(state, style)
	springy(button)


## How many are left, on the shoulder of a round action.
static func set_badge(button: Button, count: int, size: float) -> void:
	var badge := button.get_node_or_null("Badge") as Label
	if badge == null:
		badge = Label.new()
		badge.name = "Badge"
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_theme_font_override("font", TITLE_FONT)
		badge.add_theme_font_size_override("font_size", 16)
		badge.add_theme_color_override("font_color", Color.WHITE)
		var plate := panel(Color("#e2405f"), Color.WHITE)
		plate.set_border_width_all(2)
		plate.set_corner_radius_all(13)
		badge.add_theme_stylebox_override("normal", plate)
		button.add_child(badge)
	badge.text = str(count)
	badge.set_anchors_preset(Control.PRESET_CENTER_TOP)
	badge.offset_left = size * 0.5 - 20.0
	badge.offset_right = size * 0.5 + 6.0
	badge.offset_top = -5.0
	badge.offset_bottom = 21.0


## A pressed action gives way under the finger and springs back.
static func springy(button: Button) -> void:
	if button.has_meta("springy"):
		return
	button.set_meta("springy", true)
	button.button_down.connect(_press.bind(button, 0.92, 0.06))
	button.button_up.connect(_press.bind(button, 1.0, 0.22))


static func _press(button: Button, amount: float, seconds: float) -> void:
	if not button.is_inside_tree():
		return
	button.pivot_offset = button.size * 0.5
	var tween := button.create_tween()
	tween.tween_property(button, "scale", Vector2.ONE * amount, seconds) \
		.set_trans(Tween.TRANS_BACK if amount >= 1.0 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Candles of the Match-3 board: burning for what is done, cold ones for what lies ahead.
static func candles(done: int, total: int, size: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Candles"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", int(-size * 0.36))
	for index in total:
		var candle := TextureRect.new()
		candle.texture = CANDLE if index < done else object_picture("candle_off")
		candle.custom_minimum_size = Vector2(size, size)
		candle.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		candle.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		candle.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		candle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(candle)
	return row


## The wine-red band with the name of a card. It keeps long names on one line.
static func ribbon(title: String, width: float, node_name: String = "Title") -> TextureRect:
	var band := TextureRect.new()
	band.name = "Ribbon"
	band.texture = load("res://assets/raven/ui/frames/ribbon.svg")
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.custom_minimum_size = Vector2(width, 70.0)
	var heading := Label.new()
	heading.name = node_name
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_theme_font_override("font", TITLE_FONT)
	heading.add_theme_color_override("font_color", TEXT_COLOR)
	heading.add_theme_color_override("font_outline_color", Color("#6b0f2c"))
	heading.add_theme_constant_override("outline_size", 6)
	var room := width * 0.68
	var natural := TITLE_FONT.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
	var letters := clampi(int(27.0 * room / maxf(1.0, natural)), 17, 27)
	heading.add_theme_font_size_override("font_size", letters)
	heading.add_theme_constant_override("line_spacing", -5)
	# What still does not fit goes on two short lines.
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if natural * letters / 27.0 > room else TextServer.AUTOWRAP_OFF
	band.add_child(heading)
	heading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	heading.offset_left = width * 0.14
	heading.offset_right = -width * 0.14
	heading.offset_bottom = -9.0
	return band


## A card jumps out of the dark a little too large and settles.
static func pop_in(shade: CanvasItem, card: Control, still: bool) -> void:
	if still:
		return
	shade.modulate.a = 0.0
	card.scale = Vector2.ONE * 0.7
	card.resized.connect(func() -> void: card.pivot_offset = card.size * 0.5)
	var tween := card.create_tween().set_parallel()
	tween.tween_property(shade, "modulate:a", 1.0, 0.16)
	tween.tween_property(card, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Head and shoulders from the accepted art, or a round cameo ("ada_round").
static func bust(who: String, size: Vector2) -> TextureRect:
	return picture(load("res://assets/raven/ui/busts/%s.webp" % who), size)


static func picture(texture: Texture2D, size: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.custom_minimum_size = size
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## The oval cameo portraits used by the menu and the Match-3 comment card.
static func portrait(character: String, size: float) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = load("res://assets/raven/ui/portraits/%s.webp" % character)
	picture.custom_minimum_size = Vector2(size, size * PORTRAIT_RATIO)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


static func set_icon(button: Button, icon: Texture2D, width: int = 24) -> void:
	button.icon = icon
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if button.text.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_constant_override("icon_max_width", width)


## Prototype Lab is a developer tool. Players never see it: it is offered in
## debug builds and on the Web page opened with "?lab" in the address.
static func lab_enabled() -> bool:
	if OS.is_debug_build():
		return true
	if not OS.has_feature("web"):
		return false
	return query_has_lab(str(JavaScriptBridge.eval("window.location.search", true)))


static func query_has_lab(query: String) -> bool:
	for part in query.trim_prefix("?").split("&", false):
		if part.get_slice("=", 0) == LAB_QUERY:
			return true
	return false
