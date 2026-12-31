extends "res://scripts/raven/raven_fortune_screen.gd"
## Tarot: choose a spread, draw cards from the fan, read what each one means in
## its place and what they say together. A third of the cards come reversed.
enum { CHOOSING, DRAWING, READING }

const TEXT := {
	"ask": {"ru": "Задумайте вопрос и выберите расклад. Карты не решают за вас, они подсказывают, о чём подумать.",
		"be": "Задумайце пытанне і выберыце расклад. Карты не вырашаюць за вас, яны падказваюць, пра што падумаць.",
		"en": "Think of a question and choose a spread. The cards do not decide for you, they suggest what to think about."},
	"draw": {"ru": "Думайте о вопросе и вытяните карту.\nОсталось: %d", "be": "Думайце пра пытанне і выцягніце карту.\nЗасталося: %d",
		"en": "Keep your question in mind and draw a card.\nLeft: %d"},
	"next": {"ru": "Дальше", "be": "Далей", "en": "Next"},
	"together": {"ru": "Всё вместе", "be": "Усё разам", "en": "All together"},
	"again": {"ru": "Ещё раз", "be": "Яшчэ раз", "en": "Again"},
	"reversed": {"ru": "перевёрнутая карта", "be": "перавернутая карта", "en": "reversed"},
}
const SHAPE := 532.0 / 320.0
const FAN := 22
const REVERSED := 0.33

## Drawn cards: {"card": Dictionary, "reversed": bool}.
var drawn: Array[Dictionary] = []
var spread: Dictionary = {}
var _state := CHOOSING
var _deck: Array = []
var _shown := 0
var _fan: Control
var _slots: Control
var _paper: PanelContainer
var _scroll: ScrollContainer
var _words: VBoxContainer
var _place: Label
var _name: Label
var _meaning: Label
var _about: Label
var _hint: Label
var _spread_buttons: Array[Button] = []
var _next_button: Button
var _back_button: Button
var _large: Button
var _busy := false


func _ready() -> void:
	name = "RavenTarot"
	rng.randomize()
	_build("tarot", "library/night_usable")
	_hint = _label("Hint", 18, UI.TEXT_COLOR)
	_hint.clip_text = true
	_hint.add_theme_color_override("font_outline_color", UI.DARK)
	_hint.add_theme_constant_override("outline_size", 8)
	page.add_child(_hint)
	_fan = _layer("Fan")
	_slots = _layer("Slots")
	_paper = PanelContainer.new()
	_paper.name = "Reading"
	_paper.add_theme_stylebox_override("panel", UI.framed("panel_paper", 24.0, 18.0))
	page.add_child(_paper)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_paper.add_child(_scroll)
	_words = VBoxContainer.new()
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_words.alignment = BoxContainer.ALIGNMENT_CENTER
	_words.add_theme_constant_override("separation", 6)
	_scroll.add_child(_words)
	_place = _label("Place", 15, Color("#8a6a4c"))
	_name = _label("CardName", 24, UI.INK_TITLE, UI.TITLE_FONT)
	_meaning = _label("Meaning", 19, UI.INK)
	_about = _label("About", 15, Color("#8a6a4c"))
	for label: Label in [_place, _name, _meaning, _about]:
		_words.add_child(label)
	_back_button = _button("Back", _in(COPY.back), go_back)
	page.add_child(_back_button)
	_next_button = _button("Next", _in(TEXT.next), _next, true)
	page.add_child(_next_button)
	for item: Dictionary in DATA.data.spreads:
		var button := _button("Spread_" + str(item.id), _in(item.name), start.bind(str(item.id)), true)
		_spread_buttons.append(button)
		page.add_child(button)
	_choose()


func _layer(node_name: String) -> Control:
	var layer := Control.new()
	layer.name = node_name
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(layer)
	return layer


## Back to the choice of a spread, with the whole deck together.
func _choose() -> void:
	_state = CHOOSING
	drawn.clear()
	_clear(_slots)
	_clear(_fan)
	_hint.text = _in(TEXT.ask)
	var pile := _card_back("Pile")
	pile.disabled = true
	_fan.add_child(pile)
	_fit()
	_spread_buttons[0].grab_focus()


func start(id: String) -> void:
	for item: Dictionary in DATA.data.spreads:
		if str(item.id) == id:
			spread = item
	_state = DRAWING
	drawn.clear()
	_shown = 0
	_deck = DATA.data.cards.duplicate()
	for index in range(_deck.size() - 1, 0, -1):
		var other := rng.randi_range(0, index)
		var kept: Dictionary = _deck[index]
		_deck[index] = _deck[other]
		_deck[other] = kept
	_clear(_slots)
	_clear(_fan)
	for index in spread.positions.size():
		var slot := Panel.new()
		slot.name = "Place%d" % index
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var hollow := UI.panel(Color("#12061f8c"), Color("#d9a95199"))
		hollow.set_border_width_all(2)
		slot.add_theme_stylebox_override("panel", hollow)
		var title := _label("Title", 15, UI.TITLE_COLOR)
		title.text = _in(spread.positions[index].name)
		slot.add_child(title)
		title.clip_text = true
		title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_slots.add_child(slot)
	for index in FAN:
		var back := _card_back("Back%d" % index)
		back.pressed.connect(_draw_card.bind(back))
		_fan.add_child(back)
	_tell_left()
	audio.play_effect("reshuffle")
	_fit()
	if not still:
		_deal_out()
	(_fan.get_child(FAN / 2) as Button).grab_focus()


