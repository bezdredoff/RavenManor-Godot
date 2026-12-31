extends Node2D
## GAME-LOOP-01 G2: one gameplay/save orchestration boundary over the existing
## map transition harness, Raven reducer/store and VN/Match-3 vertical slice.
## No authored geometry, new mover or second save.
##
## A QA session REQUIRES an injected isolated storage adapter. Its room/anchor
## checkpoints are never written to production user:// storage. The canonical
## navigation source stays fail-closed until real HC/CB approval.

const Source = preload("res://scripts/raven/manor_navigation_source.gd")
const MapHarness = preload("res://scripts/raven/manor_gameplay_integration_harness.gd")
const Bridge = preload("res://scripts/raven/raven_hotspot_gameplay_bridge.gd")
const Store = preload("res://scripts/raven/raven_campaign_store.gd")
const Director = preload("res://scripts/raven/raven_slice_director.gd")
const Later = preload("res://scripts/raven/raven_later_chapters.gd")
const Reducer = preload("res://scripts/raven/raven_reducer.gd")
const Ids = preload("res://scripts/raven/raven_ids.gd")
const Dispatch = preload("res://scripts/raven/raven_vn_runtime_dispatch.gd")
const FreeFloor = preload("res://scripts/raven/raven_free_floor.gd")
const Slice = preload("res://scenes/raven/vertical_slice.tscn")
## Steps out of a doorway into a room whose safe place is far from this door.
const ENTRY_STEPS := 6

signal room_changed(room: Dictionary)
signal story_action_ready(result: Dictionary)
signal save_refused(reason: String)

const FOOT_TOLERANCE := 0.25
const MAX_SEGMENTS_PER_FRAME := 64

var store: RefCounted
var state: Dictionary = {}
var source: Dictionary = {}
var navigation
var last_error := ""

var _isolated_qa_storage := false
var _request: Dictionary = {}
var _story_bindings: Dictionary = {}
var _transition_doors: Dictionary = {}
var _pending_story := ""
var _pending_map_hotspot := ""
var _pending_transition := ""
var _presentation_step := ""
var _pending_safe_entry := ""
var _pending_runtime := ""
var _runtime_scene: Dictionary = {}
var _runtime_scene_from_cursor := false
var _presentation: Control
var _paused := false
var _held := false
## The save was already read in this drawn frame.
var _state_is_fresh := false


func _init(storage_adapter: RefCounted = null, isolated_qa_storage: bool = false) -> void:
	store = Store.new(storage_adapter)
	_isolated_qa_storage = isolated_qa_storage and storage_adapter != null


