extends SceneTree
## Walks the whole manor map the way a player does: every thing that can be
## looked at, every door in both directions, a changed goal, a longer walk and a
## drag. Progress must come only from the story, never from looking around.
const Source = preload("res://scripts/raven/manor_navigation_source.gd")
const Map = preload("res://scripts/raven/raven_player_map.gd")
const Host = preload("res://scripts/raven/raven_gameplay_host.gd")
const Memory = preload("res://tests/support/memory_storage.gd")
const Store = preload("res://scripts/raven/raven_campaign_store.gd")
const Snapshot = preload("res://scripts/raven/raven_snapshot.gd")
const Reducer = preload("res://scripts/raven/raven_reducer.gd")
const Director = preload("res://scripts/raven/raven_slice_director.gd")
const Later = preload("res://scripts/raven/raven_later_chapters.gd")
const BEATS := {"letter": "RM-BEAT-00-01", "road": "RM-BEAT-00-02", "gates": "RM-BEAT-00-03",
	"arrival": "RM-BEAT-01-01", "bedroom": "RM-BEAT-01-02", "trace": "RM-BEAT-01-03",
	"night": "RM-BEAT-01-04", "complete": "RM-BEAT-01-05"}
const BATH_DOOR := "RM-DOOR-CORRIDOR-BATHROOM"
const KITCHEN_DOOR := "RM-DOOR-HALL-KITCHEN-EAST"
const PROGRESS := ["firstClearLevels", "completedRestorations", "storyBeatsSeen", "storyFlags", "recordedClues", "workPoints"]


var map: Node2D
var storage: RefCounted = Memory.new()
var serial := 0
var looked := {}


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.size = Vector2i(390, 844)
	root.get_node("RavenAudio").preferences.set_locale("ru")
	_check_copy()
	_check_story_doors()
	await _check_start_of_chapter()
	await _check_longer_walk()
	await _check_rooms()
	assert(looked.size() == Source.inspections().size(), "Never reached: %s" % [Source.inspections().filter(
		func(item: Dictionary) -> bool: return not looked.has(item.id)).map(func(item: Dictionary) -> String: return item.id)])
	map.queue_free()
	print("Raven living manor map smoke passed")
	quit()


func _check_copy() -> void:
	for item: Dictionary in Source.inspections():
		for locale in ["ru", "be", "en"]:
			assert(not str(item.title.get(locale, "")).is_empty() and not str(item.text.get(locale, "")).is_empty(), item.id)
			assert("RM-" not in item.title[locale] + item.text[locale])
	for prop: Dictionary in Source.story_props():
		for key in ["texture", "closedTexture", "openTexture"]:
			assert(not prop.has(key) or ResourceLoader.exists(prop[key]), prop.id)


## Older saves have no such doors. They follow from progress and are not granted by a save.
func _check_story_doors() -> void:
	var catalog: Dictionary = load("res://data/raven/foundation_catalog.json").data
	var early := _at("restore2")
	early.unlockedDoors.append_array([BATH_DOOR, KITCHEN_DOOR])
	early = Snapshot.normalize(early, catalog)
	assert(not early.unlockedDoors.has(BATH_DOOR) and not early.unlockedDoors.has(KITCHEN_DOOR))
	var late := _at("done")
	late.unlockedDoors.erase(BATH_DOOR)
	late.unlockedDoors.erase(KITCHEN_DOOR)
	late = Snapshot.normalize(late, catalog)
	assert(late.unlockedDoors.has(BATH_DOOR) and late.unlockedDoors.has(KITCHEN_DOOR))


func _check_start_of_chapter() -> void:
	await _open("access")
	assert(_has_prop("PROP-DOOR-CRATES") and _has_prop("PROP-BED-COVER") and _has_prop("PROP-BATH-LEAK"))
	assert(not map.host.request_transition(_transition(KITCHEN_DOOR)).ok, "The kitchen is shut in the first chapter")
	_look_at_everything()
	# A drag looks around, does not press what is under the hand and ends with a walk.
	var focus: Vector2 = map._camera_focus()
	var look: Button = map._looks.get_node("LOOK-FLOWERS")
	_mouse(Vector2(200, 400), true)
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(120, 460)
	motion.relative = Vector2(-80, 60)
	map._input(motion)
	assert(map._camera_focus().x > focus.x and map._dragging)
	look.pressed.emit()
	assert(not map._moving, "A drag must not press a button")
	_mouse(Vector2(120, 460), false)
	await process_frame
	assert(not map._dragging)
	# The goal can change on the way: the first card never opens.
	look.pressed.emit()
	assert(map._moving and map._pan == Vector2.ZERO)
	for _tick in 6:
		map._process(0.025)
	map._request_door(_transition("RM-DOOR-HALL-CORRIDOR"))
	_settle()
	assert(map.host.room_state().roomId == "RM-ROOM-CORRIDOR" and not is_instance_valid(map.notice))
	_look_at_everything()
	var door = map._doors.get_children().filter(func(item) -> bool: return item.door_id() == "RM-DOOR-HALL-CORRIDOR")[0]
	map._request_door(_transition("RM-DOOR-HALL-CORRIDOR"))
	var widest := 0.0
	for _tick in 4000:
		map._process(0.025)
		door._process(0.025)
		widest = maxf(widest, door.openness)
		if not map._moving:
			break
	assert(is_equal_approx(widest, 1.0), "The leaf must be fully open when Evelyn passes")
	map._process(0.0)
	door._process(1.0)
	assert(is_zero_approx(door.openness), "The leaf shuts behind her")


