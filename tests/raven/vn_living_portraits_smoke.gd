extends SceneTree
## Every line of the season is directed with faces, drawings and movements that exist,
## the characters are framed close, and they blink, talk, react and come to rest again.
const GameVN = preload("res://scripts/raven/raven_vn_game_view.gd")
const Characters = preload("res://scripts/raven/raven_vn_characters.gd")
const Layout = preload("res://scripts/raven/raven_vn_portrait_layout.gd")
const Shell = preload("res://scripts/shared/upds/vn_shell_layout.gd")
const Rig = preload("res://scripts/raven/raven_vn_portrait_rig.gd")
const Story = preload("res://data/raven/production/season1_dialogue_catalog.json")
const Direction = preload("res://data/raven/production/vn_direction.json")
const Faces = preload("res://data/raven/production/vn_faces.json")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_direction()
	_check_faces()
	_check_framing()
	await _check_stage()
	print("Raven VN living portraits smoke passed (%d directed lines, %d faces)" % [Direction.data["lines"].size(), Faces.data["patches"].size()])
	quit()


func _check_direction() -> void:
	var speakers := {}
	for line: Dictionary in Story.data.entries:
		speakers[line["id"]] = line["speakerId"]
	for line_id: String in Direction.data["lines"]:
		assert(speakers.has(line_id), "Unknown line " + line_id)
		var direction: Dictionary = Direction.data["lines"][line_id]
		var parts: Array[Dictionary] = [direction]
		var cast := Characters.cast_for_scene(line_id.substr(0, line_id.length() - 5), line_id)
		for listener: String in direction.get("listeners", {}):
			assert(listener != speakers[line_id], line_id + ": the speaker is not a listener")
			assert(cast.any(func(actor: Dictionary) -> bool: return actor["characterId"] == listener), line_id + ": not on stage")
			parts.append(direction["listeners"][listener])
		for part in parts:
			assert(not part.has("react") or part["react"] in Rig.REACTIONS, line_id + ": unknown movement")
		for actor in cast:
			if actor.has("body"):
				assert(not Characters.body_entry(actor["characterId"], actor["body"]).is_empty(), "%s: no drawing %s" % [line_id, actor["body"]])
			var entry: Dictionary = Characters.for_actor(actor)["entry"]
			var face := Characters.face_for(entry, actor["emotion"])
			assert(actor["emotion"] == entry["emotion"] or face.get("emotion") == actor["emotion"],
				"%s: %s has no face %s on %s" % [line_id, actor["characterId"], actor["emotion"], entry["variant"]])


func _check_faces() -> void:
	for character: String in Faces.data["sheets"]:
		assert(load(Faces.data["sheets"][character]) is Texture2D)
	for key: String in Faces.data["patches"]:
		var patches: Dictionary = Faces.data["patches"][key]
		assert(patches.has("lids") and patches.has("mouth"), key + " cannot blink or talk")
		for part: String in patches:
			for place: Array in [patches[part]["at"], patches[part]["cut"]]:
				assert(place[0] >= 0.0 and place[1] >= 0.0 and place[2] > 0.0 and place[3] > 0.0)
				assert(place[0] + place[2] <= 1.0 and place[1] + place[3] <= 1.0, key)


func _check_framing() -> void:
	for canvas: Vector2 in [Vector2(320, 640), Vector2(360, 780), Vector2(390, 844), Vector2(430, 932), Vector2(720, 1280)]:
		var shell := Shell.geometry(canvas)
		for count in [1, 2, 3]:
			var size := Layout.actor_size(canvas, count)
			var top := Layout.position_for(canvas, count, Vector2(0.5, 0.5)).y
			assert(top + size.y * 0.034 > (shell["header"] as Rect2).end.y, "The head is clear of the header")
			assert(top + size.y * 0.42 < (shell["dialogue"] as Rect2).position.y, "Waist and hands are in view")
			assert(top + size.y * 0.80 > (shell["dialogue"] as Rect2).position.y, "Nobody is shown from head to foot")


func _check_stage() -> void:
	var view := GameVN.new()
	view.size = Vector2(390, 844)
	root.add_child(view)
	await process_frame
	view.show_beat("RM-BEAT-02-01", "", "Synthetic words long enough to talk.", "", Callable(), "RM-BEAT-02-01-L003")
	var speaker: Rig
	var listener: Rig
	for actor: Dictionary in view.actors:
		if actor["cast"]["speaking"]:
			speaker = actor["node"]
		else:
			listener = actor["node"]
	assert(speaker != null and listener != null)
	assert(listener._listening and not speaker._listening)
	assert(speaker.get_index() == view.actor_layer.get_child_count() - 1, "Who speaks stands in front")
	var blinks := 0
	var words := 0
	var lids := false
	var mouth := false
	for frame in range(60 * 14):
		speaker._process(1.0 / 60.0)
		listener._process(1.0 / 60.0)
		assert(not listener._mouth_open, "Only the speaker talks")
		blinks += int(speaker._lids_closed and not lids)
		words += int(speaker._mouth_open and not mouth)
		lids = speaker._lids_closed
		mouth = speaker._mouth_open
	assert(blinks >= 2 and words >= 3)
	assert(not speaker._mouth_open, "The mouth closes when the words are over")

	for kind in Rig.REACTIONS:
		speaker.react(kind)
		if speaker._react_tween != null:
			speaker._react_tween.custom_step(10.0)
		assert(speaker._react_shift.is_zero_approx() and speaker._react_head.is_zero_approx(), kind + " does not come back")
		assert(is_zero_approx(speaker._react_breath) and is_equal_approx(speaker._lean, 1.0), kind + " does not come back")

	# A gesture is another drawing for a moment.
	var before := speaker.texture
	var entry := Characters.body_entry("RM-CHAR-EVELYN", "hair_tuck")
	speaker.gesture(Characters.texture_for_entry(entry), Characters.face_for(entry, "amused"))
	speaker._gesture_tween.custom_step(Rig.ENTER_SECONDS + 0.01)
	assert(speaker.texture != before)
	speaker._gesture_tween.custom_step(Rig.GESTURE_SECONDS + 0.01)
	assert(speaker.texture == before, "The gesture ends on the drawing of the line")

	view.set_fx_accessibility(true)
	speaker.talk(3.0)
	speaker.react("hop")
	speaker._process(1.0)
	var shown := speaker._art.material as ShaderMaterial
	assert(shown.get_shader_parameter("head") == Vector2.ZERO and is_zero_approx(shown.get_shader_parameter("lift")))
	assert(is_zero_approx(shown.get_shader_parameter("lids")) and is_zero_approx(shown.get_shader_parameter("mouth")))
	assert(speaker._react_shift == Vector2.ZERO, "Reduced motion keeps everybody still")
	view.queue_free()
	await process_frame
