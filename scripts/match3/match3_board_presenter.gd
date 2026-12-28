extends VBoxContainer
## Shared Match-3 board presenter extracted from the UPDS Match3Screen contract.
## Donor: bezdredoff/UPDS-godot scripts/match3/match3_screen.gd
## blob: 76b42df35d4857f242d3f6bc06b9f989d43ad0a3
## Reuses UPDS game frames, board-shape and motion layer unchanged.
## Holds only transient UI; Raven reducer remains the sole campaign authority.
signal level_won
signal target_cell_selected(index: int)
signal board_feedback(message: String)
signal audio_cue(cue: String)

const Drag = preload("res://scripts/match3/match3_drag_model.gd")
const Shape = preload("res://scripts/match3/match3_board_shape.gd")
const MotionScene = preload("res://scenes/match3_tile_motion_layer.tscn")
const FrameVisuals = preload("res://scripts/match3/match3_frame_visuals.gd")
const MobileLayout = preload("res://scripts/match3/match3_mobile_layout.gd")

# UPDS board surface: dark glass over the room, a thin grid and no colour behind
# the items, so every item is told apart by its own silhouette and colour.
const CELL_GAP := 3
const CELL_FILL := Color("4a2f5a59")
const CELL_FILL_BLOCKED := Color("120a1ab8")
const CELL_FILL_SELECTED := Color("e3bd6a66")
const CELL_LINE := Color("c9a86a4d")

var game: RefCounted
var skin: Dictionary = {}
var board_area: Control
var grid: GridContainer
var motion_layer: Control
var impact_layer: Control
var outline: Control
var feedback: Label
var objective: Label
var moves_label: Label
var separate_hud := false
var goal_labels: Array[Label] = []
var hint_button: Button
var help_button: Button
var help_panel: PanelContainer
var help_dialog: AcceptDialog
var retry_button: Button
var motion_button: Button
var help_open := false
var cells: Array[Button] = []
var stacks: Array[Control] = []
var selected_index := -1
var highlighted: Array[int] = []
var input_locked := false
var reduced_motion := false
var _gesture_index := -1
var _gesture_start := Vector2.ZERO
var _gesture_kind := ""
var _gesture_touch := -1
var _last_touch_ms := -10000
var _cell_size := 48.0
var _layout_width := -1.0
var _completed := false
var target_selection_mode := false


# The OS/browser may swallow the release event while this window loses focus.
# Never let a stale swipe finish after returning to the game.
func _ready() -> void:
	var window := get_window()
	if window != null and not window.focus_exited.is_connected(_cancel_gesture):
		window.focus_exited.connect(_cancel_gesture)


func _notification(what: int) -> void:
	# Mobile suspension and app switching may not emit a touch cancellation.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _gesture_index >= 0:
			_cancel_gesture()


func setup(next_game: RefCounted, theme: Dictionary) -> void:
	game = next_game
	skin = theme.duplicate(true)
	add_theme_constant_override("separation", 8)
	_build()
	resized.connect(_on_board_resized)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree():
			_gesture_index = -1
			_gesture_kind = ""
			_gesture_touch = -1
			selected_index = -1
			highlighted.clear()
			if help_dialog.visible: help_dialog.hide())
	_paint_live()
	call_deferred("_on_board_resized")


