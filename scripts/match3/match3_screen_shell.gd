extends RefCounted
## UPDS-derived presentation adapter for Raven Match-3.
## Donor: UPDS-godot@3deed628 / match3_screen.gd blob 76b42df3.
## This creates only Control/layout nodes; Raven owns game/reward/save state.
const UI = preload("res://scripts/raven/raven_ui.gd")
const MobileLayout = preload("res://scripts/match3/match3_mobile_layout.gd")
# Ink on the parchment cards.
const INK := UI.INK
# The room being sorted stays visible behind the board, as in UPDS, in the
# manor's own evening light where such a painting exists.
const ROOMS := "res://assets/raven/vn_backgrounds/%s.webp"
const STORY_ROOMS := {
	"RM-LVL-001": "bedroom/day_livable",
	"RM-LVL-002": "bath_vignette/day_wet_unsafe",
	"RM-LVL-003": "bath_vignette/day_wet_unsafe",
	"RM-LVL-004": "kitchen/evening_partial_lighting",
	"RM-LVL-005": "library/evening_usable",
	"RM-LVL-006": "garden/day_unsafe_path",
	"RM-LVL-007": "hall/night_storm",
	"RM-LVL-008": "library/night_storm_leak",
	"RM-LVL-009": "library/evening_usable",
}
const OPTIONAL_ROOMS := ["hall/night_habitable", "kitchen/evening_partial_lighting", "library/evening_usable",
	"conservatory/dusk_partially_safe", "garden/day_unsafe_path", "bedroom/night_livable", "entry/dusk_approachable"]
const COPY := {
	"ru": {"title": "Сортировка вещей", "moves": "ходов", "back": "Назад", "settings": "Настройки", "hint": "Подсказка", "help": "Как играть"},
	"be": {"title": "Сартаванне рэчаў", "moves": "хадоў", "back": "Назад", "settings": "Налады", "hint": "Падказка", "help": "Як гуляць"},
	"en": {"title": "Sorting belongings", "moves": "moves", "back": "Back", "settings": "Settings", "hint": "Hint", "help": "How to play"}
}


static func room_for(level: Dictionary) -> String:
	var room := str(STORY_ROOMS.get(str(level.get("id", "")), ""))
	if room.is_empty():
		room = OPTIONAL_ROOMS[int(level.get("campaignIndex", 0)) % OPTIONAL_ROOMS.size()]
	return ROOMS % room


static func available_board_width(frame_width: float) -> float:
	# The field goes almost to the edges of the phone: 3 px of page and 1 px of
	# frame on both sides, so the items are as large as they can be.
	return maxf(1.0, frame_width - 8.0)


static func _spacer(column: Container) -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)