## The host does NOT accept externally supplied source results. Always resolve
## the canonical source; arbitrary "PRODUCTION_APPROVED" fixture dictionaries
## may only be validated in isolated Source tests, never injected here.
func configure(request: Dictionary) -> Dictionary:
	if navigation != null:
		return _error("already-configured")
	if str(request.get("mode", "")) == Source.MODE_PRODUCTION and request.has("worldPlan"):
		return _error("injected-production-plan-forbidden")
	if str(request.get("mode", "")) == Source.MODE_QA and not _isolated_qa_storage:
		return _error("qa-requires-isolated-storage")
	var loaded: Dictionary = _load_state()
	if not loaded.get("ok", false):
		return loaded
	var resolved: Dictionary = Source.resolve(request.merged({"snapshot": state.duplicate(true)}, true))
	if not bool(resolved.get("ok", false)) or not bool(resolved.get("movementEnabled", false)):
		return _error(str(resolved.get("status", "unavailable_navigation")) + ":" + str(resolved.get("reason", "")))
	if str(request.get("mode", "")) == Source.MODE_PRODUCTION and (resolved.get("draftOnly", true) or
			str(resolved.get("approval", "")) != Source.PRODUCTION_APPROVAL):
		return _error("production-approval-missing")
	if str(request.get("mode", "")) == Source.MODE_QA and (not resolved.get("draftOnly", false) or
			str(resolved.get("approval", "")) != "TEST_ONLY"):
		return _error("qa-source-not-test-only")
	var binding_error := _validate_bindings(request, resolved)
	if not binding_error.is_empty():
		return _error(binding_error)
	if str(request.get("mode", "")) == Source.MODE_QA:
		# A fresh QA resolution intentionally ignores *production* saves. Only
		# this explicitly isolated adapter may restore its own TEST_ONLY anchors.
		var safe: Dictionary = Source.resolve_snapshot_start(resolved, state)
		if not bool(safe.get("ok", false)):
			return _error("qa-safe-start-unavailable")
		resolved.initialRoomId = str(safe.roomId)
		resolved.initialAnchorId = str(safe.anchorId)
		resolved.savedPositionApplied = bool(safe.savedPositionApplied)
	_request = request.duplicate(true)
	source = resolved
	navigation = MapHarness.new()
	add_child(navigation)
	if not navigation.configure(source, state):
		var reason := str(navigation.error_text)
		navigation.queue_free()
		navigation = null
		source = {}
		return _error("map-harness:" + reason)
	_story_bindings = request.get("qaStoryHotspots", {}).duplicate(true) if source.draftOnly else {}
	_transition_doors = request.get("qaTransitionDoors", {}).duplicate(true) if source.draftOnly else {}
	_pending_story = ""
	_pending_map_hotspot = ""
	_pending_transition = ""
	_presentation_step = ""
	_pending_safe_entry = ""
	_paused = false
	_held = false
	# Continue only resumes a canonical approved runtime VN at its persisted
	# physically safe hotspot, never because the legacy chapter merely ended.
	_runtime_scene = {}
	_runtime_scene_from_cursor = false
	_pending_runtime = ""
	if not source.draftOnly and Director.next_step(state).get("kind", "") == "done":
		_runtime_scene = Dispatch.resume_scene_from_saved_cursor(state, str(request.get("locale", "ru")))
		_runtime_scene_from_cursor = not _runtime_scene.is_empty()
	last_error = ""
	return {"ok": true, "status": "ready", "approval": source.approval,
		"draftOnly": source.draftOnly, "roomId": navigation.controller.room_id(),
		"anchorId": navigation.controller.confirmed_anchor(), "activity": current_activity()}


func _validate_bindings(request: Dictionary, resolved: Dictionary) -> String:
	if request.get("qaStoryHotspots", {}) is not Dictionary or request.get("qaTransitionDoors", {}) is not Dictionary:
		return "invalid-qa-bindings"
	if not bool(resolved.get("draftOnly", true)):
		if not request.get("qaStoryHotspots", {}).is_empty() or not request.get("qaTransitionDoors", {}).is_empty():
			return "qa-bindings-forbidden-in-production"
		return ""
	var hotspots: Dictionary = {}
	var transitions: Dictionary = {}
	for room in resolved.contract.get("rooms", []):
		for anchor in room.get("graph", {}).get("anchors", []):
			var id := str(anchor.get("hotspotId", ""))
			if not id.is_empty():
				hotspots[id] = true
	for descriptor in resolved.contract.get("transitions", []):
		transitions[str(descriptor.get("id", ""))] = true
	for id in request.get("qaStoryHotspots", {}):
		var map_id := str(request.qaStoryHotspots[id])
		if not Bridge.HOTSPOT_STEPS.has(id) or not hotspots.has(map_id):
			return "unknown-story-hotspot-binding:" + str(id)
	for id in request.get("qaTransitionDoors", {}):
		var door_id := str(request.qaTransitionDoors[id])
		if not transitions.has(id) or not Ids.is_known("doors", door_id):
			return "unknown-transition-door-binding:" + str(id)
	return ""


func current_activity() -> Dictionary:
	if state.is_empty():
		return {}
	var activity: Dictionary = Director.next_step(state)
	if not _runtime_scene.is_empty() and not state.storyBeatsSeen.has(_runtime_scene.beatId):
		return {"id": "production-" + str(_runtime_scene.beatId), "kind": "vn_production", "config": _runtime_scene.duplicate(true)}
	if not bool(source.get("draftOnly", true)) and activity.get("kind") == "done" and navigation != null:
		return Later.activity(state, navigation.controller.room_id())
	if not bool(source.get("draftOnly", true)) and activity.get("id") == "level1" and navigation != null and navigation.controller.room_id() != "RM-ROOM-BEDROOM":
		return {"id": "travel-bedroom", "kind": "map"}
	return activity


