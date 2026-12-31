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
const BoardFx = preload("res://scripts/match3/match3_board_fx.gd")
const Callout = preload("res://scripts/match3/match3_callout.gd")
const CssMotion = preload("res://scripts/ui/css_motion.gd")
const FrameVisuals = preload("res://scripts/match3/match3_frame_visuals.gd")
const MobileLayout = preload("res://scripts/match3/match3_mobile_layout.gd")

# UPDS board surface: dark glass over the room, a thin grid and no colour behind
# the items, so every item is told apart by its own silhouette and colour.
const CELL_GAP := 3
const CELL_FILL := Color("8a62c83d")
const CELL_FILL_BLOCKED := Color("120a1ab8")
const CELL_FILL_SELECTED := Color("e3bd6a66")
const TITLE_FONT = preload("res://assets/raven/ui/fonts/title_font.tres")
const DONE_ICON = preload("res://assets/raven/ui/icons/check.svg")
const CELL_LINE := Color("a582d438")

# Timing and curves of UPDS match3_screen.gd (UPDS-godot@3deed62, blob 76b42df3).
const SWAP_SECONDS := 0.15
const CLEAR_SECONDS := 0.28
const SETTLE_SECONDS := 0.32
const RESHUFFLE_SECONDS := 0.46
const HOLD_SECONDS := 0.42
const SELECT_SECONDS := 0.12
const ENTER_SECONDS := 0.38
const EASE_MOVE := [0.22, 0.72, 0.22, 1.0]
const EASE_CLEAR := [0.2, 0.72, 0.18, 1.0]
const EASE_SOFT := [0.25, 0.1, 0.25, 1.0]
## A held item follows the finger almost to the next cell, and that cell yields.
const DRAG_REACH := 0.94
const DRAG_YIELD := 0.18
const LOW_MOVES := 5
const SPENT_TINT := Color(0.55, 0.5, 0.6)
const REMARK_SECONDS := 3.6

var game: RefCounted
var skin: Dictionary = {}
var board_area: Control
var grid: GridContainer
var motion_layer: Control
var impact_layer: Control
var fx: Control
var callout: Control
## Set by the full screen shell: Evelyn's line, her portrait and the goal icons.
var remark_label: Label
var remark_portrait: Control
var goal_icons: Array[Control] = []
var outline: Control
var feedback: Label
var objective: Label
var moves_label: Label
var separate_hud := false
## The full screen shell decides the size, because it also knows the free height.
var sized_by_shell := false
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
## A move is still being shown. A dialog that closes meanwhile must not end that.
var _playing_move := false
## A dialog or a card lies over the board.
var _covered := false
var reduced_motion := false
var _gesture_index := -1
var _gesture_start := Vector2.ZERO
var _gesture_kind := ""
var _gesture_touch := -1
var _last_touch_ms := -10000
var _cell_size := 48.0
var _layout_width := -1.0
var _completed := false
var _box_styles: Dictionary = {}
var _shown_tiles: Array = []
var _shown_specials: Array = []
var _shown_blockers: Array = []
var _shown_ingredients: Array = []
var _goal_values: Array[int] = []
var _stack_tweens: Dictionary = {}
var _cell_tweens: Dictionary = {}
var _drag_target := -1
var _alive_time := 0.0
var _entering := false
var _low_moves_said := false
var _fiction := ""
var _remark_serial := 0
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
	# A container would demand the board's width from the page, and the page could
	# then never tell a board that has grown too wide to shrink again.
	var center := Control.new()
	center.name = "BoardRow"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(center)
	var cols := int(game.level_data.columns)
	var rows := int(game.level_data.rows)
	_cell_size = MobileLayout.tile_size(260.0, cols)
	var extent := MobileLayout.board_extent(_cell_size, cols, rows)
	board_area = Control.new()
	board_area.name = "UPDSBoardArea"
	board_area.custom_minimum_size = extent
	board_area.size = extent
	center.custom_minimum_size.y = extent.y
	center.resized.connect(_center_board)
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
		tile_image.offset_left = -1
		tile_image.offset_top = -1
		tile_image.offset_right = 1
		tile_image.offset_bottom = 1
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
	fx = BoardFx.new()
	fx.name = "BoardFx"
	fx.z_index = 30
	board_area.add_child(fx)
	fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	callout = Callout.new()
	callout.name = "BoardCallout"
	callout.z_index = 40
	board_area.add_child(callout)
	callout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	# Two captions side by side have to fit a 320 px phone.
	for button: Button in [help_button, motion_button]:
		button.add_theme_font_size_override("font_size", 14)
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
	panel_style.bg_color = Color("452a68")
	panel_style.border_color = Color("a582d4")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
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
		paragraph.add_theme_color_override("font_color", Color("fff7e5"))
		paragraph.add_theme_font_size_override("font_size", 20 if key == "help_title" else 16)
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
	var side := 34.0 if goals.size() > 2 else 42.0 if get_viewport_rect().size.x < 360.0 else 50.0
	for goal: Dictionary in goals:
		# A picture and how many are left: the words wait in the hint of the picture.
		var cell := VBoxContainer.new()
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_theme_constant_override("separation", -6)
		cell.tooltip_text = str(goal.text)
		slot.add_child(cell)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", -8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(row)
		for texture: Texture2D in goal.icons:
			var icon := TextureRect.new()
			icon.texture = texture
			icon.custom_minimum_size = Vector2.ONE * (side if goal.icons.size() == 1 else side * 0.72)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(icon)
			if row.get_child_count() == 1:
				goal_icons.append(icon)
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", TITLE_FONT)
		label.add_theme_color_override("font_color", Color("#fff7e5"))
		label.add_theme_font_size_override("font_size", 26)
		cell.add_child(label)
		goal_labels.append(label)
		var tick := TextureRect.new()
		tick.name = "Done"
		tick.texture = DONE_ICON
		tick.modulate = Color("#9be08a")
		tick.custom_minimum_size = Vector2(26, 26)
		tick.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tick.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tick.visible = false
		cell.add_child(tick)


