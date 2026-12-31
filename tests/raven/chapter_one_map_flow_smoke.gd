extends SceneTree
## Chapter I from the first map step to its ending on the real production map,
## in RU/BE/EN. The map is closed and reopened on every step, as Continue does,
## and each step must leave the player an action that moves the story on.
const Map = preload("res://scripts/raven/raven_player_map.gd")
const Source = preload("res://scripts/raven/manor_navigation_source.gd")
const Host = preload("res://scripts/raven/raven_gameplay_host.gd")
const Guidance = preload("res://scripts/raven/raven_map_guidance.gd")
const Director = preload("res://scripts/raven/raven_slice_director.gd")
const Memory = preload("res://tests/support/memory_storage.gd")
const Store = preload("res://scripts/raven/raven_campaign_store.gd")
const Snapshot = preload("res://scripts/raven/raven_snapshot.gd")
const Reducer = preload("res://scripts/raven/raven_reducer.gd")

const HALL_DOOR := "RM-DOOR-HALL-CORRIDOR"
const BEDROOM_DOOR := "RM-DOOR-CORRIDOR-BEDROOM"
const VIEWPORTS := {"ru": Vector2i(320, 568), "be": Vector2i(430, 932), "en": Vector2i(390, 844)}

var map: Node
var storage: RefCounted


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for locale: String in VIEWPORTS:
		root.size = VIEWPORTS[locale]
		root.content_scale_size = root.size
		await _play_chapter(locale)
	var stale: Dictionary = Source.STORY_PLACES.data.duplicate(true)
	stale.basePlanSha256 = "0"
	assert(Source.with_story_places(Source.PRODUCTION_CANDIDATE.data, stale).is_empty(), "Places measured on another plan must be refused")
	var plan: Dictionary = Source.with_story_places(Source.PRODUCTION_CANDIDATE.data, Source.STORY_PLACES.data)
	assert(Source.validate_calibrated_plan(plan).is_empty() and Source.PRODUCTION_CANDIDATE.data.anchors.size() == 119)
	print("Chapter I map flow, Continue on every step and ending smoke passed")
	quit()


func _trunk() -> String:
	return (map.get_node("StoryProps/PROP-CHILD-TRUNK") as Sprite2D).texture.resource_path.get_basename()