func _build() -> void:
	objective = Label.new()
	objective.name = "Match3Objectives"
	objective.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.add_theme_color_override("font_color", Color("f0dfbd"))
	add_child(objective)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(center)
	var cols := int(game.level_data.columns)
	var rows := int(game.level_data.rows)
	_cell_size = MobileLayout.tile_size(350.0, cols)
	var extent := MobileLayout.board_extent(_cell_size, cols, rows)
	board_area = Control.new()
	board_area.name = "UPDSBoardArea"
	board_area.custom_minimum_size = extent
	board_area.size = extent
	board_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(board_area)
	grid = GridContainer.new()
	grid.name = "BoardGrid"
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", CELL_GAP)
	grid.add_theme_constant_override("v_separation", CELL_GAP)
	grid.size = extent
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_area.add_child(grid)
	for index in cols * rows:
		var cell := Button.new()
		cell.name = "Cell_%d" % index
		cell.focus_mode = Control.FOCUS_NONE
		cell.custom_minimum_size = Vector2(_cell_size, _cell_size)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		var style := StyleBoxFlat.new()
		style.bg_color = CELL_FILL
		style.border_color = CELL_LINE
		style.set_border_width_all(1)
		style.set_corner_radius_all(3)
		cell.add_theme_stylebox_override("normal", style)
		cell.add_theme_stylebox_override("hover", style)
		cell.add_theme_stylebox_override("pressed", style)
		grid.add_child(cell)
		# Follow UPDS Match3Screen: bind input to each actual tile Control,
		# not only the scene-wide _input handler (unreliable over ScrollContainer).
		cell.gui_input.connect(_on_cell_gui_input.bind(index))
		var stack := Control.new()
		stack.name = "TileStack"
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(stack)
		stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var label := Label.new()
		label.name = "Glyph"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 21)
		label.add_theme_color_override("font_color", Color("15151d"))
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var tile_image := TextureRect.new()
		tile_image.name = "TileImage"
		tile_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tile_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tile_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# The art is several times larger than a cell on an ordinary screen.
		tile_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tile_image.visible = false
		stack.add_child(tile_image)
		tile_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tile_image.offset_left = 1
		tile_image.offset_top = 1
		tile_image.offset_right = -1
		tile_image.offset_bottom = -1
		# Drawn icons, anchored in fractions so they scale with the cell.
		_add_tile_icon(stack, "BlockerIcon", Rect2(0.0, 0.0, 1.0, 1.0)).modulate.a = 0.75
		_add_tile_icon(stack, "SpecialBadge", Rect2(0.0, 0.0, 1.0, 1.0))
		_add_tile_icon(stack, "DeliverBadge", Rect2(0.60, 0.58, 0.38, 0.38))
		var blocker_badge := Label.new()
		blocker_badge.name = "BlockerBadge"
		blocker_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		blocker_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		blocker_badge.add_theme_color_override("font_color", Color("ffffff"))
		blocker_badge.add_theme_font_size_override("font_size", 15)
		blocker_badge.add_theme_color_override("font_outline_color", Color("2a1420"))
		blocker_badge.add_theme_constant_override("outline_size", 7)
		stack.add_child(blocker_badge)
		blocker_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		blocker_badge.offset_left = 2.0
		blocker_badge.offset_top = 0.0
		blocker_badge.offset_right = 23.0
		blocker_badge.offset_bottom = 23.0
		# UPDS parity: hinted tiles draw a distinct white-gold inner ring above
		# the tile art, inside the teal glow border set by _paint_selection.
		var hint_ring := Panel.new()
		hint_ring.name = "HintRing"
		hint_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint_ring.z_index = 20
		hint_ring.visible = false
		hint_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hint_ring.offset_left = 2.0
		hint_ring.offset_top = 2.0
		hint_ring.offset_right = -2.0
		hint_ring.offset_bottom = -2.0
		var ring_style := StyleBoxFlat.new()
		ring_style.bg_color = Color(0, 0, 0, 0)
		ring_style.border_color = Color("fff8d7")
		ring_style.set_border_width_all(2)
		hint_ring.add_theme_stylebox_override("panel", ring_style)
		cell.add_child(hint_ring)
		cells.append(cell)
		stacks.append(stack)

	outline = Shape.new()
	outline.name = "UPDSBoardShape"
	outline.size = extent
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.z_index = 2
	board_area.add_child(outline)
	outline.configure(rows, cols, game.level_data.get("boardHoles", []), false)
	motion_layer = MotionScene.instantiate() as Control
	motion_layer.name = "UPDSTileMotion"
	motion_layer.z_index = 4
	motion_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_area.add_child(motion_layer)
	motion_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	impact_layer = Control.new()
	impact_layer.name = "UPDSClearImpacts"
	impact_layer.z_index = 5
	impact_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board_area.add_child(impact_layer)
	impact_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	feedback = Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback.add_theme_color_override("font_color", Color("c0dab7"))
	add_child(feedback)
	hint_button = Button.new()
	hint_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_button.text = str(skin.get("hint", "Показать подсказку"))
	hint_button.custom_minimum_size.y = MobileLayout.MIN_TAP
	hint_button.pressed.connect(show_hint)
	add_child(hint_button)

	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 6)
	add_child(toolbar)
	help_button = Button.new()
	help_button.text = str(skin.get("help_button", "Как играть"))
	help_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_button.custom_minimum_size.y = MobileLayout.MIN_TAP
	help_button.pressed.connect(toggle_help)
	toolbar.add_child(help_button)
	motion_button = Button.new()
	motion_button.text = str(skin.get("motion_on", "Анимация: вкл."))
	motion_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	motion_button.custom_minimum_size.y = MobileLayout.MIN_TAP
	motion_button.pressed.connect(toggle_motion)
	toolbar.add_child(motion_button)
	retry_button = Button.new()
	retry_button.name = "RetryButton"
	retry_button.text = str(skin.get("retry", "Попробовать снова"))
	retry_button.custom_minimum_size.y = MobileLayout.MIN_TAP
	retry_button.pressed.connect(retry_level)
	retry_button.visible = false
	add_child(retry_button)
	help_dialog = AcceptDialog.new()
	help_dialog.name = "Match3HelpModal"
	help_dialog.title = str(skin.get("help_title", "Как играть"))
	var help_copy := "\n\n".join([
		str(skin.get("help_intro", "")),
		str(skin.get("help_blockers", "")),
		str(skin.get("help_specials", "")),
		str(skin.get("help_goal", ""))
	])
	# UPDS help is a bounded scrollable card. AcceptDialog.dialog_text uses
	# an unwrapped Label and can force the Web popup wider than the canvas.
	var help_text := RichTextLabel.new()
	help_text.name = "Match3HelpText"
	help_text.bbcode_enabled = false
	help_text.text = help_copy
	help_text.scroll_active = true
	help_text.custom_minimum_size = Vector2(240, 200)
	help_dialog.add_child(help_text)
	help_dialog.ok_button_text = str(skin.get("help_close", "Закрыть"))
	help_dialog.min_size = Vector2i(280, 340)
	# Includes Esc/cancel, window close and programmatic hide. A modal must
	# never leave the board permanently locked after disappearing.
	help_dialog.visibility_changed.connect(func() -> void:
		if not help_dialog.visible: _on_help_modal_closed())
	add_child(help_dialog)
	help_panel = PanelContainer.new()
	help_panel.name = "Match3HelpPanel"
	help_panel.visible = false
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("2b2634")
	panel_style.border_color = Color("a88b66")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(7)
	panel_style.set_content_margin_all(12)
	help_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(help_panel)
	var help_content := VBoxContainer.new()
	help_content.add_theme_constant_override("separation", 9)
	help_panel.add_child(help_content)
	help_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for key in ["help_title", "help_intro", "help_blockers", "help_specials", "help_goal"]:
		var paragraph := Label.new()
		paragraph.name = key
		paragraph.text = str(skin.get(key, ""))
		paragraph.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		paragraph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		paragraph.add_theme_color_override("font_color", Color("e9ddca"))
		paragraph.add_theme_font_size_override("font_size", 16 if key == "help_title" else 13)
		help_content.add_child(paragraph)
	var close_button := Button.new()
	close_button.text = str(skin.get("help_close", "Закрыть"))
	close_button.custom_minimum_size.y = MobileLayout.MIN_TAP
	close_button.pressed.connect(toggle_help)
	help_content.add_child(close_button)