func _on_board_resized() -> void:
	# Deferred resize notifications can arrive after a board is detached during
	# level completion or a scene change. The viewport is no longer available.
	if sized_by_shell or not is_inside_tree():
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	# The VBox/ScrollContainer determines the true available content width.
	# One deferred reflow avoids reacting to intermediate zero-width layout.
	# A page may be wider than the window because of its other texts.
	var visible_width := MobileLayout.content_width(viewport.get_visible_rect().size.x)
	var width := size.x if size.x >= 100.0 else visible_width
	width = minf(width, visible_width)
	apply_available_width(width)


## A height keeps the whole level on one screen; 0 means the page may scroll.
func apply_available_width(available_width: float, available_height: float = 0.0) -> void:
	if game == null or board_area == null:
		return
	var columns := int(game.level_data.columns)
	var rows := int(game.level_data.rows)
	var next_size := MobileLayout.tile_size(available_width, columns)
	if available_height > 0.0:
		next_size = MobileLayout.fit_height(next_size, available_height, rows)
	if is_equal_approx(next_size, _cell_size) and is_equal_approx(_layout_width, available_width):
		return
	_layout_width = available_width
	_cell_size = next_size
	var next_extent := MobileLayout.board_extent(next_size, columns, rows)
	board_area.custom_minimum_size = next_extent
	board_area.size = next_extent
	(board_area.get_parent() as Control).custom_minimum_size.y = next_extent.y
	_center_board()
	grid.size = next_extent
	outline.size = next_extent
	for cell in cells:
		cell.custom_minimum_size = Vector2(next_size, next_size)
		var glyph := cell.get_node("TileStack/Glyph") as Label
		glyph.add_theme_font_size_override("font_size", clampi(int(next_size * 0.44), 12, 30))
		cell.pivot_offset = Vector2.ONE * next_size * 0.5
		(cell.get_node("TileStack") as Control).pivot_offset = cell.pivot_offset
		# A counter may never cover the web it counts.
		(cell.get_node("TileStack/BlockerBadge") as Label).add_theme_font_size_override("font_size", clampi(int(next_size * 0.3), 13, 22))
	# Full-rect child layers follow board_area automatically; avoid rebuilding
	# nodes or reseeding the UPDS game when rotating / resizing the viewport.


func _center_board() -> void:
	board_area.position.x = floorf(((board_area.get_parent() as Control).size.x - board_area.size.x) * 0.5)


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
		_lift(index)
		accept_event()
	elif not is_press and _gesture_index >= 0 and _gesture_kind == kind and (kind != "touch" or event.index == _gesture_touch):
		if event is InputEventScreenTouch and event.canceled:
			_cancel_gesture()
		else:
			_finish_gesture(position)
		accept_event()


func _cancel_gesture() -> void:
	_drop_back(_gesture_index)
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
		_drop_back(start)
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
		_drop_back(start)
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
		fx.clear()
	motion_button.text = str(skin.get("motion_off" if reduced_motion else "motion_on", "Анимация"))


func set_interaction_blocked(blocked: bool) -> void:
	_covered = blocked
	input_locked = _covered or _playing_move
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
	fx.clear()
	callout.dismiss()
	grid.modulate = Color.WHITE
	_low_moves_said = false
	game.reset()
	_completed = false
	selected_index = -1
	highlighted.clear()
	_gesture_index = -1
	_gesture_kind = ""
	feedback.text = str(skin.get("retry_message", "Новая попытка"))
	_restore_fiction()
	_paint_live()
	play_entrance()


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
			_drop_back(_gesture_index)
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
		_lift(index)
		get_viewport().set_input_as_handled()
	elif _gesture_index >= 0 and kind == _gesture_kind and (kind != "touch" or touch_index == _gesture_touch):
		if is_move:
			_drag_to(position - _gesture_start)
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
		_say(feedback.text, "reject")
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
		flash.modulate.a = 0.30 if not special.is_empty() else 0.16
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
		fade.tween_property(flash, "modulate:a", 0.0, CLEAR_SECONDS)
		fade.tween_callback(flash.queue_free)