static func _label(parent: Node, name: String, value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = name
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


static func _button(parent: Node, name: String, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = name
	button.text = caption
	button.custom_minimum_size = Vector2(44, MobileLayout.MIN_TAP)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


static func build(host: Control, level: Dictionary, locale: String,
		on_back: Callable, on_settings: Callable, title: String = "", fiction_text: String = "") -> Dictionary:
	var copy: Dictionary = COPY.get(locale, COPY.ru)
	var surface := Control.new()
	surface.name = "UPDSMatch3FullScreen"
	host.add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var backdrop := TextureRect.new()
	backdrop.name = "UPDSMatch3Backdrop"
	backdrop.texture = load(room_for(level))
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wash := ColorRect.new()
	wash.name = "UPDSMatch3BackdropWash"
	wash.color = Color("#1a0f244d")
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var narrow := host.size.x < 360.0
	var page := VBoxContainer.new()
	page.name = "UPDSMatch3Layout"
	page.add_theme_constant_override("separation", 0)
	surface.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Goals, moves and Evelyn in one band: three things to glance at, no sentences.
	var header := MarginContainer.new()
	header.name = "UPDSMatch3Header"
	for edge in ["left", "right"]:
		header.add_theme_constant_override("margin_" + edge, 8)
	header.add_theme_constant_override("margin_top", 6)
	page.add_child(header)
	var band := Panel.new()
	band.name = "UPDSMatch3Band"
	band.add_theme_stylebox_override("panel", UI.framed("panel_plum", 22.0, 0.0))
	header.add_child(band)
	var hud := HBoxContainer.new()
	hud.name = "UPDSMatch3HUD"
	hud.add_theme_constant_override("separation", 2)
	header.add_child(hud)
	var goal_card := MarginContainer.new()
	goal_card.name = "UPDSGoalCard"
	goal_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goal_card.custom_minimum_size.y = 74 if narrow else 86
	goal_card.add_theme_constant_override("margin_left", 6)
	hud.add_child(goal_card)
	var goal_slot := HBoxContainer.new()
	goal_slot.name = "UPDSGoalContent"
	goal_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	goal_slot.add_theme_constant_override("separation", 6)
	goal_card.add_child(goal_slot)
	var stage_card := PanelContainer.new()
	stage_card.name = "UPDSMovesCard"
	stage_card.custom_minimum_size = Vector2(70, 80) if narrow else Vector2(82, 96)
	stage_card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var shield := UI.framed("moves_shield", 0.0, 4.0)
	stage_card.add_theme_stylebox_override("panel", shield)
	hud.add_child(stage_card)
	var moves_slot := VBoxContainer.new()
	moves_slot.name = "UPDSMovesContent"
	moves_slot.add_theme_constant_override("separation", -10)
	stage_card.add_child(moves_slot)
	var speaker := UI.bust("evelyn_calm", Vector2(96, 74) if narrow else Vector2(124, 94))
	speaker.name = "UPDSMatch3Speaker"
	speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speaker.size_flags_vertical = Control.SIZE_SHRINK_END
	speaker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hud.add_child(speaker)

	var margin := MarginContainer.new()
	margin.name = "UPDSMatch3PageMargin"
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 3)
	margin.add_theme_constant_override("margin_right", 3)
	margin.add_theme_constant_override("margin_top", 2)
	margin.add_theme_constant_override("margin_bottom", 2)
	page.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.name = "UPDSMatch3Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(scroll)
	var column := VBoxContainer.new()
	column.name = "UPDSMatch3Content"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 2)
	scroll.add_child(column)

	# UPDS lets a character comment on the board; here Evelyn sorts the house.
	var bark_card := PanelContainer.new()
	bark_card.name = "UPDSMatch3Bark"
	bark_card.custom_minimum_size.y = 40 if narrow else 44
	var bubble := UI.framed("bubble", 18.0, 3.0)
	bubble.content_margin_left = 14.0
	bubble.content_margin_right = 14.0
	bubble.content_margin_bottom = 6.0
	bark_card.add_theme_stylebox_override("panel", bubble)
	var bark_margin := MarginContainer.new()
	bark_margin.add_theme_constant_override("margin_left", 7)
	bark_margin.add_theme_constant_override("margin_right", 7)
	bark_margin.add_child(bark_card)
	column.add_child(bark_margin)
	var bark_slot := VBoxContainer.new()
	bark_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	bark_slot.name = "UPDSMatch3BarkContent"
	bark_card.add_child(bark_slot)
	var fiction := _label(bark_slot, "UPDSMatch3Fiction", fiction_text if not fiction_text.is_empty() else str(level.get("fiction", "")), 13 if narrow else 15, INK)
	fiction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fiction.add_theme_constant_override("line_spacing", -3)
	var feedback_slot := VBoxContainer.new()
	feedback_slot.name = "UPDSMatch3Feedback"
	bark_slot.add_child(feedback_slot)

	# Free height on a long phone goes evenly around the board.
	_spacer(column)
	var board_card := PanelContainer.new()
	board_card.name = "UPDSMatch3BoardFrame"
	var board_frame := UI.framed("board", 20.0, 1.0)
	board_frame.set_expand_margin_all(3.0)
	board_card.add_theme_stylebox_override("panel", board_frame)
	column.add_child(board_card)
	var board_slot := VBoxContainer.new()
	board_slot.name = "UPDSMatch3BoardSlot"
	board_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_card.add_child(board_slot)
	_spacer(column)

	# The things Evelyn can use lie on one tray under the board.
	var tray := MarginContainer.new()
	tray.name = "UPDSMatch3Tray"
	page.add_child(tray)
	var cloth := Panel.new()
	var cloth_style := UI.panel(Color("#261536f2"), Color("#6d4f86"))
	cloth_style.set_border_width_all(0)
	cloth_style.border_width_top = 1
	cloth_style.set_corner_radius_all(0)
	cloth.add_theme_stylebox_override("panel", cloth_style)
	tray.add_child(cloth)
	var tools := HBoxContainer.new()
	tools.name = "UPDSMatch3HeaderActions"
	tools.alignment = BoxContainer.ALIGNMENT_CENTER
	tools.custom_minimum_size.y = 80 if narrow else 90
	tools.add_theme_constant_override("separation", 3 if narrow else 7)
	tray.add_child(tools)
	var small := 44.0
	var back := _button(tools, "UPDSMatch3Back", "", on_back)
	back.tooltip_text = str(copy.back)
	UI.make_object(back, "back", small)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var booster_slot := VBoxContainer.new()
	booster_slot.name = "UPDSMatch3Boosters"
	booster_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	tools.add_child(booster_slot)
	var hint_slot := VBoxContainer.new()
	hint_slot.name = "UPDSMatch3Hint"
	hint_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	tools.add_child(hint_slot)
	var help_slot := VBoxContainer.new()
	help_slot.name = "UPDSHelpSlot"
	help_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	tools.add_child(help_slot)
	var settings := _button(tools, "UPDSMatch3Settings", "", on_settings)
	settings.tooltip_text = str(copy.settings)
	UI.make_object(settings, "settings", small)
	settings.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var motion_slot := VBoxContainer.new()
	motion_slot.name = "UPDSMatch3Motion"
	column.add_child(motion_slot)
	# Another try stands over the lost board, under the word that says so.
	var retry_slot := CenterContainer.new()
	retry_slot.name = "UPDSMatch3Retry"
	retry_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(retry_slot)
	retry_slot.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Below the words about the end of the moves.
	retry_slot.offset_top = 230.0
	return {
		"surface": surface, "board_slot": board_slot, "goal_slot": goal_slot,
		"moves_slot": moves_slot, "feedback_slot": feedback_slot,
		"booster_slot": booster_slot, "hint_slot": hint_slot,
		"motion_slot": motion_slot, "retry_slot": retry_slot,
		"help_slot": help_slot, "copy": copy, "column": column, "scroll": scroll,
		"board_card": board_card, "remark": fiction, "speaker": speaker, "narrow": narrow
	}


