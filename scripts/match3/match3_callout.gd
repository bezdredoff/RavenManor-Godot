extends CenterContainer
## A short word over the board: a chain, a special match, a refused move, the end
## of the level. Adapted from UPDS _show_match_feedback, in the manor's colours.

const TITLE_FONT = preload("res://assets/raven/ui/fonts/title_font.tres")
const UI = preload("res://scripts/raven/raven_ui.gd")
## A happy word stands on its own in fat letters; a plain message gets a plate.
const LETTERS := {"chain": Color("#ffe066"), "special": Color("#ffb3f0"), "win": Color("#fff2a8")}
const OUTLINES := {"chain": Color("#8c1240"), "special": Color("#4b1a8a"), "win": Color("#9c1c40")}
const LARGE := ["chain", "special", "win"]

var _panel: PanelContainer
var _label: Label
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = PanelContainer.new()
	_panel.name = "Plate"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	add_child(_panel)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", TITLE_FONT)
	_panel.add_child(_label)


## `seconds` 0 keeps the word until the next one.
func show_text(text: String, kind: String, seconds: float, still: bool) -> void:
	var large := kind in LARGE
	var plate: StyleBox = StyleBoxEmpty.new() if large else UI.framed("pill", 16.0, 10.0)
	plate.content_margin_left = 20
	plate.content_margin_right = 20
	_panel.add_theme_stylebox_override("panel", plate)
	_label.text = text
	_label.add_theme_font_size_override("font_size", 44 if large else 21)
	_label.add_theme_color_override("font_color", LETTERS.get(kind, UI.TEXT_COLOR))
	_label.add_theme_color_override("font_outline_color", OUTLINES.get(kind, UI.DARK))
	_label.add_theme_constant_override("outline_size", 16 if large else 4)
	_label.add_theme_color_override("font_shadow_color", Color("#1605298c") if large else Color.TRANSPARENT)
	_label.add_theme_constant_override("shadow_offset_y", 4)
	_label.add_theme_constant_override("shadow_outline_size", 16)
	_label.add_theme_constant_override("line_spacing", -8)
	# Wrap only a sentence that would not fit; a short word keeps its own width.
	var widest := maxf(120.0, size.x - 56.0)
	var natural := TITLE_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _label.get_theme_font_size("font_size")).x + 8.0
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if natural > widest else TextServer.AUTOWRAP_OFF
	_label.custom_minimum_size.x = widest if natural > widest else 0.0
	_panel.reset_size()
	var fresh := not _panel.visible
	_panel.visible = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not is_inside_tree():
		return
	_tween = create_tween()
	if still:
		_panel.modulate.a = 1.0
	else:
		_panel.pivot_offset = _panel.get_combined_minimum_size() * 0.5
		_panel.modulate.a = 0.0 if fresh else 1.0
		_tween.tween_method(_grow, 0.4 if fresh else 0.9, 1.16, 0.13)
		_tween.parallel().tween_property(_panel, "modulate:a", 1.0, 0.08)
		_tween.tween_method(_grow, 1.16, 1.0, 0.12)
	if seconds > 0.0:
		_tween.tween_interval(seconds)
		_tween.tween_property(_panel, "modulate:a", 0.0, 0.0 if still else 0.14)
		_tween.tween_callback(_panel.hide)
	elif still:
		_tween.tween_interval(0.01)


func dismiss() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_panel.hide()


func _grow(amount: float) -> void:
	_panel.scale = Vector2.ONE * amount