func _add_tile_icon(stack: Control, node_name: String, area: Rect2) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = node_name
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.visible = false
	stack.add_child(icon)
	icon.anchor_left = area.position.x
	icon.anchor_top = area.position.y
	icon.anchor_right = area.end.x
	icon.anchor_bottom = area.end.y
	return icon


## Replace the plain goal text with one line per goal and a picture of the item
## to look for. Used only when the skin describes every goal of this level.
func show_goal_rows(slot: Container) -> void:
	var goals: Array = skin.get("goals", [])
	if goals.is_empty() or goals.size() != game.level_data.get("objectives", []).size():
		return
	objective.hide()
	for goal: Dictionary in goals:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		slot.add_child(row)
		for texture: Texture2D in goal.icons:
			var icon := TextureRect.new()
			icon.texture = texture
			icon.custom_minimum_size = Vector2(22, 22)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(icon)
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_color", Color("#4a1a2c"))
		label.add_theme_font_size_override("font_size", 13)
		row.add_child(label)
		goal_labels.append(label)


func _on_board_resized() -> void:
	# Deferred resize notifications can arrive after a board is detached during
	# level completion or a scene change. The viewport is no longer available.
	if not is_inside_tree():
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	# The VBox/ScrollContainer determines the true available content width.
	# One deferred reflow avoids reacting to intermediate zero-width layout.
	var width := size.x
	if width < 100.0:
		width = MobileLayout.content_width(viewport.get_visible_rect().size.x)
	apply_available_width(width)