func _play_result(result: Dictionary, first: int, second: int) -> void:
	_playing_move = true
	input_locked = true
	highlighted.clear()
	selected_index = -1
	_end_entrance()
	if not bool(result.get("valid", false)):
		await _play_rejected(result, first, second)
		return
	var primary_feedback := str(result.get("primaryFeedback", "match"))
	feedback.text = str(skin.get("matched", "Комбинация!"))
	if reduced_motion:
		audio_cue.emit("reshuffle" if bool(result.get("reshuffled", false)) else "booster" if primary_feedback == "booster" \
			else "special" if primary_feedback == "special" else "match")
	else:
		if is_instance_valid(moves_label) and moves_label.text != str(game.moves_left):
			moves_label.text = str(game.moves_left)
			_bump(moves_label)
		for raw in result.get("frames", []):
			var frame: Dictionary = raw
			var message := FrameVisuals.phase_feedback(frame, skin)
			if not message.is_empty():
				feedback.text = message
			match str(frame.get("phase", "")):
				"swap":
					if first != second:
						audio_cue.emit("swap")
						await _slide_pair(first, second, _between(first, second))
					_paint_frame(frame)
				"clear":
					await _play_clear(frame, first, second)
				"settle":
					await _play_settle(frame)
				"reshuffle":
					await _play_reshuffle(frame)
	_clear_impacts()
	_paint_live()
	var cascades := int(result.get("cascades", 0))
	if cascades >= 2:
		feedback.text = "%s ×%d" % [str(skin.get("chain", "Цепочка")), cascades]
		if reduced_motion:
			audio_cue.emit("cascade")
	_remark_on(result)
	if bool(result.get("won", false)) and not _completed:
		_completed = true
		feedback.text = str(skin.get("won", "Подготовка завершена"))
		audio_cue.emit("win")
		_say(feedback.text, "win", true)
		if not reduced_motion:
			await _celebrate()
		level_won.emit()
	elif bool(result.get("lost", false)):
		feedback.text = str(skin.get("lost", "Попробуйте ещё раз"))
		audio_cue.emit("lose")
		_show_loss()
		# Do not reset the board until the player explicitly requests a retry.
		# Only the Raven reducer owns first-clear rewards, never this UI.
	_end_move()
	board_feedback.emit(feedback.text)


## A dialog opened during the move keeps the board switched off after it.
func _end_move() -> void:
	_playing_move = false
	input_locked = _covered
	_refresh_controls()


## The items try the move, the board refuses and sends them back.
func _play_rejected(result: Dictionary, first: int, second: int) -> void:
	var reason := str(result.get("reason", ""))
	var key := "invalid_blocked" if reason == "blocked" else "invalid_adjacent" if reason == "not-adjacent" else "invalid"
	feedback.text = str(skin.get(key, "Этот ход не даёт комбинацию"))
	_paint_selection()
	audio_cue.emit("invalidSwap")
	board_feedback.emit(feedback.text)
	if reduced_motion or not _on_board(first) or not _on_board(second):
		_drop_back(first)
	else:
		if reason == "no-match":
			await _slide_pair(first, second, _between(first, second))
		_say(feedback.text.get_slice(". ", 0), "reject")
		_shake_pair([first, second])
		await _slide_pair(first, second, Vector2.ZERO)
		_rest(first)
		_rest(second)
	_end_move()


func _play_clear(frame: Dictionary, first: int, second: int) -> void:
	var cascade := int(frame.get("cascade", 1))
	var kind := str(frame.get("feedback", "match"))
	# The hammer frame already lacks the struck item, so its picture stays.
	if kind != "booster":
		_paint_frame(frame)
	var cleared := FrameVisuals.cleared_indices(frame, cells.size())
	var sources: Array[int] = []
	for index in cleared:
		if not FrameVisuals.special_at(frame, index).is_empty():
			sources.append(index)
	audio_cue.emit("booster" if kind == "booster" else "special" if not sources.is_empty() else "cascade" if cascade >= 2 else "match")
	if cascade >= 2:
		_say("%s ×%d" % [str(skin.get("chain", "Цепочка")), cascade], "chain")
	elif not sources.is_empty() or kind == "special":
		_say(str(skin.get("special_impact", "Особая комбинация!")), "special")
	if not sources.is_empty():
		_show_clear_impacts(frame)
		_light_specials(frame, sources)
		_shake_board(minf(3.0 + sources.size() * 1.5, 8.0))
	var origin := _center(sources[0] if not sources.is_empty() else second if cascade == 1 and _on_board(second) \
		else cleared[int(cleared.size() / 2.0)] if not cleared.is_empty() else maxi(first, 0))
	if kind == "booster" and _on_board(first):
		fx.ring(_center(first), _cell_size * 2.2, BoardFx.GOLD)
		fx.burst(_center(first), _cell_size, BoardFx.GOLD, 14)
		_shake_board(5.0)
	var longest := 0.0
	for index in cleared:
		# The clearing runs outwards from the move instead of blinking at once.
		var delay := minf(_center(index).distance_to(origin) / _cell_size * 0.022, 0.12)
		longest = maxf(longest, delay)
		_pop(index, delay, sources.has(index))
		_send_to_goal(str(_shown_tiles[index]), index, delay)
	await _pause(CLEAR_SECONDS + longest)


