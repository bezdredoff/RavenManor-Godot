extends SceneTree
## Walks the real player screens in RU/BE/EN and fails when a developer stub
## comes back: technical ids, QA buttons, glyphs the Web font cannot draw,
## collapsed or off-screen dialogs, and shifted cells on boards with holes.
const MENU := "res://scenes/raven/main_menu.tscn"
const Store = preload("res://scripts/raven/raven_campaign_store.gd")
const Snapshot = preload("res://scripts/raven/raven_snapshot.gd")
const Reducer = preload("res://scripts/raven/raven_reducer.gd")
const Director = preload("res://scripts/raven/raven_slice_director.gd")
const Later = preload("res://scripts/raven/raven_later_chapters.gd")
const Content = preload("res://data/raven/rm_vs_01_content.json")
const Guidance = preload("res://scripts/raven/raven_map_guidance.gd")
const UI = preload("res://scripts/raven/raven_ui.gd")
const Match3Copy = preload("res://scripts/raven/raven_match3_copy.gd")
const LOCALES := ["ru", "be", "en"]
const DEVICE := Vector2i(390, 844)
const QA_WORDS := ["Save", "Reload", "Reset", "SET", "Log", "OK", "Please Confirm...", "Alert!"]
const STORY_BEATS := {"letter": "RM-BEAT-00-01", "road": "RM-BEAT-00-02", "gates": "RM-BEAT-00-03", "arrival": "RM-BEAT-01-01"}

var _original: Dictionary
var _technical := RegEx.create_from_string("RM-[A-Z]|rev\\.|[a-z]+-[a-z]+-[a-z]+|PENDING|DRAFT|QA")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = DEVICE
	var store := Store.new()
	_original = store.load_campaign()
	var prefs: Variant = root.get_node("RavenAudio").preferences
	var original_locale: String = prefs.locale
	_check_lab_query()
	_check_step_copy()
	for locale: String in LOCALES:
		assert(prefs.set_locale(locale) == OK)
		await _check_menu(locale)
		await _check_levels(locale)
		await _check_story_and_map(locale)
	prefs.set_locale(original_locale)
	assert(store.save_campaign(_original))
	print("Raven player screens without developer stubs smoke passed")
	quit()


func _check_lab_query() -> void:
	assert(UI.query_has_lab("?lab") and UI.query_has_lab("?a=1&lab=1"))
	assert(not UI.query_has_lab("") and not UI.query_has_lab("?label=1") and not UI.query_has_lab("?a=lab"))


func _check_step_copy() -> void:
	for item: Dictionary in Director.STEPS:
		for text: String in [str(item.title), str(item.get("body", ""))]:
			assert(_technical.search(text) == null and "Match-3" not in text, "Service text in step %s: %s" % [item.id, text])
		if item.id in Director.MAP_ACTION_STEPS:
			_check_objective(str(item.id))
	for item: Dictionary in Later.STEPS + [Later.END]:
		_check_objective("travel-" + str(item.id) if item.kind == "match3" else str(item.id))


func _check_objective(step_id: String) -> void:
	for locale: String in LOCALES:
		var text := Guidance.objective({"id": step_id}, locale)
		assert(not text.is_empty() and _technical.search(text) == null, "No plain objective for " + step_id)


func _check_menu(locale: String) -> void:
	assert(Store.new().save_campaign(Snapshot.fresh()))
	var menu := await _open_menu()
	_audit(menu, locale + " menu")
	# A new game starts with the guide. It used to open as an empty window.
	menu._new_game()
	await _frames(4)
	var guide: Window = menu.onboarding_dialog
	_dialog_fits(guide, locale + " guide")
	_audit(guide, locale + " guide")
	var scroll: ScrollContainer = guide.find_child("RavenOnboardingScroll", true, false)
	assert(scroll.size.y > guide.size.y * 0.6, "Guide text area collapsed in " + locale)
	guide.hide()
	UI.popup_message(menu.confirm)
	await _frames(3)
	_dialog_fits(menu.confirm, locale + " new game confirmation")
	_audit(menu.confirm, locale + " new game confirmation")
	menu.confirm.hide()


