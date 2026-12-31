extends Control

signal map_return_requested

const Content = preload("res://data/raven/rm_vs_01_content.json")
const Snapshot = preload("res://scripts/raven/raven_snapshot.gd")
const Reducer = preload("res://scripts/raven/raven_reducer.gd")
const Store = preload("res://scripts/raven/raven_campaign_store.gd")
const Director = preload("res://scripts/raven/raven_slice_director.gd")
const Later = preload("res://scripts/raven/raven_later_chapters.gd")
const Match3Session = preload("res://scripts/raven/raven_match3_session.gd")
const BoosterUI = preload("res://scripts/raven/raven_match3_booster_ui.gd")
const Match3Board = preload("res://scripts/match3/match3_board_presenter.gd")
const Match3ScreenShell = preload("res://scripts/match3/match3_screen_shell.gd")
const Match3Theme = preload("res://scripts/raven/raven_match3_theme.gd")
const MobileLayout = preload("res://scripts/match3/match3_mobile_layout.gd")
const ReadHistory = preload("res://scripts/raven/raven_vn_read_history.gd")
const VN = preload("res://scripts/raven/raven_vn_player.gd")
const VNGameView = preload("res://scripts/raven/raven_vn_game_view.gd")
const RuntimeDispatch = preload("res://scripts/raven/raven_vn_runtime_dispatch.gd")
const FxCatalog = preload("res://scripts/raven/raven_vn_fx_catalog.gd")
const Copy = preload("res://scripts/raven/raven_production_localization.gd")
const MenuCopy = preload("res://scripts/raven/raven_menu_copy.gd")
const CatalogAdapter = preload("res://scripts/raven/raven_vn_catalog_adapter.gd")
const SettingsDialog = preload("res://scripts/raven/raven_settings_dialog.gd")
const Onboarding = preload("res://scripts/raven/raven_onboarding_dialog.gd")
const OptionalCampaign = preload("res://scripts/raven/raven_optional_campaign_controller.gd")
const MapEntry = preload("res://scripts/raven/raven_player_map_entry.gd")
const Guidance = preload("res://scripts/raven/raven_map_guidance.gd")
const LevelCard = preload("res://scripts/raven/raven_level_card.gd")
const Match3Copy = preload("res://scripts/raven/raven_match3_copy.gd")
const UI = preload("res://scripts/raven/raven_ui.gd")
const ICON_BACK = preload("res://assets/raven/ui/icons/back.svg")
const MAIN_MENU_SCENE := "res://scenes/raven/main_menu.tscn"
const CAMPAIGN_ROUTE_META := "raven_open_match3_campaign_from_main_menu"
const NORMAL_GAME_ROUTE_META := "raven_normal_gameplay_from_menu"

var preferences := Copy.new()
var audio_runtime: Variant
var locale_selector: OptionButton
var store := Store.new()
var state := Snapshot.fresh()
var step: Dictionary = {}
var match_game: RefCounted
var vn_player: RefCounted
var vn_view: Control
var selected := -1
var event_serial := 0
var optional_campaign := false
var return_to_main_menu_after_campaign := false
var active_booster := ""
var booster_action_saved := true
var embedded_in_manor := false
var confirmed_production_scene: Dictionary = {}
## The room Evelyn stands in while the manor map shows this view.
var manor_room := ""
var normal_game_flow := false
var _map_entry_scheduled := false
var content: Dictionary
var technical_shell: MarginContainer
var shell_title: Label
var shell_back: Button
var qa_footer: GridContainer
var campaign_backdrop: TextureRect
var campaign_backdrop_shade: ColorRect
var vn_frame: Control
var match3_frame: Control
var body: VBoxContainer
var status: Label
var pause_dialog: ConfirmationDialog
var settings_dialog: Window
var onboarding_dialog: Window
var start_card: Control
var onboarding_button: Button
const QA_TITLE := "RAVEN MANOR · RM-VS-01"
const ONBOARDING_LABEL := {"ru": "Как играть", "be": "Як гуляць", "en": "How to play"}
const PAUSE_COPY := {
	"ru": ["Пауза", "Сохранить прогресс и выйти в главное меню?", "Выйти", "Продолжить", "Не удалось сохранить прогресс. Выход отменён."],
	"be": ["Паўза", "Захаваць прагрэс і выйсці ў галоўнае меню?", "Выйсці", "Працягнуць", "Не ўдалося захаваць прагрэс. Выхад скасаваны."],
	"en": ["Pause", "Save progress and return to the main menu?", "Exit", "Resume", "Could not save progress. Exit cancelled."]
}


