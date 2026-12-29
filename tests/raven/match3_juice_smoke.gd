extends SceneTree
## GFX-M3-JUICE-01: a phone-wide board, UPDS tile behaviour and a level that
## still ends exactly once. No campaign save is written.
const Shell = preload("res://scripts/match3/match3_screen_shell.gd")
const Board = preload("res://scripts/match3/match3_board_presenter.gd")
const Layout = preload("res://scripts/match3/match3_mobile_layout.gd")
const Game = preload("res://scripts/raven/raven_match3_game.gd")
const RavenTheme = preload("res://scripts/raven/raven_match3_theme.gd")
const Content = preload("res://data/raven/rm_vs_01_content.json")


func _initialize() -> void:
	call_deferred("_run")


func _open(size: Vector2, level_index: int) -> Array:
	var host := Control.new()
	host.size = size
	root.add_child(host)
	var level: Dictionary = Content.data.levels[level_index].duplicate(true)
	var game := Game.new(level)
	var nothing := func() -> void: pass
	var slots := Shell.build(host, level, "ru", nothing, nothing)
	var board := Board.new()
	slots.board_slot.add_child(board)
	board.setup(game, RavenTheme.for_level(game.level_data, "ru"))
	Shell.adopt_board(board, slots, host)
	for _frame in 4:
		await process_frame
	return [host, game, board, slots]


func _run() -> void:
	# The browser window of the owner's phone: wider than the old 430 px column.
	assert(Layout.portrait_frame(Vector2(492, 844)) == Rect2(0, 0, 492, 844), "A phone must have no side strips")
	assert(Layout.portrait_frame(Vector2(1893, 931)).size.x < 600.0, "A desktop window keeps a portrait column")
	for size: Vector2 in [Vector2(492, 844), Vector2(390, 844), Vector2(430, 932)]:
		for level_index in [0, 3]:
			var opened := await _open(size, level_index)
			var board: Control = opened[2]
			var scroll: ScrollContainer = opened[3].scroll
			assert(opened[3].column.get_combined_minimum_size().y <= scroll.size.y + 1.0,
				"Level %d must fit %s without scrolling" % [level_index, size])
			if level_index == 0:
				assert(board.board_area.size.x >= size.x * 0.85, "Board %s is too small on %s" % [board.board_area.size, size])
				assert(board.cells.size() == 48 and board.board_area.size.y >= size.y * 0.55,
					"The field must not look empty on %s: %s" % [size, board.board_area.size])
			opened[0].queue_free()
			await process_frame

	var opened := await _open(Vector2(390, 844), 0)
	var game: RefCounted = opened[1]
	var board: Control = opened[2]
	board.play_entrance()
	assert(board._entering and not board.input_locked, "The entrance must not hold the player")

	# A story level must not end with its first move, whichever move that is.
	for story_index in 5:
		var level: Dictionary = Content.data.levels[story_index]
		var columns := int(level.columns)
		var probe := Game.new(level)
		for index in probe.tiles.size():
			for other in [index + 1, index + columns]:
				if other >= probe.tiles.size() or (other == index + 1 and other % columns == 0) \
						or not probe._swap_creates_match(index, other):
					continue
				var trial := Game.new(level)
				trial.attempt_swap(index, other)
				assert(trial.state == "playing", "%s is won by one move %d-%d" % [level.id, index, other])

	# The held item follows the finger; its neighbour gives way.
	var hint: Dictionary = game.get_hint_move()
	var first := int(hint.first)
	var second := int(hint.second)
	var step: Vector2 = board._between(first, second)
	board._gesture_index = first
	board._lift(first)
	assert(not board._entering)
	board._drag_to(step * 0.6)
	assert(_offset(board, first).distance_to(step * 0.6) < 1.0, "The item must be under the finger")
	assert(_offset(board, second).dot(step) < 0.0, "The neighbour must yield")
	assert(board._drag_target == second)
	board._cancel_gesture()
	await create_timer(0.25).timeout
	assert(_offset(board, first).length() < 0.01 and _offset(board, second).length() < 0.01, "A dropped item returns home")

	# A refused move costs nothing and leaves every item where it was.
	var moves: int = game.moves_left
	var refused := _refused_pair(game)
	await board._play_result(game.attempt_swap(refused[0], refused[1]), refused[0], refused[1])
	assert(game.moves_left == moves and not board.input_locked)
	assert(_offset(board, refused[0]) == Vector2.ZERO and board.stacks[refused[0]].scale == Vector2.ONE)

	# Collected items reach the goal, whose label never runs ahead of the game.
	await board._play_result(game.attempt_swap(first, second), first, second)
	await create_timer(0.7).timeout
	assert(not board.fx.is_busy(), "Lights must burn out")
	assert(board.moves_label.text == str(game.moves_left))
	for index in board.cells.size():
		assert(_offset(board, index) == Vector2.ZERO and board.stacks[index].visible, "Cell %d kept a motion" % index)

	# The win is celebrated first and reported once.
	var won := {"count": 0}
	board.level_won.connect(func() -> void: won.count += 1)
	for objective: Dictionary in game.level_data.objectives:
		objective.target = 1
		game.collected_by_tile[str(objective.tile)] = 1
	var last: Dictionary = game.get_hint_move()
	var result: Dictionary = game.attempt_swap(int(last.first), int(last.second))
	assert(bool(result.won))
	board._play_result(result, int(last.first), int(last.second))
	await process_frame
	assert(won.count == 0 and board.input_locked)
	for _tick in 100:
		if won.count > 0:
			break
		await create_timer(0.1).timeout
	assert(won.count == 1, "The win must be reported exactly once")
	opened[0].queue_free()
	await process_frame
	print("Raven Match-3 phone board, tile motion and celebration smoke passed")
	quit()


func _offset(board: Control, index: int) -> Vector2:
	return Vector2(board.stacks[index].offset_left, board.stacks[index].offset_top)


func _refused_pair(game: RefCounted) -> Array:
	var columns := int(game.level_data.columns)
	for index in game.tiles.size():
		if index % columns == columns - 1:
			continue
		var trial := Game.new(game.level_data)
		if str(trial.attempt_swap(index, index + 1).get("reason", "")) == "no-match":
			return [index, index + 1]
	return []
