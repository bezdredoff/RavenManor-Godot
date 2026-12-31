extends Control
## The common part of the two fortune-telling games: the dimmed room, the ribbon
## with the name and the way back. They read data/raven/fortune.v1.json, need no
## progress and save nothing. The map opens them with open(kind, prefs, audio).
signal closed

const UI = preload("res://scripts/raven/raven_ui.gd")
const DATA := preload("res://data/raven/fortune.v1.json")
const PICTURES := "res://assets/raven/fortune/%s"
## The same kinds are the "opens" of the things in manor_story_places.v1.json.
const KINDS := {
	"eight-ball": "res://scripts/raven/raven_eight_ball.gd",
	"tarot": "res://scripts/raven/raven_tarot.gd",
}
const COPY := {
	"eight-ball": {"ru": "Шар-восьмёрка", "be": "Шар-васьмёрка", "en": "Eight ball"},
	"tarot": {"ru": "Таро", "be": "Таро", "en": "Tarot"},
	"back": {"ru": "Вернуться", "be": "Вярнуцца", "en": "Back"},
}
const WIDTH := 480.0
const BUTTON := Vector2(96, 56)

var locale := "ru"
var still := false
var audio: Node
var rng := RandomNumberGenerator.new()
## Everything is laid out in this column of a phone's width.
var page: Control
var _ribbon: TextureRect


static func open(kind: String, prefs: Variant, audio_runtime: Node) -> Control:
	var screen: Control = load(KINDS[kind]).new()
	screen.locale = str(prefs.locale)
	screen.still = bool(prefs.accessibility.reducedMotion)
	screen.audio = audio_runtime
	return screen


static func picture_of(kind: String) -> Texture2D:
	return load(PICTURES % ("eight_ball.svg" if kind == "eight-ball" else "tarot_deck.svg"))


static func title_of(kind: String, language: String) -> String:
	return str(COPY[kind].get(language, COPY[kind].ru))


func _build(kind: String, room: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var wall := UI.picture(load("res://assets/raven/vn_backgrounds/%s.webp" % room), Vector2.ZERO)
	wall.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	wall.modulate = Color(0.42, 0.34, 0.5)
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(wall)
	var dark := TextureRect.new()
	var shade := GradientTexture2D.new()
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(0.5, 0.42)
	shade.fill_to = Vector2(0.5, 1.05)
	shade.gradient = Gradient.new()
	shade.gradient.set_color(0, Color("#2a124a66"))
	shade.gradient.set_color(1, Color("#12061ff5"))
	dark.texture = shade
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	page = Control.new()
	page.name = "Page"
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	_ribbon = UI.ribbon(title_of(kind, locale), 270.0)
	page.add_child(_ribbon)
	resized.connect(_fit)
	if not still:
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


## The free height without the notch and the gesture bar of a phone.
func _safe() -> Vector2:
	if not OS.has_feature("mobile") or OS.has_feature("web"):
		return Vector2.ZERO
	var insets: Vector4 = preload("res://scripts/match3/match3_mobile_layout.gd").native_safe_insets(
		get_viewport().get_visible_rect().size, DisplayServer.screen_get_size(), DisplayServer.get_display_safe_area())
	return Vector2(insets.y, insets.w)


func _fit() -> void:
	var insets := _safe()
	page.size = Vector2(minf(WIDTH, size.x), size.y - insets.x - insets.y)
	page.position = Vector2((size.x - page.size.x) * 0.5, insets.x)
	_ribbon.size = _ribbon.custom_minimum_size
	_ribbon.position = Vector2((page.size.x - _ribbon.size.x) * 0.5, 10.0)
	_lay_out()


## Each game places its own things here.
func _lay_out() -> void:
	pass


func go_back() -> bool:
	closed.emit()
	return true


func _button(node_name: String, caption: String, action: Callable, primary := false) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = caption
	button.custom_minimum_size = BUTTON
	UI.make_primary(button, primary)
	UI.springy(button)
	button.pressed.connect(action)
	return button


func _label(node_name: String, letters: int, color: Color, font: Font = UI.STORY_FONT) -> Label:
	var label := Label.new()
	label.name = node_name
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", letters)
	label.add_theme_color_override("font_color", color)
	return label


func _in(entry: Dictionary) -> String:
	return str(entry.get(locale, entry.ru))


## Two buttons side by side at the bottom of the page.
func _place_buttons(buttons: Array) -> void:
	var shown := buttons.filter(func(button: Button) -> bool: return button.visible)
	var gap := 12.0
	var room := minf(page.size.x - 24.0, 360.0)
	var wide := (room - gap * (shown.size() - 1)) / maxf(1.0, shown.size())
	for index in shown.size():
		shown[index].size = Vector2(wide, BUTTON.y)
		shown[index].position = Vector2((page.size.x - room) * 0.5 + index * (wide + gap), page.size.y - BUTTON.y - 16.0)
