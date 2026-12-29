extends RefCounted
## Story order after chapter one. raven_slice_director.gd still owns the
## prologue and chapter one; this list begins where it reports "done".
##
## "scene": Evelyn walks to a person or a thing and the scene opens there.
## "match3": the level opens once she is in its room.
## "work": a specialist or a repair at a map point, saved as reducer events.
const Director = preload("res://scripts/raven/raven_slice_director.gd")

const STEPS := [
	{"id": "tea", "kind": "scene", "scene": "RM-BEAT-02-01", "hotspot": "RM-HS-TEA-TABLE",
		"target": "hall_chair_table", "room": "RM-ROOM-HALL"},
	{"id": "rowan", "kind": "scene", "scene": "RM-BEAT-02-02", "hotspot": "RM-HS-ROWAN",
		"target": "entry", "room": "RM-ROOM-HALL", "touch": {"kind": "npc_tap", "ref": "RM-CHAR-ROWAN"}},
	{"id": "level4", "kind": "match3", "level": "RM-LVL-004", "room": "RM-ROOM-KITCHEN"},
	{"id": "ledger", "kind": "scene", "scene": "RM-BEAT-02-03", "hotspot": "RM-HS-LEDGER",
		"target": "kitchen_table", "room": "RM-ROOM-KITCHEN", "touch": {"kind": "object_tap", "ref": "PROP-HOUSEHOLD-LEDGER"}},
	{"id": "electrician", "kind": "work", "restoration": "RM-REST-003", "hotspot": "RM-HS-KITCHEN-SAFETY",
		"room": "RM-ROOM-KITCHEN"},
	{"id": "lunch", "kind": "scene", "scene": "RM-BEAT-02-04", "hotspot": "RM-HS-KITCHEN-MEAL",
		"target": "kitchen", "room": "RM-ROOM-KITCHEN"},
]
const END := {"id": "chapter-two-end", "kind": "done"}
const FIELDS := {"scene": ["scene", "storyBeatsSeen"], "match3": ["level", "firstClearLevels"],
	"work": ["restoration", "completedRestorations"]}


## Empty until chapter one is finished.
static func next_step(state: Dictionary) -> Dictionary:
	if Director.next_step(state).get("kind", "") != "done":
		return {}
	for step: Dictionary in STEPS:
		var field: Array = FIELDS[step.kind]
		if not state[field[1]].has(step[field[0]]):
			return step
	return END


static func scene_at(hotspot_id: String) -> Dictionary:
	for step: Dictionary in STEPS:
		if step.kind == "scene" and step.hotspot == hotspot_id:
			return step
	return {}


## What the player does next, for a map that knows which room Evelyn is in. A
## level waits until she has walked to its room.
static func activity(state: Dictionary, room_id: String) -> Dictionary:
	var step := next_step(state)
	if step.get("kind", "") == "match3" and step.room != room_id:
		return {"id": "travel-" + str(step.id), "kind": "map", "room": step.room}
	return step


static func events_for(step_id: String) -> Array[Dictionary]:
	if step_id == "electrician":
		return [
			{"type": "story_flag_set", "flagId": "service.electrician_available"},
			{"type": "restoration_purchase", "restorationId": "RM-REST-003"},
			{"type": "hotspot_state", "hotspotId": "RM-HS-KITCHEN-SAFETY", "state": "restored"}]
	return []