func _check_longer_walk() -> void:
	await _open("restore1")
	assert(map.host.room_state().roomId == "RM-ROOM-HALL" and map._go_button.visible)
	assert(not _has_prop("PROP-DOOR-CRATES") and not _has_prop("PROP-BEDROOM-BOXES") and _has_prop("PROP-BED-COVER"))
	map._go_to_objective()
	_settle()
	assert(map.host.state.completedRestorations == ["RM-REST-001"], "One tap leads through both doors to the work")
	assert(not _has_prop("PROP-BED-COVER"))
	await _open("restore1")
	map._go_to_objective()
	for _tick in 6:
		map._process(0.025)
	map._cancel()
	_settle()
	assert(map.host.room_state().roomId == "RM-ROOM-HALL" and map._legs.is_empty(), "Stop ends the whole walk")


func _check_rooms() -> void:
	await _open("access")
	map._go_to_objective()
	_settle()
	# Things under dust sheets are seen before the bedroom is restored.
	await _open("level1")
	_cross("RM-DOOR-HALL-CORRIDOR")
	_cross("RM-DOOR-CORRIDOR-BEDROOM")
	map._dismiss_presentation()
	_look_at_everything()
	await _open("done")
	assert(map._go_button.visible, "Chapter two waits in the hall")
	_look_at_everything()
	for door_id in [KITCHEN_DOOR, KITCHEN_DOOR, "RM-DOOR-HALL-CORRIDOR", BATH_DOOR]:
		_cross(door_id)
		_look_at_everything()
	# The new rooms are safe places to continue from.
	await _reopen()
	assert(map.host.room_state().roomId == "RM-ROOM-BATHROOM")
	_cross(BATH_DOOR)
	_cross("RM-DOOR-CORRIDOR-BEDROOM")
	_look_at_everything()
	await _open("garden")
	_cross("RM-DOOR-HALL-CORRIDOR")
	_cross("RM-DOOR-CORRIDOR-GARDEN")
	_look_at_everything()
	await _open("other-story")
	_cross("RM-DOOR-HALL-ARCHIVE")
	_look_at_everything()
	await _open("season-end")
	assert(not map._go_button.visible)
	_cross(KITCHEN_DOOR)
	_look_at_everything()
	_cross(KITCHEN_DOOR)
	_cross("RM-DOOR-HALL-ARCHIVE")
	_look_at_everything()
	_cross("RM-DOOR-HALL-ARCHIVE")
	_cross("RM-DOOR-HALL-CORRIDOR")
	for door: String in ["RM-DOOR-CORRIDOR-GARDEN", "RM-DOOR-GARDEN-CONSERVATORY"]:
		_cross(door)
		_look_at_everything()


func _look_at_everything() -> void:
	for item: Dictionary in Source.inspections():
		if item.roomId != map._room_id or not Source.present_in(item, map.host.state):
			continue
		var button: Button = map._looks.get_node(str(item.id))
		assert(button.size.x >= 44.0 and button.size.y >= 44.0)
		var before := _progress()
		button.pressed.emit()
		_settle()
		assert(is_instance_valid(map.notice), "No card for " + item.id)
		assert(map.notice.find_child("MapNoticeTitle", true, false).text == item.title.ru)
		map.notice.find_child("MapNotice_close", true, false).pressed.emit()
		assert(not is_instance_valid(map.notice) and _progress() == before, "Looking must not change progress")
		looked[item.id] = true
		if item.has("standAt"):
			var place := Vector2(float(item.standAt[0]), float(item.standAt[1]))
			assert(map.host.navigation.actor.position.distance_to(place) < 8.0, "She must stand by " + item.id)
			button.pressed.emit()
			_settle()
			assert(is_instance_valid(map.notice), "A second look opens the card at once: " + item.id)
			map.notice.find_child("MapNotice_close", true, false).pressed.emit()


func _progress() -> Array:
	return PROGRESS.map(func(key: String) -> Variant: return map.host.state[key])


func _has_prop(id: String) -> bool:
	return map._props.get_node_or_null(id) != null


func _transition(door_id: String) -> String:
	for item: Dictionary in map.host.source.contract.transitions:
		if item.doorId == door_id and item.sourceRoomId == map.host.room_state().roomId:
			return item.id
	assert(false, "No way through " + door_id)
	return ""


func _cross(door_id: String) -> void:
	var from: String = map.host.room_state().roomId
	map._request_door(_transition(door_id))
	_settle()
	assert(map.host.room_state().roomId != from)


func _settle() -> void:
	for _tick in 10000:
		map._process(0.025)
		if not map._moving:
			return
	assert(false, "Movement did not settle")


func _mouse(at: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = pressed
	map._input(event)


func _at(step_id: String) -> Dictionary:
	var state := Snapshot.fresh()
	while true:
		var step: Dictionary = Director.next_step(state)
		if step.id == step_id:
			break
		if step.kind == "done":
			step = Later.next_step(state)
			if step.id == step_id:
				break
		var events: Array = Director.events_for(step.id) + Later.events_for(step.id)
		if step.kind in ["vn", "scene"]:
			events = [{"type": "story_beat_seen", "storyBeatId": step.scene if step.kind == "scene" else BEATS[step.id]}]
		elif step.kind == "match3":
			events = [{"type": "level_won", "levelId": step.level}]
		for event: Dictionary in events:
			serial += 1
			var result: Dictionary = Reducer.apply(state, event.merged({"eventId": "live-%d" % serial}))
			assert(result.ok)
			state = result.state
	return state


func _open(step_id: String) -> void:
	assert(Store.new(storage).save_campaign(_at(step_id)))
	await _reopen()


func _reopen() -> void:
	if is_instance_valid(map):
		map.queue_free()
		await process_frame
	map = Map.new()
	map.host = Host.new(storage)
	root.add_child(map)
	map.set_process(false)
	await process_frame
	assert(map._ready_for_input, map.status.text)