func apply_available_width(available_width: float) -> void:
	if game == null or board_area == null:
		return
	var columns := int(game.level_data.columns)
	var rows := int(game.level_data.rows)
	var next_size := MobileLayout.tile_size(available_width, columns)
	if is_equal_approx(next_size, _cell_size) and is_equal_approx(_layout_width, available_width):
		return
	_layout_width = available_width
	_cell_size = next_size
	var next_extent := MobileLayout.board_extent(next_size, columns, rows)
	board_area.custom_minimum_size = next_extent
	board_area.size = next_extent
	grid.size = next_extent
	outline.size = next_extent
	for cell in cells:
		cell.custom_minimum_size = Vector2(next_size, next_size)
		var glyph := cell.get_node("TileStack/Glyph") as Label
		glyph.add_theme_font_size_override("font_size", clampi(int(next_size * 0.44), 12, 21))
	# Full-rect child layers follow board_area automatically; avoid rebuilding
	# nodes or reseeding the UPDS game when rotating / resizing the viewport.


func toggle_help() -> void:
	if input_locked:
		return
	audio_cue.emit("uiClick")
	help_open = not help_open
	# Keep the legacy inline help tree hidden; do not expand the board
	# layout when showing instructions.
	help_panel.visible = false
	if help_open:
		help_dialog.popup_centered_ratio(0.86)
	else:
		help_dialog.hide()
	selected_index = -1
	highlighted.clear()
	_gesture_index = -1
	_gesture_kind = ""
	_paint_selection()
	_refresh_controls()


func _on_help_modal_closed() -> void:
	help_open = false
	help_panel.visible = false
	_refresh_controls()


func _on_cell_gui_input(event: InputEvent, index: int) -> void:
	if game == null or not is_visible_in_tree() or input_locked or help_open or str(game.state) != "playing":
		return
	var position := Vector2.ZERO
	var kind := ""
	var is_press := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		kind = "mouse"
		is_press = event.pressed
		position = cells[index].get_global_transform_with_canvas() * event.position
	elif event is InputEventScreenTouch:
		kind = "touch"
		is_press = event.pressed
		position = cells[index].get_global_transform_with_canvas() * event.position
	else:
		return
	# Match _input ownership for direct GUI dispatch. A Web compatibility
	# mouse press can arrive before the real touch press; the finger must take
	# ownership, and any trailing synthetic mouse release must be ignored.
	if kind == "touch":
		_last_touch_ms = Time.get_ticks_msec()
		if is_press and _gesture_kind == "mouse":
			_cancel_gesture()
	elif Time.get_ticks_msec() - _last_touch_ms < 650:
		return
	var targetable: bool = target_selection_mode and game._is_active(index) and (not game.tiles[index].is_empty() or int(game.blocker_layers[index]) > 0)
	if is_press and _gesture_index < 0 and (targetable or game.can_interact_with_tile(index)):
		_gesture_index = index
		_gesture_start = position
		_gesture_kind = kind
		_gesture_touch = event.index if event is InputEventScreenTouch else -1
		accept_event()
	elif not is_press and _gesture_index >= 0 and _gesture_kind == kind and (kind != "touch" or event.index == _gesture_touch):
		if event is InputEventScreenTouch and event.canceled:
			_cancel_gesture()
		else:
			_finish_gesture(position)
		accept_event()


func _cancel_gesture() -> void:
	_gesture_index = -1
	_gesture_kind = ""
	_gesture_touch = -1
	highlighted.clear()
	_paint_selection()


func _finish_gesture(position: Vector2) -> void:
	var start := _gesture_index
	if start < 0:
		return
	if target_selection_mode:
		_gesture_index = -1
		_gesture_kind = ""
		_gesture_touch = -1
		tap_cell(start)
		return
	var target := Drag.target_for_drag(start, position - _gesture_start, _cell_size,
		int(game.level_data.columns), int(game.level_data.rows), Callable(game, "_is_active"))
	_gesture_index = -1
	_gesture_kind = ""
	_gesture_touch = -1
	highlighted.clear()
	if target >= 0:
		selected_index = -1
		_commit_swap(start, target)
	else:
		tap_cell(start)