func _ready() -> void:
	normal_game_flow = normal_game_flow or bool(get_tree().get_meta(NORMAL_GAME_ROUTE_META, false))
	if get_tree().has_meta(NORMAL_GAME_ROUTE_META):
		get_tree().remove_meta(NORMAL_GAME_ROUTE_META)
	return_to_main_menu_after_campaign = bool(get_tree().get_meta(CAMPAIGN_ROUTE_META, false))
	if get_tree().has_meta(CAMPAIGN_ROUTE_META):
		get_tree().remove_meta(CAMPAIGN_ROUTE_META)
	audio_runtime = get_node("/root/RavenAudio")
	preferences = audio_runtime.preferences
	audio_runtime.set_scene("vn")
	content = Content.data
	state = store.load_campaign()
	_build_shell()
	if embedded_in_manor:
		# Native VN and Match-3 pause actions remain intact. The existing
		# pause dialog offers one extra exit that does not complete the activity.
		pause_dialog.add_button({"ru": "На карту", "be": "На мапу", "en": "To map"}.get(
			preferences.locale, "To map"), true, "return_map")
		pause_dialog.custom_action.connect(func(action: String) -> void:
			if action == "return_map":
				pause_dialog.hide()
				map_return_requested.emit())
	_render()
	if return_to_main_menu_after_campaign:
		_open_optional_campaign()


func _build_shell() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new(); bg.color = Color("160a29", 0.8 if embedded_in_manor else 1.0); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(bg)
	campaign_backdrop = TextureRect.new()
	campaign_backdrop.name = "RavenCampaignBackdrop"
	campaign_backdrop.texture = load("res://assets/raven/vn_backgrounds/hall/evening_dusty.webp")
	campaign_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	campaign_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	campaign_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	campaign_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	campaign_backdrop.visible = false
	add_child(campaign_backdrop)
	campaign_backdrop_shade = ColorRect.new()
	campaign_backdrop_shade.name = "RavenCampaignBackdropShade"
	campaign_backdrop_shade.color = Color(0.05, 0.04, 0.08, 0.34)
	campaign_backdrop_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	campaign_backdrop_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	campaign_backdrop_shade.visible = false
	add_child(campaign_backdrop_shade)
	var margin := MarginContainer.new(); margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	technical_shell = margin
	var insets := Vector4.ZERO
	if OS.has_feature("mobile") and not OS.has_feature("web"):
		insets = MobileLayout.native_safe_insets(
			get_viewport().get_visible_rect().size, DisplayServer.screen_get_size(),
			DisplayServer.get_display_safe_area())
	margin.add_theme_constant_override("margin_left", MobileLayout.gutter(MobileLayout.BASE_GUTTER, insets.x))
	margin.add_theme_constant_override("margin_top", MobileLayout.gutter(MobileLayout.BASE_GUTTER, insets.y))
	margin.add_theme_constant_override("margin_right", MobileLayout.gutter(MobileLayout.BASE_GUTTER, insets.z))
	margin.add_theme_constant_override("margin_bottom", MobileLayout.gutter(MobileLayout.BASE_GUTTER, insets.w))
	add_child(margin)
	var root := VBoxContainer.new(); root.add_theme_constant_override("separation", 10); margin.add_child(root)
	var header := HBoxContainer.new(); header.add_theme_constant_override("separation", 10); root.add_child(header)
	shell_back = Button.new()
	shell_back.name = "RavenShellBack"
	shell_back.custom_minimum_size = Vector2(MobileLayout.MIN_TAP, MobileLayout.MIN_TAP)
	UI.make_round(shell_back, ICON_BACK, MobileLayout.MIN_TAP)
	shell_back.pressed.connect(_leave_optional_campaign)
	header.add_child(shell_back)
	shell_title = _label(QA_TITLE, 24, UI.TITLE_COLOR)
	shell_title.add_theme_font_override("font", UI.TITLE_FONT)
	shell_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shell_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(shell_title)
	status = _label("", 12, Color("9fc8bc")); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; root.add_child(status)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)
	# A two-column footer fits narrow phones without a forced scroll width.
	var footer := GridContainer.new()
	footer.columns = 2
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_theme_constant_override("h_separation", 6)
	footer.add_theme_constant_override("v_separation", 6)
	root.add_child(footer)
	qa_footer = footer
	_add_button(footer, "Меню", _open_pause)
	_add_button(footer, MenuCopy.text("settings", preferences.locale), _open_settings)
	onboarding_button = _add_button(footer, str(ONBOARDING_LABEL.get(preferences.locale, ONBOARDING_LABEL.ru)), _open_onboarding)
	_add_button(footer, "Save", _save)
	_add_button(footer, "Кампания Match-3", _open_optional_campaign)
	_add_button(footer, "Reload", _reload)
	_add_button(footer, "Reset", _reset)
	locale_selector = OptionButton.new()
	locale_selector.name = "RavenSliceLocale"
	locale_selector.tooltip_text = "Language / Мова / Язык"
	for code: String in Copy.SUPPORTED_LOCALES:
		locale_selector.add_item({"ru": "Русский", "be": "Беларуская", "en": "English"}[code])
	locale_selector.select(Copy.SUPPORTED_LOCALES.find(preferences.locale))
	locale_selector.item_selected.connect(_switch_locale)
	footer.add_child(locale_selector)
	for child: Control in footer.get_children():
		child.add_theme_font_size_override("font_size", 16)
	vn_frame = Control.new()
	vn_frame.name = "GameVNFrame"
	add_child(vn_frame)
	resized.connect(_layout_vn_frame)
	_layout_vn_frame()
	match3_frame = Control.new()
	match3_frame.name = "UPDSMatch3Frame"
	match3_frame.visible = false
	add_child(match3_frame)
	resized.connect(_layout_match3_frame)
	_layout_match3_frame()
	pause_dialog = ConfirmationDialog.new()
	pause_dialog.dialog_autowrap = true
	_refresh_pause_copy()
	pause_dialog.confirmed.connect(_save_and_exit)
	pause_dialog.visibility_changed.connect(func() -> void:
		if is_instance_valid(vn_view): vn_view.set_interaction_blocked(pause_dialog.visible))
	locale_selector.get_popup().visibility_changed.connect(func() -> void:
		if is_instance_valid(vn_view): vn_view.set_interaction_blocked(locale_selector.get_popup().visible))
	add_child(pause_dialog)
	settings_dialog = SettingsDialog.new()
	settings_dialog.name = "RavenRuntimeSettings"
	settings_dialog.setup(preferences, audio_runtime)
	settings_dialog.locale_selected.connect(_on_settings_locale_selected)
	settings_dialog.visibility_changed.connect(_on_settings_visibility_changed)
	add_child(settings_dialog)
	onboarding_dialog = Onboarding.new()
	onboarding_dialog.name = "RavenFirstSessionGuide"
	onboarding_dialog.setup(preferences.locale)
	onboarding_dialog.visibility_changed.connect(_on_onboarding_visibility_changed)
	add_child(onboarding_dialog)
	preferences.accessibility_changed.connect(_apply_accessibility_settings)