func room_state() -> Dictionary:
	return navigation.room_state() if navigation != null else {}


func request_story_hotspot(hotspot_id: String) -> Dictionary:
	if not _can_accept_input():
		return _error("host-not-ready")
	if not _pending_story.is_empty() or not _pending_transition.is_empty() or not _pending_safe_entry.is_empty() or not _pending_runtime.is_empty() or not _presentation_step.is_empty():
		return _error("action-already-pending")
	var loaded := _load_state()
	if not loaded.get("ok", false):
		return loaded
	if not Bridge.story_available(state, hotspot_id):
		return _error("locked-hotspot")
	var map_id := story_map_hotspot(hotspot_id)
	var graph = navigation.controller.room_graph(navigation.controller.room_id())
	if graph == null or graph.interaction_anchor(map_id).is_empty():
		return _error("hotspot-not-in-current-room")
	_shorten_way(graph.interaction_anchor(map_id))
	var outcome: Dictionary = navigation.request_hotspot(map_id)
	if bool(outcome.get("ok", false)):
		_pending_story = hotspot_id
		_pending_map_hotspot = map_id
	return outcome


## Walk to a stop in the current room to look at something. Nothing is saved.
func request_stop(stop_id: String) -> Dictionary:
	if not _can_accept_input():
		return _error("host-not-ready")
	if not _pending_story.is_empty() or not _pending_transition.is_empty() or not _pending_safe_entry.is_empty() or not _pending_runtime.is_empty() or not _presentation_step.is_empty():
		return _error("action-already-pending")
	var graph = navigation.controller.room_graph(navigation.controller.room_id())
	if graph == null or graph.interaction_anchor(stop_id).is_empty():
		return _error("stop-not-in-current-room")
	_shorten_way(graph.interaction_anchor(stop_id))
	return navigation.request_hotspot(stop_id)


## Walk to the reachable place of this room nearest to a point of the house.
## Nothing is saved: Continue starts from the last safe place, as before.
func request_floor(point: Vector2) -> Dictionary:
	if not _can_accept_input() or bool(source.get("draftOnly", true)):
		return _error("host-not-ready")
	if not _pending_story.is_empty() or not _pending_transition.is_empty() or not _pending_safe_entry.is_empty() or not _pending_runtime.is_empty() or not _presentation_step.is_empty():
		return _error("action-already-pending")
	if navigation.actor.has_active_segment() or not navigation.controller.ready_transition().is_empty():
		return _error("action-already-pending")
	var way := FreeFloor.path(navigation.controller.room_id(), navigation.actor.position, point, state)
	if way.is_empty():
		return {"ok": true, "status": "already-there"}
	if not navigation.lay_way(way):
		return _error("way-not-laid")
	var result: Dictionary = navigation.request_hotspot(navigation.controller.FREE_STOP)
	result["goal"] = way[-1]
	return result


## Every walk takes the straight way over the floor. The authored route remains
## for the places the floor does not reach.
func _shorten_way(anchor_id: String) -> void:
	if bool(source.get("draftOnly", true)) or navigation.actor.has_active_segment() or anchor_id.is_empty():
		return
	var room: String = navigation.controller.room_id()
	var goal: Vector2 = navigation.controller.room_graph(room).position(anchor_id)
	navigation.lay_way(FreeFloor.path(room, navigation.actor.position, goal, state, true), anchor_id)


## Stable map anchor hotspot for a story hotspot in the current source.
func story_map_hotspot(hotspot_id: String) -> String:
	return str(_story_bindings.get(hotspot_id, hotspot_id))


