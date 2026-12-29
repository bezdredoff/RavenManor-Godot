extends SceneTree
## CHIBI-WALK-01: a walk over many short segments is one even movement.
const Harness = preload("res://scripts/raven/manor_gameplay_integration_harness.gd")
const Host = preload("res://scripts/raven/raven_gameplay_host.gd")
const Source = preload("res://scripts/raven/manor_navigation_source.gd")
const Snapshot = preload("res://scripts/raven/raven_snapshot.gd")
const Store = preload("res://scripts/raven/raven_campaign_store.gd")

const FRAME := 1.0 / 60.0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	assert(Harness.WALK_SPEED <= 100.0, "The owner asked for a slower walk")
	assert(Store.new().save_campaign(Snapshot.fresh()))
	var host := Host.new()
	root.add_child(host)
	var started: Dictionary = host.configure({"schemaVersion": Source.SCHEMA_VERSION, "kind": Source.REQUEST_KIND,
		"mode": Source.MODE_PRODUCTION, "locale": "ru"})
	assert(bool(started.get("ok", false)), str(started))
	var actor: Node2D = host.navigation.actor
	var requested := false
	for transition: Dictionary in host.source.contract.transitions:
		if str(transition.sourceRoomId) == host.navigation.controller.room_id() \
				and bool(host.request_transition(str(transition.id)).get("ok", false)):
			requested = true
			break
	assert(requested, "The first room must have a way out")
	var ahead: float = host.navigation.route_left()
	assert(ahead > 60.0, "The walk is too short to judge: %s" % ahead)
	var expected: float = actor.move_speed * FRAME
	var frames := 0
	var idle_frames := 0
	var walked := 0.0
	while host.navigation.route_left() > expected * 2.0 and frames < 2000:
		var before := actor.position
		var result: Dictionary = host.walk(FRAME)
		assert(bool(result.get("ok", false)), str(result))
		var path: float = ahead - walked - host.navigation.route_left()
		walked += path
		# Corners shorten the straight line, never the path along the route.
		assert(absf(path - expected) < 0.02, "Frame %d covered %s px instead of %s" % [frames, path, expected])
		assert(before.distance_to(actor.position) <= expected + 0.01)
		if not actor.visual().get("_walking"):
			idle_frames += 1
		frames += 1
	assert(frames > 30 and idle_frames == 0, "She stood still in %d of %d frames of one walk" % [idle_frames, frames])
	# The same text of the save must not be parsed again on every frame, and a
	# changed one must be noticed.
	var store := Store.new()
	var known: Dictionary = store.load_campaign()
	known["revision"] = 999
	assert(int(store.load_campaign().revision) != 999, "A caller must never edit the remembered save")
	host.queue_free()
	await process_frame
	print("Raven even walking pace smoke passed")
	quit()
