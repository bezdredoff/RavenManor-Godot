extends RefCounted
## Small helpers shared by the player screens. Colours and frames come from the
## project theme (assets/raven/ui/raven_theme.tres).
const DIALOG_WIDTH := 330.0
const SCREEN_MARGIN := 40.0
const WINDOW_PADDING := 10
const PORTRAIT_RATIO := 256.0 / 208.0
const WINDOW_COLOR := Color("#1c1026")
# One set of rules for every player screen (GAME-UI-03). Interface: plum glass
# with a gilt hairline. Story: parchment. Burgundy: only the step that moves the
# story on. Cormorant carries titles and buttons, EB Garamond everything read.
const RADIUS := 8
const PLUM := Color("#1c1026f0")
const GILT := Color("#b08a50")
const BURGUNDY := Color("#7a1f38")
const TITLE_COLOR := Color("#f3dca2")
const TEXT_COLOR := Color("#f4e8d2")
const INK := Color("#33202c")
const INK_TITLE := Color("#5b2333")
const TITLE_FONT := preload("res://assets/raven/ui/fonts/title_font.tres")
const STORY_FONT := preload("res://assets/raven/ui/fonts/EBGaramond-Medium.ttf")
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
static func panel(fill: Color = PLUM, border: Color = GILT, padding: float = 0.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(RADIUS)
	style.set_content_margin_all(padding)
	return style


## The parchment of the dialogue on a card too small for the large ornament.
static func paper_card(padding: float = 9.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load("res://assets/raven/ui/frames/frame_parchment_card.svg")
	style.set_texture_margin_all(22.0)
	style.set_content_margin_all(padding)
	# The words stay clear of the double line; the height goes to the board.
	style.content_margin_left = padding + 5.0
	style.content_margin_right = padding + 5.0
	return style


## The one action on the screen that moves the story on.
static func make_primary(button: Button, primary: bool = true) -> void:
	button.theme_type_variation = &"PrimaryButton" if primary else &""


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
