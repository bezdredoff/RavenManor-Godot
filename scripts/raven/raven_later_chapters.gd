extends RefCounted
## Story order after chapter one. raven_slice_director.gd still owns the
## prologue and chapter one; this list begins where it reports "done".
##
## "scene": Evelyn walks to a person or a thing and the scene opens there.
## "match3": the level opens once she is in its room.
## "work": a repair or a find at a map point, saved as reducer events.
const Director = preload("res://scripts/raven/raven_slice_director.gd")
const Source = preload("res://scripts/raven/manor_navigation_source.gd")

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
	{"id": "library", "kind": "scene", "scene": "RM-BEAT-03-01", "hotspot": "RM-HS-LIBRARY-DOOR",
		"target": "library", "room": "RM-ROOM-HALL", "touch": {"kind": "door_tap", "ref": "RM-DOOR-HALL-ARCHIVE"}},
	{"id": "level5", "kind": "match3", "level": "RM-LVL-005", "room": "RM-ROOM-ARCHIVE"},
	{"id": "shelf", "kind": "work", "restoration": "RM-REST-004", "hotspot": "RM-HS-LIBRARY-SHELF",
		"room": "RM-ROOM-ARCHIVE"},
	{"id": "album", "kind": "scene", "scene": "RM-BEAT-03-02", "hotspot": "RM-HS-ALBUM",
		"target": "library_desk", "room": "RM-ROOM-ARCHIVE", "touch": {"kind": "object_tap", "ref": "PROP-FAMILY-ALBUM"}},
	{"id": "postcards", "kind": "work", "clue": "RM-CLUE-03-UNSENT-POSTCARDS", "hotspot": "RM-HS-POSTCARDS",
		"room": "RM-ROOM-ARCHIVE"},
	{"id": "lucas", "kind": "scene", "scene": "RM-BEAT-03-03", "hotspot": "RM-HS-LUCAS",
		"target": "library", "room": "RM-ROOM-ARCHIVE", "touch": {"kind": "npc_tap", "ref": "RM-CHAR-LUCAS"}},
	{"id": "drawer", "kind": "scene", "scene": "RM-BEAT-03-04", "hotspot": "RM-HS-LIBRARY-DRAWER",
		"target": "library_drawer", "room": "RM-ROOM-ARCHIVE", "touch": {"kind": "object_tap", "ref": "PROP-LIBRARY-DESK"}},
	{"id": "garden", "kind": "scene", "scene": "RM-BEAT-04-01", "hotspot": "RM-HS-GARDEN-ROWAN",
		"target": "garden_fence", "room": "RM-ROOM-GARDEN", "touch": {"kind": "npc_tap", "ref": "RM-CHAR-ROWAN"}},
	{"id": "level6", "kind": "match3", "level": "RM-LVL-006", "room": "RM-ROOM-GARDEN"},
	{"id": "glazier", "kind": "work", "restoration": "RM-REST-008", "hotspot": "RM-HS-CONSERVATORY-GLASS",
		"room": "RM-ROOM-GARDEN"},
	{"id": "conservatory", "kind": "scene", "scene": "RM-BEAT-04-02", "hotspot": "RM-HS-CONSERVATORY",
		"target": "conservatory", "room": "RM-ROOM-CONSERVATORY"},
	{"id": "box", "kind": "scene", "scene": "RM-BEAT-04-03", "hotspot": "RM-HS-CONSERVATORY-BENCH",
		"target": "conservatory_bench", "room": "RM-ROOM-CONSERVATORY",
		"touch": {"kind": "object_tap", "ref": "PROP-CONSERVATORY-BENCH"}},
	{"id": "child-map", "kind": "work", "clue": "RM-CLUE-04-CHILD-MAP", "hotspot": "RM-HS-CHILD-MAP",
		"room": "RM-ROOM-CONSERVATORY"},
	{"id": "evening", "kind": "scene", "scene": "RM-BEAT-04-04", "hotspot": "RM-HS-CONSERVATORY-EVENING",
		"target": "conservatory_evening", "room": "RM-ROOM-CONSERVATORY"},
	{"id": "storm", "kind": "scene", "scene": "RM-BEAT-05-01", "hotspot": "RM-HS-HALL-STORM",
		"target": "hall", "room": "RM-ROOM-HALL"},
	{"id": "level7", "kind": "match3", "level": "RM-LVL-007", "room": "RM-ROOM-HALL"},
	{"id": "wet-letters", "kind": "scene", "scene": "RM-BEAT-05-02", "hotspot": "RM-HS-LIBRARY-WINDOW",
		"target": "library_window", "room": "RM-ROOM-ARCHIVE",
		"touch": {"kind": "object_tap", "ref": "PROP-WET-DOCUMENTS"}},
	{"id": "level8", "kind": "match3", "level": "RM-LVL-008", "room": "RM-ROOM-ARCHIVE"},
	{"id": "old-letters", "kind": "work", "clue": "RM-CLUE-05-OLD-CORRESPONDENCE", "hotspot": "RM-HS-OLD-LETTERS",
		"room": "RM-ROOM-ARCHIVE"},
	{"id": "other-story", "kind": "scene", "scene": "RM-BEAT-05-03", "hotspot": "RM-HS-LIBRARY-NIGHT",
		"target": "library", "room": "RM-ROOM-ARCHIVE"},
	{"id": "storm-morning", "kind": "scene", "scene": "RM-BEAT-05-04", "hotspot": "RM-HS-HALL-MORNING",
		"target": "hall", "room": "RM-ROOM-HALL"},
	{"id": "window-frame", "kind": "work", "restoration": "RM-REST-005", "hotspot": "RM-HS-WINDOW-FRAME",
		"room": "RM-ROOM-ARCHIVE"},
	{"id": "papers", "kind": "scene", "scene": "RM-BEAT-06-01", "hotspot": "RM-HS-ESTATE-PAPERS",
		"target": "library_evening", "room": "RM-ROOM-ARCHIVE", "touch": {"kind": "npc_tap", "ref": "RM-CHAR-LUCAS"}},
	{"id": "level9", "kind": "match3", "level": "RM-LVL-009", "room": "RM-ROOM-ARCHIVE"},
	{"id": "archive", "kind": "work", "restoration": "RM-REST-006", "hotspot": "RM-HS-ARCHIVE-CABINET",
		"room": "RM-ROOM-ARCHIVE"},
	{"id": "house-keys", "kind": "scene", "scene": "RM-BEAT-06-02", "hotspot": "RM-HS-ESTATE-PLAN",
		"target": "hall", "room": "RM-ROOM-HALL", "touch": {"kind": "object_tap", "ref": "estate_plan"}},
	{"id": "restoration-plan", "kind": "work", "clue": "RM-CLUE-06-RESTORATION-PLAN", "hotspot": "RM-HS-RESTORATION-PLAN",
		"room": "RM-ROOM-HALL"},
	{"id": "diary", "kind": "scene", "scene": "RM-BEAT-06-03", "hotspot": "RM-HS-DIARY",
		"target": "bedroom_night", "room": "RM-ROOM-BEDROOM"},
	# The season is over before this one; the player may leave it unseen.
	{"id": "after-credits", "kind": "scene", "scene": "RM-BEAT-06-POST", "hotspot": "RM-HS-UNTOUCHED-CUP",
		"target": "library_evening", "room": "RM-ROOM-ARCHIVE"},
]
const END := {"id": "season-end", "kind": "done"}
## A step is finished when what it names is in the save.
const SAVED_IN := {"scene": "storyBeatsSeen", "level": "firstClearLevels",
	"restoration": "completedRestorations", "clue": "recordedClues"}