func _render() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	campaign_backdrop.visible = optional_campaign
	campaign_backdrop_shade.visible = optional_campaign
	match3_frame.visible = false
	_refresh_shell_chrome()
	if optional_campaign:
		# Keep an active bonus board alive while changing locale or selecting
		# boosters. Only show the level list when no stage is in progress.
		if match_game != null and step.get("kind") == "match3":
			_render_match3()
		else:
			_render_optional_campaign()
		return
	step = Director.next_step(state)
	# Opening VN beats always play before entering the manor. The normal
	# vertical slice gives way to the production map ONLY if the canonical
	# navigation source is fully approved. An embedded presentation never
	# tries to create a second map or switch scenes.
	if normal_game_flow and not embedded_in_manor and not _map_entry_scheduled and str(step.get("id", "")) in Director.MAP_ACTION_STEPS and MapEntry.can_enter(state):
		_map_entry_scheduled = true
		call_deferred("_enter_player_map")
		return
	if step.get("kind") == "done":
		var approved: Dictionary = RuntimeDispatch.next_scene(state, preferences.locale)
		if embedded_in_manor and not confirmed_production_scene.is_empty() and not state.storyBeatsSeen.has(confirmed_production_scene.get("beatId", "")):
			approved = confirmed_production_scene
		if not approved.is_empty():
			step = {"id": "production-" + str(approved["beatId"]), "kind": "vn_production",
				"scene": approved["beatId"], "title": approved["title"], "config": approved}
		elif embedded_in_manor and normal_game_flow:
			step = {"title": "", "body": ""}.merged(Later.activity(state, manor_room))
	var is_vn: bool = step.get("kind") in ["vn", "vn_production"]
	var is_match3: bool = step.get("kind") == "match3"
	# The manor map closes this view on its own steps and at the chapter end, so
	# the QA shell must not flash for a frame inside the normal game.
	var returns_to_map: bool = embedded_in_manor and normal_game_flow and not is_vn and not is_match3
	technical_shell.visible = not is_vn and not is_match3 and not returns_to_map
	vn_frame.visible = is_vn
	match3_frame.visible = is_match3
	if not is_vn and is_instance_valid(vn_view):
		vn_view.queue_free()
		vn_view = null
	status.add_theme_color_override("font_color", Color("9fc8bc"))
	var inventory: Dictionary = state.get("boosterInventory", {})
	status.text = "Прогресс %d/%d · очки %d · %s ×%d · %s ×%d · save rev.%d" % [_step_index(step.id), Director.STEPS.size() - 1, state.workPoints, _booster_copy("hammer"), int(inventory.get("hammer", 0)), _booster_copy("shuffle"), int(inventory.get("shuffle", 0)), state.revision]
	var display_title: String = str(step.title)
	if step.get("kind") == "vn":
		var source: Dictionary = content.get("prologueScenes", {}).get(str(step.scene), content.vnScenes.get(str(step.scene), {}))
		display_title = Copy.scene_title(str(source.get("beatId", "")), preferences.locale)
	# Step titles and bodies are notes for checks. A player who cannot enter the
	# map reads the same objective the map itself would show.
	var waits_for_map: bool = normal_game_flow and not embedded_in_manor and (str(step.get("id", "")) in Director.MAP_ACTION_STEPS or step.get("kind") == "done")
	if waits_for_map:
		display_title = Guidance.objective(step, str(preferences.locale))
	body.add_child(_label(display_title, 20, UI.TITLE_COLOR))
	match str(step.kind):
		"map","restore","clue":
			if not waits_for_map:
				body.add_child(_paragraph(str(step.body)))
			# The embedded UI must not grant map actions without real physical
			# arrival. Its parent closes this view at the map action steps.
			if waits_for_map:
				body.add_child(_paragraph({
					"ru": "Карта поместья сейчас не открывается. Прогресс сохранён, попробуйте продолжить игру позже.",
					"be": "Мапа маёнтка зараз не адкрываецца. Прагрэс захаваны, паспрабуйце працягнуць гульню пазней.",
					"en": "The manor map cannot be opened right now. Your progress is saved, so try to continue later.",
				}.get(preferences.locale, "Approved map required")))
				_add_button(body, {"ru": "Вернуться в меню", "be": "Вярнуцца ў меню", "en": "Return to menu"}.get(preferences.locale, "Menu"), func(): get_tree().change_scene_to_file("res://scenes/raven/main_menu.tscn"))
			elif not embedded_in_manor or not normal_game_flow and str(step.get("id", "")) not in ["access", "restore1"]:
				_add_button(body, "ВЫПОЛНИТЬ", _complete_action)
		"vn", "vn_production": _render_vn()
		"match3": _render_match3()
		"done":
			if waits_for_map:
				_add_button(body, {"ru": "Вернуться в меню", "be": "Вярнуцца ў меню", "en": "Return to menu"}.get(preferences.locale, "Menu"), func(): get_tree().change_scene_to_file("res://scenes/raven/main_menu.tscn"))
				return
			body.add_child(_paragraph(str(step.body)))
			body.add_child(_paragraph("Уровни: %s\nРеставрации: %s\nУлики: %s" % [state.firstClearLevels, state.completedRestorations, state.recordedClues]))
			if not normal_game_flow:
				_add_button(body, "ОТКРЫТЬ КАРТУ", func(): get_tree().change_scene_to_file("res://scenes/raven/manor_greybox.tscn"))


