extends RefCounted
## The floor of the manor: finds the way to any place the player taps (RM-DEC-032).
## Data: data/raven/manor_free_floor.v1.json, one polygon a room for Evelyn's feet and
## the painted things she walks around. It only answers with points; the host
## walks them, and doors, rooms and the save stay with raven_gameplay_host.gd.
##
##   FreeFloor.room_at(point, "RM-ROOM-HALL")            which room was meant
##   FreeFloor.path("RM-ROOM-HALL", feet, point, state)  short steps to that place
const Source = preload("res://scripts/raven/manor_navigation_source.gd")
const DATA := preload("res://data/raven/manor_free_floor.v1.json")
## Evelyn can change her mind after each step.
const STEP := 8.0
## Half the room a waiting person takes on the floor. Evelyn may pass close by, or
## two people beside the hall table would shut the way to the front door.
const PERSON := Vector2(14, 7)
const NEAR := 2.0
## A separate piece of floor with fewer cells than this is not worth a walk.
const NOOK := 60

static var _grids := {}


static func _room(room_id: String) -> Dictionary:
	for room: Dictionary in DATA.data.rooms:
		if str(room.roomId) == room_id:
			return room
	return {}


static func _offset() -> Vector2:
	return Vector2(float(DATA.data.worldOffset[0]), float(DATA.data.worldOffset[1]))


static func _points(raw: Array, shift := Vector2.ZERO) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point: Array in raw:
		result.append(Vector2(float(point[0]), float(point[1])) + shift)
	return result


## The room whose floor lies under the point or close to it, "" for the woods and
## the closed wing. The room she is in wins where two are equally near.
static func room_at(world: Vector2, current: String = "") -> String:
	var point := world - _offset()
	var best := ""
	var nearest := float(DATA.data.reach)
	for room: Dictionary in DATA.data.rooms:
		var floor_area := _points(room.floorPx)
		var away := 0.0 if Geometry2D.is_point_in_polygon(point, floor_area) else _distance(point, floor_area)
		if str(room.roomId) == current:
			away -= NEAR
		if away < nearest:
			nearest = away
			best = str(room.roomId)
	return best


static func _distance(point: Vector2, polygon: PackedVector2Array) -> float:
	var result := INF
	for index in polygon.size():
		result = minf(result, point.distance_to(
			Geometry2D.get_closest_point_to_segment(point, polygon[index], polygon[(index + 1) % polygon.size()])))
	return result


## Steps from one place of a room to the reachable place nearest to the other,
## without the start. `exact` ends at the very point: a stop beside a thing may lie
## closer to it than the free floor does. Empty if there is no floor at all.
static func path(room_id: String, from: Vector2, to: Vector2, state: Dictionary, exact := false) -> PackedVector2Array:
	var grid := _grid(room_id, state)
	if grid == null:
		return PackedVector2Array()
	var start := _free_cell(grid, from)
	var goal := _free_cell(grid, to, not exact)
	if start == Vector2i.MAX or goal == Vector2i.MAX:
		return PackedVector2Array()
	var cells := grid.get_id_path(start, goal, true)
	var corners := PackedVector2Array([from])
	var line := PackedVector2Array()
	for cell in cells:
		line.append(grid.get_point_position(cell))
	if line.is_empty():
		return PackedVector2Array()
	# Feet and tap themselves, where they are on free floor, not the middle of a cell.
	if _is_free(grid, from):
		line[0] = from
	if exact or (cells[-1] == goal and _is_free(grid, to) and not _is_passage(to)):
		line.append(to)
	corners.append_array(_straighten(grid, line))
	return _steps(corners)


static func _grid(room_id: String, state: Dictionary) -> AStarGrid2D:
	var room := _room(room_id)
	if room.is_empty():
		return null
	var things: Array[Rect2] = []
	var people: Array[Rect2] = []
	for prop: Dictionary in Source.story_props():
		if str(prop.id) in DATA.data.blockingProps and str(prop.roomId) == room_id and Source.present_in(prop, state):
			things.append(_rect(prop.worldRect))
	for person: Dictionary in Source.people():
		if str(person.roomId) == room_id and Source.present_in(person, state):
			people.append(Rect2(Vector2(float(person.position[0]), float(person.position[1])) - PERSON, PERSON * 2.0))
	var key := room_id + str(things) + str(people)
	if not _grids.has(key):
		if _grids.size() > 16:
			_grids.clear()
		_grids[key] = _build(room, things, people)
	return _grids[key]


static func _rect(raw: Array) -> Rect2:
	return Rect2(float(raw[0]), float(raw[1]), float(raw[2]), float(raw[3]))


