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
	shade.color = Color(0.06, 0.04, 0.09, 0.62)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var card := PanelContainer.new()
	card.name = "MapNoticeCard"
	card.custom_minimum_size.x = minf(CARD_WIDTH, get_viewport_rect().size.x - SIDE_MARGIN * 2.0)
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color("#eee0c6")
	paper.border_color = Color("#8d6a43")
	paper.set_border_width_all(2)
	paper.set_corner_radius_all(10)
	paper.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", paper)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)
	var heading := _label("MapNoticeTitle", title, 25, Color("#5b2333"))
	heading.add_theme_font_override("font", UI.TITLE_FONT)
	column.add_child(heading)
	var message := _label("MapNoticeText", text, 19, Color("#33262e"))
	message.add_theme_font_override("font", UI.STORY_FONT)
	column.add_child(message)
	for entry: Array in actions:
		var button := Button.new()
		button.name = "MapNotice_" + str(entry[0])
		button.text = str(entry[1])
		button.custom_minimum_size.y = 48
		button.pressed.connect(func() -> void: action_selected.emit(str(entry[0])))
		column.add_child(button)
		if column.get_child_count() == 3:
			button.grab_focus.call_deferred()


func _label(node_name: String, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