## Save, Reload, Reset, the snapshot line and the slice id are tools for checks
## started from Prototype Lab. A player gets a plain title and a way back.
func _refresh_shell_chrome() -> void:
	var player := normal_game_flow or return_to_main_menu_after_campaign
	qa_footer.visible = not player
	shell_back.visible = player and optional_campaign
	status.visible = not player or optional_campaign
	shell_title.text = str(OptionalCampaign.campaign_step(preferences.locale).title) if player and optional_campaign else "Raven Manor" if player else QA_TITLE


func _render_vn() -> void:
	var scene_id := str(step.scene)
	var config: Dictionary = step["config"] if step.get("kind") == "vn_production" else \
		CatalogAdapter.for_legacy(content.get("prologueScenes", {}).get(scene_id, content.vnScenes.get(scene_id, {})), preferences.locale)
	if vn_player == null or vn_player.scene.get("beatId", "") != config.beatId:
		vn_player = VN.new()
		vn_player.open(config)
		var cursor: Dictionary = state.get("vnCursor", {})
		if str(cursor.get("beatId", "")) == str(config.beatId):
			vn_player.line_index = mini(int(cursor.get("lineIndex", 0)), maxi(0, config.get("lines", []).size() - 1))
	else:
		# Language changes replace copy only, never rewind line or campaign cursor.
		vn_player.scene = config
	var new_vn_context: bool = not is_instance_valid(vn_view) or str(vn_view.scene_id) != str(config.beatId)
	if not is_instance_valid(vn_view):
		vn_view = VNGameView.new()
		vn_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vn_frame.add_child(vn_view)
	if new_vn_context:
		# Only approved canonical production scenes opt in. Legacy gameplay
		# and changed locale/pages do not reconfigure/reset their FX clocks.
		var reviewed: Dictionary = FxCatalog.reviewed_for_scene(str(config.beatId)) if step.get("kind") == "vn_production" else {}
		if reviewed.is_empty():
			vn_view.clear_reviewed_fx()
		else:
			var fx_error: String = vn_view.configure_reviewed_fx(str(config.beatId), config.get("lineIds", []), reviewed)
			if not fx_error.is_empty():
				push_warning("Production VN reviewed FX rejected: " + fx_error)
	var read_lines: Array[Dictionary] = ReadHistory.localized_entries(state.vnReadLines, preferences.locale)
	vn_view.set_header_actions(_open_pause, _open_settings, read_lines)
	vn_view.set_playback_context(_skip_read_vn,
		ReadHistory.skip_target(config, vn_player.line_index, state.vnReadLines) > vn_player.line_index,
		ReadHistory.at_checkpoint(config, vn_player.line_index))
	var line_ids: Array = config.get("lineIds", [])
	var line_id: String = str(line_ids[vn_player.line_index]) if vn_player.line_index < line_ids.size() else ""
	audio_runtime.enter_scene(str(config.beatId))
	audio_runtime.say_line(line_id)
	vn_view.show_beat(str(config.beatId), vn_player.current_speaker(), vn_player.current_line(), vn_player.progress_text(), _advance_vn, line_id, preferences.locale)
	_apply_accessibility_settings()