static func _build(room: Dictionary, things: Array[Rect2], people: Array[Rect2]) -> AStarGrid2D:
	var step := float(DATA.data.gridStep)
	var side := float(DATA.data.clearance.side)
	var below := float(DATA.data.clearance.below)
	var floor_area := _points(room.floorPx, _offset())
	var obstacles: Array[PackedVector2Array] = []
	for obstacle: Dictionary in room.obstacles:
		obstacles.append(_points(obstacle.pointsPx, _offset()))
	for thing in things:
		obstacles.append(PackedVector2Array([thing.position, Vector2(thing.end.x, thing.position.y), thing.end, Vector2(thing.position.x, thing.end.y)]))
	var area := Rect2(floor_area[0], Vector2.ZERO)
	for point in floor_area:
		area = area.expand(point)
	var grid := AStarGrid2D.new()
	grid.cell_size = Vector2.ONE * step
	grid.offset = area.position
	grid.region = Rect2i(Vector2i.ZERO, Vector2i((area.size / step).ceil()) + Vector2i.ONE)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var at := grid.get_point_position(Vector2i(x, y))
			var free := Geometry2D.is_point_in_polygon(at, floor_area) \
				and not people.any(func(rect: Rect2) -> bool: return rect.has_point(at))
			for obstacle in obstacles:
				if not free:
					break
				for shift: Vector2 in [Vector2.ZERO, Vector2(side, 0), Vector2(-side, 0), Vector2(0, -below)]:
					if Geometry2D.is_point_in_polygon(at + shift, obstacle):
						free = false
						break
			grid.set_point_solid(Vector2i(x, y), not free)
	_drop_nooks(grid)
	return grid


## A nook behind the furniture is floor, but nobody can walk there. The widest part
## always stays: a thing may lie across a small room.
static func _drop_nooks(grid: AStarGrid2D) -> void:
	var parts: Array[Array] = []
	var seen := {}
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var first := Vector2i(x, y)
			if seen.has(first) or grid.is_point_solid(first):
				continue
			seen[first] = true
			var part: Array[Vector2i] = [first]
			var at := 0
			while at < part.size():
				for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var next := part[at] + side
					if grid.is_in_boundsv(next) and not seen.has(next) and not grid.is_point_solid(next):
						seen[next] = true
						part.append(next)
				at += 1
			parts.append(part)
	parts.sort_custom(func(one: Array, other: Array) -> bool: return one.size() > other.size())
	for part in parts.slice(1):
		if part.size() < NOOK:
			for cell: Vector2i in part:
				grid.set_point_solid(cell)


static func _cell(grid: AStarGrid2D, at: Vector2) -> Vector2i:
	return Vector2i(((at - grid.offset) / grid.cell_size).round())


static func _is_free(grid: AStarGrid2D, at: Vector2) -> bool:
	var cell := _cell(grid, at)
	return grid.is_in_boundsv(cell) and not grid.is_point_solid(cell)


static func _is_passage(at: Vector2) -> bool:
	return DATA.data.passages.any(func(raw: Array) -> bool: return _rect(raw).has_point(at - _offset()))


static func _free_cell(grid: AStarGrid2D, at: Vector2, to_stay := false) -> Vector2i:
	if _is_free(grid, at) and not (to_stay and _is_passage(at)):
		return _cell(grid, at)
	var best := Vector2i.MAX
	var nearest := INF
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var cell := Vector2i(x, y)
			var away := grid.get_point_position(cell).distance_squared_to(at)
			if away < nearest and not grid.is_point_solid(cell) \
					and not (to_stay and _is_passage(grid.get_point_position(cell))):
				nearest = away
				best = cell
	return best


## Drops the corners of the grid that a straight walk can do without.
static func _straighten(grid: AStarGrid2D, line: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array([line[0]])
	var at := 0
	while at < line.size() - 1:
		var next := line.size() - 1
		while next > at + 1 and not _clear(grid, line[at], line[next]):
			next -= 1
		result.append(line[next])
		at = next
	return result


static func _clear(grid: AStarGrid2D, from: Vector2, to: Vector2) -> bool:
	var count := ceili(from.distance_to(to) / 3.0)
	for index in count + 1:
		if not _is_free(grid, from.lerp(to, float(index) / maxf(1.0, count))):
			return false
	return true


static func _steps(corners: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	var at := corners[0]
	for number in range(1, corners.size()):
		var corner := corners[number]
		if at.distance_to(corner) < (NEAR if number < corners.size() - 1 else 0.25):
			continue
		var count := ceili(at.distance_to(corner) / STEP)
		for index in range(1, count + 1):
			result.append(at.lerp(corner, float(index) / count))
		at = corner
	return result