func _play_settle(frame: Dictionary) -> void:
	var old_blockers := _shown_blockers
	var old_ingredients := _shown_ingredients
	var old_specials := _shown_specials
	_clear_impacts()
	_paint_frame(frame)
	var torn := false
	for index in cells.size():
		if int(old_blockers[index]) > int(_shown_blockers[index]):
			torn = true
			fx.burst(_center(index), _cell_size, Color("e9e2f4"), 12)
			fx.ring(_center(index), _cell_size * 1.5, Color("cfc4e2", 0.7))
			_send_to_goal("", index, 0.0)
	if torn:
		audio_cue.emit("blocker")
	_send_delivered(old_ingredients)
	var fallen: Array[int] = []
	await get_tree().process_frame
	for raw_motion in frame.get("motions", []):
		var motion: Dictionary = raw_motion.duplicate()
		var index := int(motion.get("index", -1))
		if not _on_board(index):
			continue
		motion["clipRect"] = FrameVisuals.clip_for_motion(motion, int(game.level_data.columns),
			int(game.level_data.rows), stacks[index].size, float(CELL_GAP))
		fallen.append(index)
		motion_layer.call("animate_tile", stacks[index], motion, SETTLE_SECONDS)
	# A new special item grows out of the place where the match was made.
	for index in cells.size():
		if not str(_shown_specials[index]).is_empty() and str(old_specials[index]).is_empty() and not fallen.has(index):
			_be_born(index)
	if not fallen.is_empty():
		await _pause(SETTLE_SECONDS)
	motion_layer.call("cancel_motions")
	for index in fallen:
		_land(index)


func _play_reshuffle(frame: Dictionary) -> void:
	_paint_frame(frame)
	audio_cue.emit("reshuffle")
	_say(str(skin.get("reshuffle", "Поле перемешано")), "special")
	for index in cells.size():
		var stack := stacks[index]
		stack.scale = Vector2.ONE * 0.82
		stack.rotation_degrees = -4.0
		stack.modulate.a = 0.45
		var tween := _stack_tween(index)
		_ease(tween.tween_property(stack, "scale", Vector2.ONE * 1.04, RESHUFFLE_SECONDS * 0.65), EASE_SOFT)
		_ease(tween.parallel().tween_property(stack, "rotation_degrees", 2.0, RESHUFFLE_SECONDS * 0.65), EASE_SOFT)
		_ease(tween.parallel().tween_property(stack, "modulate:a", 1.0, RESHUFFLE_SECONDS * 0.65), EASE_SOFT)
		_ease(tween.tween_property(stack, "scale", Vector2.ONE, RESHUFFLE_SECONDS * 0.35), EASE_SOFT)
		_ease(tween.parallel().tween_property(stack, "rotation_degrees", 0.0, RESHUFFLE_SECONDS * 0.35), EASE_SOFT)
	await _pause(RESHUFFLE_SECONDS)


func _paint_frame(frame: Dictionary) -> void:
	_paint_board(frame.get("tiles", game.tiles), frame.get("specials", game.specials), frame.get("blockers", game.blocker_layers), frame.get("ingredients", game.ingredients))


func _paint_live() -> void:
	_goal_values.clear()
	_paint_board(game.tiles, game.specials, game.blocker_layers, game.ingredients)
	var descriptions: Array[String] = []
	var objectives: Array = game.level_data.get("objectives", [])
	for index in objectives.size():
		var entry: Dictionary = objectives[index]
		var label := str(entry.get("label", entry.get("tile", entry.get("kind", ""))))
		var target := int(entry.get("target", 0))
		var value := int(game.objective_value(index))
		descriptions.append("%s %d/%d" % [label, mini(target, value), target])
		_goal_values.append(value)
		_write_goal(index)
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
	_shown_tiles = tiles.duplicate()
	_shown_specials = specials.duplicate()
	_shown_blockers = blockers.duplicate()
	_shown_ingredients = ingredients.duplicate()
	var tile_images: Dictionary = skin.get("tile_images", {})
	var tile_names: Dictionary = skin.get("tile_names", {})
	for i in cells.size():
		var cell := cells[i]
		var stack := stacks[i]
		_rest(i)
		# A hole must keep its place: GridContainer skips hidden children, and
		# that would shift every later tile. JSON holes are floats, so ask the
		# game instead of searching the raw array for an int.
		var active: bool = game._is_active(i)
		cell.modulate.a = 1.0 if active else 0.0
		cell.mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE
		if not active:
			cell.disabled = true
			cell.accessibility_name = ""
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
		# Not a tooltip: under a resting mouse it covered the neighbouring items
		# and kept the name of an item that had already fallen away.
		cell.accessibility_name = description
		var selectable: bool = game.can_interact_with_tile(i)
		if target_selection_mode:
			selectable = game._is_active(i) and (not tile.is_empty() or blocker_layers > 0)
		cell.disabled = not selectable or str(game.state) != "playing"
		cell.set_meta("deliver", not ingredient.is_empty())
	_paint_selection()


