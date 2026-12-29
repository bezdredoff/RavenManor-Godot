extends Control
## GAME-UI-01: player-facing entry point. Prototype Lab stays in the same build,
## but only developers see its button (raven_ui.gd lab_enabled).
const UI = preload("res://scripts/raven/raven_ui.gd")
const Store = preload("res://scripts/raven/raven_campaign_store.gd")
const Preferences = preload("res://scripts/shared/upds/player_preferences.gd")
const Onboarding = preload("res://scripts/raven/raven_onboarding_dialog.gd")
const Licenses = preload("res://scripts/raven/raven_licenses_dialog.gd")
const MapEntry = preload("res://scripts/raven/raven_player_map_entry.gd")
const SLICE := "res://scenes/raven/vertical_slice.tscn"
const LAB := "res://scenes/raven/prototype_launcher.tscn"
const NORMAL_GAME_ROUTE_META := "raven_normal_gameplay_from_menu"
const COPY := {
	"ru": ["Новая игра", "Продолжить", "Настройки", "Prototype Lab", "Новая игра удалит текущий прогресс. Продолжить?", "Начать", "Отмена", "Язык", "Музыка", "Эффекты", "Без звука", "Вибрация", "Назад", "Не удалось сохранить настройки", "Нет сохранённой игры", "Уменьшить анимацию", "Проверить музыку", "Проверить эффекты", "Как играть", "Уровни Match-3", "Не удалось открыть уровни Match-3", "Не удалось прочитать сохранение. Сохранённые данные не изменены.", "Сохранение повреждено. При возможности сохранена резервная копия.", "Не удалось сбросить прогресс игры"],
	"be": ["Новая гульня", "Працягнуць", "Налады", "Prototype Lab", "Новая гульня выдаліць бягучы прагрэс. Працягнуць?", "Пачаць", "Скасаваць", "Мова", "Музыка", "Эфекты", "Без гуку", "Вібрацыя", "Назад", "Не ўдалося захаваць налады", "Няма захаванай гульні", "Паменшыць анімацыю", "Праверыць музыку", "Праверыць эфекты", "Як гуляць", "Узроўні Match-3", "Не ўдалося адкрыць узроўні Match-3", "Не ўдалося прачытаць захаванне. Захаваныя даныя не змененыя.", "Захаванне пашкоджанае. Пры магчымасці захаваная рэзервовая копія.", "Не ўдалося скінуць прагрэс гульні"],
	"en": ["New game", "Continue", "Settings", "Prototype Lab", "Starting a new game will erase your progress. Continue?", "Start", "Cancel", "Language", "Music", "Effects", "Mute", "Haptics", "Back", "Could not save settings", "No saved game", "Reduce motion", "Preview music", "Preview effects", "How to play", "Match-3 Levels", "Could not open Match-3 levels", "Could not read the save. Stored data has not been changed.", "The save could not be loaded. A recovery copy was kept when storage allowed it.", "Could not reset game progress"]
}
const COPY_SAVE_READ_FAILED := 21
const COPY_SAVE_RECOVERED := 22
const DISABLED_ACTION_ALPHA := 0.38
const BACKDROP := "res://assets/raven/vn_backgrounds/entry/dusk_approachable.webp"
const LOGO := "res://assets/raven/ui/brand/logo.svg"
const CONTENT_WIDTH := 380.0
const TAGLINE := {
	"ru": "Визуальная новелла и «три в ряд»",
	"be": "Візуальная навела і «тры ў рад»",
	"en": "A visual novel with match-3 puzzles",
}
const CAMPAIGN_ROUTE_META := "raven_open_match3_campaign_from_main_menu"
var store := Store.new()
var prefs := Preferences.new()
var audio_runtime: Variant
var column: VBoxContainer
var page: MarginContainer
var logo: TextureRect
var tagline: Label
var medallions: HBoxContainer
var message: Label
var save_status: Label
var save_report := {"status": "fresh", "detail": "not-loaded"}
var continue_button: Button
var action_buttons: Array[Button] = []
var action_copy_indices: Array[int] = []
var settings_panel: Control
var settings_container: CenterContainer
var confirm: ConfirmationDialog
var onboarding_dialog: Window
var _start_after_guide := false

