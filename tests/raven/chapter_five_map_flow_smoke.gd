extends "res://tests/raven/chapter_four_map_flow_smoke.gd"
## Chapter V on the real production map, in RU/BE/EN: the night of the storm in
## the hall, the wet letters, the old correspondence, the morning and the frame.
const Storm = preload("res://scripts/raven/raven_map_storm.gd")
const HALL := "RM-ROOM-HALL"


func _run() -> void:
	_check_storm_gates()
	_check_flash_is_soft()
	for locale: String in VIEWPORTS:
		root.size = VIEWPORTS[locale]
		root.content_scale_size = root.size
		await _play_chapter(locale)
	await _play_with_go_button("storm", "chapter-five-end")
	print("Chapter V map flow, Continue on every step and ending smoke passed")
	quit()


func _play_chapter(locale: String) -> void:
	storage = Memory.new()
	_seed_until("evening")
	await _reopen(locale)
	assert(not is_instance_valid(map._storm), "No storm before the evening talk")
	storage = Memory.new()
	_seed_until("storm")
	await _reopen(locale)
	_expect("storm", locale)
	_assert_only_scene("RM-HS-HALL-STORM")
	assert(_people() == ["PERSON-ADA-STORM"], str(_people()))
	_assert_storm(1)
	await _assert_targets_reachable()
	_tap("RM-HS-HALL-STORM", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-HALL-STORM")
	_finish_scene("storm", locale)
	assert(is_instance_valid(map.overlay) and map.overlay.step.id == "level7", "She is already in the hall")

	await _reopen(locale)
	assert(is_instance_valid(map.overlay) and map.overlay.step.level == "RM-LVL-007")
	_win_level("level7")
	assert(_saved().workPoints == 2)
	_expect("wet-letters", locale)
	assert(_prop("PROP-LANTERN-HALL") != null and _people().is_empty())
	_assert_storm(2)

	await _leave_and_return(locale)
	_assert_only_scene("RM-HS-LIBRARY-WINDOW")
	assert(_people() == ["PERSON-ADA-WINDOW"], str(_people()))
	assert(_prop("PROP-WET-WINDOW") != null and _prop("PROP-WET-DOCUMENTS") != null)
	await _assert_targets_reachable()
	_tap("RM-HS-LIBRARY-WINDOW", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-LIBRARY-WINDOW")
	# Leave after the second line: the scene resumes there.
	for _line in 2:
		map.overlay._advance_vn()
	await _reopen(locale)
	assert(is_instance_valid(map.overlay) and int(map.overlay.vn_player.line_index) == 2, "Continue lost the line")
	_finish_scene("wet-letters", locale)
	assert(is_instance_valid(map.overlay) and map.overlay.step.level == "RM-LVL-008")
	_win_level("level8")
	assert(_saved().workPoints == 4)
	_expect("old-letters", locale)
	assert(_prop("PROP-WET-DOCUMENTS") == null and _prop("PROP-LETTER-LINE") != null)

	await _leave_and_return(locale)
	await _assert_targets_reachable()
	assert(_prop("PROP-OLD-LETTERS") != null)
	_tap("RM-HS-OLD-LETTERS", locale)
	_close_notice("RM-HS-OLD-LETTERS", locale)
	assert(_saved().recordedClues.has("RM-CLUE-05-OLD-CORRESPONDENCE") and _prop("PROP-OLD-LETTERS") == null)
	_expect("other-story", locale)

	await _leave_and_return(locale)
	_assert_only_scene("RM-HS-LIBRARY-NIGHT")
	assert(_people() == ["PERSON-ADA-LETTERS"], str(_people()))
	await _assert_targets_reachable()
	_tap("RM-HS-LIBRARY-NIGHT", locale)
	_finish_scene("other-story", locale)
	_expect("storm-morning", locale)
	assert(not is_instance_valid(map._storm) and _prop("PROP-LANTERN-LIBRARY") == null, "The storm ends with the night")

	await _reopen(locale)
	_enter_hall()
	_assert_only_scene("RM-HS-HALL-MORNING")
	assert(_people() == ["PERSON-ROWAN-MORNING", "PERSON-ADA-MORNING"], str(_people()))
	await _assert_targets_reachable()
	_tap("RM-HS-HALL-MORNING", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-HALL-MORNING")
	_finish_scene("storm-morning", locale)
	_expect("window-frame", locale)

	await _leave_and_return(locale)
	await _assert_targets_reachable()
	assert(_prop("PROP-WET-WINDOW") != null)
	_tap("RM-HS-WINDOW-FRAME", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-WINDOW-FRAME")
	assert(map.notice.find_child("MapNoticeTitle", true, false).text == Guidance.NOTICES["RM-HS-WINDOW-FRAME"][locale][0])
	# The chapter ends with this work, so its card follows at once.
	map.notice.find_child("MapNotice_continue", true, false).pressed.emit()
	assert(_saved().completedRestorations.has("RM-REST-005") and _saved().workPoints == 0)
	assert(_prop("PROP-WET-WINDOW") == null and _prop("PROP-LETTER-LINE") == null)
	_expect("chapter-five-end", locale)
	_close_notice("chapter-five-complete", locale, "stay")
	assert(not map._go_button.visible and not is_instance_valid(map.notice))

	await _reopen(locale)
	_expect("chapter-five-end", locale)
	assert(not is_instance_valid(map.notice) and not is_instance_valid(map.overlay))
	map.queue_free()
	await process_frame


func _enter_hall() -> void:
	if map.host.room_state().roomId == LIBRARY:
		_travel(LIBRARY_DOOR, HALL)


## The times of day in the routes are scenes in the save, never a real clock.
func _check_storm_gates() -> void:
	var state: Dictionary = preload("res://scripts/raven/raven_snapshot.gd").fresh()
	var foundation: Dictionary = preload("res://data/raven/foundation_catalog.json").data
	var phase := func(ref: String) -> bool: return Dispatch._gate_satisfied({"kind": "time_phase", "ref": ref}, state, foundation, {})
	assert(not phase.call("storm_night") and not phase.call("storm_morning") and not Later.is_storm_night(state))
	state.storyBeatsSeen.append("RM-BEAT-04-04")
	assert(phase.call("storm_night") and not phase.call("storm_morning") and Later.is_storm_night(state))
	state.storyBeatsSeen.append("RM-BEAT-05-03")
	assert(phase.call("storm_morning") and not Later.is_storm_night(state))
	assert(not phase.call("unknown") and not phase.call(""), "An unknown time of day never opens a scene")


## A flash is one slow pulse: no sudden step and a long dark pause after it.
func _check_flash_is_soft() -> void:
	var lit := 0
	for frame in 60 * 60:
		var now: float = Storm.flash_at(frame / 60.0)
		assert(now >= 0.0 and now <= Storm.FLASH and absf(now - Storm.flash_at((frame + 1) / 60.0)) < 0.05)
		lit += 1 if now > 0.0 else 0
	assert(lit > 0 and lit < 60 * 8)


func _assert_storm(lamps: int) -> void:
	assert(is_instance_valid(map._storm) and map._lamps.size() == lamps, str(map._lamps))
	assert(map._storm.z_index < map.targets.z_index and map._storm.get_index() < map._looks.get_index(), "Buttons stay bright")
	# Reduced motion: neither falling rain nor flashes.
	map._storm.light(Vector2.ZERO, map._lamps, 10.0, true)
	assert(map._storm._time == 0.0 and Storm.flash_at(0.0) == 0.0)