func _tell_left() -> void:
	_hint.text = _in(TEXT.draw) % (spread.positions.size() - drawn.size())


## The fan opens from a closed deck.
func _deal_out() -> void:
	_busy = true
	var middle := Vector2(page.size.x * 0.5 - _fan.get_child(0).size.x * 0.5, _fan.get_child(0).position.y)
	var opening := create_tween().set_parallel()
	for back: Control in _fan.get_children():
		var home := back.position
		var tilt := back.rotation
		back.position = middle
		back.rotation = 0.0
		opening.tween_property(back, "position", home, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		opening.tween_property(back, "rotation", tilt, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	opening.chain().tween_callback(func() -> void: _busy = false)


func _draw_card(back: Button) -> void:
	if _busy or _state != DRAWING or drawn.size() >= spread.positions.size():
		return
	var index := drawn.size()
	var entry := {"card": _deck[index], "reversed": rng.randf() < REVERSED}
	drawn.append(entry)
	_fan.remove_child(back)
	back.queue_free()
	var card := _card_back("Card%d" % index)
	card.pressed.connect(_on_card.bind(index))
	card.tooltip_text = _in(entry.card.name)
	_slots.add_child(card)
	_tell_left()
	audio.play_effect("vnAdvance")
	_lay_out()
	if still:
		_turn_over(card, entry)
		_after_draw()
		return
	_busy = true
	var home := card.position
	card.position = back.position
	card.scale = back.size / card.size
	var flight := create_tween()
	flight.tween_property(card, "position", home, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	flight.parallel().tween_property(card, "scale", Vector2.ONE, 0.4)
	flight.tween_callback(func() -> void: card.pivot_offset = card.size * 0.5)
	flight.tween_property(card, "scale:x", 0.02, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	flight.tween_callback(_turn_over.bind(card, entry))
	flight.tween_property(card, "scale:x", 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	flight.tween_interval(0.35)
	flight.tween_callback(_after_draw)


func _turn_over(card: Button, entry: Dictionary) -> void:
	var face := card.get_node("Face") as TextureRect
	face.texture = _picture(entry.card)
	face.flip_v = entry.reversed
	face.flip_h = entry.reversed
	audio.play_effect("dossier")


func _after_draw() -> void:
	_busy = false
	if drawn.size() == spread.positions.size():
		_state = READING
		_clear(_fan)
		audio.play_effect("clue")
		_fit()
		show_card(0)
		_next_button.grab_focus()


## Page `index` of the reading; the one after the last card is about all of them.
func show_card(index: int) -> void:
	_shown = index
	var whole := index >= drawn.size()
	if whole:
		_place.text = ", ".join(drawn.map(func(entry: Dictionary) -> String: return _in(entry.card.name)))
		_name.text = _in(TEXT.together)
		_meaning.text = summary()
		_about.text = _in(DATA.data.together.close)
	else:
		var entry := drawn[index]
		var where: Dictionary = spread.positions[index]
		_place.text = "%s. %s" % [_in(where.name), _in(where.about)]
		_name.text = _in(entry.card.name) + (" (%s)" % _in(TEXT.reversed) if entry.reversed else "")
		_meaning.text = _in(entry.card.reversed if entry.reversed else entry.card.upright)
		_about.text = _in(DATA.data.suits[entry.card.suit])
	_scroll.scroll_vertical = 0
	var last := index >= (drawn.size() if drawn.size() > 1 else 0)
	_next_button.text = _in(TEXT.again if last else TEXT.next)
	for number in drawn.size():
		var card := _slots.get_node("Card%d" % number) as Control
		card.modulate = Color.WHITE if whole or number == index else Color(0.55, 0.5, 0.62)
		card.z_index = 1 if number == index else 0


## What the cards say together: the leading suit and how many are reversed.
func summary() -> String:
	var count := {}
	var turned := 0
	for entry in drawn:
		count[entry.card.suit] = int(count.get(entry.card.suit, 0)) + 1
		turned += int(entry.reversed)
	var leader := "mixed"
	for suit: String in count:
		if int(count[suit]) * 2 > drawn.size():
			leader = suit
	var words := _in(DATA.data.together[leader])
	if turned * 2 > drawn.size():
		words += " " + _in(DATA.data.together.reversed)
	return words


func _next() -> void:
	var pages := drawn.size() + (1 if drawn.size() > 1 else 0)
	if _shown + 1 < pages:
		audio.play_effect("vnAdvance")
		show_card(_shown + 1)
	else:
		_choose()


## The first touch opens the page of a card, the second one shows it large.
func _on_card(index: int) -> void:
	if _state != READING or _busy:
		return
	if index != _shown:
		show_card(index)
		return
	_large = Button.new()
	_large.name = "LargeCard"
	_large.flat = true
	_large.add_theme_stylebox_override("normal", UI.panel(Color("#12061fe6"), Color.TRANSPARENT))
	_large.add_theme_stylebox_override("hover", UI.panel(Color("#12061fe6"), Color.TRANSPARENT))
	_large.add_theme_stylebox_override("pressed", UI.panel(Color("#12061fe6"), Color.TRANSPARENT))
	_large.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var face := UI.picture(_picture(drawn[index].card), Vector2.ZERO)
	face.flip_v = drawn[index].reversed
	face.flip_h = drawn[index].reversed
	_large.add_child(face)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	_large.pressed.connect(_large.queue_free)
	add_child(_large)
	_large.grab_focus()


func go_back() -> bool:
	if is_instance_valid(_large) and not _large.is_queued_for_deletion():
		_large.queue_free()
		return true
	return super()


func _lay_out() -> void:
	if _spread_buttons.is_empty():
		return
	var choosing := _state == CHOOSING
	var reading := _state == READING
	for button in _spread_buttons:
		button.visible = choosing
	_next_button.visible = reading
	_paper.visible = reading
	_hint.visible = not reading
	_place_buttons([_back_button, _next_button])
	var top := _ribbon.position.y + _ribbon.size.y + 12.0
	var foot := _back_button.position.y - 14.0
	var wide := minf(page.size.x - 24.0, 420.0)
	_hint.size = Vector2(wide, 78.0)
	_hint.position = Vector2((page.size.x - wide) * 0.5, top)
	if choosing:
		_hint.size.y = 104.0
		var half := (minf(wide, 360.0) - 12.0) * 0.5
		for index in _spread_buttons.size():
			_spread_buttons[index].size = Vector2(half, BUTTON.y)
			_spread_buttons[index].position = Vector2(page.size.x * 0.5 - half - 6.0 + index * (half + 12.0), foot - BUTTON.y)
		var from := _hint.position.y + _hint.size.y + 16.0
		var tall := minf(foot - BUTTON.y - 20.0 - from, 380.0)
		var pile := _fan.get_child(0) as Control
		pile.size = Vector2(tall / SHAPE, tall)
		pile.position = Vector2((page.size.x - pile.size.x) * 0.5, from + (foot - BUTTON.y - 20.0 - from - tall) * 0.5)
		return
	_lay_slots(top if reading else top + _hint.size.y + 6.0, foot, wide, reading)
	_lay_fan(foot)
	if reading:
		var under: float = _slots.get_child(0).position.y + _slots.get_child(0).size.y + 14.0
		_paper.position = Vector2((page.size.x - wide) * 0.5, under)
		_paper.size = Vector2(wide, foot - under)


func _lay_slots(top: float, foot: float, wide: float, reading: bool) -> void:
	var count: int = spread.positions.size()
	var gap := 10.0
	# The words need more room than the cards once everything is drawn.
	var tall := (foot - top) * (0.46 if reading else 0.44)
	var width := minf((wide - gap * (count - 1)) / count, tall / SHAPE)
	var card_size := Vector2(width, width * SHAPE)
	var left := (page.size.x - width * count - gap * (count - 1)) * 0.5
	for index in count:
		var place := Vector2(left + index * (width + gap), top)
		var slot := _slots.get_node("Place%d" % index) as Control
		slot.position = place
		slot.size = card_size
		var card := _slots.get_node_or_null("Card%d" % index) as Control
		if card != null:
			slot.visible = false
			card.position = place
			card.size = card_size
			card.pivot_offset = card_size * 0.5 if card.scale == Vector2.ONE else Vector2.ZERO


## Two arcs of backs, like cards spread by hand.
func _lay_fan(foot: float) -> void:
	if _state != DRAWING:
		return
	var width := clampf(page.size.x * 0.19, 56.0, 78.0)
	var row := ceili(FAN / 2.0)
	var start_y: float = _slots.get_child(0).position.y + _slots.get_child(0).size.y
	var free := foot - start_y
	width = minf(width, (free - 40.0) / 1.7 / SHAPE)
	var step := (minf(page.size.x, 420.0) - width - 40.0) / (row - 1)
	for back: Control in _fan.get_children():
		var index := int(str(back.name).trim_prefix("Back"))
		var along := float(index % row) - (row - 1) * 0.5
		back.size = Vector2(width, width * SHAPE)
		back.pivot_offset = back.size * 0.5
		back.rotation = along * 0.035
		back.position = Vector2(page.size.x * 0.5 + along * step - width * 0.5,
			start_y + 22.0 + along * along * 0.7 + (index / row) * width * SHAPE * 0.62)


func _card_back(node_name: String) -> Button:
	var card := Button.new()
	card.name = node_name
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		card.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var face := UI.picture(load(PICTURES % "card_back.svg"), Vector2.ZERO)
	face.name = "Face"
	card.add_child(face)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return card


static func _picture(card: Dictionary) -> Texture2D:
	return load(PICTURES % ("cards/%s.webp" % card.id))


static func _clear(layer: Control) -> void:
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()
