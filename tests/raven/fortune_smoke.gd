extends "res://tests/raven/map_live_01_smoke.gd"
## The eight ball and the tarot deck: both can be found, stay with Evelyn, open
## their games, answer in three languages and never move the story.
const Fortune = preload("res://scripts/raven/raven_fortune_screen.gd")
const LANGUAGES := ["ru", "be", "en"]
const SCREENS := [Vector2i(390, 844), Vector2i(320, 568), Vector2i(1100, 700)]

var audio: Node


func _run() -> void:
	root.size = SCREENS[0]
	audio = root.get_node("RavenAudio")
	audio.preferences.set_locale("ru")
	_check_words()
	await _check_ball()
	await _check_tarot()
	await _check_finds()
	await _check_menu()
	print("Raven fortune smoke passed")
	quit()


func _check_words() -> void:
	var data: Dictionary = Fortune.DATA.data
	var entries: Array = []
	var moods := {}
	for item: Dictionary in data.answers:
		entries.append(item.text)
		moods[item.mood] = true
	assert(data.answers.size() == 20 and moods.size() == 3)
	var ids := {}
	for card: Dictionary in data.cards:
		ids[card.id] = true
		assert(data.suits.has(card.suit) and data.together.has(card.suit))
		assert(ResourceLoader.exists(Fortune.PICTURES % ("cards/%s.webp" % card.id)), "No picture of " + card.id)
		entries.append_array([card.name, card.upright, card.reversed])
	assert(ids.size() == 78)
	entries.append_array(data.suits.values() + data.together.values())
	for spread: Dictionary in data.spreads:
		entries.append(spread.name)
		for place: Dictionary in spread.positions:
			entries.append_array([place.name, place.about])
	for item: Dictionary in Source.finds():
		assert(Fortune.KINDS.has(item.opens))
		entries.append_array([item.title, item.text, item.menuLocked, item.menuWaiting])
	for entry: Dictionary in entries:
		for language: String in LANGUAGES:
			assert(not str(entry.get(language, "")).strip_edges().is_empty(), "No %s text: %s" % [language, entry])
	assert(Source.finds().size() == 2)


func _game(kind: String, still: bool) -> Control:
	var game := Fortune.open(kind, audio.preferences, audio)
	game.still = still
	root.add_child(game)
	game.set_process(false)
	await process_frame
	await process_frame
	return game


## Every visible button is on the screen, large enough and apart from the others.
func _check_buttons(game: Control, names: Array) -> void:
	var taken: Array[Rect2] = []
	for title: String in names:
		var button := game.page.get_node(title) as Button
		var rect := button.get_global_rect()
		assert(button.visible and rect.size.y >= 44.0 and root.get_visible_rect().encloses(rect), "%s %s %s" % [title, rect, root.get_visible_rect()])
		assert(not taken.any(func(other: Rect2) -> bool: return other.intersects(rect)), title)
		taken.append(rect)


func _check_ball() -> void:
	for index in SCREENS.size():
		root.size = SCREENS[index]
		audio.preferences.set_locale(LANGUAGES[index])
		var game := await _game("eight-ball", true)
		_check_buttons(game, ["Back", "Shake"])
		assert(not game._plate.get_global_rect().intersects(game._back_button.get_global_rect()))
		var last := {}
		for _time in 40:
			game.shake()
			assert(game._state == game.ANSWERED and game.answer != last, "A new answer each time")
			assert(game._answer.text == game.answer.text[LANGUAGES[index]])
			assert(game._answer.get_theme_font_size("font_size") > 9, "The words fit the die")
			last = game.answer
		game.queue_free()
	root.size = SCREENS[0]
	audio.preferences.set_locale("ru")
	# A hand: a small push is not enough, a real shake is.
	var game := await _game("eight-ball", false)
	_drag(game, 3)
	assert(game._state == game.WAITING and game.answer.is_empty())
	_drag(game, 30)
	assert(game._state == game.TURNING and not game.answer.is_empty())
	game._rise.custom_step(10.0)
	assert(game._state == game.ANSWERED and is_equal_approx(game._die.modulate.a, 1.0))
	# The button shakes by itself and ends by itself.
	game.shake()
	for _tick in 90:
		game._process(0.025)
	assert(game._state == game.TURNING)
	game._rise.custom_step(10.0)
	assert(game._state == game.ANSWERED)
	game.queue_free()