func _layout_vn_frame() -> void:
	# UPDS PhoneFrame: portrait first, centred on desktop.
	var frame := MobileLayout.portrait_frame(size)
	vn_frame.position = frame.position
	vn_frame.size = frame.size


func _layout_match3_frame() -> void:
	if match3_frame == null:
		return
	var frame := MobileLayout.portrait_frame(size)
	match3_frame.position = frame.position
	match3_frame.size = frame.size


func _open_vn_settings() -> void:
	_open_settings()


func _open_settings() -> void:
	audio_runtime.play_effect("uiClick")
	_on_settings_visibility_changed()
	settings_dialog.popup_centered(Vector2i(mini(340, int(size.x) - 40), mini(600, int(size.y) - 90)))


func _on_settings_locale_selected(locale: String) -> void:
	var index := Copy.SUPPORTED_LOCALES.find(locale)
	if index >= 0:
		locale_selector.select(index)
		_switch_locale(index)


func _on_settings_visibility_changed() -> void:
	_block_covered_views()


func _on_onboarding_visibility_changed() -> void:
	_block_covered_views()


## The board reads a press before any button does, so whatever lies over it
## (a dialog, the card before a level) must also switch it off.
func _block_covered_views() -> void:
	var blocked: bool = (is_instance_valid(settings_dialog) and settings_dialog.visible) \
		or (is_instance_valid(onboarding_dialog) and onboarding_dialog.visible)
	if is_instance_valid(vn_view):
		vn_view.set_interaction_blocked(blocked)
	var board := find_child("RavenMatch3Board", true, false)
	if board != null and board.has_method("set_interaction_blocked"):
		board.set_interaction_blocked(blocked or is_instance_valid(start_card))


func _open_onboarding() -> void:
	onboarding_dialog.set_locale(preferences.locale)
	onboarding_dialog.open_centered()
	_on_onboarding_visibility_changed()


func _apply_accessibility_settings() -> void:
	var reduced_motion := bool(preferences.accessibility.reducedMotion)
	if is_instance_valid(vn_view):
		vn_view.set_fx_accessibility(reduced_motion)
	var board := find_child("RavenMatch3Board", true, false)
	if board != null and board.has_method("set_reduced_motion"):
		board.set_reduced_motion(reduced_motion)


