extends RefCounted
## Small helpers shared by the player screens. Colours and frames come from the
## project theme (assets/raven/ui/raven_theme.tres).
const DIALOG_WIDTH := 330.0
const SCREEN_MARGIN := 40.0
const PORTRAIT_RATIO := 256.0 / 208.0
const WINDOW_COLOR := Color("#1c1026")
# An elegant serif carries titles, an old-style one the story, a plain face the controls.
const TITLE_FONT := preload("res://assets/raven/ui/fonts/Cormorant-Bold.ttf")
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
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return column


## A frame with gilded corner ornament. It needs at least 110 px on each side.
static func ornate_frame(kind: String, padding: float = 0.0, outset: float = 0.0) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load("res://assets/raven/ui/frames/frame_%s.svg" % kind)
	style.set_texture_margin_all(54.0)
	style.set_content_margin_all(padding)
	style.set_expand_margin_all(outset)
	return style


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