func _play_chapter(locale: String) -> void:
	storage = Memory.new()
	_seed_opening()
	await _reopen(locale)
	_expect("access", locale)
	await _assert_targets_reachable()
	assert(_button("HS", "RM-HS-003", locale) == null, "Bathroom step must not be shown early")
	_travel(HALL_DOOR, "RM-ROOM-CORRIDOR")
	await _assert_targets_reachable()
	_tap("RM-HS-005", locale)
	await _assert_targets_reachable()
	_expect("level1", locale)

	await _reopen(locale)
	assert(map.objective.text == Guidance.OBJECTIVES["travel-bedroom"][locale])
	_travel_from_hall_to_bedroom()
	_win_level("level1")
	_expect("restore1", locale)

	await _reopen(locale)
	_enter_bedroom()
	_tap("RM-HS-002", locale)
	_read_scene("bedroom")
	_win_level("level2")

	await _reopen(locale)
	_read_scene("trace")
	_win_level("level3")
	assert(not is_instance_valid(map.overlay), "Bathroom repair returns to the map, not to a QA screen")
	_expect("restore2", locale)

	# Leaving here used to strand the save: no screen offered the repair again.
	await _reopen(locale)
	_expect("restore2", locale)
	if map.host.room_state().roomId == "RM-ROOM-BEDROOM":
		_travel(BEDROOM_DOOR, "RM-ROOM-CORRIDOR")
	elif map.host.room_state().roomId == "RM-ROOM-HALL":
		_travel(HALL_DOOR, "RM-ROOM-CORRIDOR")
	await _assert_targets_reachable()
	var before: Dictionary = _saved()
	storage.fail_write = true
	map._request_story("RM-HS-003")
	_settle()
	storage.fail_write = false
	assert(_saved() == before, "A failed write must not spend points or finish the repair")
	await _reopen(locale)
	if map.host.room_state().roomId == "RM-ROOM-BEDROOM":
		_travel(BEDROOM_DOOR, "RM-ROOM-CORRIDOR")
	elif map.host.room_state().roomId == "RM-ROOM-HALL":
		_travel(HALL_DOOR, "RM-ROOM-CORRIDOR")
	_tap("RM-HS-003", locale)
	assert(_saved().completedRestorations == ["RM-REST-001", "RM-REST-002"] and _saved().workPoints == 0)
	_close_notice("RM-HS-003", locale)
	assert(not is_instance_valid(map.overlay))
	_expect("clue", locale)

	await _reopen(locale)
	_expect("clue", locale)
	_enter_bedroom()
	await _assert_targets_reachable()
	assert(_trunk().ends_with("child_trunk_closed"), "The trunk is shut until it is searched")
	_tap("RM-HS-004", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-HS-004", "Evelyn walks to the trunk itself, not to the bedroom work point")
	assert(_trunk().ends_with("child_trunk_open"), "The searched trunk stays open")
	assert(_saved().recordedClues == ["RM-CLUE-01-CHILDHOOD-OBJECT"])
	assert(not is_instance_valid(map.overlay), "The night scene waits for the keepsake card")
	_close_notice("RM-HS-004", locale)
	_read_scene("night")

	await _reopen(locale)
	_read_scene("complete")
	assert(not is_instance_valid(map.overlay), "The chapter ends on the map, not on a QA summary")
	_expect("done", locale)
	_close_notice("chapter-complete", locale, "stay")

	await _reopen(locale)
	_expect("done", locale)
	assert(not is_instance_valid(map.notice), "The ending card is shown once, not on every Continue")
	map.queue_free()
	await process_frame


func _seed_opening() -> void:
	var state := Snapshot.fresh()
	for beat in ["RM-BEAT-00-01", "RM-BEAT-00-02", "RM-BEAT-00-03", "RM-BEAT-01-01"]:
		var result := Reducer.apply(state, {"eventId": "opening-" + beat, "type": "story_beat_seen", "storyBeatId": beat})
		assert(result.ok)
		state = result.state
	assert(Store.new(storage).save_campaign(state))


func _reopen(locale: String) -> void:
	if is_instance_valid(map):
		map.queue_free()
		await process_frame
	map = Map.new()
	map.host = Host.new(storage)
	root.add_child(map)
	map.set_process(false)
	map.prefs.set_locale(locale)
	await process_frame
	assert(map._ready_for_input, map.status.text)


func _saved() -> Dictionary:
	return Store.new(storage).load_campaign()


func _expect(step_id: String, locale: String) -> void:
	assert(Director.next_step(_saved()).id == step_id, "Expected step " + step_id)
	if step_id in Guidance.OBJECTIVES:
		assert(map.objective.visible and map.objective.text == Guidance.OBJECTIVES["tea" if step_id == "done" else step_id][locale],
			"Missing objective for " + step_id)


func _button(kind: String, id: String, locale: String) -> Button:
	var caption: String = str(Map.HOTSPOT_NAMES[id][locale]) if kind == "HS" else id
	for child in map.targets.get_children():
		if child is Button and not child.is_queued_for_deletion() and child.text == caption:
			return child
	return null


func _tap(hotspot_id: String, locale: String) -> void:
	var button := _button("HS", hotspot_id, locale)
	assert(button != null and not button.disabled, "No usable button for " + hotspot_id)
	button.pressed.emit()
	assert(map._moving, map.status.text)
	_settle()


func _settle() -> void:
	for _tick in range(10000):
		map._process(0.025)
		if not map._moving:
			return
	assert(false, "Movement did not settle")


func _travel(door: String, room: String) -> void:
	var from: String = map.host.room_state().roomId
	for item in map.host.source.contract.transitions:
		if item.doorId == door and item.sourceRoomId == from:
			map._request_door(str(item.id))
	assert(map._moving, map.status.text)
	_settle()
	assert(map.host.room_state().roomId == room)


func _travel_from_hall_to_bedroom() -> void:
	if map.host.room_state().roomId == "RM-ROOM-HALL":
		_travel(HALL_DOOR, "RM-ROOM-CORRIDOR")
	_travel(BEDROOM_DOOR, "RM-ROOM-BEDROOM")


func _enter_bedroom() -> void:
	if map.host.room_state().roomId != "RM-ROOM-BEDROOM":
		_travel_from_hall_to_bedroom()


func _win_level(step_id: String) -> void:
	assert(is_instance_valid(map.overlay) and map.overlay.step.id == step_id, "Expected board " + step_id)
	for _attempt in range(100):
		var game = map.overlay.match_game
		if game.state != "playing":
			break
		var hint: Dictionary = game.get_hint_move()
		assert(game.attempt_swap(hint.first, hint.second).valid)
	assert(map.overlay.match_game.state == "won", step_id + " was not won by following hints")
	map.overlay._complete_level()
	map._process(0.0)


func _read_scene(step_id: String) -> void:
	assert(is_instance_valid(map.overlay) and map.overlay.step.id == step_id, "Expected scene " + step_id)
	for _line in range(100):
		if map.overlay.step.id != step_id:
			break
		map.overlay._advance_vn()
	assert(map.overlay.step.id != step_id)
	assert(not map.overlay.technical_shell.visible, "QA shell leaked into the normal game")
	map._process(0.0)


func _close_notice(id: String, locale: String, action: String = "continue") -> void:
	assert(is_instance_valid(map.notice), "Missing card " + id)
	assert(map.notice.find_child("MapNoticeTitle", true, false).text == Guidance.NOTICES[id][locale][0])
	assert(not map._can_request(), "The card must block movement behind it")
	map.notice.find_child("MapNotice_" + action, true, false).pressed.emit()
	assert(not is_instance_valid(map.notice))


## The camera follows Evelyn and cannot be panned, so an off-screen button is
## as good as a missing one.
func _assert_targets_reachable() -> void:
	map._process(0.0)
	map.camera.force_update_scroll()
	await process_frame
	map._process(0.0)
	var to_screen: Transform2D = map.get_viewport().get_canvas_transform()
	var top: float = map._hud_top.get_global_rect().end.y
	var bottom: float = map._hud_bottom.get_global_rect().position.y
	var rects: Array[Rect2] = []
	for child in map.targets.get_children():
		if child is Button and not child.is_queued_for_deletion():
			var rect: Rect2 = to_screen * (child.get_transform() * Rect2(Vector2.ZERO, child.size))
			assert(rect.position.x >= 0.0 and rect.end.x <= float(root.size.x)
				and rect.position.y >= top and rect.end.y <= bottom,
				"Button outside the playable view: %s %s" % [child.text, rect])
			for other in rects:
				assert(not rect.intersects(other), "Map buttons overlap: " + child.text)
			rects.append(rect)
	assert(not rects.is_empty())