func _check_levels(locale: String) -> void:
	var menu := await _open_menu()
	menu._open_match3_levels()
	await _frames(8)
	var slice: Control = current_scene
	assert(slice.technical_shell.visible and not slice.qa_footer.visible, "QA footer leaked into the level list")
	assert(slice.shell_back.is_visible_in_tree(), "Level list needs a way back without scrolling")
	_audit(slice, locale + " level list")
	for level: Dictionary in Content.data.levels:
		if not level.has("campaignIndex"):
			continue
		slice._start_optional_level(str(level.id))
		await _frames(2)
		_audit(slice.match3_frame, "%s %s" % [locale, level.id])
		var board: Variant = slice._board_view()
		assert(board.goal_labels.size() == level.objectives.size(), "Every goal needs its own line")
		_check_grid(board, level)
	var last: Variant = slice._board_view()
	slice._open_pause()
	await _frames(3)
	_dialog_fits(slice.pause_dialog, locale + " pause")
	_audit(slice.pause_dialog, locale + " pause")
	slice.pause_dialog.hide()
	# The help button lies under the card before the level until "Start".
	slice.start_card.button.pressed.emit()
	last.toggle_help()
	await _frames(3)
	_dialog_fits(last.help_dialog, locale + " help")
	_audit(last.help_dialog, locale + " help")
	last.help_dialog.hide()


## Every active cell must sit on its own row and column. Hiding hole cells
## makes GridContainer pull the following tiles into the gap.
func _check_grid(board: Variant, level: Dictionary) -> void:
	var holes: Array = level.boardHoles.map(func(hole: Variant) -> int: return int(hole))
	var columns := int(level.columns)
	var step: float = board._cell_size + 3.0
	for index in board.cells.size():
		var cell: Button = board.cells[index]
		var expected := Vector2(index % columns, index / columns) * step
		assert(cell.position.distance_to(expected) < 2.0, "%s cell %d is off the grid" % [level.id, index])
		assert((cell.modulate.a == 0.0) == holes.has(index), "%s hole %d must be invisible" % [level.id, index])


func _check_story_and_map(locale: String) -> void:
	var state := Snapshot.fresh()
	for step_id: String in STORY_BEATS:
		var result: Dictionary = Reducer.apply(state, {"type": "story_beat_seen",
			"storyBeatId": STORY_BEATS[step_id], "eventId": "stubs-" + step_id})
		assert(result.ok, str(result))
		state = result.state
	for step_id: String in STORY_BEATS.keys().slice(0, 1) + ["access"]:
		assert(Store.new().save_campaign(Snapshot.fresh() if step_id != "access" else state))
		var menu := await _open_menu()
		if step_id == "access":
			menu._continue_game()
		else:
			menu._start()
		await _frames(12)
		_audit(current_scene, "%s %s" % [locale, step_id])
	var map: Node = current_scene
	assert(map.settings_button.visible and map.menu_button.visible and not map.pause_button.visible)
	# A refusal is logged with its code, but the player reads a plain sentence.
	map._report_problem("synthetic-refusal-code")
	assert(map.status.visible and map.status.text == map._copy(9))
	_audit(map, locale + " map refusal")
	map._show_settings()
	await _frames(3)
	_dialog_fits(map.settings, locale + " settings")
	_audit(map.settings, locale + " settings")
	var done: Button = map.settings.find_child("RavenSettingsDone", true, false)
	var scroll: Control = map.settings.find_child("RavenSettingsScroll", true, false)
	assert(done.position.y >= scroll.position.y + scroll.size.y, "Settings button covers the controls")
	map.settings.hide()
	for level_id: String in Match3Copy.LEVELS:
		assert(Match3Copy.LEVELS[level_id].has(locale), "Story level title missing in " + locale)


func _open_menu() -> Node:
	assert(change_scene_to_file(MENU) == OK)
	await _frames(4)
	# Debug builds show the developer entry; audit what a player gets.
	current_scene.find_child("PrototypeLab", true, false).hide()
	return current_scene


func _frames(count: int) -> void:
	for _index in count:
		await process_frame


func _dialog_fits(dialog: Window, label: String) -> void:
	assert(dialog.visible, label + " did not open")
	assert(dialog.position.x >= 0 and dialog.position.x + dialog.size.x <= DEVICE.x
		and dialog.position.y >= 0 and dialog.position.y + dialog.size.y <= DEVICE.y,
		"%s leaves the screen: %s %s" % [label, dialog.position, dialog.size])


func _audit(node: Node, label: String) -> void:
	if node is Window and node != root and not node.visible:
		return
	if node is Control and not node.is_visible_in_tree():
		return
	var text := ""
	if node is Label or node is Button or node is RichTextLabel:
		text = node.text
	if not text.is_empty():
		assert(not QA_WORDS.has(text), "%s shows a developer caption '%s'" % [label, text])
		assert(_technical.search(text) == null, "%s shows a technical text '%s'" % [label, text])
		var font: Font = ThemeDB.fallback_font
		for character in text:
			assert(character in ["\n", "\t"] or font.has_char(character.unicode_at(0)),
				"%s uses '%s', which the Web build cannot draw: %s" % [label, character, text])
	for child in node.get_children(true):
		# Closed popups are separate windows with their own audit.
		if not child is PopupMenu:
			_audit(child, label)