func request_transition(transition_id: String) -> Dictionary:
	if not _can_accept_input():
		return _error("host-not-ready")
	if not _pending_story.is_empty() or not _pending_transition.is_empty() or not _pending_safe_entry.is_empty() or not _pending_runtime.is_empty() or not _presentation_step.is_empty():
		return _error("action-already-pending")
	var loaded := _load_state()
	if not loaded.get("ok", false):
		return loaded
	var door_error := _door_gate_error(transition_id)
	if not door_error.is_empty():
		return _error(door_error)
	for descriptor in source.contract.transitions:
		if str(descriptor.id) == transition_id:
			_shorten_way(str(descriptor.approachAnchorId))
	var result: Dictionary = navigation.request_transition(transition_id)
	if bool(result.get("ok", false)):
		_pending_transition = transition_id
	return result


## Called during gameplay ticks; no other code may acknowledge a segment.
## The underlying harness retains the inherited actor API and footpoint checks.
func advance(delta: float = 0.05) -> Dictionary:
	if not _can_accept_input():
		return _error("host-not-ready")
	var loaded := _load_state()
	if not loaded.get("ok", false):
		return loaded
	if not _pending_runtime.is_empty():
		var runtime_gate := _runtime_hotspot_gate_error(_pending_runtime)
		if not runtime_gate.is_empty():
			var stopped: Dictionary = cancel()
			if bool(stopped.get("finishCurrentSegment", false)):
				return {"ok": true, "status": "cancel-finishing-current-leg",
					"reason": runtime_gate}
			return _error("runtime-no-longer-available:" + runtime_gate)
	if not _pending_story.is_empty() and not Bridge.story_available(state, _pending_story):
		var stop_story: Dictionary = cancel()
		if bool(stop_story.get("finishCurrentSegment", false)):
			return {"ok": true, "status": "cancel-finishing-current-leg",
				"reason": "no-longer-available"}
		return _error("no-longer-available")
	if not _pending_transition.is_empty() and not _door_gate_error(_pending_transition).is_empty():
		var stop_transition: Dictionary = cancel()
		if bool(stop_transition.get("finishCurrentSegment", false)):
			return {"ok": true, "status": "cancel-finishing-current-leg",
				"reason": "door-gate-changed"}
		return _error("door-gate-changed")
	var result: Dictionary = navigation.advance(delta)
	if not result.get("ok", false):
		_pending_story = ""
		_pending_map_hotspot = ""
		_pending_transition = ""
		# A failed dispatch must not strand a scene request. Recovery always
		# starts from the controller's next verified, stable position.
		_pending_runtime = ""
		return result
	var status := str(result.get("status", ""))
	if status == "arrived" and not _pending_runtime.is_empty():
		var target := _pending_runtime
		_pending_runtime = ""
		if result.has("hotspotId") and str(result.hotspotId) != target:
			return _error("unexpected-runtime-arrival")
		# Only the controller-acknowledged anchor and physical actor can select.
		var selected: Dictionary = Dispatch.next_scene_at_confirmed_hotspot(self, target, str(_request.get("locale", "ru")))
		if selected.is_empty():
			return {"ok": true, "status": "runtime-scene-unavailable"}
		var checkpoint := checkpoint_safe_anchor()
		if not checkpoint.get("ok", false):
			return checkpoint
		# A cursor is the existing campaign-store continuation boundary. Its
		# first write must succeed before ANY production VN is presented.
		if not state.get("vnCursor", {}).is_empty():
			return _error("runtime-cursor-already-present")
		var staged: Dictionary = state.duplicate(true)
		staged.vnCursor = {"beatId": str(selected.beatId), "lineIndex": 0}
		if not store.save_campaign(staged):
			return _save_failure("runtime-cursor-write-failed")
		state = staged
		_runtime_scene = selected
		_runtime_scene_from_cursor = false
		return {"ok": true, "status": "action-committed", "presentation": "vn_production"}
	if status == "arrived" and not _pending_safe_entry.is_empty():
		_pending_safe_entry = ""
	if status == "arrived" and not _pending_story.is_empty():
		return _commit_story_arrival(str(result.get("hotspotId", _pending_map_hotspot)))
	if status == "continue" or status == "cancelled" or status == "arrived":
		var checkpoint := checkpoint_safe_anchor()
		if not checkpoint.get("ok", false):
			return checkpoint
	return result


