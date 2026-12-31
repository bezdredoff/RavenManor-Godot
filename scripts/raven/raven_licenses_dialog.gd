extends Window
## The licences the game must show: its fonts, Godot and the parts of Godot.
## Licence texts are legal documents, so they stay in English in every language.
const UI = preload("res://scripts/raven/raven_ui.gd")
const FONT_LICENSES := "res://assets/raven/ui/fonts/%s-OFL.txt"
const FONTS := {"Nunito": "Nunito", "Cormorant": "Cormorant", "EB Garamond": "EBGaramond", "Grenze Gotisch": "GrenzeGotisch"}
const SOUND_LICENSE := "res://assets/raven/audio/FluidR3-LICENSE.txt"
const COPY := {
	"ru": ["Лицензии", "Игра сделана на движке Godot и использует свободные шрифты и звуки инструментов. Ниже их лицензии на английском языке.", "Назад", "Шрифты", "Движок Godot", "Части движка", "Тексты лицензий", "Музыка"],
	"be": ["Ліцэнзіі", "Гульня зроблена на рухавіку Godot і выкарыстоўвае свабодныя шрыфты і гукі інструментаў. Ніжэй іх ліцэнзіі на англійскай мове.", "Назад", "Шрыфты", "Рухавік Godot", "Часткі рухавіка", "Тэксты ліцэнзій", "Музыка"],
	"en": ["Licences", "The game is made with Godot Engine and uses free fonts and instrument sounds. Their licences are below.", "Back", "Fonts", "Godot Engine", "Parts of the engine", "Licence texts", "Music"],
}

var _body: VBoxContainer


func setup(locale: String) -> void:
	var copy: Array = COPY.get(locale, COPY["ru"])
	title = copy[0]
	exclusive = true
	close_requested.connect(queue_free)
	var column := UI.window_column(self)
	var scroll := ScrollContainer.new()
	scroll.name = "RavenLicensesScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 12)
	scroll.add_child(_body)
	_text(copy[1])
	_heading(copy[3])
	for font_name: String in FONTS:
		_text(font_name + "\n" + _font_license(font_name), 15)
	_heading(copy[7])
	_text(FileAccess.get_file_as_string(SOUND_LICENSE), 15)
	_heading(copy[4])
	_text(Engine.get_license_text(), 15)
	_heading(copy[5])
	for component: Dictionary in Engine.get_copyright_info():
		_text(_component(component), 15)
	_heading(copy[6])
	var texts := Engine.get_license_info()
	for license: String in texts:
		_text(license + "\n" + str(texts[license]), 15)
	var back := Button.new()
	back.name = "RavenLicensesClose"
	back.text = copy[2]
	back.custom_minimum_size.y = 48
	back.pressed.connect(queue_free)
	column.add_child(back)
	hide()


func open_centered() -> void:
	var screen := get_viewport().get_visible_rect().size if not visible else Vector2(size)
	# The frame and the title bar are drawn outside the window size.
	popup_centered(Vector2i(mini(360, int(screen.x) - 40), mini(620, int(screen.y) - 90)))


static func _font_license(font_name: String) -> String:
	return FileAccess.get_file_as_string(FONT_LICENSES % FONTS[font_name])


static func _component(component: Dictionary) -> String:
	var lines: Array[String] = [str(component["name"])]
	for part: Dictionary in component["parts"]:
		for owner: String in part["copyright"]:
			lines.append("© " + owner)
		lines.append(str(part["license"]))
	return "\n".join(lines)


func _heading(value: String) -> void:
	var label := _text(value, 23)
	label.add_theme_font_override("font", UI.TITLE_FONT)
	label.add_theme_color_override("font_color", UI.TITLE_COLOR)


func _text(value: String, font_size: int = 0) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font_size > 0:
		label.add_theme_font_size_override("font_size", font_size)
	_body.add_child(label)
	return label
