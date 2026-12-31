extends RefCounted
## Optional Match-3 campaign presentation and unlock model.
## This module is deliberately read-only with respect to campaign state: only
## RavenReducer/RavenCampaignStore may award levels, boosters or save progress.
const MobileLayout = preload("res://scripts/match3/match3_mobile_layout.gd")
const ICON_CHECK = preload("res://assets/raven/ui/icons/check.svg")
const ICON_LOCK = preload("res://assets/raven/ui/icons/lock.svg")
const UI = preload("res://scripts/raven/raven_ui.gd")
const COLUMNS := 4
const LEVEL_SIZE := 72.0
const RETURN_COPY := {"ru": "В главное меню", "be": "У галоўнае меню", "en": "To Main Menu"}
const STATUS_COPY := "Дополнительные уровни. Историю они не меняют"
const INTRO_COPY := "Разбирайте вещи поместья в удобном порядке. Пройденный уровень открывает следующий."
# Mirror the locale-keyed presentation map of UPDS Match3CampaignScreen.
# The game/save/level state is intentionally not owned by these strings.
const UI_COPY := {
	"ru": {"intro": INTRO_COPY, "status": STATUS_COPY, "title": "Подготовка имущества", "level": "Уровень %02d",
		"play": "Играть", "replay": "Повторить", "return_story": "Вернуться к истории"},
	"be": {"intro": "Разбірайце рэчы маёнтка ў зручным парадку. Пройдзены ўзровень адкрывае наступны.",
		"status": "Дадатковыя ўзроўні. Гісторыю яны не мяняюць", "title": "Падрыхтоўка маёмасці",
		"level": "Узровень %02d",
		"play": "Гуляць", "replay": "Паўтарыць", "return_story": "Вярнуцца да гісторыі"},
	"en": {"intro": "Sort through the manor at your own pace. Each finished level opens the next one.",
		"status": "Bonus levels. They do not change the story", "title": "Preparing the estate",
		"level": "Level %02d",
		"play": "Play", "replay": "Replay", "return_story": "Return to story"}
}


static func status_text(locale: String = "ru") -> String:
	var copy: Dictionary = UI_COPY.get(locale, UI_COPY.ru)
	return str(copy.status)


static func campaign_step(locale: String = "ru") -> Dictionary:
	var copy: Dictionary = UI_COPY.get(locale, UI_COPY.ru)
	return {"id": "optional-campaign", "kind": "campaign", "title": str(copy.title)}


static func level_step(level: Dictionary) -> Dictionary:
	return {"id": "optional-" + str(level.id), "kind": "match3",
		"level": str(level.id), "title": str(level.title)}


static func entries(levels: Array, completed: Array) -> Array[Dictionary]:
	# campaignIndex is authored content, unlike the three story levels.
	# Sorting instead of assuming RM-LVL-101..122 keeps this system independent
	# of future catalogue size while preserving today's ordering.
	var catalog: Array[Dictionary] = []
	for level in levels:
		if level is Dictionary and level.has("campaignIndex"):
			catalog.append({"levelId": str(level.id), "index": int(level.campaignIndex)})
	catalog.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.index) < int(b.index))
	var next_id := ""
	for entry in catalog:
		if not completed.has(entry.levelId):
			next_id = str(entry.levelId)
			break
	for position in catalog.size():
		var entry: Dictionary = catalog[position]
		entry["completed"] = completed.has(entry.levelId)
		entry["unlocked"] = position == 0 or completed.has(catalog[position - 1].levelId)
		entry["isNext"] = str(entry.levelId) == next_id
	return catalog


static func render_list(body: VBoxContainer, levels: Array, completed: Array,
		locale: String, from_main_menu: bool, on_level: Callable, on_leave: Callable) -> void:
	var copy: Dictionary = UI_COPY.get(locale, UI_COPY.ru)
	var intro := Label.new()
	intro.text = str(copy.intro)
	intro.add_theme_font_size_override("font_size", 14)
	intro.add_theme_color_override("font_color", UI.TEXT_COLOR)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size = Vector2(0, 54)
	body.add_child(intro)
	# A path of round numbers, as on a map of levels. The full caption stays in
	# the tooltip, where a screen reader finds it.
	var path := GridContainer.new()
	path.name = "LevelPath"
	path.columns = COLUMNS
	path.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	path.add_theme_constant_override("h_separation", 10)
	path.add_theme_constant_override("v_separation", 12)
	body.add_child(path)
	var campaign: Array[Dictionary] = entries(levels, completed)
	for position in campaign.size():
		var entry: Dictionary = campaign[position]
		var completed_level := bool(entry.completed)
		var unlocked := bool(entry.unlocked)
		var caption := str(copy.level) % (position + 1)
		if unlocked:
			caption += " · " + (str(copy.replay) if completed_level else str(copy.play))
		var button := _button(path, str(position + 1), on_level.bind(str(entry.levelId)))
		button.tooltip_text = caption
		button.accessibility_name = caption
		button.disabled = not unlocked
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.custom_minimum_size = Vector2(LEVEL_SIZE, LEVEL_SIZE * 1.04)
		button.add_theme_font_size_override("font_size", 30)
		for state in ["normal", "hover", "pressed", "disabled"]:
			button.add_theme_stylebox_override(state, _disc(bool(entry.isNext), unlocked))
		# The Web font has no check mark or lock glyph, so the state is an icon.
		if completed_level or not unlocked:
			var sign_picture := UI.picture(ICON_CHECK if completed_level else ICON_LOCK, Vector2(18, 18))
			sign_picture.name = "Sign"
			button.add_child(sign_picture)
			sign_picture.position = Vector2((LEVEL_SIZE - 18.0) * 0.5, LEVEL_SIZE - 25.0)
	_button(body, str(RETURN_COPY.get(locale, RETURN_COPY.ru)) if from_main_menu else str(copy.return_story), on_leave)


## Green calls to play, violet is already open, grey waits behind its lock.
static func _disc(next: bool, unlocked: bool) -> StyleBoxTexture:
	var disc := UI.framed("disc_green" if next else "disc", 0.0, 0.0)
	if not unlocked:
		disc.modulate_color = Color(0.45, 0.42, 0.52, 0.9)
	disc.content_margin_bottom = 8.0
	disc.content_margin_top = 2.0
	return disc


static func _button(parent: Container, label: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(0, MobileLayout.MIN_TAP)
	button.add_theme_font_size_override("font_size", 18)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.springy(button)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button