## Walk for one drawn frame. A route has a segment every few pixels, so one frame
## may finish several; each of them still goes through advance() and its checks.
func walk(delta: float) -> Dictionary:
	var left := delta
	var result: Dictionary = {}
	_state_is_fresh = false
	for _segment in MAX_SEGMENTS_PER_FRAME:
		result = advance(left)
		_state_is_fresh = true
		if not bool(result.get("ok", false)):
			break
		var status := str(result.get("status", ""))
		if status == "continue":
			left = navigation.actor.unspent
			# The next segment starts now even with no time left, so that Evelyn
			# never stands for a frame in the middle of a walk.
		elif status != "segment_started" or left <= 0.0:
			break
	_state_is_fresh = false
	return result


func drive(max_steps: int = 4000, delta: float = 0.05) -> Dictionary:
	var result: Dictionary = {}
	for _i in range(max_steps):
		result = advance(delta)
		if not result.get("ok", false):
			return result
		if str(result.get("status", "")) in ["idle", "arrived", "ready", "action-committed"] and _pending_safe_entry.is_empty():
			return result
	return _error("movement-did-not-settle")


func commit_ready_transition() -> Dictionary:
	if not _can_accept_input() or _pending_transition.is_empty():
		return _error("no-pending-transition")
	var loaded := _load_state()
	if not loaded.get("ok", false):
		return loaded
	var gate_error := _door_gate_error(_pending_transition)
	if not gate_error.is_empty():
		cancel()
		return _error(gate_error)
	if navigation.controller.ready_transition() != _pending_transition:
		return _error("transition-not-physically-ready")
	var result: Dictionary = navigation.commit_transition()
	if not result.get("ok", false):
		return result
	_pending_transition = ""
	# Calibrated continuous-map contacts coincide in world space. Walk the
	# existing authored route to room-owned safe ground before checkpointing.
	for descriptor in source.contract.transitions:
		if descriptor.id == result.transitionId and descriptor.has("destinationSafeAnchorId"):
			var safe_id: String = str(descriptor.destinationSafeAnchorId)
			var graph = navigation.controller.room_graph(str(descriptor.destinationRoomId))
			var room_id := str(descriptor.destinationRoomId)
			var way := FreeFloor.path(room_id, navigation.actor.position, graph.position(safe_id), state, true)
			var route: Dictionary
			if way.size() > ENTRY_STEPS * 2 and navigation.lay_way(way.slice(0, ENTRY_STEPS)):
				# The safe place is across the room: the garden has one, by the house.
				# Continue starts there, but she need not walk to it and back.
				var saved := _save_checkpoint(room_id, safe_id)
				if not saved.get("ok", false):
					return saved
				route = navigation.request_hotspot(navigation.controller.FREE_STOP)
			else:
				route = navigation.request_hotspot(str(graph.anchor(safe_id).get("hotspotId", "")))
			if not route.get("ok", false):
				return _save_failure("safe-entry-route-unavailable")
			_pending_safe_entry = safe_id
			result["finishEntryRoute"] = true
			room_changed.emit(navigation.room_state())
			return result
	# Legacy isolated fixtures already end at a verified safe entry.
	var checkpoint := checkpoint_safe_anchor()
	if not checkpoint.get("ok", false):
		return checkpoint
	room_changed.emit(navigation.room_state())
	return result