func _drag(game: Control, moves: int) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	game._on_ball_input(press)
	for index in moves:
		var motion := InputEventMouseMotion.new()
		motion.relative = Vector2(60.0 if index % 2 == 0 else -60.0, 0.0)
		game._on_ball_input(motion)
		game._process(0.025)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	game._on_ball_input(release)


func _check_tarot() -> void:
	for index in SCREENS.size():
		root.size = SCREENS[index]
		audio.preferences.set_locale(LANGUAGES[index])
		var game := await _game("tarot", true)
		_check_buttons(game, ["Back", "Spread_one", "Spread_three"])
		game.start("three")
		assert(game._fan.get_child_count() == game.FAN)
		for back: Control in game._fan.get_children():
			assert(back.position.x >= -4.0 and back.position.x + back.size.x <= game.page.size.x + 4.0)
			assert(back.position.y + back.size.y < game._back_button.position.y)
		for _time in 3:
			game._draw_card(game._fan.get_child(5))
		var cards := {}
		for entry: Dictionary in game.drawn:
			cards[entry.card.id] = true
		assert(cards.size() == 3, "A card is drawn once")
		_check_buttons(game, ["Back", "Next"])
		await process_frame
		assert(not game._paper.get_global_rect().intersects(game._next_button.get_global_rect()))
		for page in 3:
			var entry: Dictionary = game.drawn[page]
			assert(str(entry.card.name[LANGUAGES[index]]) in game._name.text)
			assert(game._meaning.text == entry.card["reversed" if entry.reversed else "upright"][LANGUAGES[index]])
			assert((game._slots.get_node("Card%d" % page).get_node("Face") as TextureRect).flip_v == entry.reversed)
			game._next()
		assert(game._meaning.text == game.summary() and not game.summary().is_empty())
		# A second touch shows the card large, the way back closes only that.
		game.show_card(0)
		game._on_card(0)
		assert(is_instance_valid(game._large) and game.go_back() and game._large.is_queued_for_deletion())
		game.show_card(3)
		game._next()
		assert(game._state == game.CHOOSING)
		game.start("one")
		game._draw_card(game._fan.get_child(0))
		assert(game._state == game.READING and game.drawn.size() == 1)
		game._next()
		assert(game._state == game.CHOOSING, "One card has no common page")
		game.queue_free()
	root.size = SCREENS[0]
	audio.preferences.set_locale("ru")


func _check_finds() -> void:
	await _open("access")
	assert(map.hud.shelf.get_child_count() == 0)
	assert(not map.host.state.storyFlags.any(func(flag: String) -> bool: return "FOUND" in flag))
	await _open("season-end")
	_cross("RM-DOOR-HALL-CORRIDOR")
	_cross("RM-DOOR-CORRIDOR-BEDROOM")
	await _find("FIND-EIGHT-BALL", "PROP-EIGHT-BALL", 1)
	_cross("RM-DOOR-CORRIDOR-BEDROOM")
	_cross("RM-DOOR-HALL-CORRIDOR")
	_cross("RM-DOOR-HALL-ARCHIVE")
	await _find("FIND-TAROT", "PROP-TAROT-DECK", 2)
	# Continue brings them back, and they open from the shelf in any room.
	await _reopen()
	assert(map.hud.shelf.get_child_count() == 2 and map._looks.get_node_or_null("FIND-TAROT") == null)
	for kind: String in Fortune.KINDS:
		(map.hud.shelf.get_node(kind) as Button).pressed.emit()
		assert(map.notice.get_script().resource_path == Fortune.KINDS[kind])
		assert(map.go_back() and not is_instance_valid(map.notice), "Back leaves the game, not the map")