func _render_match3() -> void:
	var level := _level(str(step.level))
	if match_game == null or match_game.level_data.id != level.id:
		match_game = Match3Session.open(level, state, _checkpoint_match3)
	# Both the story gate and optional levels get the same full-screen native
	# UPDS-derived composition. The Raven technical shell remains available
	# for non-Match-3 screens, but never competes for the Match-3 viewport.
	audio_runtime.enter_level(embedded_in_manor)
	technical_shell.visible = false
	vn_frame.visible = false
	match3_frame.visible = true
	for child in match3_frame.get_children():
		match3_frame.remove_child(child)
		child.queue_free()
	var slots: Dictionary = Match3ScreenShell.build(match3_frame, level,
		str(preferences.locale), _open_pause, _open_settings,
		Match3Copy.level_title(level, str(preferences.locale)),
		Match3Copy.level_fiction(level, str(preferences.locale)))
	BoosterUI.render_bar(slots.booster_slot, state, str(preferences.locale),
		active_booster, _toggle_hammer, _use_shuffle)
	var board_view := Match3Board.new()
	board_view.name = "RavenMatch3Board"
	slots.board_slot.add_child(board_view)
	board_view.setup(match_game, Match3Theme.for_level(match_game.level_data, str(preferences.locale)))
	Match3ScreenShell.adopt_board(board_view, slots, match3_frame)
	start_card = null # A redraw removed the old card with the old board.
	_block_covered_views()
	board_view.set_reduced_motion(bool(preferences.accessibility.reducedMotion))
	board_view.audio_cue.connect(audio_runtime.play_effect)
	board_view.level_won.connect(_complete_level)
	board_view.target_cell_selected.connect(_on_booster_target_selected)
	board_view.set_target_selection_mode(active_booster == "hammer")
	# The bar appears with the first booster the story gives, not as two zeros.
	slots.booster_slot.visible = not state.get("completedRestorations", []).is_empty()
	# Only a level that was just opened deals its items; a redraw does not.
	if match_game.move_history.is_empty() and not match_game.has_meta("dealt"):
		_show_start_card(level, board_view)
	match_game.set_meta("dealt", true)
	if active_booster == "hammer":
		slots.remark.text = _booster_copy("target")
	# A new language redraws the board, and the old one can no longer report a win.
	if str(match_game.state) == "won":
		_complete_level.call_deferred()


func _show_start_card(level: Dictionary, board_view: Control) -> void:
	var locale := str(preferences.locale)
	var goals: Array = []
	var skin: Dictionary = Match3Theme.for_level(match_game.level_data, locale)
	for index in mini(skin.goals.size(), match_game.level_data.objectives.size()):
		goals.append({"icon": skin.goals[index].icons[0], "count": int(match_game.level_data.objectives[index].get("target", 0))})
	var card := LevelCard.new()
	match3_frame.add_child(card)
	card.show_start(Match3Copy.level_title(level, locale), Match3Copy.level_fiction(level, locale), goals,
		int(match_game.moves_left), locale, bool(preferences.accessibility.reducedMotion))
	start_card = card
	_block_covered_views()
	card.closed.connect(func() -> void:
		start_card = null
		_block_covered_views()
		audio_runtime.play_effect("uiClick")
		if is_instance_valid(board_view):
			board_view.play_entrance())


## The step is saved and the next screen is already open under the card.
func _show_win_card(level: Dictionary, moves_left: int) -> void:
	var host: Node = get_parent() if embedded_in_manor else self
	if host == null:
		return
	var card := LevelCard.new()
	host.add_child(card)
	card.show_win(Match3Copy.level_title(level, str(preferences.locale)),
		0 if optional_campaign else int(Later.chapter_progress(state).chapter), Later.candles(state),
		moves_left, str(preferences.locale), bool(preferences.accessibility.reducedMotion))


## Tools wait for the end of a move: a redraw in the middle of the winning one
## lost the victory, and the level could be neither won nor played on.
func _board_is_busy() -> bool:
	var board: Variant = _board_view()
	return board != null and board.input_locked


func _toggle_hammer() -> void:
	if _board_is_busy():
		return
	active_booster = "" if active_booster == "hammer" else "hammer"
	_render()


func _use_shuffle() -> void:
	if match_game == null or _board_is_busy() or int(state.get("boosterInventory", {}).get("shuffle", 0)) <= 0:
		return
	booster_action_saved = true
	var result: Dictionary = match_game.use_shuffle()
	if not booster_action_saved:
		var rolled_back_board: Variant = _board_view()
		if rolled_back_board != null:
			rolled_back_board._paint_live()
		status.text = _booster_copy("saved")
		return
	if not result.get("valid", false):
		status.text = _booster_copy("unavailable")
		return
	active_booster = ""
	var board: Variant = _board_view()
	if board != null:
		board.play_booster_result(result, -1)


func _on_booster_target_selected(index: int) -> void:
	if active_booster != "hammer" or match_game == null:
		return
	if int(state.get("boosterInventory", {}).get("hammer", 0)) <= 0:
		active_booster = ""
		return
	booster_action_saved = true
	var result: Dictionary = match_game.use_hammer(index)
	if not booster_action_saved:
		var rolled_back_board: Variant = _board_view()
		if rolled_back_board != null:
			rolled_back_board._paint_live()
		status.text = _booster_copy("saved")
		return
	if not result.get("valid", false):
		return
	active_booster = ""
	var board: Variant = _board_view()
	if board != null:
		board.play_booster_result(result, index)


func _board_view() -> Variant:
	return find_child("RavenMatch3Board", true, false)


func _booster_copy(key: String) -> String:
	return BoosterUI.text(key, str(preferences.locale))