func _ready() -> void:
	audio_runtime = get_node("/root/RavenAudio")
	prefs = audio_runtime.preferences
	audio_runtime.set_scene("menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var backdrop := TextureRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.texture = load(BACKDROP)
	add_child(backdrop)
	# UPDS menu order in the manor's own dusk: the painting glows between a dark
	# sky behind the logo and a dark ground behind the buttons.
	var veil := TextureRect.new()
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.42, 0.72, 1.0])
	gradient.colors = PackedColorArray([Color("#150b1fe0"), Color("#1c102659"), Color("#1c1026a6"), Color("#120819f5")])
	var veil_texture := GradientTexture2D.new()
	veil_texture.gradient = gradient
	veil_texture.fill_to = Vector2(0.0, 1.0)
	veil.texture = veil_texture
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	page = MarginContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	column = VBoxContainer.new()
	page.add_child(column)
	logo = TextureRect.new()
	logo.name = "Logo"
	logo.texture = load(LOGO)
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(logo)
	tagline = Label.new()
	tagline.name = "Tagline"
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tagline.add_theme_color_override("font_color", Color("#f0dfbd"))
	tagline.add_theme_font_override("font", UI.STORY_FONT)
	tagline.add_theme_color_override("font_outline_color", Color("#150b1f"))
	tagline.add_theme_constant_override("outline_size", 5)
	column.add_child(tagline)
	medallions = HBoxContainer.new()
	medallions.name = "Medallions"
	medallions.alignment = BoxContainer.ALIGNMENT_CENTER
	medallions.add_theme_constant_override("separation", 8)
	for character in ["evelyn", "ada", "rowan"]:
		medallions.add_child(UI.portrait(character, 78.0))
	column.add_child(medallions)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)
	_add_action("NewGame", 0, _new_game)
	continue_button = _add_action("Continue", 1, _continue_game)
	_add_action("Match3Levels", 19, _open_match3_levels)
	_add_action("Settings", 2, _show_settings)
	_add_action("PrototypeLab", 3, func(): get_tree().change_scene_to_file(LAB)).visible = UI.lab_enabled()
	_add_action("HowToPlay", 18, _show_onboarding)
	message = Label.new()
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_color_override("font_color", Color("#ffe6c2"))
	column.add_child(message)
	# UPDS main_menu.gd keeps a persistent save-status line below the actions.
	save_status = Label.new()
	save_status.name = "SaveStatus"
	save_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	save_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_status.add_theme_font_size_override("font_size", 13)
	save_status.add_theme_color_override("font_color", Color("#ffe6c2"))
	save_status.visible = false
	column.add_child(save_status)
	confirm = ConfirmationDialog.new()
	add_child(confirm)
	confirm.confirmed.connect(_reset_and_start)
	prefs.locale_changed.connect(func(_locale): _refresh())
	resized.connect(_layout)
	_layout()
	_refresh()

## Same three steps as the UPDS menu: phone, short phone and narrow phone.
func _layout() -> void:
	var narrow := size.x <= 340.0
	var compact := size.y <= 760.0
	var side := maxi(18 if narrow else 28, int((size.x - CONTENT_WIDTH) * 0.5))
	for edge in ["left", "right"]:
		page.add_theme_constant_override("margin_" + edge, side)
	page.add_theme_constant_override("margin_top", 10 if compact else 34)
	page.add_theme_constant_override("margin_bottom", 12 if compact else 28)
	column.add_theme_constant_override("separation", 6 if compact else 9)
	logo.custom_minimum_size.y = 92.0 if narrow else 150.0 if compact else 218.0
	tagline.add_theme_font_size_override("font_size", 14 if narrow else 19)
	for picture: TextureRect in medallions.get_children():
		picture.custom_minimum_size = Vector2(1.0, UI.PORTRAIT_RATIO) * (40.0 if narrow else 54.0 if compact else 76.0)
	for button in action_buttons:
		button.custom_minimum_size.y = 52.0


func _tr(index: int) -> String:
	return COPY.get(prefs.locale, COPY["ru"])[index]

func _add_action(action_name: String, copy_index: int, callback: Callable) -> Button:
	var button := Button.new()
	button.name = action_name
	button.text = _tr(copy_index)
	button.add_theme_font_size_override("font_size", 23)
	UI.make_primary(button, action_name == "NewGame")
	button.add_theme_color_override("font_disabled_color", UI.TEXT_COLOR)
	button.pressed.connect(func() -> void: audio_runtime.play_effect("uiClick"))
	button.pressed.connect(callback)
	column.add_child(button)
	# UPDS menu_theme keeps a disabled action on its normal surface and only
	# dims the whole control, so a locked Continue stays readable.
	button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("normal"))
	action_buttons.append(button)
	action_copy_indices.append(copy_index)
	return button

func _has_progress() -> bool:
	# One probe per refresh: store.last_load_report is the donor-style source of
	# truth for "no save / loaded / corrupt-recovered / read failed".
	var snapshot: Dictionary = store.load_campaign()
	save_report = store.last_load_report.duplicate()
	return _snapshot_has_progress(snapshot)

