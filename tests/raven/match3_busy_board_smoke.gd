extends SceneTree
## GAME-UI-04: an impatient player cannot break a move that is still shown.
## A tool or a new language during the winning move must not lose the victory,
## and a dialog must keep the board switched off for as long as it is open.
const Slice = preload("res://scripts/raven/vertical_slice.gd")
const Store = preload("res://scripts/raven/raven_campaign_store.gd")
const Snapshot = preload("res://scripts/raven/raven_snapshot.gd")
const Memory = preload("res://tests/support/memory_storage.gd")
const LEVEL := "RM-LVL-001"

var slice: Control


func _initialize() -> void:
	call_deferred("_run")


func _open_level() -> void:
	if is_instance_valid(slice):
		slice.queue_free()
		await process_frame
	var store := Store.new(Memory.new())
	var saved: Dictionary = Snapshot.fresh()
	saved.boosterInventory = {"hammer": 2, "shuffle": 2}
	assert(store.save_campaign(saved))
	slice = Slice.new()
	slice.store = store
	root.add_child(slice)
	await process_frame
	slice.optional_campaign = true
	slice._start_optional_level(LEVEL)
	for _frame in 3:
		await process_frame
	slice.start_card.button.pressed.emit()
	await process_frame
	# The checks need a move that takes time, whatever settings were saved before.
	slice._board_view().set_reduced_motion(false)


func _swap() -> void:
	var hint: Dictionary = slice.match_game.get_hint_move()
	slice._board_view()._commit_swap(int(hint.first), int(hint.second))


func _until_free(board: Control) -> void:
	for _frame in 2000:
		if not is_instance_valid(board) or not board.input_locked:
			return
		await process_frame
	assert(false, "The board never became free")


## Stops right after the winning swap, while the board still shows it.
func _play_to_winning_move() -> void:
	for objective: Dictionary in slice.match_game.level_data.objectives:
		objective.target = 1
	for _move in 16:
		_swap()
		if str(slice.match_game.state) == "won":
			assert(slice._board_view().input_locked)
			return
		await _until_free(slice._board_view())
	assert(false, "No winning move")


func _expect_victory(action: String) -> void:
	for _frame in 2000:
		if slice.state.firstClearLevels.has(LEVEL):
			assert(slice.store.load_campaign().firstClearLevels.has(LEVEL))
			assert(slice.match_game == null or str(slice.match_game.state) != "won")
			return
		await process_frame
	assert(false, "The victory was lost after: " + action)


func _run() -> void:
	root.size = Vector2i(390, 844)
	Engine.time_scale = 8.0
	for action: String in ["hammer", "shuffle", "language"]:
		await _open_level()
		await _play_to_winning_move()
		match action:
			"hammer":
				slice._toggle_hammer()
				assert(slice.active_booster.is_empty())
			"shuffle":
				slice._use_shuffle()
			"language":
				slice._switch_locale(2)
		await _expect_victory(action)
		assert(slice.state.boosterInventory.hammer == 2 and slice.state.boosterInventory.shuffle == 2)
	slice._switch_locale(0)

	# Settings opened during a move: closed at once they do not end the move,
	# left open they keep the board off after it.
	await _open_level()
	var board: Control = slice._board_view()
	_swap()
	slice._open_settings()
	slice.settings_dialog.hide()
	await process_frame
	assert(board.input_locked, "Closing a dialog ended a move that is still shown")
	await _until_free(board)
	_swap()
	slice._open_settings()
	for _frame in 2000:
		if not board._playing_move:
			break
		await process_frame
	assert(not board._playing_move and board.input_locked, "The board woke up under the open settings")
	slice.settings_dialog.hide()
	await process_frame
	assert(not board.input_locked)
	slice.queue_free()
	Engine.time_scale = 1.0

	print("Raven Match-3 busy board smoke passed")
	quit()