func _checkpoint_match3() -> void:
	if match_game == null:
		return
	var result: Dictionary = Match3Session.checkpoint(match_game, state,
		str(step.id), str(step.level), store)
	booster_action_saved = bool(result.get("boosterActionSaved", true))
	if result.get("ok", false):
		state = result.get("state", state)
		return
	if str(result.get("reason", "")) == "save":
		var board: Variant = _board_view()
		if board != null:
			board._paint_live()
	_show_save_error()


func _complete_level() -> void:
	if match_game == null:
		return
	event_serial += 1
	var result: Dictionary = Match3Session.complete(match_game, state,
		str(step.id), str(step.level), event_serial, store)
	if not result.get("ok", false):
		var reason: String = str(result.get("reason", ""))
		if reason == "rejected":
			var failed_board: Variant = _board_view()
			if failed_board != null:
				failed_board._completed = false
			push_error("Match-3 completion rejected")
			return
		if reason == "save":
			var board: Variant = _board_view()
			if board != null:
				board._paint_live()
				board._completed = false
		_show_save_error()
		return
	state = result.state
	var won_level: Dictionary = match_game.level_data
	var moves_left := int(match_game.moves_left)
	match_game = null
	_render()
	_show_win_card(won_level, moves_left)


func _open_optional_campaign() -> void:
	optional_campaign = true
	match_game = null
	_render()


func _render_optional_campaign() -> void:
	audio_runtime.set_scene("menu")
	step = OptionalCampaign.campaign_step(preferences.locale)
	technical_shell.visible = true
	vn_frame.visible = false
	status.text = OptionalCampaign.status_text(preferences.locale)
	OptionalCampaign.render_list(body, content.levels, state.get("firstClearLevels", []),
		preferences.locale, return_to_main_menu_after_campaign,
		_start_optional_level, _leave_optional_campaign)


func _leave_optional_campaign() -> void:
	if return_to_main_menu_after_campaign:
		return_to_main_menu_after_campaign = false
		get_tree().change_scene_to_file(MAIN_MENU_SCENE)
		return
	optional_campaign = false
	match_game = null
	_render()


func _start_optional_level(level_id: String) -> void:
	var level := _level(level_id)
	if level.is_empty(): return
	optional_campaign = true
	step = OptionalCampaign.level_step(level)
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	_render_match3()


func _complete_action() -> void:
	if _apply_events(Director.events_for(str(step.id))):
		_render()


func _advance_vn() -> void:
	if vn_player == null or ReadHistory.at_checkpoint(vn_player.scene, vn_player.line_index):
		return
	audio_runtime.play_effect("vnAdvance")
	var read_id := ReadHistory.current_id(vn_player.scene, vn_player.line_index)
	if vn_player.advance():
		if step.get("kind") == "vn_production":
			var unique_id := "production-%s-%d" % [str(vn_player.scene.beatId), state.revision]
			var event: Dictionary = RuntimeDispatch.completion_event(vn_player.scene, true, unique_id)
			if event.is_empty():
				push_error("Production VN completion rejected")
				vn_player.line_index = maxi(0, vn_player.scene.get("lines", []).size() - 1)
				return
			var reduced: Dictionary = Reducer.apply(state, event)
			if not reduced.get("ok", false):
				push_error("Production VN completion rejected")
				vn_player.line_index = maxi(0, vn_player.scene.get("lines", []).size() - 1)
				return
			var completed: Dictionary = reduced["state"]
			completed.vnCursor = {}
			ReadHistory.mark_read(completed, read_id)
			if not store.save_campaign(completed):
				_show_save_error()
				vn_player.line_index = maxi(0, vn_player.scene.get("lines", []).size() - 1)
				return
			state = completed
		else:
			if not _apply_events([{"type":"story_beat_seen","storyBeatId":str(vn_player.scene.beatId)}], true, read_id):
				vn_player.line_index = maxi(0, vn_player.scene.get("lines", []).size() - 1)
				return
		vn_player = null
	else:
		var updated := state.duplicate(true)
		ReadHistory.mark_read(updated, read_id)
		updated.vnCursor = {"beatId": str(vn_player.scene.beatId), "lineIndex": vn_player.line_index}
		if store.save_campaign(updated):
			state = updated
		else:
			vn_player.line_index = maxi(0, vn_player.line_index - 1)
			_render()
			_show_save_error()
			return
	_render()


func _skip_read_vn() -> void:
	if vn_player == null: return
	audio_runtime.play_effect("vnAdvance")
	var target := ReadHistory.skip_target(vn_player.scene, vn_player.line_index, state.vnReadLines)
	if target <= vn_player.line_index: return
	var updated := state.duplicate(true)
	updated.vnCursor = {"beatId": str(vn_player.scene.beatId), "lineIndex": target}
	if not store.save_campaign(updated):
		_show_save_error()
		return
	state = updated
	vn_player.line_index = target
	_render()