func _find(id: String, prop: String, count: int) -> void:
	assert(_has_prop(prop))
	var item: Dictionary = Source.finds().filter(func(find: Dictionary) -> bool: return find.id == id)[0]
	var before := _progress()
	(map._looks.get_node(id) as Button).pressed.emit()
	_settle()
	assert(map.host.navigation.actor.position.distance_to(Vector2(item.standAt[0], item.standAt[1])) < 8.0)
	assert(is_instance_valid(map.notice) and not _has_prop(prop) and map._looks.get_node_or_null(id) == null)
	assert(map.host.state.storyFlags.has(item.flagId) and map.hud.shelf.get_child_count() == count)
	var after := _progress()
	(after[PROGRESS.find("storyFlags")] as Array).erase(item.flagId)
	assert(after == before, "A find must not move the story")
	map.notice.find_child("MapNotice_try", true, false).pressed.emit()
	await process_frame
	assert(map.notice.get_script().resource_path == Fortune.KINDS[item.opens])
	map.notice._back_button.pressed.emit()
	assert(not is_instance_valid(map.notice))


## The main menu keeps both things locked until they are found.
func _check_menu() -> void:
	map.queue_free()
	# Nothing yet, then the ball waits in the bedroom, then both are found.
	var fresh := await _menu(Snapshot.fresh())
	_check_locked(fresh, 0, "menuLocked", ["close"])
	_check_locked(fresh, 1, "menuLocked", ["close"])
	fresh.queue_free()
	var waiting := await _menu(_at("done"))
	_check_locked(waiting, 0, "menuWaiting", ["continue", "close"])
	_check_locked(waiting, 1, "menuLocked", ["continue", "close"])
	waiting.queue_free()
	var state := _at("done")
	for item: Dictionary in Source.finds():
		state.storyFlags.append(item.flagId)
	var open := await _menu(state)
	for index in 2:
		var button: Button = open.find_buttons[index]
		assert(not button.get_node("Lock").visible)
		button.pressed.emit()
		assert(open.overlay.get_script().resource_path == Fortune.KINDS[Source.finds()[index].opens])
		assert(open.go_back() and not is_instance_valid(open.overlay) and button.has_focus())
	assert(not open.go_back(), "With nothing open the menu leaves Back to the game")
	open._show_settings()
	assert(not open.find_buttons[0].is_visible_in_tree(), "Settings cover the finds")
	open._close_settings()
	open.queue_free()


func _menu(state: Dictionary) -> Control:
	assert(Store.new(storage).save_campaign(state))
	var menu: Control = load("res://scenes/raven/main_menu.tscn").instantiate()
	menu.store = Store.new(storage)
	root.add_child(menu)
	for size: Vector2i in SCREENS:
		root.size = size
		for language: String in LANGUAGES:
			menu.prefs.set_locale(language)
			await process_frame
			await process_frame
			var screen := root.get_visible_rect()
			for button: Button in menu.find_buttons:
				var rect := button.get_global_rect()
				assert(screen.encloses(rect) and rect.size.x >= 44.0 and rect.size.y >= 44.0, "%s %s" % [rect, screen])
				assert(not rect.intersects(menu.big_slot.get_global_rect()) and not rect.intersects(menu.logo.get_global_rect()))
	root.size = SCREENS[0]
	menu.prefs.set_locale("ru")
	await process_frame
	return menu


func _check_locked(menu: Control, index: int, words: String, actions: Array) -> void:
	var button: Button = menu.find_buttons[index]
	assert(button.get_node("Lock").visible and not button.disabled)
	button.pressed.emit()
	assert(menu.overlay.find_child("MapNoticeText", true, false).text == Source.finds()[index][words].ru)
	for action in ["continue", "close"]:
		assert((menu.overlay.find_child("MapNotice_" + action, true, false) != null) == (action in actions))
	assert(menu.go_back() and not is_instance_valid(menu.overlay))
