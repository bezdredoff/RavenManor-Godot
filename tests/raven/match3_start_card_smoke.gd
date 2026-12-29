extends SceneTree
## GAME-UI-04: a press anywhere on "Start" reaches the button, not the tile
## under the card. Real viewport events, because the board reads them first.
const Slice = preload("res://scripts/raven/vertical_slice.gd")
const Store = preload("res://scripts/raven/raven_campaign_store.gd")
const Memory = preload("res://tests/support/memory_storage.gd")
const LEVELS := ["RM-LVL-001", "RM-LVL-004", "RM-LVL-009"]


func _initialize() -> void:
	call_deferred("_run")


func _press(position: Vector2, touch: bool) -> void:
	for pressed in [true, false]:
		if touch:
			var finger := InputEventScreenTouch.new()
			finger.pressed = pressed
			finger.position = position
			root.push_input(finger, true)
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.pressed = pressed
		event.position = position
		root.push_input(event, true)
		await process_frame


func _run() -> void:
	root.content_scale_size = Vector2i.ZERO
	var tiles_under := 0
	for view in [Vector2i(390, 844), Vector2i(1684, 844), Vector2i(320, 568)]:
		root.size = view
		var slice = Slice.new()
		slice.store = Store.new(Memory.new())
		root.add_child(slice)
		await process_frame
		slice._open_optional_campaign()
		for level: String in LEVELS:
			for part: float in [0.05, 0.3, 0.5, 0.7, 0.95]:
				slice.match_game = null # A fresh visit to the level.
				slice._start_optional_level(level)
				for _frame in 4:
					await process_frame
				var card = slice.start_card
				assert(is_instance_valid(card), "No start card: " + level)
				var board = slice._board_view()
				var spot: Vector2 = card.button.get_global_rect().position + card.button.size * Vector2(part, 0.5)
				if board._index_at(spot) >= 0:
					tiles_under += 1
				# Closing a dialog must not wake the board while the card is open.
				slice._on_settings_visibility_changed()
				await _press(spot, part > 0.5)
				assert(slice.start_card == null and (not is_instance_valid(card) or card.is_queued_for_deletion()),
					"Start did not answer: %s at %s of %s" % [level, part, view])
				assert(not board.input_locked and board._gesture_index < 0 and board.selected_index < 0)
				assert(slice.match_game.move_history.is_empty(), "The press reached the board")
		slice.queue_free()
		await process_frame
	assert(tiles_under > 20, "The fixture no longer has tiles under the button")
	print("Raven Match-3 start card smoke passed")
	quit()
