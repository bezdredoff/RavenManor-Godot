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
const ICON_BACK = preload("res://assets/raven/ui/icons/back.svg")
const ICON_HELP = preload("res://assets/raven/ui/icons/help.svg")
const ICON_SETTINGS = preload("res://assets/raven/ui/icons/settings.svg")
const COPY := {
	"ru": {"title": "Сортировка вещей", "level": "УРОВЕНЬ", "goal": "ЦЕЛЬ", "moves": "ХОДЫ", "back": "Назад", "settings": "Настройки", "hint": "Подсказка", "help": "Как играть"},
	"be": {"title": "Сартаванне рэчаў", "level": "УЗРОВЕНЬ", "goal": "МЭТА", "moves": "ХАДЫ", "back": "Назад", "settings": "Налады", "hint": "Падказка", "help": "Як гуляць"},
	"en": {"title": "Sorting belongings", "level": "LEVEL", "goal": "GOAL", "moves": "MOVES", "back": "Back", "settings": "Settings", "hint": "Hint", "help": "How to play"}
}


static func room_for(level: Dictionary) -> String:
	var room := str(STORY_ROOMS.get(str(level.get("id", "")), ""))
	if room.is_empty():
		room = OPTIONAL_ROOMS[int(level.get("campaignIndex", 0)) % OPTIONAL_ROOMS.size()]
	return ROOMS % room


static func available_board_width(frame_width: float) -> float:
	# 12px page gutters on both sides + 6px inner frame/gutter on both
	# sides; preserve the donor's responsive, phone-first board sizing.
	return maxf(1.0, frame_width - 36.0)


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


static func _set_icon(button: Button, icon: Texture2D) -> void:
	button.icon = icon
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.expand_icon = true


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

	var page := VBoxContainer.new()
	page.name = "UPDSMatch3Layout"
	page.add_theme_constant_override("separation", 0)
	surface.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Preserve the donor's 60px burgundy / coral header, title stack and
	# left/back and right/help/settings affordances.
	var header := PanelContainer.new()
	header.name = "UPDSMatch3Header"
	header.custom_minimum_size.y = 60
	var header_style := UI.panel(UI.PLUM, UI.GILT, 7.0)
	header_style.set_corner_radius_all(0)
	header_style.set_border_width_all(0)
	header_style.border_width_bottom = 1
	header_style.content_margin_left = 9
	header_style.content_margin_right = 9
	header.add_theme_stylebox_override("panel", header_style)
	page.add_child(header)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 7)
	header.add_child(nav)
	var back := _button(nav, "UPDSMatch3Back", "", on_back)
	back.tooltip_text = str(copy.back)
	_set_icon(back, ICON_BACK)
	var heading := VBoxContainer.new()
	heading.name = "UPDSMatch3TitleStack"
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_theme_constant_override("separation", 1)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(heading)
	# campaignIndex is zero-based; the level list and players count from one.
	# Story levels have no number, so they show the kind of work instead.
	var short := "%s %02d" % [str(copy.level), int(level.campaignIndex) + 1] if level.has("campaignIndex") else str(copy.title)
	_label(heading, "UPDSMatch3Level", short, 13, Color("#c9a86a"))
	_label(heading, "UPDSMatch3Title", title if not title.is_empty() else str(copy.title), 21, UI.TITLE_COLOR).add_theme_font_override("font", UI.TITLE_FONT)
	var actions := HBoxContainer.new()
	actions.name = "UPDSMatch3HeaderActions"
	actions.add_theme_constant_override("separation", 5)
	nav.add_child(actions)
	var help_slot := HBoxContainer.new()
	help_slot.name = "UPDSHelpSlot"
	actions.add_child(help_slot)
	var settings := _button(actions, "UPDSMatch3Settings", "", on_settings)
	settings.tooltip_text = str(copy.settings)
	_set_icon(settings, ICON_SETTINGS)

	var margin := MarginContainer.new()
	margin.name = "UPDSMatch3PageMargin"
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 9)
	margin.add_theme_constant_override("margin_bottom", 12)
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
	column.add_theme_constant_override("separation", 7)
	scroll.add_child(column)

	var hud := HBoxContainer.new()
	hud.name = "UPDSMatch3HUD"
	hud.add_theme_constant_override("separation", 7)
	column.add_child(hud)
	var goal_card := PanelContainer.new()
	goal_card.name = "UPDSGoalCard"
	goal_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goal_card.custom_minimum_size.y = 66
	goal_card.add_theme_stylebox_override("panel", UI.paper_card(9.0))
	hud.add_child(goal_card)
	var goal_slot := VBoxContainer.new()
	goal_slot.name = "UPDSGoalContent"
	goal_slot.add_theme_constant_override("separation", 0)
	goal_card.add_child(goal_slot)
	goal_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	# "Collect" and "Clear" already say that this is the goal; the row goes to the board.
	_label(goal_slot, "UPDSGoalHeading", str(copy.goal), 11, UI.INK_TITLE).hide()
	var stage_card := PanelContainer.new()
	stage_card.name = "UPDSMovesCard"
	stage_card.custom_minimum_size = Vector2(76, 66)
	stage_card.add_theme_stylebox_override("panel", UI.paper_card(9.0))
	hud.add_child(stage_card)
	var moves_slot := VBoxContainer.new()
	moves_slot.name = "UPDSMovesContent"
	moves_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_card.add_child(moves_slot)
	var moves_title := _label(moves_slot, "UPDSMovesHeading", str(copy.moves), 11, UI.INK_TITLE)
	moves_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Free height on a long phone goes evenly around the board.
	_spacer(column)
	var board_card := PanelContainer.new()
	board_card.name = "UPDSMatch3BoardFrame"
	board_card.add_theme_stylebox_override("panel", UI.panel(Color("#140b1cd8"), UI.GILT, 4.0))
	column.add_child(board_card)
	var board_slot := VBoxContainer.new()
	board_slot.name = "UPDSMatch3BoardSlot"
	board_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_card.add_child(board_slot)
	_spacer(column)

	var bark_card := PanelContainer.new()
	bark_card.name = "UPDSMatch3Bark"
	bark_card.custom_minimum_size.y = 54
	bark_card.add_theme_stylebox_override("panel", UI.paper_card(8.0))
	column.add_child(bark_card)
	# UPDS lets a character comment on the board; here Evelyn sorts the house.
	var bark_row := HBoxContainer.new()
	bark_row.add_theme_constant_override("separation", 8)
	bark_card.add_child(bark_row)
	var speaker := UI.portrait("evelyn", 44.0)
	speaker.name = "UPDSMatch3Speaker"
	speaker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bark_row.add_child(speaker)
	var bark_slot := VBoxContainer.new()
	bark_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bark_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	bark_slot.name = "UPDSMatch3BarkContent"
	bark_row.add_child(bark_slot)
	var fiction := _label(bark_slot, "UPDSMatch3Fiction", fiction_text if not fiction_text.is_empty() else str(level.get("fiction", "")), 14, INK)
	fiction.add_theme_constant_override("line_spacing", -2)
	fiction.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var feedback_slot := VBoxContainer.new()
	feedback_slot.name = "UPDSMatch3Feedback"
	bark_slot.add_child(feedback_slot)

	var booster_slot := VBoxContainer.new()
	booster_slot.name = "UPDSMatch3Boosters"
	booster_slot.add_theme_constant_override("separation", 4)
	column.add_child(booster_slot)

	# As in UPDS, the hint sits beside the speaker and leaves the height to the board.
	var hint_slot := VBoxContainer.new()
	hint_slot.name = "UPDSMatch3Hint"
	hint_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bark_row.add_child(hint_slot)
	var motion_slot := VBoxContainer.new()
	motion_slot.name = "UPDSMatch3Motion"
	column.add_child(motion_slot)
	var retry_slot := VBoxContainer.new()
	retry_slot.name = "UPDSMatch3Retry"
	bark_row.add_child(retry_slot)
	retry_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return {
		"surface": surface, "board_slot": board_slot, "goal_slot": goal_slot,
		"moves_slot": moves_slot, "feedback_slot": feedback_slot,
		"booster_slot": booster_slot, "hint_slot": hint_slot,
		"motion_slot": motion_slot, "retry_slot": retry_slot,
		"help_slot": help_slot, "copy": copy, "column": column, "scroll": scroll,
		"board_card": board_card, "remark": fiction, "speaker": speaker
	}