func checkpoint_safe_anchor() -> Dictionary:
	if navigation == null or navigation.actor.has_active_segment() or not navigation.controller.ready_transition().is_empty():
		return _error("unsafe-checkpoint-state")
	var room: String = navigation.controller.room_id()
	var anchor: String = navigation.controller.confirmed_anchor()
	var graph = navigation.controller.room_graph(room)
	if graph == null or not graph.has_anchor(anchor) or str(graph.anchor(anchor).get("kind", "")) != "safe" or not graph.anchor(anchor).get("checkpointAllowed", true):
		return {"ok": true, "status": "non-safe-anchor-skipped"}
	if navigation.actor.position.distance_to(graph.position(anchor)) > FOOT_TOLERANCE:
		return _error("checkpoint-physical-footpoint-mismatch")
	if state.get("lastRoomId") == room and state.get("lastSafeAnchorId") == anchor:
		return {"ok": true, "status": "already-checkpointed"}
	return _save_checkpoint(room, anchor)


## Evelyn keeps a thing she has found. It changes nothing in the story.
func record_find(flag_id: String) -> Dictionary:
	if not _can_accept_input():
		return _error("host-not-ready")
	var loaded := _load_state()
	if not loaded.get("ok", false):
		return loaded
	var result: Dictionary = Reducer.apply(state, {"eventId": "found-" + flag_id, "type": "story_flag_set", "flagId": flag_id})
	if not result.get("ok", false):
		return _error("find-reducer-rejected")
	if not store.save_campaign(result.state):
		return _save_failure("find-write-failed")
	state = result.state
	return {"ok": true}


func _save_checkpoint(room: String, anchor: String) -> Dictionary:
	var event := {"eventId": "game-loop-g2-position-%d-%s-%s" % [int(state.get("revision", 0)), room, anchor],
		"type": "position_checkpoint", "roomId": room, "anchorId": anchor}
	var result: Dictionary = Reducer.apply(state, event)
	if not result.get("ok", false):
		return _error("checkpoint-reducer-rejected")
	if not store.save_campaign(result.state):
		return _save_failure("checkpoint-write-failed")
	state = result.state
	return {"ok": true, "status": "checkpointed", "roomId": room, "anchorId": anchor}


func _commit_story_arrival(map_hotspot: String) -> Dictionary:
	var story_id := _pending_story
	var expected := _pending_map_hotspot
	_pending_story = ""
	_pending_map_hotspot = ""
	if expected != map_hotspot or story_id.is_empty() or navigation.actor.has_active_segment():
		return _error("unexpected-story-arrival")
	var room: String = navigation.controller.room_id()
	var anchor: String = navigation.controller.confirmed_anchor()
	var graph = navigation.controller.room_graph(room)
	if graph == null or graph.interaction_anchor(map_hotspot) != anchor or \
			navigation.actor.position.distance_to(graph.position(anchor)) > FOOT_TOLERANCE:
		return _error("story-arrival-footpoint-mismatch")
	var loaded := _load_state()
	if not loaded.get("ok", false):
		return loaded
	var proposal: Dictionary = Bridge.story_arrival_proposal(state, story_id)
	if not proposal.get("ok", false):
		return proposal
	if not store.save_campaign(proposal.state):
		return _save_failure("story-write-failed")
	state = proposal.state
	_presentation_step = str(proposal.nextStep)
	if not bool(source.get("draftOnly", true)) and _presentation_step == "level1":
		_presentation_step = "" # Bedroom entry owns when its Match-3 can open.
	elif str(proposal.presentation) == "map":
		_presentation_step = "" # The next step is another walk, not a screen.
	proposal.erase("state")
	story_action_ready.emit(proposal.duplicate(true))
	return proposal


func _door_gate_error(transition_id: String) -> String:
	var item: Dictionary = {}
	for descriptor in source.get("contract", {}).get("transitions", []):
		if str(descriptor.get("id", "")) == transition_id:
			item = descriptor
			break
	if item.is_empty():
		return "unknown-transition"
	if str(item.get("sourceRoomId", "")) != navigation.controller.room_id():
		return "wrong-transition-room"
	if str(item.get("authority", "")) == "QA_VIRTUAL":
		return "virtual-portal-not-playable"
	var door_id := str(_transition_doors.get(transition_id, item.get("doorId", "")))
	if door_id.is_empty():
		return "transition-missing-door"
	# All production doors are catalogued RM IDs. QA virtual fixture doors
	# require an explicit stable RM gate mapping, never an implicit unlock.
	if source.draftOnly and not _transition_doors.has(transition_id):
		return "qa-door-binding-required"
	if not state.get("unlockedDoors", []).has(door_id):
		return "locked-door"
	return ""