func toggle_motion() -> void:
	if input_locked:
		return
	set_reduced_motion(not reduced_motion)
	feedback.text = motion_button.text


func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled
	if reduced_motion and is_instance_valid(motion_layer):
		motion_layer.call("cancel_motions")
		_clear_impacts()
	motion_button.text = str(skin.get("motion_off" if reduced_motion else "motion_on", "Анимация"))


func set_interaction_blocked(blocked: bool) -> void:
	input_locked = blocked
	if blocked:
		_gesture_index = -1
		_gesture_kind = ""
		_gesture_touch = -1
		selected_index = -1
		highlighted.clear()
		_paint_selection()
	_refresh_controls()


func set_target_selection_mode(enabled: bool) -> void:
	target_selection_mode = enabled
	selected_index = -1
	_paint_live()


func play_booster_result(result: Dictionary, index: int) -> void:
	_play_result(result, index, index)


func retry_level() -> void:
	if input_locked or str(game.state) != "lost":
		return
	audio_cue.emit("uiClick")
	motion_layer.call("cancel_motions")
	_clear_impacts()
	game.reset()
	_completed = false
	selected_index = -1
	highlighted.clear()
	_gesture_index = -1
	_gesture_kind = ""
	feedback.text = str(skin.get("retry_message", "Новая попытка"))
	_paint_live()


func _refresh_controls() -> void:
	if is_instance_valid(hint_button):
		hint_button.disabled = input_locked or help_open or str(game.state) != "playing"
		# After a loss the retry button takes the place of the hint.
		hint_button.visible = str(game.state) != "lost"
	if is_instance_valid(retry_button):
		retry_button.visible = str(game.state) == "lost" and not _completed
		retry_button.disabled = input_locked
	if is_instance_valid(motion_button):
		motion_button.disabled = input_locked


func _input(event: InputEvent) -> void:
	if game == null or not is_visible_in_tree() or input_locked or help_open or str(game.state) != "playing":
		return
	var position := Vector2.ZERO
	var kind := ""
	var is_press := false
	var is_release := false
	var is_move := false
	var touch_index := -1
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		kind = "mouse"
		position = event.position
		is_press = event.pressed
		is_release = not event.pressed
	elif event is InputEventMouseMotion:
		kind = "mouse"
		position = event.position
		is_move = true
	elif event is InputEventScreenTouch:
		kind = "touch"
		position = event.position
		touch_index = event.index
		is_press = event.pressed
		is_release = not event.pressed
	elif event is InputEventScreenDrag:
		kind = "touch"
		position = event.position
		touch_index = event.index
		is_move = true
	else:
		return
	# On mobile Godot can synthesize mouse events after touch events. Never
	# interpret both streams as two independent tile selections.
	if kind == "touch":
		_last_touch_ms = Time.get_ticks_msec()
		# Web browsers may dispatch a compatibility mouse press immediately
		# before the real touch event. Let the finger take ownership of that
		# gesture, then suppress the trailing mouse stream below.
		if is_press and _gesture_kind == "mouse":
			_gesture_index = -1
			_gesture_kind = ""
	elif Time.get_ticks_msec() - _last_touch_ms < 650:
		return
	if is_press:
		if _gesture_index >= 0 or _gesture_kind == "touch" and kind == "mouse":
			return
		var index := _index_at(position)
		var targetable: bool = index >= 0 and target_selection_mode and game._is_active(index) and (not game.tiles[index].is_empty() or int(game.blocker_layers[index]) > 0)
		if index < 0 or not (targetable or game.can_interact_with_tile(index)):
			return
		_gesture_index = index
		_gesture_start = position
		_gesture_kind = kind
		_gesture_touch = touch_index
		get_viewport().set_input_as_handled()
	elif _gesture_index >= 0 and kind == _gesture_kind and (kind != "touch" or touch_index == _gesture_touch):
		if is_move:
			var target := Drag.preview_target(_gesture_index, position - _gesture_start, _cell_size, int(game.level_data.columns), int(game.level_data.rows), Callable(game, "_is_active"))
			highlighted.clear()
			highlighted.append(_gesture_index)
			if target >= 0:
				highlighted.append(target)
			_paint_selection()
		elif is_release:
			if event is InputEventScreenTouch and event.canceled:
				_cancel_gesture()
			else:
				_finish_gesture(position)
			get_viewport().set_input_as_handled()


