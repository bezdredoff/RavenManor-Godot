extends Window
## Replayable, spoiler-safe first-session guide. It describes player-facing rules, not story outcomes.
signal closed

const UI = preload("res://scripts/raven/raven_ui.gd")

const COPY := {
	"ru": {
		"title": "Как играть",
		"intro": "Короткая памятка. Её можно открыть снова из меню в любой момент.",
		"sections": [
			["Исследуйте дом", "Нажимайте на двери и отмеченные места, и Эвелин подойдёт к ним сама. Вверху карты написано, что делать дальше. Замок означает, что сюда пока рано."],
			["Готовьте работу", "Чтобы привести комнату в порядок, сначала разберите вещи, расчистите место или найдите нужные материалы. Для этого и нужны уровни «три в ряд»."],
			["Зовите специалиста", "Трубы и проводку чинит мастер. Подготовьте для него место, а потом следуйте подсказкам истории."],
			["Играйте в «три в ряд»", "Меняйте местами соседние предметы, чтобы собрать три или больше одинаковых, и выполните цели, пока не закончились ходы. Подсказка не тратит ход. Кнопка со знаком вопроса расскажет про паутину и особые предметы."],
			["Прогресс сохраняется сам", "Игра запоминает каждую реплику, каждый ход и каждое событие на карте. Чтобы вернуться, выберите в главном меню «Продолжить». Если сохранить не получится, игра об этом скажет."]
		],
		"close": "Понятно",
	},
	"be": {
		"title": "Як гуляць",
		"intro": "Кароткая памятка. Яе можна зноў адкрыць з меню ў любы час.",
		"sections": [
			["Даследуйце дом", "Націскайце на дзверы і пазначаныя месцы, і Эвелін падыдзе да іх сама. Уверсе карты напісана, што рабіць далей. Замок азначае, што сюды пакуль рана."],
			["Рыхтуйце працу", "Каб прывесці пакой у парадак, спачатку разбярыце рэчы, расчысціце месца або знайдзіце патрэбныя матэрыялы. Для гэтага і патрэбны ўзроўні «тры ў рад»."],
			["Клічце спецыяліста", "Трубы і праводку рамантуе майстар. Падрыхтуйце для яго месца, а потым ідзіце за падказкамі гісторыі."],
			["Гуляйце ў «тры ў рад»", "Мяняйце месцамі суседнія прадметы, каб сабраць тры ці больш аднолькавых, і выканайце мэты, пакуль не скончыліся хады. Падказка не траціць ход. Кнопка са знакам пытання раскажа пра павуцінне і асаблівыя прадметы."],
			["Прагрэс захоўваецца сам", "Гульня запамінае кожную рэпліку, кожны ход і кожную падзею на карце. Каб вярнуцца, выберыце ў галоўным меню «Працягнуць». Калі захаваць не атрымаецца, гульня пра гэта скажа."]
		],
		"close": "Зразумела",
	},
	"en": {
		"title": "How to Play",
		"intro": "A short guide. Reopen it from the menu whenever you need it.",
		"sections": [
			["Explore the manor", "Tap doors and marked places, and Evelyn will walk there. The top of the map says what to do next. A lock means it is too early for that place."],
			["Prepare the work", "To put a room in order, first sort the belongings, clear a space or find the right materials. That is what the match-three levels are for."],
			["Call a specialist", "Pipes and wiring are a job for a professional. Prepare the place, then follow the story."],
			["Play match-three", "Swap neighbouring items to match three or more of a kind, and complete the goals before you run out of moves. A hint does not cost a move. The question mark button explains cobwebs and special items."],
			["Progress saves itself", "The game remembers every line, every move and every event on the map. To return, choose Continue in the main menu. If saving fails, the game will tell you."]
		],
		"close": "Got it",
	}
}

var _locale := "ru"
var _content: VBoxContainer
var _close: Button


func setup(locale: String) -> void:
	_locale = locale if COPY.has(locale) else "ru"
	title = str(COPY[_locale].title)
	min_size = Vector2i(280, 360)
	size = Vector2i(360, 560)
	exclusive = true
	close_requested.connect(_close_guide)
	var root := UI.window_column(self)
	root.name = "RavenOnboardingRoot"
	var scroll := ScrollContainer.new()
	scroll.name = "RavenOnboardingScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_content = VBoxContainer.new()
	_content.name = "RavenOnboardingSections"
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 12)
	scroll.add_child(_content)
	var intro := Label.new()
	intro.name = "RavenOnboardingIntro"
	intro.text = str(COPY[_locale].intro)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content.add_child(intro)
	for index in COPY[_locale].sections.size():
		var section: Array = COPY[_locale].sections[index]
		var heading := Label.new()
		heading.name = "RavenOnboardingTopic%d" % index
		heading.text = str(section[0])
		heading.add_theme_font_override("font", UI.TITLE_FONT)
		heading.add_theme_font_size_override("font_size", 23)
		heading.add_theme_color_override("font_color", UI.TITLE_COLOR)
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_content.add_child(heading)
		var body := Label.new()
		body.name = "RavenOnboardingBody%d" % index
		body.text = str(section[1])
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_content.add_child(body)
	_close = Button.new()
	_close.name = "RavenOnboardingClose"
	_close.text = str(COPY[_locale].close)
	_close.custom_minimum_size.y = 54
	UI.make_primary(_close)
	_close.pressed.connect(_close_guide)
	root.add_child(_close)
	hide()


func open_centered() -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	# The frame and the title bar are drawn outside the window size.
	var target := Vector2i(mini(360, maxi(280, int(viewport_size.x) - 40)), mini(620, maxi(360, int(viewport_size.y) - 90)))
	size = target
	popup_centered(target)


func _close_guide() -> void:
	if visible:
		hide()
		closed.emit()


func set_locale(locale: String) -> void:
	_locale = locale if COPY.has(locale) else "ru"
	title = str(COPY[_locale].title)
	var intro := find_child("RavenOnboardingIntro", true, false) as Label
	if intro != null:
		intro.text = str(COPY[_locale].intro)
	for index in COPY[_locale].sections.size():
		var section: Array = COPY[_locale].sections[index]
		var heading := find_child("RavenOnboardingTopic%d" % index, true, false) as Label
		var body := find_child("RavenOnboardingBody%d" % index, true, false) as Label
		if heading != null: heading.text = str(section[0])
		if body != null: body.text = str(section[1])
	if is_instance_valid(_close):
		_close.text = str(COPY[_locale].close)