static func adopt_board(board: Variant, slots: Dictionary, host: Control) -> void:
	# Reparent the existing view controls rather than reimplementing hint,
	# feedback, Help, retry or any UPDS game/session logic.
	board.objective.reparent(slots.goal_slot)
	board.objective.add_theme_color_override("font_color", INK)
	board.objective.add_theme_font_size_override("font_size", 15)
	board.moves_label = _label(slots.moves_slot, "UPDSMovesValue", "", 26, UI.INK_TITLE)
	board.moves_label.add_theme_font_override("font", UI.TITLE_FONT)
	board.moves_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.separate_hud = true
	board.sized_by_shell = true
	board.feedback.reparent(slots.feedback_slot)
	board.feedback.add_theme_color_override("font_color", INK)
	board.feedback.add_theme_font_size_override("font_size", 16)
	board.help_button.reparent(slots.help_slot)
	board.help_button.tooltip_text = str(slots.copy.help)
	board.help_button.text = ""
	_set_icon(board.help_button, ICON_HELP)
	board.help_button.custom_minimum_size = Vector2(44, MobileLayout.MIN_TAP)
	board.hint_button.reparent(slots.hint_slot)
	board.hint_button.tooltip_text = board.hint_button.text
	board.hint_button.text = str(slots.copy.hint)
	board.remark_label = slots.remark
	board.remark_portrait = slots.speaker
	# The same words now appear over the board, where the player is looking.
	slots.feedback_slot.hide()
	# Reduced motion already lives in Settings, where it is saved.
	board.motion_button.reparent(slots.motion_slot)
	slots.motion_slot.hide()
	board.show_goal_rows(slots.goal_slot)
	board.retry_button.reparent(slots.retry_slot)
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