func _paint_selection() -> void:
	for i in cells.size():
		var selected := i == selected_index
		var hinted := highlighted.has(i)
		# UPDS parity (donor match3_screen.gd _render_board): selection is a
		# gold lift, while the hint uses a distinct teal glow plus inner ring so
		# the two hinted tiles are unmistakable.
		var look := "selected" if selected else "hinted" if hinted \
			else "blocked" if i < _shown_blockers.size() and int(_shown_blockers[i]) > 0 \
			else "deliver" if cells[i].get_meta("deliver", false) else "rest"
		if cells[i].get_meta("look", "") != look:
			var before := str(cells[i].get_meta("look", ""))
			cells[i].set_meta("look", look)
			for state in ["normal", "hover", "pressed", "disabled"]:
				cells[i].add_theme_stylebox_override(state, _box(look))
			if selected or before in ["selected", "hinted"]:
				_press_cell(i, selected)
		var ring := cells[i].get_node_or_null("HintRing") as Panel
		if ring != null:
			ring.visible = hinted


# --- Motion of single items ---------------------------------------------

func _on_board(index: int) -> bool:
	return index >= 0 and index < cells.size()


func _center(index: int) -> Vector2:
	var columns := int(game.level_data.columns)
	return Vector2(index % columns + 0.5, int(index / float(columns)) + 0.5) * (_cell_size + CELL_GAP) - Vector2.ONE * CELL_GAP * 0.5


func _between(first: int, second: int) -> Vector2:
	return _center(second) - _center(first) if _on_board(first) and _on_board(second) else Vector2.ZERO


