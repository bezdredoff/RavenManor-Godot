extends "res://tests/raven/chapter_three_map_flow_smoke.gd"
## Chapter IV on the real production map, in RU/BE/EN: Rowan in the garden, the
## overgrown path, the glazier, the conservatory, the old box and the evening.

const GARDEN_DOOR := "RM-DOOR-CORRIDOR-GARDEN"
const GLASS_DOOR := "RM-DOOR-GARDEN-CONSERVATORY"
const GARDEN := "RM-ROOM-GARDEN"
const CONSERVATORY := "RM-ROOM-CONSERVATORY"


func _run() -> void:
	for locale: String in VIEWPORTS:
		root.size = VIEWPORTS[locale]
		root.content_scale_size = root.size
		await _play_chapter(locale)
	await _play_with_go_button("garden", "chapter-four-end")
	print("Chapter IV map flow, Continue on every step and ending smoke passed")
	quit()


func _play_chapter(locale: String) -> void:
	storage = Memory.new()
	_seed_until("drawer")
	assert(not _saved().unlockedDoors.has(GARDEN_DOOR), "The garden is shut until chapter three ends")
	storage = Memory.new()
	_seed_until("garden")
	assert(_saved().unlockedDoors.has(GARDEN_DOOR) and not _saved().unlockedDoors.has(GLASS_DOOR))
	await _reopen(locale)
	_expect("garden", locale)
	_enter(GARDEN)
	_assert_only_scene("RM-HS-GARDEN-ROWAN")
	assert(_people() == ["PERSON-ROWAN-GARDEN"], str(_people()))
	assert(_prop("PROP-GARDEN-BARRIER") != null and _prop("PROP-CONSERVATORY-BROKEN") != null)
	assert(_prop("PROP-CONSERVATORY-INSIDE") == null, "The roof is closed while she is outside")
	await _assert_targets_reachable()
	_assert_nothing_under_the_card()
	_tap("RM-HS-GARDEN-ROWAN", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-GARDEN-ROWAN")
	_finish_scene("garden", locale)
	assert(is_instance_valid(map.overlay) and map.overlay.step.id == "level6", "She is already in the garden")

	await _reopen(locale)
	_enter(GARDEN)
	assert(is_instance_valid(map.overlay) and map.overlay.step.id == "level6")
	assert(map.overlay.step.level == "RM-LVL-006")
	_win_level("level6")
	_expect("glazier", locale)

	await _reopen(locale)
	_enter(GARDEN)
	await _assert_targets_reachable()
	_tap("RM-HS-CONSERVATORY-GLASS", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-GLAZIER")
	_close_notice("RM-HS-CONSERVATORY-GLASS", locale)
	assert(_saved().completedRestorations.has("RM-REST-008") and _saved().workPoints == 0)
	assert(_saved().unlockedDoors.has(GLASS_DOOR) and _people().is_empty())
	assert(_prop("PROP-GARDEN-BARRIER") == null and _prop("PROP-CONSERVATORY-BROKEN") == null)
	_expect("conservatory", locale)

	await _reopen(locale)
	_enter(CONSERVATORY)
	assert(_prop("PROP-CONSERVATORY-INSIDE") != null, "The roof opens around her")
	_assert_only_scene("RM-HS-CONSERVATORY")
	assert(_people() == ["PERSON-ROWAN-CONSERVATORY"], str(_people()))
	await _assert_targets_reachable()
	_assert_nothing_under_the_card()
	_tap("RM-HS-CONSERVATORY", locale)
	_finish_scene("conservatory", locale)
	_expect("box", locale)

	await _reopen(locale)
	_enter(CONSERVATORY)
	_assert_only_scene("RM-HS-CONSERVATORY-BENCH")
	await _assert_targets_reachable()
	assert(_prop("PROP-CHILD-MAP") == null)
	_tap("RM-HS-CONSERVATORY-BENCH", locale)
	# Leave after the second line: the scene resumes there.
	for _line in 2:
		map.overlay._advance_vn()
	await _reopen(locale)
	assert(is_instance_valid(map.overlay) and int(map.overlay.vn_player.line_index) == 2, "Continue lost the line")
	_finish_scene("box", locale)
	_expect("child-map", locale)

	await _reopen(locale)
	_enter(CONSERVATORY)
	await _assert_targets_reachable()
	assert(_prop("PROP-CHILD-MAP") != null)
	_tap("RM-HS-CHILD-MAP", locale)
	_close_notice("RM-HS-CHILD-MAP", locale)
	assert(_saved().recordedClues.has("RM-CLUE-04-CHILD-MAP") and _prop("PROP-CHILD-MAP") == null)
	_expect("evening", locale)

	await _reopen(locale)
	_enter(CONSERVATORY)
	_assert_only_scene("RM-HS-CONSERVATORY-EVENING")
	assert(_people() == ["PERSON-ROWAN-EVENING"], str(_people()))
	await _assert_targets_reachable()
	_tap("RM-HS-CONSERVATORY-EVENING", locale)
	_finish_scene("evening", locale)
	_expect("chapter-four-end", locale)
	_close_notice("chapter-four-complete", locale, "stay")
	assert(not map._go_button.visible and _people().is_empty())
	_travel(GLASS_DOOR, GARDEN)
	assert(_prop("PROP-CONSERVATORY-INSIDE") == null)
	_travel(GARDEN_DOOR, "RM-ROOM-CORRIDOR")

	await _reopen(locale)
	_expect("chapter-four-end", locale)
	assert(not is_instance_valid(map.notice) and not is_instance_valid(map.overlay))
	map.queue_free()
	await process_frame


## Walk there from wherever Continue has put her.
func _enter(room: String) -> void:
	for step: Array in [["RM-ROOM-HALL", HALL_DOOR, "RM-ROOM-CORRIDOR"],
			["RM-ROOM-CORRIDOR", GARDEN_DOOR, GARDEN], [GARDEN, GLASS_DOOR, CONSERVATORY]]:
		if map.host.room_state().roomId == room:
			return
		if map.host.room_state().roomId == step[0]:
			_travel(step[1], step[2])
	assert(map.host.room_state().roomId == room, str(map.host.room_state()))


## The garden is at the top edge of the painting: nobody there may be hidden by
## the card with the objective.
func _assert_nothing_under_the_card() -> void:
	map._follow(10.0)
	map.camera.force_update_scroll()
	var to_screen: Transform2D = map.get_viewport().get_canvas_transform()
	var card: float = map._hud_top.get_global_rect().end.y
	var actor: Vector2 = map.host.navigation.actor.position
	for feet: Vector2 in [actor] + map._people.get_children().map(func(person: Node2D) -> Vector2: return person.position):
		assert((to_screen * (feet - Vector2(0, 64))).y > card, "Hidden by the card: %s" % feet)