func _snapshot_has_progress(snapshot: Dictionary) -> bool:
	return int(snapshot.get("revision", 0)) > 0 or not snapshot.get("firstClearLevels", []).is_empty() or not snapshot.get("storyBeatsSeen", []).is_empty() or not snapshot.get("completedRestorations", []).is_empty() or not snapshot.get("appliedEventIds", []).is_empty() or not snapshot.get("vnCursor", {}).is_empty() or not snapshot.get("vnReadLines", []).is_empty() or not snapshot.get("match3Checkpoint", {}).is_empty()

func _save_is_unknown() -> bool:
	# Donor menu confirms New Game not only on progress, but also when the save
	# could not be read at all: overwriting an unreadable save must be explicit.
	return str(save_report.get("detail", "")) == "storage-read-failed" or str(save_report.get("status", "")) == "recovered-corrupt"

func _refresh() -> void:
	tagline.text = str(TAGLINE.get(prefs.locale, TAGLINE.ru))
	for index in action_buttons.size():
		action_buttons[index].text = _tr(action_copy_indices[index])
	continue_button.disabled = not _has_progress()
	# The burgundy action is the one that moves this player on.
	UI.make_primary(continue_button, not continue_button.disabled)
	UI.make_primary(action_buttons[0], continue_button.disabled)
	continue_button.modulate = Color(1, 1, 1, DISABLED_ACTION_ALPHA) if continue_button.disabled else Color.WHITE
	_refresh_save_status()
	confirm.title = _tr(0)
	confirm.dialog_text = _tr(4)
	confirm.ok_button_text = _tr(5)
	confirm.cancel_button_text = _tr(6)
	if is_instance_valid(onboarding_dialog):
		onboarding_dialog.set_locale(prefs.locale)

func _refresh_save_status() -> void:
	if not is_instance_valid(save_status):
		return
	var text := ""
	if str(save_report.get("detail", "")) == "storage-read-failed":
		text = _tr(COPY_SAVE_READ_FAILED)
	elif str(save_report.get("status", "")) == "recovered-corrupt":
		text = _tr(COPY_SAVE_RECOVERED)
	save_status.text = text
	save_status.visible = not text.is_empty()

func _new_game() -> void:
	if _has_progress() or _save_is_unknown():
		UI.popup_message(confirm)
	else:
		_start_after_guide = true
		_show_onboarding()

func _reset_and_start() -> void:
	if not store.reset_campaign():
		message.text = _tr(23)
		return
	_start_after_guide = true
	_show_onboarding()

func _start() -> void:
	audio_runtime.set_scene("vn")
	get_tree().set_meta(NORMAL_GAME_ROUTE_META, true)
	if _open_normal_scene(SLICE) != OK:
		get_tree().remove_meta(NORMAL_GAME_ROUTE_META)
		message.text = _tr(13)

func _continue_game() -> void:
	var has_progress := _has_progress()
	if _save_is_unknown():
		message.text = _tr(COPY_SAVE_RECOVERED) if str(save_report.get("status", "")) == "recovered-corrupt" else _tr(COPY_SAVE_READ_FAILED)
		return
	if not has_progress:
		message.text = _tr(14)
		return
	var snapshot: Dictionary = store.load_campaign()
	# Resume the actual saved story activity. Before RM-BEAT-01-01 this is
	# always the opening VN; afterwards a canonical approved map can host
	# the same existing VN/Match-3 presentation and saved spatial anchor.
	var target := MapEntry.MAP_SCENE if MapEntry.can_enter(snapshot) else SLICE
	audio_runtime.set_scene("vn")
	get_tree().set_meta(NORMAL_GAME_ROUTE_META, true)
	if _open_normal_scene(target) != OK:
		get_tree().remove_meta(NORMAL_GAME_ROUTE_META)
		message.text = _tr(13)

func _open_match3_levels() -> void:
	get_tree().set_meta(CAMPAIGN_ROUTE_META, true)
	var error := get_tree().change_scene_to_file(SLICE)
	if error != OK:
		get_tree().remove_meta(CAMPAIGN_ROUTE_META)
		message.text = _tr(20)

func _show_onboarding() -> void:
	if is_instance_valid(onboarding_dialog):
		onboarding_dialog.set_locale(prefs.locale)
		if _start_after_guide and not onboarding_dialog.closed.is_connected(_on_onboarding_closed):
			onboarding_dialog.closed.connect(_on_onboarding_closed)
		onboarding_dialog.open_centered()
		return
	onboarding_dialog = Onboarding.new()
	onboarding_dialog.name = "RavenOnboarding"
	onboarding_dialog.setup(prefs.locale)
	add_child(onboarding_dialog)
	if _start_after_guide:
		onboarding_dialog.closed.connect(_on_onboarding_closed)
	onboarding_dialog.open_centered()

func _on_onboarding_closed() -> void:
	if _start_after_guide:
		_start_after_guide = false
		_start()

