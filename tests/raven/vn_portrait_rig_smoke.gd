extends SceneTree
## Characters on the VN stage breathe without jerks and carry over between lines.
const GameVN = preload("res://scripts/raven/raven_vn_game_view.gd")
const Rig = preload("res://scripts/raven/raven_vn_portrait_rig.gd")
const Story = preload("res://data/raven/production/season1_dialogue_catalog.json")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scenes := {}
	for entry: Dictionary in Story.data.entries:
		scenes.get_or_add(str(entry["sceneId"]), []).append(str(entry["id"]))
	var view := GameVN.new()
	view.size = Vector2(390, 844)
	root.add_child(view)
	await process_frame
	var poses_changed := 0
	var stayed := 0
	for scene_id: String in scenes:
		var before := {}
		for line_id: String in scenes[scene_id]:
			view.show_beat(scene_id, "", "synthetic", "", Callable(), line_id)
			var now := {}
			for actor: Dictionary in view.actors:
				if not actor["node"] is Rig:
					continue
				var id: String = actor["characterId"]
				now[id] = {"rig": actor["node"], "texture": actor["node"].texture}
				if before.has(id):
					stayed += 1
					assert(before[id]["rig"] == actor["node"], "A character who stays keeps the node: " + line_id)
					poses_changed += int(before[id]["texture"] != actor["node"].texture)
			before = now
	assert(stayed > 0 and poses_changed > 0)

	view.show_beat("RM-BEAT-02-01", "", "synthetic", "", Callable(), scenes["RM-BEAT-02-01"][0])
	assert(view.actors.size() == 2)
	var rig: Rig = view.actors[0]["node"]
	var motion: Node2D = rig.get_node("Motion")
	assert(motion.modulate.a < 0.01, "A character fades in, not pops in")
	rig._stage_tween.custom_step(1.0)
	assert(is_equal_approx(motion.modulate.a, 1.0) and is_zero_approx(motion.position.x))
	# One full breath at 60 frames per second: up once, down once, small steps.
	rig._breath_seconds = 0.0
	var last := 0.0
	var highest := 0.0
	var turns := 0
	var direction := -1.0
	var fractions := false
	for frame in range(168):
		rig._process(1.0 / 60.0)
		var step := motion.position.y - last
		assert(absf(step) < 0.25, "Breathing must not jump")
		if absf(step) > 0.0001 and signf(step) != direction:
			turns += 1
			direction = signf(step)
		fractions = fractions or absf(motion.position.y - roundf(motion.position.y)) > 0.2
		last = motion.position.y
		highest = minf(highest, last)
	assert(turns == 1 and fractions, "Breathing is smooth and not rounded to pixels")
	assert(absf(highest + rig.size.y * Rig.BREATH_AMPLITUDE) < 0.05)
	assert(rig.scale == Vector2.ONE, "Breathing never stretches the drawing")

	# Reduced motion: at rest at once, and no motion on the next lines.
	rig._process(1.0)
	view.set_fx_accessibility(true)
	assert(motion.position == Vector2.ZERO and motion.modulate.a == 1.0)
	view.show_beat("RM-BEAT-02-02", "", "synthetic", "", Callable(), scenes["RM-BEAT-02-02"][0])
	for actor: Dictionary in view.actors:
		if actor["node"] is Rig:
			actor["node"]._process(1.0)
			var still: Node2D = actor["node"].get_node("Motion")
			assert(still.position == Vector2.ZERO and still.modulate.a == 1.0)
	view.queue_free()
	await process_frame
	print("Raven VN portrait rig smoke passed (%d scenes)" % scenes.size())
	quit()