func _index_at(position: Vector2) -> int:
	for i in cells.size():
		if cells[i].visible and cells[i].get_global_rect().has_point(position):
			return i
	return -1


func tap_cell(index: int) -> void:
	if input_locked or help_open or str(game.state) != "playing":
		return
	if target_selection_mode:
		target_selection_mode = false
		selected_index = -1
		_paint_selection()
		target_cell_selected.emit(index)
		return
	if not game.can_interact_with_tile(index): return
	if selected_index < 0:
		selected_index = index
		_paint_selection()
		return
	var first := selected_index
	selected_index = -1
	if first == index:
		if not str(game.specials[index]).is_empty():
			_play_result(game.attempt_special_activation(index), index, index)
		else:
			_paint_selection()
		return
	if Drag.neighbour(first, "left", int(game.level_data.columns), int(game.level_data.rows), Callable(game, "_is_active")) == index or Drag.neighbour(first, "right", int(game.level_data.columns), int(game.level_data.rows), Callable(game, "_is_active")) == index or Drag.neighbour(first, "up", int(game.level_data.columns), int(game.level_data.rows), Callable(game, "_is_active")) == index or Drag.neighbour(first, "down", int(game.level_data.columns), int(game.level_data.rows), Callable(game, "_is_active")) == index:
		_commit_swap(first, index)
	else:
		selected_index = index
		_paint_selection()


func _commit_swap(first: int, second: int) -> void:
	if input_locked:
		return
	_play_result(game.attempt_swap(first, second), first, second)


func show_hint() -> void:
	if input_locked or help_open or str(game.state) != "playing":
		return
	audio_cue.emit("hint")
	var hint: Dictionary = game.get_hint_move()
	highlighted.clear()
	if hint.is_empty():
		feedback.text = str(skin.get("no_hint", "Нет доступных ходов"))
	else:
		highlighted.append(int(hint.first))
		highlighted.append(int(hint.second))
		feedback.text = str(skin.get("hint_message", "Подсвечен возможный ход"))
	selected_index = -1
	_paint_selection()



func _clear_impacts() -> void:
	if not is_instance_valid(impact_layer):
		return
	for child in impact_layer.get_children():
		impact_layer.remove_child(child)
		child.queue_free()


func _show_clear_impacts(frame: Dictionary) -> void:
	_clear_impacts()
	var feedback_kind := str(frame.get("feedback", ""))
	var special_icons: Dictionary = skin.get("special_icons", {})
	for index in FrameVisuals.cleared_indices(frame, cells.size()):
		if not cells[index].visible:
			continue
		var special := FrameVisuals.special_at(frame, index)
		var flash := ColorRect.new()
		flash.name = "ClearImpact_%d" % index
		flash.position = cells[index].position
		flash.size = cells[index].size
		flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		flash.color = FrameVisuals.impact_color(special, feedback_kind)
		flash.modulate.a = 0.44 if not special.is_empty() else 0.65
		impact_layer.add_child(flash)
		if not special.is_empty():
			var icon := TextureRect.new()
			icon.texture = special_icons.get(special) as Texture2D
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			flash.add_child(icon)
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var fade := create_tween()
		fade.tween_property(flash, "modulate:a", 0.0, 0.18)
		fade.tween_callback(flash.queue_free)