func _show_settings() -> void:
	column.visible = false
	settings_panel = VBoxContainer.new()
	settings_panel.add_theme_constant_override("separation", 14)
	settings_container = CenterContainer.new()
	settings_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.get_parent().add_child(settings_container)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.ornate_frame("window", 10.0, 14.0))
	settings_container.add_child(card)
	card.add_child(settings_panel)
	_settings_heading(_tr(2))
	var title := settings_panel.get_child(0) as Label
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", UI.TITLE_FONT)
	title.add_theme_font_size_override("font_size", 24)
	var language := OptionButton.new()
	for item in [["Русский", "ru"], ["Беларуская", "be"], ["English", "en"]]:
		language.add_item(item[0])
		language.set_item_metadata(language.item_count - 1, item[1])
		if prefs.locale == item[1]:
			language.select(language.item_count - 1)
	language.item_selected.connect(func(i: int):
		var error := prefs.set_locale(str(language.get_item_metadata(i)))
		if error != OK:
			message.text = _tr(13)
		_close_settings()
		_show_settings()
	)
	_settings_heading(_tr(7))
	settings_panel.add_child(language)
	var audio: Dictionary = prefs.audio
	for field in ["musicVolume", "effectsVolume"]:
		_settings_heading(_tr(8 if field == "musicVolume" else 9))
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 1
		slider.step = 0.05
		slider.value = float(audio[field])
		slider.custom_minimum_size = Vector2(260, 42)
		slider.value_changed.connect(func(value: float): _update_audio({field: value}))
		settings_panel.add_child(slider)
	for field in ["muted", "hapticsEnabled"]:
		var toggle := CheckButton.new()
		toggle.text = _tr(10 if field == "muted" else 11)
		toggle.button_pressed = bool(audio[field])
		toggle.toggled.connect(func(value: bool): _update_audio({field: value}))
		settings_panel.add_child(toggle)
	var reduced_motion := CheckButton.new()
	reduced_motion.name = "ReducedMotion"
	reduced_motion.text = _tr(15)
	reduced_motion.button_pressed = bool(prefs.accessibility.reducedMotion)
	reduced_motion.toggled.connect(func(value: bool) -> void:
		if prefs.update_accessibility({"reducedMotion": value}) != OK:
			message.text = _tr(13))
	settings_panel.add_child(reduced_motion)
	var previews := HBoxContainer.new()
	previews.add_theme_constant_override("separation", 6)
	settings_panel.add_child(previews)
	var preview_music := Button.new()
	preview_music.name = "PreviewMusic"
	preview_music.text = _tr(16)
	preview_music.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_music.add_theme_font_size_override("font_size", 13)
	preview_music.pressed.connect(audio_runtime.preview_music)
	previews.add_child(preview_music)
	var preview_effects := Button.new()
	preview_effects.name = "PreviewEffects"
	preview_effects.text = _tr(17)
	preview_effects.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_effects.add_theme_font_size_override("font_size", 13)
	preview_effects.pressed.connect(audio_runtime.preview_effects)
	previews.add_child(preview_effects)
	# Licences share the row with Back: the settings already fill a short phone.
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	settings_panel.add_child(actions)
	var licenses := Button.new()
	licenses.name = "Licenses"
	licenses.text = Licenses.COPY.get(prefs.locale, Licenses.COPY["ru"])[0]
	licenses.pressed.connect(_show_licenses)
	var back := Button.new()
	back.name = "SettingsBack"
	back.text = _tr(12)
	back.pressed.connect(_close_settings)
	for button: Button in [licenses, back]:
		button.custom_minimum_size.y = 52
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(button)


func _show_licenses() -> void:
	var dialog := Licenses.new()
	dialog.name = "RavenLicenses"
	dialog.setup(prefs.locale)
	add_child(dialog)
	dialog.open_centered()


func _settings_heading(value: String) -> void:
	var heading := Label.new()
	heading.text = value
	heading.add_theme_color_override("font_color", Color("#f0d9a8"))
	settings_panel.add_child(heading)

func _update_audio(patch: Dictionary) -> void:
	if prefs.update_audio(patch) != OK:
		message.text = _tr(13)

func _close_settings() -> void:
	if is_instance_valid(settings_container):
		settings_container.queue_free()
		settings_container = null
		settings_panel = null
	column.visible = true
	_refresh()
	# Donor menu returns focus to the Settings action so keyboard/gamepad users
	# resume where they left off instead of losing the focus owner.
	for button in action_buttons:
		if button.name == "Settings":
			button.grab_focus()
			break


## Android Back: settings close first; false lets the caller leave the game.
func go_back() -> bool:
	if not is_instance_valid(settings_container):
		return false
	_close_settings()
	return true


func _open_normal_scene(target: String) -> Error:
	return get_tree().change_scene_to_file(target)