## Bound to this node, so it never resumes after the board has gone.
func _pause(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_interval(seconds)
	await tween.finished


func _ease(step: PropertyTweener, curve: Array) -> PropertyTweener:
	return step.set_custom_interpolator(func(t: float) -> float:
		return CssMotion.cubic_bezier(t, curve[0], curve[1], curve[2], curve[3]))


func _stack_tween(index: int) -> Tween:
	return _new_tween(_stack_tweens, index)


func _new_tween(owned: Dictionary, index: int) -> Tween:
	var old: Variant = owned.get(index)
	if old is Tween and old.is_valid():
		old.kill()
	var tween := create_tween()
	owned[index] = tween
	return tween


func _shift(stack: Control, by: Vector2) -> void:
	stack.offset_left = by.x
	stack.offset_right = by.x
	stack.offset_top = by.y
	stack.offset_bottom = by.y


## Put one item back into its cell, whatever motion it was in.
func _rest(index: int) -> void:
	if not _on_board(index):
		return
	var running: Variant = _stack_tweens.get(index)
	if running is Tween and running.is_valid():
		running.kill()
	_stack_tweens.erase(index)
	var stack := stacks[index]
	_shift(stack, Vector2.ZERO)
	stack.scale = Vector2.ONE
	stack.rotation = 0.0
	stack.modulate = Color.WHITE
	stack.visible = true
	cells[index].z_index = 0


func _slide(tween: Tween, stack: Control, to: Vector2, seconds: float) -> void:
	for side in [["offset_left", to.x], ["offset_right", to.x], ["offset_top", to.y], ["offset_bottom", to.y]]:
		_ease(tween.parallel().tween_property(stack, side[0], side[1], seconds), EASE_MOVE)
	_ease(tween.parallel().tween_property(stack, "scale", Vector2.ONE, seconds), EASE_MOVE)
	tween.parallel().tween_property(stack, "modulate", Color.WHITE, seconds)


## Move two neighbours from wherever the finger left them.
func _slide_pair(first: int, second: int, offset: Vector2) -> void:
	_drag_target = -1
	if not _on_board(first) or not _on_board(second):
		return
	cells[first].z_index = 9
	cells[second].z_index = 8
	_slide(_stack_tween(first), stacks[first], offset, SWAP_SECONDS)
	_slide(_stack_tween(second), stacks[second], -offset, SWAP_SECONDS)
	await _pause(SWAP_SECONDS)


func _shake_pair(indices: Array) -> void:
	for index: int in indices:
		var tween := _new_tween(_cell_tweens, index)
		var home := _center(index).x - _cell_size * 0.5
		for by in [-5.0, 5.0, -3.0, 0.0]:
			_ease(tween.tween_property(cells[index], "position:x", home + by, 0.055), EASE_SOFT)


## The item under the finger comes up a little before it moves.
func _lift(index: int) -> void:
	_end_entrance()
	if not highlighted.is_empty():
		highlighted.clear()
		_paint_selection()
	_rest(index)
	cells[index].z_index = 9
	stacks[index].modulate = Color(1.12, 1.12, 1.12)
	if reduced_motion:
		stacks[index].scale = Vector2.ONE * 1.06
	else:
		_ease(_stack_tween(index).tween_property(stacks[index], "scale", Vector2.ONE * 1.08, 0.09), EASE_MOVE)


func _drag_to(delta: Vector2) -> void:
	var direction := Drag.direction(delta)
	var target := Drag.preview_target(_gesture_index, delta, _cell_size, int(game.level_data.columns),
		int(game.level_data.rows), Callable(game, "_is_active"))
	if _drag_target >= 0 and _drag_target != target:
		_drop_back(_drag_target)
	_drag_target = target
	var travel := Vector2(delta.x, 0) if direction in ["left", "right"] else Vector2(0, delta.y) if not direction.is_empty() else Vector2.ZERO
	# Towards the edge of the board there is nowhere to go: it only strains.
	travel = travel.limit_length(_cell_size * (DRAG_REACH if target >= 0 else 0.12))
	_shift(stacks[_gesture_index], travel)
	if target >= 0:
		cells[target].z_index = 8
		_shift(stacks[target], (-travel * DRAG_YIELD).limit_length(_cell_size * DRAG_YIELD))
		stacks[target].scale = Vector2.ONE * 0.97


func _drop_back(index: int) -> void:
	var held: Array[int] = [index]
	if _drag_target >= 0 and _drag_target != index:
		held.append(_drag_target)
	_drag_target = -1
	for item in held:
		if not _on_board(item):
			continue
		if reduced_motion or not is_inside_tree():
			_rest(item)
			continue
		var tween := _stack_tween(item)
		_slide(tween, stacks[item], Vector2.ZERO, SWAP_SECONDS)
		tween.tween_callback(func() -> void: cells[item].z_index = 0)


func _press_cell(index: int, down: bool) -> void:
	var size_to := Vector2.ONE * (0.9 if down else 1.0)
	var light := Color(1.18, 1.18, 1.18) if down else Color.WHITE
	if reduced_motion or not is_inside_tree():
		cells[index].scale = size_to
		cells[index].modulate = light
		return
	var tween := _new_tween(_cell_tweens, index)
	_ease(tween.tween_property(cells[index], "scale", size_to, SELECT_SECONDS), EASE_SOFT)
	_ease(tween.parallel().tween_property(cells[index], "modulate", light, SELECT_SECONDS), EASE_SOFT)


func _pop(index: int, delay: float, is_source: bool) -> void:
	var stack := stacks[index]
	var color: Color = skin.get("colors", {}).get(str(_shown_tiles[index]), BoardFx.GOLD)
	fx.flash(_center(index), _cell_size * 1.7, Color(color.lerp(BoardFx.GOLD, 0.5), 0.75), CLEAR_SECONDS, delay)
	var tween := _stack_tween(index)
	tween.tween_interval(maxf(delay, 0.001))
	_ease(tween.tween_property(stack, "scale", Vector2.ONE * (1.24 if is_source else 1.12), CLEAR_SECONDS * 0.44), EASE_CLEAR)
	_ease(tween.parallel().tween_property(stack, "modulate", Color(1.55, 1.55, 1.55), CLEAR_SECONDS * 0.44), EASE_CLEAR)
	tween.tween_callback(func() -> void: fx.burst(_center(index), _cell_size, color, 9 if is_source else 6))
	_ease(tween.tween_property(stack, "scale", Vector2.ONE * 0.18, CLEAR_SECONDS * 0.56), EASE_CLEAR)
	_ease(tween.parallel().tween_property(stack, "modulate", Color(1.8, 1.8, 1.8, 0.0), CLEAR_SECONDS * 0.56), EASE_CLEAR)


func _land(index: int) -> void:
	var stack := stacks[index]
	stack.scale = Vector2(1.07, 0.93)
	_ease(_stack_tween(index).tween_property(stack, "scale", Vector2.ONE, 0.16), EASE_MOVE)


func _be_born(index: int) -> void:
	var stack := stacks[index]
	stack.scale = Vector2.ONE * 0.4
	stack.modulate = Color(1.7, 1.7, 1.7)
	var tween := _stack_tween(index)
	_ease(tween.tween_property(stack, "scale", Vector2.ONE * 1.22, 0.18), EASE_MOVE)
	_ease(tween.tween_property(stack, "scale", Vector2.ONE, 0.16), EASE_SOFT)
	tween.parallel().tween_property(stack, "modulate", Color.WHITE, 0.16)
	fx.ring(_center(index), _cell_size * 2.0, BoardFx.GOLD)


## Items come down into the empty board, row after row.
func play_entrance() -> void:
	if reduced_motion or str(game.state) != "playing" or not is_inside_tree():
		return
	var columns := int(game.level_data.columns)
	var rows := int(game.level_data.rows)
	_entering = true
	for index in cells.size():
		var stack := stacks[index]
		var row := int(index / float(columns))
		_shift(stack, Vector2(0, -_cell_size * 1.6))
		stack.modulate.a = 0.0
		var tween := _stack_tween(index)
		tween.tween_interval((rows - 1 - row) * 0.045 + (index % columns) * 0.018 + 0.001)
		_ease(tween.tween_property(stack, "offset_top", 0.0, ENTER_SECONDS), EASE_MOVE)
		_ease(tween.parallel().tween_property(stack, "offset_bottom", 0.0, ENTER_SECONDS), EASE_MOVE)
		tween.parallel().tween_property(stack, "modulate:a", 1.0, ENTER_SECONDS * 0.6)
		_ease(tween.tween_property(stack, "scale", Vector2(1.05, 0.95), 0.06), EASE_SOFT)
		_ease(tween.tween_property(stack, "scale", Vector2.ONE, 0.12), EASE_SOFT)


## A player who already knows the move need not wait for the entrance.
func _end_entrance() -> void:
	if not _entering:
		return
	_entering = false
	for index in cells.size():
		_rest(index)


func _celebrate() -> void:
	await _pause(0.12)
	var middle := board_area.size * 0.5
	fx.ring(middle, board_area.size.length() * 1.1, BoardFx.GOLD, 0.8)
	for index in cells.size():
		if not game._is_active(index):
			continue
		var delay := _center(index).distance_to(middle) / _cell_size * 0.07
		var tween := _stack_tween(index)
		tween.tween_interval(delay + 0.001)
		if index % 3 == 0:
			tween.tween_callback(func() -> void: fx.burst(_center(index), _cell_size, BoardFx.GOLD, 5))
		_ease(tween.tween_property(stacks[index], "scale", Vector2.ONE * 1.18, 0.14), EASE_MOVE)
		tween.parallel().tween_property(stacks[index], "modulate", Color(1.35, 1.3, 1.15), 0.14)
		_ease(tween.tween_property(stacks[index], "scale", Vector2.ONE, 0.22), EASE_SOFT)
		tween.parallel().tween_property(stacks[index], "modulate", Color.WHITE, 0.22)
	await _pause(1.15)


func _show_loss() -> void:
	_say(str(skin.get("lost", "")), "loss", true)
	if reduced_motion:
		grid.modulate = SPENT_TINT
	else:
		create_tween().tween_property(grid, "modulate", SPENT_TINT, 0.35)


func _shake_board(strength: float) -> void:
	var tween := _new_tween(_cell_tweens, -1)
	for by in [Vector2(1, -0.6), Vector2(-0.8, 0.7), Vector2(0.5, 0.4), Vector2.ZERO]:
		tween.tween_property(grid, "position", by * strength, 0.045)


## Light of a special item leaves the board, as the item itself cannot.
const BEYOND := 1.7


func _light_specials(frame: Dictionary, sources: Array[int]) -> void:
	var extent := board_area.size
	for index in sources:
		var at := _center(index)
		var kind := FrameVisuals.special_at(frame, index)
		var color := FrameVisuals.impact_color(kind, "special")
		match kind:
			"flash-row":
				fx.beam(at, Vector2(extent.x * BEYOND * 1.4, _cell_size * 1.15), color)
			"flash-column":
				fx.beam(at, Vector2(_cell_size * 1.15, extent.y * BEYOND * 1.4), color)
			"evidence":
				fx.ring(at, _cell_size * 4.6, color)
				fx.flash(at, _cell_size * 4.0, color, 0.36)
			"lead":
				fx.beam(at, Vector2(_cell_size * 4.6, _cell_size), color)
				fx.beam(at, Vector2(_cell_size, _cell_size * 4.6), color)
			_:
				fx.ring(at, extent.length() * BEYOND, color, 0.6)
				fx.ring(at, extent.length() * 0.8, BoardFx.GOLD, 0.6, 0.08)
		fx.burst(at, _cell_size * 1.3, color, 14)


# --- Goals, moves and Evelyn's remarks -----------------------------------

func _write_goal(index: int) -> void:
	if index >= goal_labels.size() or index >= _goal_values.size():
		return
	var target := int(game.level_data.objectives[index].get("target", 0))
	var left := maxi(0, target - _goal_values[index])
	goal_labels[index].text = str(left)
	goal_labels[index].visible = left > 0
	goal_labels[index].get_parent().get_node("Done").visible = left == 0


## `tile` is an item id, or empty for a removed web.
func _send_to_goal(tile: String, index: int, delay: float) -> void:
	var objectives: Array = game.level_data.get("objectives", [])
	for goal in mini(objectives.size(), goal_icons.size()):
		var entry: Dictionary = objectives[goal]
		var kind := str(entry.get("kind", ""))
		var wanted: bool = kind == "clearBlockers" if tile.is_empty() else \
			tile == str(entry.get("tile", "")) if kind == "collect" else \
			tile == str(entry.get("ingredient", "")) or entry.get("ingredients", []).has(tile)
		if not wanted or _goal_values[goal] >= int(entry.get("target", 0)):
			continue
		var icon := goal_icons[goal]
		var to: Vector2 = fx.get_global_transform().affine_inverse() * icon.get_global_rect().get_center()
		var texture := skin.get("blocker_icon") as Texture2D if tile.is_empty() else skin.get("tile_images", {}).get(tile) as Texture2D
		if texture != null:
			fx.fly(texture, _center(index), to, _cell_size * 0.9, delay, _goal_reached.bind(goal))


func _goal_reached(goal: int) -> void:
	if goal >= _goal_values.size():
		return
	# The game already counted the move; the label only catches up with it.
	_goal_values[goal] = mini(_goal_values[goal] + 1, int(game.objective_value(goal)))
	_write_goal(goal)
	_bump(goal_icons[goal])


func _send_delivered(before: Array) -> void:
	var gone: Array = before.filter(func(item: Variant) -> bool: return not str(item).is_empty())
	for item in _shown_ingredients:
		if not str(item).is_empty():
			gone.erase(item)
	for item in gone:
		var from := before.rfind(item)
		fx.ring(_center(from), _cell_size * 2.0, BoardFx.GOLD)
		_send_to_goal(str(item), from, 0.0)


func _bump(node: Control) -> void:
	if reduced_motion or not node.is_inside_tree():
		return
	node.pivot_offset = node.size * 0.5
	var tween := node.create_tween()
	_ease(tween.tween_property(node, "scale", Vector2.ONE * 1.28, 0.08), EASE_MOVE)
	_ease(tween.tween_property(node, "scale", Vector2.ONE, 0.18), EASE_SOFT)


func _say(text: String, kind: String, stays: bool = false) -> void:
	if separate_hud and not text.is_empty():
		# A word about a running move keeps clear of the items it talks about.
		callout.offset_bottom = -(board_area.size.y - _cell_size) if kind in ["chain", "special", "reject"] else 0.0
		callout.show_text(text, kind, 0.0 if stays else HOLD_SECONDS + 0.35, reduced_motion)


## Evelyn comments on the move, as the characters do in UPDS, then her line
## returns to what this level is about.
func _remark_on(result: Dictionary) -> void:
	var key := ""
	if bool(result.get("won", false)):
		key = "won"
	elif bool(result.get("lost", false)):
		key = "lost"
	elif int(game.moves_left) <= LOW_MOVES and not _low_moves_said:
		_low_moves_said = true
		key = "low"
	elif int(result.get("ingredientsDropped", 0)) > 0:
		key = "delivered"
	elif int(result.get("cascades", 0)) >= 3:
		key = "chain"
	elif int(result.get("specialsCreated", 0)) > 0 or str(result.get("primaryFeedback", "")) == "special":
		key = "special"
	elif int(result.get("blockersCleared", 0)) > 0:
		key = "blocker"
	var lines: Array = skin.get("remarks", {}).get(key, [])
	if lines.is_empty() or not is_instance_valid(remark_label):
		return
	if _fiction.is_empty():
		_fiction = remark_label.text
	_change_remark(str(lines[int(game.moves_left) % lines.size()]))
	_show_mood("worried" if key == "lost" else "curious" if key == "low" else "calm")
	if is_instance_valid(remark_portrait):
		_bump(remark_portrait)
	if key in ["won", "lost"] or not is_inside_tree():
		return
	var serial := _remark_serial
	var tween := create_tween()
	tween.tween_interval(REMARK_SECONDS)
	tween.tween_callback(func() -> void:
		if serial == _remark_serial:
			_restore_fiction())


func _restore_fiction() -> void:
	if is_instance_valid(remark_label) and not _fiction.is_empty() and remark_label.text != _fiction:
		_change_remark(_fiction)
	_show_mood("calm")


func _show_mood(mood: String) -> void:
	if remark_portrait is TextureRect:
		(remark_portrait as TextureRect).texture = load("res://assets/raven/ui/busts/evelyn_%s.webp" % mood)


func _change_remark(line: String) -> void:
	_remark_serial += 1
	remark_label.text = line
	if reduced_motion or not remark_label.is_inside_tree():
		return
	remark_label.modulate.a = 0.0
	remark_label.create_tween().tween_property(remark_label, "modulate:a", 1.0, 0.18)


## Quiet life of the resting board: hinted items beckon, special items glimmer
## and the item to bring down sways.
func _process(delta: float) -> void:
	if game == null or reduced_motion or _shown_specials.size() != cells.size():
		return
	_alive_time += delta
	var beat := 0.5 - 0.5 * cos(_alive_time * TAU / 0.82)
	var slow := 0.5 - 0.5 * cos(_alive_time * TAU / 1.8)
	for index in highlighted:
		if index != selected_index:
			cells[index].scale = Vector2.ONE * lerpf(1.0, 0.91, beat)
			cells[index].modulate = Color.WHITE.lerp(Color(1.18, 1.18, 1.18), beat)
	for index in cells.size():
		if not str(_shown_specials[index]).is_empty():
			var badge := stacks[index].get_node("SpecialBadge") as TextureRect
			badge.pivot_offset = badge.size * 0.5
			badge.scale = Vector2.ONE * lerpf(1.0, 1.06, slow)
			badge.modulate = Color.WHITE.lerp(Color(1.22, 1.18, 1.1), slow)
		elif not str(_shown_ingredients[index]).is_empty():
			var image := stacks[index].get_node("TileImage") as TextureRect
			image.offset_top = 1.0 - 4.0 * slow
			image.offset_bottom = -1.0 - 4.0 * slow
			image.set_meta("swayed", true)
		elif stacks[index].get_node("TileImage").has_meta("swayed"):
			var image := stacks[index].get_node("TileImage") as TextureRect
			image.offset_top = 1.0
			image.offset_bottom = -1.0
			image.remove_meta("swayed")


## One shared box for each look, so painting the board allocates nothing.
func _box(look: String) -> StyleBoxFlat:
	if _box_styles.has(look):
		return _box_styles[look]
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(8)
	style.bg_color = CELL_FILL
	style.border_color = CELL_LINE
	style.set_border_width_all(1)
	match look:
		"selected":
			style.bg_color = CELL_FILL_SELECTED
			style.border_color = Color("f5e8c8")
			style.set_border_width_all(4)
		"hinted":
			style.border_color = Color("7ddfd8")
			style.set_border_width_all(3)
			style.shadow_color = Color("7ddfd8")
			style.shadow_size = 15
		"blocked":
			style.bg_color = CELL_FILL_BLOCKED
			style.border_color = Color("8a7a9c80")
			style.set_border_width_all(2)
		"deliver":
			style.border_color = Color("f0c969")
			style.set_border_width_all(3)
	_box_styles[look] = style
	return style