static func adopt_board(board: Variant, slots: Dictionary, host: Control) -> void:
	# Reparent the existing view controls rather than reimplementing hint,
	# feedback, Help, retry or any UPDS game/session logic.
	board.objective.reparent(slots.goal_slot)
	board.objective.add_theme_color_override("font_color", INK)
	board.objective.add_theme_font_size_override("font_size", 15)
	board.moves_label = _label(slots.moves_slot, "UPDSMovesValue", "", 38 if slots.narrow else 46, UI.TITLE_COLOR)
	board.moves_label.add_theme_font_override("font", UI.TITLE_FONT)
	board.moves_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var moves_title := _label(slots.moves_slot, "UPDSMovesHeading", str(slots.copy.moves), 14, Color("#f6dcc0"))
	moves_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.separate_hud = true
	board.sized_by_shell = true
	board.feedback.reparent(slots.feedback_slot)
	board.feedback.add_theme_color_override("font_color", INK)
	board.feedback.add_theme_font_size_override("font_size", 16)
	board.help_button.reparent(slots.help_slot)
	board.help_button.tooltip_text = str(slots.copy.help)
	board.help_button.text = ""
	UI.make_object(board.help_button, "help", 44.0)
	board.hint_button.reparent(slots.hint_slot)
	board.hint_button.tooltip_text = board.hint_button.text
	board.hint_button.text = str(slots.copy.hint)
	UI.make_object(board.hint_button, "lantern", 52.0 if slots.narrow else 62.0, 14 if slots.narrow else 16)
	board.remark_label = slots.remark
	board.remark_portrait = slots.speaker
	# The same words now appear over the board, where the player is looking.
	slots.feedback_slot.hide()
	# Reduced motion already lives in Settings, where it is saved.
	board.motion_button.reparent(slots.motion_slot)
	slots.motion_slot.hide()
	board.show_goal_rows(slots.goal_slot)
	board.retry_button.reparent(slots.retry_slot)
	board.retry_button.custom_minimum_size = Vector2(230, 58)
	UI.make_primary(board.retry_button)
	UI.springy(board.retry_button)
	board._paint_live()
	board.apply_available_width(available_board_width(host.size.x))
	var fit := func() -> void:
		if is_instance_valid(board) and board.is_inside_tree():
			fit_board(board, slots, host.size.x)
	host.resized.connect(fit)
	# Wrapped goal lines and the booster bar change what is left for the board.
	slots.column.minimum_size_changed.connect(fit, CONNECT_DEFERRED)
	fit.call_deferred()


## Take the whole width, unless the rows would then push the hint off the screen.
static func fit_board(board: Variant, slots: Dictionary, frame_width: float) -> void:
	var others: float = slots.column.get_combined_minimum_size().y - board.board_area.custom_minimum_size.y
	board.apply_available_width(available_board_width(frame_width), slots.scroll.size.y - others)