func _play_result(result: Dictionary, first: int, second: int) -> void:
	input_locked = true
	highlighted.clear()
	selected_index = -1
	if not bool(result.get("valid", false)):
		var reason := str(result.get("reason", ""))
		var key := "invalid_blocked" if reason == "blocked" else "invalid_adjacent" if reason == "not-adjacent" else "invalid"
		feedback.text = str(skin.get(key, "Этот ход не даёт комбинацию"))
		_paint_selection()
		input_locked = false
		_refresh_controls()
		audio_cue.emit("invalidSwap")
		board_feedback.emit(feedback.text)
		return
	var primary_feedback := str(result.get("primaryFeedback", "match"))
	audio_cue.emit("special" if primary_feedback == "special" else "match")
	feedback.text = str(skin.get("matched", "Комбинация!"))
	if not reduced_motion:
		for raw in result.get("frames", []):
			var frame: Dictionary = raw
			var phase := str(frame.get("phase", ""))
			_paint_frame(frame)
			var message := FrameVisuals.phase_feedback(frame, skin)
			if not message.is_empty():
				feedback.text = message
			if phase == "swap":
				await get_tree().create_timer(0.12).timeout
			elif phase == "clear":
				_show_clear_impacts(frame)
				for idx in frame.get("cleared", []):
					var cell_index := int(idx)
					if cell_index >= 0 and cell_index < stacks.size():
						stacks[cell_index].modulate.a = 0.35
				await get_tree().create_timer(0.10).timeout
			elif phase == "settle":
				_clear_impacts()
				await get_tree().process_frame
				for raw_motion in frame.get("motions", []):
					var motion: Dictionary = raw_motion
					var index := int(motion.get("index", -1))
					if index >= 0 and index < stacks.size():
						var bounded := motion.duplicate()
						bounded["clipRect"] = FrameVisuals.clip_for_motion(
							motion, int(game.level_data.columns), int(game.level_data.rows),
							stacks[index].size, 3.0)
						motion_layer.call("animate_tile", stacks[index], bounded, 0.22)
				await get_tree().create_timer(0.23).timeout
				motion_layer.call("cancel_motions")
			elif phase == "reshuffle":
				await get_tree().create_timer(0.1).timeout
	_clear_impacts()
	_paint_live()
	if int(result.get("cascades", 0)) >= 2:
		feedback.text = "%s ×%d" % [str(skin.get("chain", "Цепочка")), int(result.cascades)]
		audio_cue.emit("cascade")
	if bool(result.get("won", false)) and not _completed:
		_completed = true
		feedback.text = str(skin.get("won", "Подготовка завершена"))
		audio_cue.emit("win")
		level_won.emit()
	elif bool(result.get("lost", false)):
		feedback.text = str(skin.get("lost", "Попробуйте ещё раз"))
		audio_cue.emit("lose")
		# Do not reset the board until the player explicitly requests a retry.
		# Only the Raven reducer owns first-clear rewards, never this UI.
	input_locked = false
	_refresh_controls()
	board_feedback.emit(feedback.text)


func _paint_frame(frame: Dictionary) -> void:
	_paint_board(frame.get("tiles", game.tiles), frame.get("specials", game.specials), frame.get("blockers", game.blocker_layers), frame.get("ingredients", game.ingredients))


func _paint_live() -> void:
	_paint_board(game.tiles, game.specials, game.blocker_layers, game.ingredients)
	var descriptions: Array[String] = []
	var objectives: Array = game.level_data.get("objectives", [])
	for index in objectives.size():
		var entry: Dictionary = objectives[index]
		var label := str(entry.get("label", entry.get("tile", entry.get("kind", ""))))
		var target := int(entry.get("target", 0))
		var value := int(game.objective_value(index))
		descriptions.append("%s %d/%d" % [label, mini(target, value), target])
		if index < goal_labels.size():
			goal_labels[index].text = "%s %d/%d" % [str(skin.goals[index].text), mini(target, value), target]
	if separate_hud and is_instance_valid(moves_label):
		objective.text = "  ·  ".join(descriptions)
		moves_label.text = str(game.moves_left)
	else:
		# Preserve the isolated presenter/QA contract; the full-screen
		# UPDS-style shell alone opts into separate Goal and Moves cards.
		objective.text = "  ·  ".join(descriptions) + "\n%s %d" % [str(skin.get("moves", "Ходы:")), int(game.moves_left)]
	_paint_selection()
	_refresh_controls()


