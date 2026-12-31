extends Control
## Small modal card shown over the manor map. It reports something that has
## already been saved, so closing it never changes campaign state.
signal action_selected(action_id: String)

const UI = preload("res://scripts/raven/raven_ui.gd")
const CARD_WIDTH := 320.0
const SIDE_MARGIN := 24.0


## actions: Array of [action_id, caption], displayed top to bottom.
func setup(title: String, text: String, actions: Array) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color("#160a29a8")
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var width := minf(CARD_WIDTH, get_viewport_rect().size.x - SIDE_MARGIN * 2.0)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", -34)
	center.add_child(stack)
	var ribbon := UI.ribbon(title, width + 14.0, "MapNoticeTitle")
	ribbon.z_index = 1
	stack.add_child(ribbon)
	var card := PanelContainer.new()
	card.name = "MapNoticeCard"
	card.custom_minimum_size.x = width
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var paper := UI.framed("panel_paper", 24.0, 24.0)
	paper.content_margin_top = 48.0
	card.add_theme_stylebox_override("panel", paper)
	stack.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)
	var message := _label("MapNoticeText", text, 19, UI.INK)
	message.add_theme_font_override("font", UI.STORY_FONT)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(message)
	for entry: Array in actions:
		var button := Button.new()
		button.name = "MapNotice_" + str(entry[0])
		button.text = str(entry[1])
		button.custom_minimum_size.y = 54
		UI.springy(button)
		button.pressed.connect(func() -> void: action_selected.emit(str(entry[0])))
		column.add_child(button)
		if column.get_child_count() == 2:
			UI.make_primary(button)
			button.grab_focus.call_deferred()


## The card may jump in only once it is known whether motion is wanted.
func pop(still: bool) -> void:
	UI.pop_in(self, find_child("MapNoticeCard", true, false).get_parent(), still)


func _label(node_name: String, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