## The card of a finished chapter, by the step that follows its last one.
const CHAPTER_CARDS := {"tea": "chapter-complete", "library": "chapter-two-complete",
	"garden": "chapter-three-complete", "storm": "chapter-four-complete",
	"papers": "chapter-five-complete", "after-credits": "season-one-complete"}
## Dark hours on the map, by what begins and ends them.
const NIGHTS := [
	{"requires": "RM-BEAT-04-04", "until": "RM-BEAT-05-03", "kind": "storm"},
	{"requires": "RM-REST-005", "until": "RM-REST-006", "kind": "calm"},
	{"requires": "RM-CLUE-06-RESTORATION-PLAN", "until": "RM-BEAT-06-POST", "kind": "calm"},
]


## Empty until chapter one is finished.
static func next_step(state: Dictionary) -> Dictionary:
	if Director.next_step(state).get("kind", "") != "done":
		return {}
	for step: Dictionary in STEPS:
		for key: String in SAVED_IN:
			if step.has(key) and not state[SAVED_IN[key]].has(step[key]):
				return step
	return END


## {"chapter": 1..6, "done": n, "total": n} for the candles on the map and the
## cards. The prologue belongs to the first chapter.
static func chapter_progress(state: Dictionary) -> Dictionary:
	var current := Director.next_step(state)
	if str(current.get("kind", "")) != "done":
		var ids: Array = Director.STEPS.map(func(step: Dictionary) -> String: return step.id)
		return {"chapter": 1, "done": ids.find(current.id), "total": ids.size() - 1}
	var next := str(next_step(state).id)
	var result := {"chapter": 1, "done": 0, "total": 0}
	var found := false
	for step: Dictionary in STEPS:
		if CHAPTER_CARDS.has(step.id):
			if found or step.id == "after-credits":
				break
			result = {"chapter": int(result.chapter) + 1, "done": 0, "total": 0}
		found = found or step.id == next
		result.total += 1
		if not found:
			result.done += 1
	return result