## Present the existing vertical slice (VN & UPDS Match-3), with exactly the
## same Raven store. The map host owns no copy of its cursor or board state.
func mount_presentation(parent: Node, locale: String = "ru") -> Control:
	if not _can_accept_input() or is_instance_valid(_presentation):
		return null
	var activity := current_activity()
	if str(activity.get("kind", "")) not in ["vn", "vn_production", "match3"]:
		return null
	if not _presentation_step.is_empty() and str(activity.get("id", "")) != _presentation_step:
		return null
	if not _runtime_scene.is_empty():
		var confirmed: Dictionary = {}
		if _runtime_scene_from_cursor:
			confirmed = Dispatch.resume_scene_from_saved_cursor(state, locale)
		else:
			confirmed = Dispatch.next_scene_at_confirmed_hotspot(
				self, str(Later.next_step(state).get("hotspot", "")), locale)
		if confirmed.is_empty() or confirmed.get("beatId") != _runtime_scene.get("beatId"):
			_runtime_scene = {}
			return null
		_runtime_scene = confirmed
	_presentation = Slice.instantiate()
	_presentation.embedded_in_manor = true
	_presentation.normal_game_flow = not bool(source.get("draftOnly", true))
	_presentation.confirmed_production_scene = _runtime_scene.duplicate(true)
	_presentation.manor_room = navigation.controller.room_id()
	_presentation.store = store
	parent.add_child(_presentation)
	return _presentation


func close_presentation() -> Dictionary:
	if is_instance_valid(_presentation):
		_presentation.queue_free()
	_presentation = null
	var loaded := _load_state()
	if not loaded.get("ok", false):
		return loaded
	# If Match-3 or VN was dismissed early the activity remains pending, and
	# opening the same existing UI again resumes its saved cursor/board.
	_presentation_step = ""
	if state.storyBeatsSeen.has(str(_runtime_scene.get("beatId", ""))):
		_runtime_scene = {}
		_runtime_scene_from_cursor = false
	if not _runtime_scene.is_empty() and str(state.get("vnCursor", {}).get("beatId", "")) == str(_runtime_scene.get("beatId", "")):
		_runtime_scene_from_cursor = true
	return {"ok": true, "status": "presentation-closed", "activity": current_activity()}


## Evelyn is between a doorway and the first safe place behind it. Stopping
## there would leave her without a point that can be saved.
func leaving_doorway() -> bool:
	return not _pending_safe_entry.is_empty()


func cancel() -> Dictionary:
	_pending_runtime = ""
	_pending_safe_entry = ""
	_pending_story = ""
	_pending_map_hotspot = ""
	_pending_transition = ""
	return navigation.cancel_request() if navigation != null else {"ok": true, "finishCurrentSegment": false}


func set_paused(value: bool) -> void:
	_paused = value
	if navigation == null or not is_instance_valid(navigation.actor):
		return
	if navigation.actor.has_active_segment():
		if value:
			navigation.actor.pause_segment()
		else:
			navigation.actor.resume_segment()


## Continue always rebuilds the room graph and physical actor from persisted
## safe ground. No in-flight/portal anchor can become a confirmed save point.
func reload_session() -> Dictionary:
	if navigation != null and navigation.actor.has_active_segment():
		return _error("reload-refused-in-flight")
	if is_instance_valid(_presentation):
		return _error("close-presentation-first")
	if _request.is_empty():
		return _error("not-configured")
	if navigation != null:
		navigation.queue_free()
		navigation = null
	var request := _request.duplicate(true)
	_pending_story = ""
	_pending_map_hotspot = ""
	_pending_transition = ""
	_presentation_step = ""
	_pending_safe_entry = ""
	_held = false
	_paused = false
	return configure(request)