func _paint_board(tiles: Array, specials: Array, blockers: Array, ingredients: Array) -> void:
	var tile_images: Dictionary = skin.get("tile_images", {})
	var tile_names: Dictionary = skin.get("tile_names", {})
	for i in cells.size():
		var cell := cells[i]
		var stack := stacks[i]
		stack.modulate = Color.WHITE
		stack.visible = true
		# A hole must keep its place: GridContainer skips hidden children, and
		# that would shift every later tile. JSON holes are floats, so ask the
		# game instead of searching the raw array for an int.
		var active: bool = game._is_active(i)
		cell.modulate.a = 1.0 if active else 0.0
		cell.mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
		if not active:
			cell.disabled = true
			cell.tooltip_text = ""
			continue
		var tile := str(tiles[i])
		var ingredient := str(ingredients[i])
		var item := ingredient if not ingredient.is_empty() else tile
		var special := str(specials[i])
		var blocker_layers := int(blockers[i])
		var glyph := stack.get_node("Glyph") as Label
		var tile_image := stack.get_node("TileImage") as TextureRect
		tile_image.texture = tile_images.get(item, null) as Texture2D
		tile_image.visible = tile_image.texture != null
		# Text is only the fallback for a skin without art for this item.
		glyph.text = str(tile_names.get(item, item)).left(1).to_upper()
		glyph.visible = tile_image.texture == null
		var special_badge := stack.get_node("SpecialBadge") as TextureRect
		special_badge.texture = skin.get("special_icons", {}).get(special) as Texture2D
		special_badge.visible = not special.is_empty()
		# As on the UPDS board, a special item replaces the tile picture.
		if special_badge.texture != null:
			tile_image.hide()
		var deliver_badge := stack.get_node("DeliverBadge") as TextureRect
		deliver_badge.texture = skin.get("deliver_icon") as Texture2D
		deliver_badge.visible = not ingredient.is_empty()
		var blocker_icon := stack.get_node("BlockerIcon") as TextureRect
		blocker_icon.texture = skin.get("blocker_icon") as Texture2D
		blocker_icon.visible = blocker_layers > 0
		var blocker_badge := stack.get_node("BlockerBadge") as Label
		blocker_badge.text = str(blocker_layers)
		blocker_badge.visible = blocker_layers > 0
		var description := str(tile_names.get(item, item))
		if not special.is_empty():
			description += " · %s" % str(skin.get("special_names", {}).get(special, special))
		if blocker_layers > 0:
			description += " · " + str(skin.get("blocker", "%d")) % blocker_layers
		cell.tooltip_text = description
		var selectable: bool = game.can_interact_with_tile(i)
		if target_selection_mode:
			selectable = game._is_active(i) and (not tile.is_empty() or blocker_layers > 0)
		cell.disabled = not selectable or str(game.state) != "playing"
		var style := (cell.get_theme_stylebox("normal") as StyleBoxFlat).duplicate() as StyleBoxFlat
		style.bg_color = CELL_FILL
		cell.set_meta("deliver", not ingredient.is_empty())
		if blocker_layers > 0:
			style.bg_color = CELL_FILL_BLOCKED
			style.border_color = Color("d5aa79")
			style.set_border_width_all(2)
		cell.add_theme_stylebox_override("disabled", style)
		cell.add_theme_stylebox_override("normal", style)
		cell.add_theme_stylebox_override("hover", style)
		cell.add_theme_stylebox_override("pressed", style)


func _paint_selection() -> void:
	for i in cells.size():
		var style := (cells[i].get_theme_stylebox("normal") as StyleBoxFlat).duplicate() as StyleBoxFlat
		var selected := i == selected_index
		var hinted := highlighted.has(i)
		var blocked := int(game.blocker_layers[i]) > 0
		# UPDS parity (donor match3_screen.gd _render_board): selection is a
		# gold lift, while the hint and live drag preview use a distinct teal
		# glow plus inner ring so the two hinted tiles are unmistakable.
		style.shadow_color = Color(0, 0, 0, 0)
		style.shadow_size = 0
		style.shadow_offset = Vector2.ZERO
		if selected:
			style.border_color = Color("f5e8c8")
			style.set_border_width_all(4)
			style.bg_color = CELL_FILL_SELECTED
		elif hinted:
			style.border_color = Color("7ddfd8")
			style.set_border_width_all(3)
			style.shadow_color = Color("7ddfd8")
			style.shadow_size = 15
		else:
			var deliver: bool = cells[i].get_meta("deliver", false)
			style.border_color = Color("d5aa79") if blocked else Color("f0c969") if deliver else CELL_LINE
			style.set_border_width_all(2 if blocked else 3 if deliver else 1)
		cells[i].add_theme_stylebox_override("normal", style)
		cells[i].add_theme_stylebox_override("hover", style)
		cells[i].add_theme_stylebox_override("pressed", style)
		cells[i].add_theme_stylebox_override("disabled", style)
		var ring := cells[i].get_node_or_null("HintRing") as Panel
		if ring != null:
			ring.visible = hinted