## The same progress in lit candles. All burn only when nothing is left.
static func candles(state: Dictionary, total: int = 5) -> int:
	var progress := chapter_progress(state)
	return floori(float(progress.done) * total / maxf(1.0, progress.total))


## The clock of the house moves with the story, never with the player's own.
## Empty by day.
static func night(state: Dictionary) -> String:
	for hours: Dictionary in NIGHTS:
		if Source.present_in(hours, state):
			return hours.kind
	return ""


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
	match step_id:
		"electrician": return [
			{"type": "story_flag_set", "flagId": "service.electrician_available"},
			{"type": "restoration_purchase", "restorationId": "RM-REST-003"},
			{"type": "hotspot_state", "hotspotId": "RM-HS-KITCHEN-SAFETY", "state": "restored"}]
		"shelf": return [
			{"type": "story_flag_set", "flagId": "service.carpenter_available"},
			{"type": "restoration_purchase", "restorationId": "RM-REST-004"},
			{"type": "hotspot_state", "hotspotId": "RM-HS-LIBRARY-SHELF", "state": "restored"}]
		"postcards": return [
			{"type": "clue_recorded", "clueId": "RM-CLUE-03-UNSENT-POSTCARDS"}]
		"glazier": return [
			{"type": "story_flag_set", "flagId": "service.glazier_available"},
			{"type": "restoration_purchase", "restorationId": "RM-REST-008"},
			{"type": "hotspot_state", "hotspotId": "RM-HS-CONSERVATORY-GLASS", "state": "restored"}]
		"child-map": return [
			{"type": "clue_recorded", "clueId": "RM-CLUE-04-CHILD-MAP"}]
		"old-letters": return [
			{"type": "clue_recorded", "clueId": "RM-CLUE-05-OLD-CORRESPONDENCE"}]
		"window-frame": return [
			{"type": "restoration_purchase", "restorationId": "RM-REST-005"},
			{"type": "hotspot_state", "hotspotId": "RM-HS-WINDOW-FRAME", "state": "restored"}]
		"archive": return [
			{"type": "restoration_purchase", "restorationId": "RM-REST-006"},
			{"type": "hotspot_state", "hotspotId": "RM-HS-ARCHIVE-CABINET", "state": "restored"}]
		"restoration-plan": return [
			{"type": "clue_recorded", "clueId": "RM-CLUE-06-RESTORATION-PLAN"}]
	return []