func _apply_events(events: Array, clear_vn_cursor: bool = false, read_id: String = "") -> bool:
	var updated := state.duplicate(true)
	for raw: Dictionary in events:
		event_serial += 1
		var event := raw.duplicate(true)
		event.eventId = "vs-%s-%d-%d" % [step.id, updated.revision, event_serial]
		var result: Dictionary = Reducer.apply(updated, event)
		if not result.get("ok", false):
			push_error("RM-VS-01 event rejected: " + str(result.get("error", "")))
			return false
		updated = result.state
	if clear_vn_cursor:
		updated.vnCursor = {}
		ReadHistory.mark_read(updated, read_id)
	if not store.save_campaign(updated):
		_show_save_error()
		return false
	state = updated
	return true

func _level(id: String) -> Dictionary:
	for item: Dictionary in content.levels:
		if item.id == id: return item
	return {}


func _step_index(current: String) -> int:
	for index in Director.STEPS.size():
		if Director.STEPS[index].id == current: return index
	return 0


func _switch_locale(index: int) -> void:
	if index < 0 or index >= Copy.SUPPORTED_LOCALES.size():
		return
	if preferences.set_locale(Copy.SUPPORTED_LOCALES[index]) == OK:
		_refresh_pause_copy()
		onboarding_button.text = str(ONBOARDING_LABEL.get(preferences.locale, ONBOARDING_LABEL.ru))
		onboarding_dialog.set_locale(preferences.locale)
		_render()


func _refresh_pause_copy() -> void:
	var copy: Array = PAUSE_COPY.get(preferences.locale, PAUSE_COPY["ru"])
	pause_dialog.title = copy[0]
	pause_dialog.dialog_text = copy[1]
	pause_dialog.ok_button_text = copy[2]
	pause_dialog.cancel_button_text = copy[3]

## Android Back: the level list closes, a scene or a level asks before leaving.
func go_back() -> bool:
	if optional_campaign and technical_shell.visible:
		_leave_optional_campaign()
	else:
		_open_pause()
	return true


func _open_pause() -> void:
	_refresh_pause_copy()
	UI.popup_message(pause_dialog)

func _save_and_exit() -> void:
	if not store.save_campaign(state):
		_show_save_error()
		return
	audio_runtime.set_scene("menu")
	get_tree().change_scene_to_file("res://scenes/raven/main_menu.tscn")

func _show_save_error() -> void:
	var message := str(PAUSE_COPY.get(preferences.locale, PAUSE_COPY["ru"])[4])
	push_error(message)
	status.text = message
	if is_instance_valid(vn_view):
		vn_view.set_interaction_blocked(true)
		var error := AcceptDialog.new()
		error.dialog_text = message
		add_child(error)
		error.tree_exited.connect(func() -> void:
			if is_instance_valid(vn_view): vn_view.set_interaction_blocked(false))
		error.confirmed.connect(error.queue_free)
		error.canceled.connect(error.queue_free)
		UI.popup_message(error)
	status.add_theme_color_override("font_color", Color("ffb8b8"))

func _save() -> void:
	if store.save_campaign(state):
		_render()
	else:
		_show_save_error()
func _reload() -> void: state = store.load_campaign(); match_game = null; vn_player = null; _render()
func _reset() -> void:
	if not store.reset_campaign():
		_show_save_error()
		return
	state = Snapshot.fresh()
	match_game = null
	vn_player = null
	_render()


func _add_button(parent: Container, text: String, action: Callable) -> Button:
	var button := Button.new(); button.text = text; button.custom_minimum_size = Vector2(0, MobileLayout.MIN_TAP); button.size_flags_horizontal = Control.SIZE_EXPAND_FILL; button.pressed.connect(action); parent.add_child(button); return button


func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new(); label.text = text; label.add_theme_font_size_override("font_size", size); label.add_theme_color_override("font_color", color); return label


func _paragraph(text: String) -> Label:
	var label := _label(text, 15, UI.TEXT_COLOR); label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; label.custom_minimum_size = Vector2(0, 54); return label


## Recheck canonical source and save at the deferred scene-switch boundary.
func _enter_player_map() -> void:
	if embedded_in_manor or optional_campaign:
		_map_entry_scheduled = false
		return
	var refreshed: Dictionary = store.load_campaign()
	if str(store.last_load_report.get("status", "")) == "recovered-corrupt" or \
			str(store.last_load_report.get("detail", "")) == "storage-read-failed":
		_show_save_error()
		return
	if not MapEntry.can_enter(refreshed):
		_map_entry_scheduled = false
		state = refreshed
		_render()
		return
	if get_tree().change_scene_to_file(MapEntry.MAP_SCENE) != OK:
		_map_entry_scheduled = false
		_show_save_error()