func _load_state() -> Dictionary:
	if _state_is_fresh:
		return {"ok": true}
	var loaded: Dictionary = store.load_campaign()
	var report: Dictionary = store.last_load_report
	if str(report.get("detail", "")) == "storage-read-failed" or str(report.get("status", "")) == "recovered-corrupt":
		return _save_failure("save-unreadable:" + str(report.get("detail", "")))
	state = loaded
	# UI cannot unlock doors directly. Rebuild only a PRODUCTION controller's
	# physical route gates from the sole persisted Raven snapshot. In QA the
	# isolated source continues to own its virtual TEST_ONLY contract.
	if navigation != null and not bool(source.get("draftOnly", true)):
		if not navigation.controller.refresh_production_doors(state, navigation.actor):
			return _save_failure("production-door-gate-refresh-failed")
	return {"ok": true}


func _can_accept_input() -> bool:
	return navigation != null and not _held and not _paused and not is_instance_valid(_presentation)


func _save_failure(reason: String) -> Dictionary:
	_held = true
	last_error = reason
	save_refused.emit(reason)
	return {"ok": false, "error": reason, "safeHold": true}


func _error(reason: String) -> Dictionary:
	last_error = reason
	return {"ok": false, "error": reason}


## UI availability is a read-only hint, not a physical-arrival approval.
func runtime_hotspot_available(hotspot_id: String) -> bool:
	if not _can_accept_input() or not _pending_story.is_empty() or not _pending_transition.is_empty() or \
			not _pending_safe_entry.is_empty() or not _pending_runtime.is_empty() or not _presentation_step.is_empty():
		return false
	if navigation.actor.has_active_segment() or not navigation.controller.ready_transition().is_empty():
		return false
	return _runtime_hotspot_gate_error(hotspot_id).is_empty()


func _runtime_hotspot_gate_error(hotspot_id: String) -> String:
	if bool(source.get("draftOnly", true)):
		return "production-host-required"
	var step := Later.scene_at(hotspot_id)
	if step.is_empty():
		return "unknown-runtime-hotspot"
	if state.get("storyBeatsSeen", []).has(step.scene):
		return "runtime-already-completed"
	if Later.next_step(state) != step:
		return "runtime-story-gate-closed"
	if not _runtime_scene.is_empty() or not state.get("vnCursor", {}).is_empty():
		return "runtime-already-started"
	if navigation == null or navigation.controller.room_id() != step.room:
		return "runtime-wrong-room"
	var graph = navigation.controller.room_graph(navigation.controller.room_id())
	if graph == null or graph.interaction_anchor(hotspot_id).is_empty():
		return "runtime-hotspot-not-in-current-room"
	# An approved route, accepted art, every line and all earlier steps must be
	# available before movement is even offered. No synthetic runtime catalogs.
	if Dispatch.approved_for_map_hotspot(state, hotspot_id, str(_request.get("locale", "ru"))).is_empty():
		return "runtime-scene-unapproved"
	return ""


func request_runtime_hotspot(hotspot_id: String) -> Dictionary:
	if not _can_accept_input() or bool(source.get("draftOnly", true)):
		return _error("production-host-required")
	if not _pending_story.is_empty() or not _pending_transition.is_empty() or not _pending_safe_entry.is_empty() or not _pending_runtime.is_empty() or not _presentation_step.is_empty():
		return _error("action-already-pending")
	# A cancelled leg may still be physically finishing; it cannot be used to
	# queue a second action or manufacture a new arrival.
	if navigation.actor.has_active_segment() or not navigation.controller.ready_transition().is_empty():
		return _error("action-already-pending")
	var loaded := _load_state()
	if not loaded.get("ok", false):
		return loaded
	var gate_error := _runtime_hotspot_gate_error(hotspot_id)
	if not gate_error.is_empty():
		return _error(gate_error)
	_shorten_way(navigation.controller.room_graph(navigation.controller.room_id()).interaction_anchor(hotspot_id))
	var requested: Dictionary = navigation.request_hotspot(hotspot_id)
	if bool(requested.get("ok", false)):
		_pending_runtime = hotspot_id
	return requested
