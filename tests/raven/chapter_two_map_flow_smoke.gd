extends "res://tests/raven/chapter_one_map_flow_smoke.gd"
## Chapter II on the real production map, in RU/BE/EN: tea in the hall, Rowan at
## the front door, the kitchen table, the ledger, the electrician and the meal.
## The map is closed and reopened between steps, as Continue does.
const Later = preload("res://scripts/raven/raven_later_chapters.gd")
const Dispatch = preload("res://scripts/raven/raven_vn_runtime_dispatch.gd")

const KITCHEN_DOOR := "RM-DOOR-HALL-KITCHEN-EAST"
const SCENES := {"tea": "RM-BEAT-02-01", "rowan": "RM-BEAT-02-02", "ledger": "RM-BEAT-02-03", "lunch": "RM-BEAT-02-04",
	"library": "RM-BEAT-03-01", "album": "RM-BEAT-03-02", "lucas": "RM-BEAT-03-03", "drawer": "RM-BEAT-03-04",
	"garden": "RM-BEAT-04-01", "conservatory": "RM-BEAT-04-02", "box": "RM-BEAT-04-03", "evening": "RM-BEAT-04-04",
	"storm": "RM-BEAT-05-01", "wet-letters": "RM-BEAT-05-02", "other-story": "RM-BEAT-05-03", "storm-morning": "RM-BEAT-05-04",
	"papers": "RM-BEAT-06-01", "house-keys": "RM-BEAT-06-02", "diary": "RM-BEAT-06-03", "after-credits": "RM-BEAT-06-POST"}


func _run() -> void:
	for locale: String in VIEWPORTS:
		root.size = VIEWPORTS[locale]
		root.content_scale_size = root.size
		await _play_chapter(locale)
	await _play_with_go_button("tea", "library")
	print("Chapter II map flow, Continue on every step and ending smoke passed")
	quit()


