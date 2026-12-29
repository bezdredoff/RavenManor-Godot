extends CenterContainer
## A short word over the board: a chain, a special match, a refused move, the end
## of the level. Adapted from UPDS _show_match_feedback, in the manor's colours.

const TITLE_FONT = preload("res://assets/raven/ui/fonts/Cormorant-Bold.ttf")
const FILLS := {"chain": Color("#7a1f38f2"), "special": Color("#4b2a6bf2"), "reject": Color("#2a1722f2"),
	"win": Color("#8a5a1cf5"), "loss": Color("#2a1722f5")}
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
	_label.add_theme_color_override("font_color", Color("#fbeac0"))
	_label.add_theme_color_override("font_outline_color", Color("#1a0d18"))
	_label.add_theme_constant_override("outline_size", 5)
	_panel.add_child(_label)


## `seconds` 0 keeps the word until the next one.
func show_text(text: String, kind: String, seconds: float, still: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = FILLS.get(kind, FILLS.chain)
	style.border_color = Color("#d8b873")
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.shadow_color = Color("#0a0510aa")
	style.shadow_size = 12
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 6
	style.content_margin_bottom = 9
	_panel.add_theme_stylebox_override("panel", style)
	_label.text = text
	_label.add_theme_font_size_override("font_size", 32 if kind in LARGE else 21)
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
		_tween.tween_method(_grow, 0.72 if fresh else 0.9, 1.08, 0.11)
		_tween.parallel().tween_property(_panel, "modulate:a", 1.0, 0.08)
		_tween.tween_method(_grow, 1.08, 1.0, 0.09)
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
