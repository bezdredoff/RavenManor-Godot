extends "res://tests/raven/chapter_four_map_flow_smoke.gd"
## GAME-UI-05: a tap on the floor sends Evelyn there, around the furniture and
## through open doors. A closed room stays closed and the save keeps a safe place.
const FreeFloor = preload("res://scripts/raven/raven_free_floor.gd")


func _run() -> void:
	root.size = Vector2i(390, 844)
	root.content_scale_size = root.size
	for step: String in ["bedroom", "conservatory"]:
		storage = Memory.new()
		_seed_until(step)
		await _reopen("ru")
		if is_instance_valid(map.overlay):
			map._dismiss_presentation()
		await _walk_everywhere(step)
	for step: Dictionary in Later.STEPS:
		storage = Memory.new()
		_seed_until(str(step.id))
		_check_floor(str(step.id), _saved())
	map.queue_free()
	await process_frame
	print("Raven free walking smoke passed")
	quit()


func _walk_everywhere(step: String) -> void:
	var opened := 0
	var actor: Node2D = map.host.navigation.actor
	var room: String = map._room_id
	var floor_area := _floor(room)
	# The far corners of the room, one after another; the second is chosen on the way.
	var low := floor_area[0]
	var high := floor_area[0]
	for point in floor_area:
		low = low.min(point)
		high = high.max(point)
	map._walk_to(low.lerp(high, 0.75))
	assert(map._moving, "A tap on the floor must start a walk")
	for frame in 20:
		map._process(1.0 / 30.0)
	var goal := FreeFloor.path(room, actor.position, low.lerp(high, 0.3), map.host.state)[-1]
	map._walk_to(goal)
	await _finish()
	assert(actor.position.distance_to(goal) < 7.0, "%s instead of %s" % [actor.position, goal])
	assert(map._room_id == room)
	# From a free place, by a real tap, to every open room.
	for other: Dictionary in FreeFloor.DATA.data.rooms:
		var id := str(other.roomId)
		var open: bool = not map._route_through_doors(map._room_id, id).is_empty()
		var before: String = map._room_id
		if id == before:
			continue
		var area := _floor(id)
		var middle := Vector2.ZERO
		for point in area:
			middle += point / area.size()
		map._walk_to(middle)
		assert(map._moving == open, "%s open: %s" % [id, open])
		await _finish()
		if is_instance_valid(map.overlay):
			map._dismiss_presentation()
		assert(map._room_id == (id if open else before))
		opened += int(open)
	# A tap through the viewport and not only the function behind it.
	await process_frame
	await process_frame
	var from := actor.position
	var screen: Vector2 = map.get_canvas_transform() * FreeFloor.path(map._room_id, from, from + Vector2(0, 40), map.host.state)[-1]
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = screen
		click.global_position = screen
		root.push_input(click, true)
	assert(map._moving, "A tap on the picture must reach the floor: %s %s" % [screen, root.gui_get_hovered_control()])
	await _finish()
	assert(actor.position.distance_to(from) > 8.0)
	assert(not str(_saved()).contains("FREE-"), "A free place must never reach the save")
	# Door leaves would hide her in a doorway, so she stops beside it.
	var hall_door := Vector2(958, 588)
	assert(FreeFloor._is_passage(hall_door))
	assert(not FreeFloor._is_passage(FreeFloor.path("RM-ROOM-HALL", Vector2(952, 888), hall_door, map.host.state)[-1]))
	_check_doors()
	if step == "conservatory":
		await _check_garden_gate(actor)
	assert(opened >= (6 if step == "conservatory" else 1), "%s: %d rooms" % [step, opened])


## Before a door she covers it, behind it the leaf covers her, and no leaf shuts
## through her. No tap leaves her standing in a doorway.
func _check_doors() -> void:
	for door in map._doors.get_children():
		var foot: Vector2 = door.center()
		door.stand_with(foot + Vector2(0, 40))
		assert(door.z_index < map._walker.z_index, "%s shows through her" % door.name)
		door.stand_with(foot - Vector2(0, 40))
		assert(door.z_index > map._walker.z_index, "She shows through %s" % door.name)
		assert(door.is_in_doorway(foot) and not door.is_in_doorway(foot + Vector2(0, 60)))
		for room: Dictionary in FreeFloor.DATA.data.rooms:
			var way := FreeFloor.path(str(room.roomId), foot, foot, map.host.state)
			assert(way.is_empty() or not door.is_in_doorway(way[-1]), "%s: she would stop in %s" % [room.roomId, door.name])


## The garden keeps its safe place by the house. Coming from the conservatory she
## goes straight on, and Continue still starts from that safe place.
func _check_garden_gate(actor: Node2D) -> void:
	map._walk_to(Vector2(1458, 273))
	await _finish()
	assert(map._room_id == CONSERVATORY)
	map._walk_to(Vector2(1318, 268))
	var least := INF
	for frame in 6000:
		if not map._moving and map._legs.is_empty():
			break
		map._process(1.0 / 30.0)
		least = minf(least, actor.position.x)
	assert(map._room_id == GARDEN and least > 1290.0, "A detour through the garden: %s" % least)
	assert(_saved().lastRoomId == GARDEN and _saved().lastSafeAnchorId == "RM-NAV-GARDEN-CENTER", str(_saved().lastSafeAnchorId))


func _finish() -> void:
	for frame in 6000:
		if not map._moving and map._legs.is_empty():
			return
		map._process(1.0 / 30.0)
	assert(false, "The walk never ended")


func _floor(room_id: String) -> PackedVector2Array:
	return FreeFloor._points(FreeFloor._room(room_id).floorPx, FreeFloor._offset())


## In every step of the story each stop of each open room can be reached, and the way
## leaves the free floor only for the last bit, where a stop touches its thing.
func _check_floor(step: String, state: Dictionary) -> void:
	for room: Dictionary in FreeFloor.DATA.data.rooms:
		var id := str(room.roomId)
		if not _is_open(id, state):
			continue
		var grid := FreeFloor._grid(id, state)
		var stops: Array[Vector2] = []
		for item: Dictionary in map.host.navigation.controller._room_data[id].anchors:
			if str(item.kind) != "waypoint":
				stops.append(Vector2(float(item.position[0]), float(item.position[1])))
		assert(not stops.is_empty(), id)
		for stop in stops.slice(1):
			var way := FreeFloor.path(id, stops[0], stop, state, true)
			assert(way[-1].distance_to(stop) < 0.3, "%s, %s: no way to %s" % [step, id, stop])
			var last := stops[0]
			var outside := 0
			for at in way:
				assert(last.distance_to(at) <= FreeFloor.STEP + 0.01)
				last = at
				outside += int(not FreeFloor._is_free(grid, at))
			assert(outside <= 9, "%s, %s to %s: %d steps off the floor" % [step, id, stop, outside])


func _is_open(room_id: String, state: Dictionary) -> bool:
	return room_id == "RM-ROOM-HALL" or map.host.source.contract.transitions.any(func(door: Dictionary) -> bool:
		return str(door.destinationRoomId) == room_id and state.unlockedDoors.has(str(door.doorId)))
