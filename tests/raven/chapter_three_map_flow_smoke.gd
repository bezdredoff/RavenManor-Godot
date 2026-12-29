extends "res://tests/raven/chapter_two_map_flow_smoke.gd"
## Chapter III on the real production map, in RU/BE/EN: Lucas at the library
## door, the desk, the leaning shelf, the album, the postcards and the drawer.

const LIBRARY_DOOR := "RM-DOOR-HALL-ARCHIVE"
const LIBRARY := "RM-ROOM-ARCHIVE"


func _run() -> void:
	for locale: String in VIEWPORTS:
		root.size = VIEWPORTS[locale]
		root.content_scale_size = root.size
		await _play_chapter(locale)
	await _play_with_go_button("library", "chapter-three-end")
	print("Chapter III map flow, Continue on every step and ending smoke passed")
	quit()


func _play_chapter(locale: String) -> void:
	storage = Memory.new()
	_seed_until("library")
	assert(not _saved().unlockedDoors.has(LIBRARY_DOOR), "The library is shut until Lucas comes")
	await _reopen(locale)
	_expect("library", locale)
	_assert_only_scene("RM-HS-LIBRARY-DOOR")
	assert(_people() == ["PERSON-LUCAS-DOOR"], str(_people()))
	await _assert_targets_reachable()
	_tap("RM-HS-LIBRARY-DOOR", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-LIBRARY-DOOR")
	_finish_scene("library", locale)
	_expect("travel-level5", locale)
	assert(_saved().unlockedDoors.has(LIBRARY_DOOR))

	await _reopen(locale)
	_enter_library()
	assert(is_instance_valid(map.overlay) and map.overlay.step.id == "level5", "The level opens in the library")
	map._dismiss_presentation()
	assert(_prop("PROP-LIBRARY-PAPERS") != null and _prop("PROP-LIBRARY-SHELF-LOOSE") != null)
	map._resume_presentation()
	_win_level("level5")
	_expect("shelf", locale)
	assert(_prop("PROP-LIBRARY-PAPERS") == null)

	await _leave_and_return(locale)
	await _assert_targets_reachable()
	_tap("RM-HS-LIBRARY-SHELF", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-LIBRARY-SHELF")
	_close_notice("RM-HS-LIBRARY-SHELF", locale)
	assert(_saved().completedRestorations.has("RM-REST-004") and _saved().workPoints == 0)
	assert(_prop("PROP-LIBRARY-SHELF-LOOSE") == null)
	_expect("album", locale)

	await _leave_and_return(locale)
	_assert_only_scene("RM-HS-ALBUM")
	assert(_people() == ["PERSON-LUCAS-LIBRARY"], str(_people()))
	await _assert_targets_reachable()
	_tap("RM-HS-ALBUM", locale)
	_finish_scene("album", locale)
	_expect("postcards", locale)

	await _leave_and_return(locale)
	await _assert_targets_reachable()
	assert(_prop("PROP-POSTCARDS") != null)
	_tap("RM-HS-POSTCARDS", locale)
	_close_notice("RM-HS-POSTCARDS", locale)
	assert(_saved().recordedClues == ["RM-CLUE-01-CHILDHOOD-OBJECT", "RM-CLUE-03-UNSENT-POSTCARDS"])
	assert(_prop("PROP-POSTCARDS") == null)
	_expect("lucas", locale)

	await _leave_and_return(locale)
	_assert_only_scene("RM-HS-LUCAS")
	await _assert_targets_reachable()
	_tap("RM-HS-LUCAS", locale)
	# Leave after the second line: the scene resumes there.
	for _line in 2:
		map.overlay._advance_vn()
	await _reopen(locale)
	assert(is_instance_valid(map.overlay) and int(map.overlay.vn_player.line_index) == 2, "Continue lost the line")
	_finish_scene("lucas", locale)
	_expect("drawer", locale)

	await _leave_and_return(locale)
	_assert_only_scene("RM-HS-LIBRARY-DRAWER")
	assert(_people() == ["PERSON-ADA-LIBRARY"], str(_people()))
	await _assert_targets_reachable()
	_tap("RM-HS-LIBRARY-DRAWER", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-LIBRARY-DRAWER")
	_finish_scene("drawer", locale)
	_expect("chapter-three-end", locale)
	_close_notice("chapter-three-complete", locale, "stay")
	assert(not map._go_button.visible and _people().is_empty())

	await _reopen(locale)
	_expect("chapter-three-end", locale)
	assert(not is_instance_valid(map.notice) and not is_instance_valid(map.overlay))
	for beat: String in SCENES.values():
		assert(_saved().storyBeatsSeen.count(beat) == 1)
	map.queue_free()
	await process_frame


func _enter_library() -> void:
	if map.host.room_state().roomId != LIBRARY:
		_travel(LIBRARY_DOOR, LIBRARY)


## Continue, then walk out and in again: a button must not depend on either.
func _leave_and_return(locale: String) -> void:
	await _reopen(locale)
	if map.host.room_state().roomId == LIBRARY:
		_travel(LIBRARY_DOOR, "RM-ROOM-HALL")
	_enter_library()
