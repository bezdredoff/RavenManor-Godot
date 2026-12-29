extends "res://tests/raven/chapter_five_map_flow_smoke.gd"
## Chapter VI and the end of season one on the real production map, in RU/BE/EN:
## the papers, the archive, the plan of the house, the diary and the scene after
## the credits, which the player may leave unseen.
const BEDROOM := "RM-ROOM-BEDROOM"
const Localization = preload("res://scripts/raven/raven_production_localization.gd")


func _run() -> void:
	for locale: String in VIEWPORTS:
		root.size = VIEWPORTS[locale]
		root.content_scale_size = root.size
		await _play_chapter(locale)
	await _play_with_go_button("papers", "after-credits")
	print("Chapter VI map flow, Continue on every step and season ending smoke passed")
	quit()


func _play_chapter(locale: String) -> void:
	storage = Memory.new()
	_seed_until("papers")
	await _leave_and_return(locale)
	_expect("papers", locale)
	_assert_only_scene("RM-HS-ESTATE-PAPERS")
	assert(_people() == ["PERSON-LUCAS-PAPERS"], str(_people()))
	assert(_prop("PROP-ESTATE-PAPERS") != null)
	_assert_calm_night()
	await _assert_targets_reachable()
	_tap("RM-HS-ESTATE-PAPERS", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-ESTATE-PAPERS")
	# Leave after the second line: the scene resumes there.
	for _line in 2:
		map.overlay._advance_vn()
	await _reopen(locale)
	assert(is_instance_valid(map.overlay) and int(map.overlay.vn_player.line_index) == 2, "Continue lost the line")
	_finish_scene("papers", locale)
	assert(is_instance_valid(map.overlay) and map.overlay.step.level == "RM-LVL-009")
	_win_level("level9")
	assert(_saved().workPoints == 2)
	_expect("archive", locale)

	await _leave_and_return(locale)
	await _assert_targets_reachable()
	_tap("RM-HS-ARCHIVE-CABINET", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-ARCHIVE-CABINET")
	_close_notice("RM-HS-ARCHIVE-CABINET", locale)
	assert(_saved().completedRestorations.has("RM-REST-006") and _saved().workPoints == 0)
	assert(_prop("PROP-ESTATE-PAPERS") == null and map._storm == null, "A new day")
	_expect("house-keys", locale)

	await _reopen(locale)
	_enter_hall()
	_assert_only_scene("RM-HS-ESTATE-PLAN")
	assert(_people() == ["PERSON-ROWAN-PLAN", "PERSON-ADA-PLAN"], str(_people()))
	assert(_prop("PROP-ESTATE-PLAN") != null)
	await _assert_targets_reachable()
	_tap("RM-HS-ESTATE-PLAN", locale)
	_finish_scene("house-keys", locale)
	_expect("restoration-plan", locale)

	await _reopen(locale)
	_enter_hall()
	await _assert_targets_reachable()
	_tap("RM-HS-RESTORATION-PLAN", locale)
	_close_notice("RM-HS-RESTORATION-PLAN", locale)
	assert(_saved().recordedClues.has("RM-CLUE-06-RESTORATION-PLAN"))
	_expect("diary", locale)
	_assert_calm_night()

	await _reopen(locale)
	_enter_bedroom()
	_assert_only_scene("RM-HS-DIARY")
	assert(_prop("PROP-DIARY") != null and _prop("PROP-TEA-AT-THE-DOOR") == null)
	await _assert_targets_reachable()
	_tap("RM-HS-DIARY", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-DIARY")
	_check_voices(locale)
	_finish_scene("diary", locale)
	_expect("after-credits", locale)
	_close_notice("season-one-complete", locale, "stay")
	assert(_prop("PROP-TEA-AT-THE-DOOR") != null)

	# The season is over: the last scene waits, but never opens by itself.
	await _reopen(locale)
	_expect("after-credits", locale)
	assert(not is_instance_valid(map.notice) and not is_instance_valid(map.overlay))
	_enter_library_from_anywhere()
	_assert_only_scene("RM-HS-UNTOUCHED-CUP")
	assert(_people().is_empty() and _prop("PROP-UNTOUCHED-CUP") != null)
	await _assert_targets_reachable()
	_tap("RM-HS-UNTOUCHED-CUP", locale)
	_finish_scene("after-credits", locale)
	_expect("season-end", locale)
	assert(not map._go_button.visible and not is_instance_valid(map.notice) and map._storm == null)

	await _reopen(locale)
	_expect("season-end", locale)
	assert(not is_instance_valid(map.notice) and not is_instance_valid(map.overlay))
	for beat: String in SCENES.values():
		assert(_saved().storyBeatsSeen.count(beat) == 1, beat)
	map.queue_free()
	await process_frame


## Ada speaks through the door and a voice from memory has no face: both are
## named, and only Evelyn stands in the room.
func _check_voices(locale: String) -> void:
	var Characters := preload("res://scripts/raven/raven_vn_characters.gd")
	for line: Array in [[4, "RM-CHAR-ADA"], [9, "RM-CHAR-UNKNOWN-VOICE"]]:
		while int(map.overlay.vn_player.line_index) < line[0] - 1:
			map.overlay._advance_vn()
		assert(map.overlay.vn_player.current_speaker() == Localization.speaker_name(line[1], locale))
		var cast := Characters.cast_for_scene("RM-BEAT-06-03", "RM-BEAT-06-03-L%03d" % line[0])
		assert(cast.size() == 1 and cast[0].characterId == "RM-CHAR-EVELYN")


func _assert_calm_night() -> void:
	assert(is_instance_valid(map._storm) and map._storm.kind == "calm" and map._storm.get_node_or_null("Rain") == null)


func _enter_bedroom() -> void:
	for step: Array in [[LIBRARY, LIBRARY_DOOR, HALL], [HALL, HALL_DOOR, "RM-ROOM-CORRIDOR"], ["RM-ROOM-CORRIDOR", BEDROOM_DOOR, BEDROOM]]:
		if map.host.room_state().roomId == step[0]:
			_travel(step[1], step[2])
	assert(map.host.room_state().roomId == BEDROOM)


func _enter_library_from_anywhere() -> void:
	for step: Array in [[BEDROOM, BEDROOM_DOOR, "RM-ROOM-CORRIDOR"], ["RM-ROOM-CORRIDOR", HALL_DOOR, HALL], [HALL, LIBRARY_DOOR, LIBRARY]]:
		if map.host.room_state().roomId == step[0]:
			_travel(step[1], step[2])
	assert(map.host.room_state().roomId == LIBRARY)