func _play_chapter(locale: String) -> void:
	storage = Memory.new()
	_seed_until("tea")
	await _reopen(locale)
	assert(not is_instance_valid(map.overlay), "Chapter II must not start by itself")
	_expect("tea", locale)
	_assert_only_scene("RM-HS-TEA-TABLE")
	assert(_people() == ["PERSON-ADA-TEA"], str(_people()))
	await _assert_targets_reachable()
	assert(_button("HS", "RM-HS-ROWAN", locale) == null, "Later scenes stay hidden")

	# Leave after the third line: the scene resumes there, not at the start.
	_tap("RM-HS-TEA-TABLE", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-HALL-TEA", "Evelyn walks to the table itself")
	for _line in 3:
		map.overlay._advance_vn()
	assert(_saved().vnCursor.beatId == SCENES.tea and int(_saved().vnCursor.lineIndex) == 3)
	await _reopen(locale)
	assert(is_instance_valid(map.overlay) and int(map.overlay.vn_player.line_index) == 3, "Continue lost the line")
	_finish_scene("tea", locale)
	_expect("rowan", locale)
	assert(_people() == ["PERSON-ROWAN-ENTRY"], str(_people()))

	await _reopen(locale)
	_expect("rowan", locale)
	_assert_only_scene("RM-HS-ROWAN")
	await _assert_targets_reachable()
	_assert_figures_stand_like_evelyn()
	# The figure on the map is a button as well.
	map._people.get_child(0).get_node("Touch").pressed.emit()
	assert(map._moving, map.status.text)
	_settle()
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-ROWAN")
	_finish_scene("rowan", locale)
	assert(not is_instance_valid(map.overlay), "The kitchen level must not open in the hall")
	_expect("travel-level4", locale)
	assert(_people().is_empty())

	await _reopen(locale)
	_expect("travel-level4", locale)
	_travel(KITCHEN_DOOR, "RM-ROOM-KITCHEN")
	assert(is_instance_valid(map.overlay) and map.overlay.step.id == "level4", "The level opens in the kitchen")
	map._dismiss_presentation()
	assert(map.get_node_or_null("StoryProps/PROP-KITCHEN-BOXES") != null)
	await _reopen(locale)
	if not is_instance_valid(map.overlay):
		_travel(KITCHEN_DOOR, "RM-ROOM-KITCHEN")
	_win_level("level4")
	assert(not is_instance_valid(map.overlay) and _saved().workPoints == 2)
	_expect("ledger", locale)
	assert(_prop("PROP-KITCHEN-BOXES") == null and _prop("PROP-HOUSEHOLD-LEDGER") != null)

	# The button must be there after walking in, not only after Continue.
	await _reopen(locale)
	if map.host.room_state().roomId == "RM-ROOM-KITCHEN":
		_travel(KITCHEN_DOOR, "RM-ROOM-HALL")
	_enter_kitchen()
	_assert_only_scene("RM-HS-LEDGER")
	assert(_people() == ["PERSON-ADA-LEDGER"], str(_people()))
	await _assert_targets_reachable()
	_tap("RM-HS-LEDGER", locale)
	_finish_scene("ledger", locale)
	_expect("electrician", locale)

	await _reopen(locale)
	_enter_kitchen()
	await _assert_targets_reachable()
	assert(_people().is_empty(), "Ada makes room for the electrician")
	assert(_prop("PROP-FUSE-BOX") != null)
	var before := _saved()
	storage.fail_write = true
	map._request_story("RM-HS-KITCHEN-SAFETY")
	_settle()
	storage.fail_write = false
	assert(_saved() == before, "A failed write must not spend points or finish the work")
	await _reopen(locale)
	_enter_kitchen()
	_tap("RM-HS-KITCHEN-SAFETY", locale)
	assert(map.host.navigation.controller.confirmed_anchor() == "RM-NAV-KITCHEN-PANEL")
	_close_notice("RM-HS-KITCHEN-SAFETY", locale)
	var after := _saved()
	assert(after.workPoints == 0 and after.completedRestorations.has("RM-REST-003"))
	assert(after.boosterInventory == {"hammer": 3, "shuffle": 3}, str(after.boosterInventory))
	assert(_prop("PROP-FUSE-BOX") == null and _prop("PROP-FUSE-BOX-ON") != null)
	_expect("lunch", locale)
	assert(_people() == ["PERSON-ADA-MEAL"], str(_people()))

	await _reopen(locale)
	if map.host.room_state().roomId == "RM-ROOM-KITCHEN":
		_travel(KITCHEN_DOOR, "RM-ROOM-HALL")
	_enter_kitchen()
	_assert_only_scene("RM-HS-KITCHEN-MEAL")
	await _assert_targets_reachable()
	_tap("RM-HS-KITCHEN-MEAL", locale)
	_finish_scene("lunch", locale)
	_expect("library", locale)
	_close_notice("chapter-two-complete", locale, "stay")

	await _reopen(locale)
	_expect("library", locale)
	assert(not is_instance_valid(map.notice) and not is_instance_valid(map.overlay))
	map.queue_free()
	await process_frame


## The "go there" button alone must carry the player through the chapter.
func _play_with_go_button(from: String, to: String) -> void:
	storage = Memory.new()
	_seed_until(from)
	await _reopen("ru")
	for _press in 30:
		if is_instance_valid(map.notice):
			if Later.next_step(_saved()).id == to:
				break
			map.notice.find_child("MapNotice_continue", true, false).pressed.emit()
		elif is_instance_valid(map.overlay):
			if map.overlay.step.kind == "match3":
				_win_level(map.overlay.step.id)
			else:
				_finish_scene(str(Later.next_step(_saved()).id), "ru")
		else:
			map._refresh_controls()
			assert(map._go_button.visible, "No way on from " + str(map.host.current_activity()))
			map._go_to_objective()
			assert(map._moving, map.status.text)
			_settle()
	assert(Later.next_step(_saved()).id == to and is_instance_valid(map.notice))
	map.queue_free()
	await process_frame


## A save that has just reached a step of the later chapters.
func _seed_until(step_id: String) -> void:
	_seed_opening()
	var state := _saved()
	while true:
		var step: Dictionary = Director.next_step(state)
		if step.kind == "done":
			step = Later.next_step(state)
		if step.id == step_id:
			break
		var events: Array = Director.events_for(step.id) + Later.events_for(step.id)
		match step.kind:
			"vn": events = [{"type": "story_beat_seen", "storyBeatId": _beat(step)}]
			"scene": events = [{"type": "story_beat_seen", "storyBeatId": step.scene}]
			"match3": events = [{"type": "level_won", "levelId": step.level}]
		for event: Dictionary in events:
			var result := Reducer.apply(state, event.merged({"eventId": "seed-%s-%s" % [step.id, event.type]}))
			assert(result.ok, str(event) + str(result))
			state = result.state
	assert(Store.new(storage).save_campaign(state))


func _beat(step: Dictionary) -> String:
	var content: Dictionary = preload("res://data/raven/rm_vs_01_content.json").data
	return str(content.prologueScenes.get(step.scene, content.vnScenes.get(step.scene, {})).beatId)


func _expect(step_id: String, locale: String) -> void:
	assert(map.host.current_activity().id == step_id, "Expected %s, got %s" % [step_id, map.host.current_activity()])
	assert(map.objective.visible and map.objective.text == Guidance.OBJECTIVES[step_id][locale], "Missing objective for " + step_id)
	# Nothing may open here except the scene that is next.
	for step: Dictionary in Later.STEPS:
		if step.kind == "scene" and step.id != step_id:
			assert(Dispatch.approved_for_map_hotspot(_saved(), step.hotspot, locale).is_empty(), step.id + " opened out of order")
			var refused: Dictionary = map.host.request_runtime_hotspot(step.hotspot)
			assert(not refused.ok, step.id + " accepted out of order")


func _assert_only_scene(hotspot: String) -> void:
	for step: Dictionary in Later.STEPS:
		if step.kind == "scene":
			assert(map.host.runtime_hotspot_available(step.hotspot) == (step.hotspot == hotspot), step.id)


func _finish_scene(step_id: String, locale: String) -> void:
	assert(is_instance_valid(map.overlay) and map.overlay.vn_player.scene.beatId == SCENES[step_id], "Expected scene " + step_id)
	assert(not map.overlay.technical_shell.visible, "QA shell leaked into the normal game")
	assert(map.overlay.vn_player.current_line() != "")
	for _line in 100:
		if map.overlay.state.storyBeatsSeen.has(SCENES[step_id]):
			break
		map.overlay._advance_vn()
	map._process(0.0)
	assert(_saved().storyBeatsSeen.count(SCENES[step_id]) == 1 and _saved().vnCursor.is_empty())
	# A level in the same room follows at once; everything else is a walk.
	assert(not is_instance_valid(map.overlay) or map.overlay.step.kind == "match3", "%s returns to the map (%s)" % [step_id, locale])


func _enter_kitchen() -> void:
	if map.host.room_state().roomId != "RM-ROOM-KITCHEN":
		_travel(KITCHEN_DOOR, "RM-ROOM-KITCHEN")


func _people() -> Array:
	return map._people.get_children().map(func(person: Node) -> String: return str(person.name))


func _prop(id: String) -> Node:
	var prop: Node = map.get_node_or_null("StoryProps/" + id)
	return null if prop == null or prop.is_queued_for_deletion() else prop


## Everyone on the map stands at full height in Evelyn's frame, her feet and
## theirs on the floor, and whoever stands lower covers the other.
func _assert_figures_stand_like_evelyn() -> void:
	for entry: Dictionary in Source.people():
		var texture: Texture2D = load(str(entry.figure))
		assert(texture != null and texture.get_size() == Vector2(256, 512), str(entry.id))
		var used := texture.get_image().get_used_rect()
		assert(absi(used.end.y - 480) <= 3 and used.size.y >= 440 and used.size.y <= 480, "%s %s" % [entry.id, used])
	var person: Node2D = map._people.get_child(0)
	var actor: Node2D = map.host.navigation.actor
	person.stand_with(person.position + Vector2(0, 10), 0.1, false)
	assert(person.z_index < actor.z_index, "A person farther away must not cover Evelyn")
	person.stand_with(person.position - Vector2(0, 10), 0.1, false)
	assert(person.z_index > actor.z_index, "A nearer person must cover Evelyn")
	var figure: Sprite2D = person.get_node("Figure")
	person.stand_with(actor.position, 1.0, true)
	assert(is_equal_approx(absf(figure.scale.x), figure.scale.y), "Reduced motion must stop breathing")
