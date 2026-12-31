extends Control
## Shared save-neutral visual-novel compositor used by active Raven gameplay.
## Scenes, lighting/state and character slots come from the same staging as VN Studio.
const Backgrounds = preload("res://scripts/raven/raven_vn_backgrounds.gd")
const Characters = preload("res://scripts/raven/raven_vn_characters.gd")
const PortraitLayout = preload("res://scripts/raven/raven_vn_portrait_layout.gd")
const PortraitRig = preload("res://scripts/raven/raven_vn_portrait_rig.gd")
const FxRuntime = preload("res://scripts/raven/raven_vn_fx_runtime.gd")
const Copy = preload("res://scripts/raven/raven_production_localization.gd")
const Paging = preload("res://scripts/shared/upds/dialogue_paging.gd")
const UI = preload("res://scripts/raven/raven_ui.gd")
const ICON_MENU = preload("res://assets/raven/ui/icons/menu.svg")
const ICON_HISTORY = preload("res://assets/raven/ui/icons/history.svg")
const ICON_SETTINGS = preload("res://assets/raven/ui/icons/settings.svg")

## Signature gestures: `body` is a drawing shown for a moment over the drawings in `over`;
## when that does not fit, `react` is a movement instead.
const GESTURES := {
	"evelyn_hair_tuck": {"body": "hair_tuck", "over": ["base"], "react": "tilt"},
	"evelyn_note_glance": {"react": "glance"},
	"evelyn_firm_exhale": {"react": "sigh"},
	"ada_apron_reach": {"body": "apron_reach", "over": ["base", "hands_clasped"], "react": "glance"},
	"ada_precise_straighten": {"react": "straighten"},
	"ada_long_paused_blink": {"react": "long_blink"},
	"lucas_glasses_adjust": {"body": "glasses_adjust", "over": ["closed_folder", "explain"], "react": "nod"},
	"lucas_page_align": {"react": "glance"},
	"lucas_deliberate_pause": {"react": "long_blink"},
	"rowan_sleeve_wipe": {"body": "sleeve_wipe", "over": ["base"], "react": "sway"},
	"rowan_tool_lower": {"react": "nod"},
	"rowan_weight_shift": {"react": "sway"},
}

const TITLE_SIZE := 21
const TITLE_SIZE_MIN := 15

var scene_id := ""
var background: TextureRect
var missing_background: Label
var actor_layer: Control
var actors: Array[Dictionary] = []
var _staged_cast: Array[Dictionary] = []
var dialogue_panel: Panel
var chapter: Label
var header_menu: Button
var header_settings: Button
var header_history: Button
var _menu_callback: Callable
var _settings_callback: Callable
var _history_lines: Array[Dictionary] = []
var nameplate: Label
var dialogue: Label
var progress: Label
var next_button: Button
var auto_button: Button
var skip_button: Button
var _auto_timer: Timer
var _auto_mode := false
var _skip_callback: Callable
var _can_skip := false
var _at_checkpoint := false
var pilot_note: Label
var _advance_callback: Callable
var _fx: RefCounted = FxRuntime.new()
var _fx_reduced_motion: bool = false
var _fx_skipping: bool = false
var _full_text := ""
var _display_locale := "ru"
var _line_progress := ""
var _pages: Array[String] = []
var _page_index := 0
var _paging_box_size := Vector2.ZERO
var controls_panel: Panel
var _more: TextureRect
var _interaction_blocked := false
var _last_input_msec := -1000
var safe_insets := Vector4.ZERO
const MobileLayout = preload("res://scripts/match3/match3_mobile_layout.gd")
const ShellLayout = preload("res://scripts/shared/upds/vn_shell_layout.gd")


func _init() -> void:
	custom_minimum_size = Vector2(0, 360)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true


func _ready() -> void:
	_build()
	resized.connect(_layout)
	_layout()


func _build() -> void:
	var dark := ColorRect.new()
	dark.name = "PendingArtBackground"
	dark.color = UI.DARK
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)

	background = TextureRect.new()
	background.name = "GameVNBackground"
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var shade := ColorRect.new()
	shade.name = "VNReadabilityShade"
	shade.color = Color(0.08, 0.07, 0.12, 0.10)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	actor_layer = Control.new()
	actor_layer.name = "VNActors"
	actor_layer.clip_contents = true
	actor_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(actor_layer)

	missing_background = Label.new()
	missing_background.name = "PendingVNArt"
	missing_background.add_theme_color_override("font_color", Color("ecd9bb"))
	missing_background.add_theme_font_size_override("font_size", 14)
	missing_background.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	missing_background.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	missing_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(missing_background)

	var heading := Panel.new()
	heading.name = "VNHeadingBar"
	heading.add_theme_stylebox_override("panel", UI.framed("pill", 16.0, 0.0))
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(heading)
	chapter = _label(TITLE_SIZE, UI.TITLE_COLOR)
	chapter.name = "VNSceneTitle"
	chapter.add_theme_font_override("font", UI.TITLE_FONT)
	chapter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chapter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	chapter.autowrap_mode = TextServer.AUTOWRAP_OFF
	chapter.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	chapter.clip_text = true
	chapter.add_theme_constant_override("line_spacing", -4)
	add_child(chapter)
	# UPDS-godot scripts/vn/vn_screen.gd: top-level VN actions stay in the
	# header, separate from the lower dialogue/nameplate shell.
	header_menu = Button.new()
	header_menu.name = "VNHeaderMenu"
	UI.make_round(header_menu, ICON_MENU, 44.0)
	header_menu.tooltip_text = "Menu"
	header_menu.pressed.connect(func() -> void:
		if _menu_callback.is_valid(): _menu_callback.call())
	add_child(header_menu)
	header_history = Button.new()
	header_history.name = "VNHeaderHistory"
	UI.make_round(header_history, ICON_HISTORY, 44.0)
	header_history.tooltip_text = "History"
	header_history.pressed.connect(_show_history)
	add_child(header_history)
	header_settings = Button.new()
	header_settings.name = "VNHeaderSettings"
	UI.make_round(header_settings, ICON_SETTINGS, 44.0)
	header_settings.tooltip_text = "Settings"
	header_settings.pressed.connect(func() -> void:
		if _settings_callback.is_valid(): _settings_callback.call())
	add_child(header_settings)

	dialogue_panel = Panel.new()
	dialogue_panel.name = "VNDialoguePanel"
	dialogue_panel.add_theme_stylebox_override("panel", UI.ornate_frame("parchment"))
	add_child(dialogue_panel)

	nameplate = _label(20, UI.TEXT_COLOR)
	nameplate.add_theme_font_override("font", UI.TITLE_FONT)
	nameplate.name = "VNSpeaker"
	nameplate.clip_text = true
	nameplate.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nameplate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nameplate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nameplate.add_theme_stylebox_override("normal", UI.framed("plate_wine", 16.0, 0.0))
	dialogue_panel.add_child(nameplate)

	dialogue = _label(20, UI.INK)
	dialogue.add_theme_font_override("font", UI.STORY_FONT)
	dialogue.name = "VNDialogue"
	dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dialogue_panel.add_child(dialogue)

	progress = _label(13, Color("#a1734d"))
	progress.name = "VNLineProgress"
	# In the upper corner, across from the name, clear of the words.
	progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dialogue_panel.add_child(progress)
	_more = UI.picture(preload("res://assets/raven/ui/icons/play.svg"), Vector2(18, 18))
	_more.name = "VNMore"
	_more.modulate = UI.INK_TITLE
	dialogue_panel.add_child(_more)
	# UPDS _build_controls: independent bottom strip, outside the text panel.
	controls_panel = Panel.new()
	controls_panel.name = "VNControls"
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color("#2f1b4c")
	strip.border_color = UI.EDGE
	strip.border_width_top = 2
	controls_panel.add_theme_stylebox_override("panel", strip)
	add_child(controls_panel)

	next_button = Button.new()
	next_button.name = "VNNext"
	next_button.set_meta("raven_cue", "vnAdvance")
	next_button.text = "Далее ›"
	UI.make_primary(next_button)
	next_button.custom_minimum_size = Vector2(0, 44)
	next_button.pressed.connect(_advance_from_input)
	controls_panel.add_child(next_button)
	# UPDS VN footer: Auto advances pages and lines, never bypasses a choice.
	auto_button = Button.new()
	auto_button.name = "VNAuto"
	auto_button.text = "Auto"
	auto_button.tooltip_text = "Auto advance dialogue"
	auto_button.pressed.connect(_toggle_auto)
	controls_panel.add_child(auto_button)
	skip_button = Button.new()
	skip_button.name = "VNSkip"
	skip_button.text = "Skip »"
	skip_button.tooltip_text = "Skip previously read lines; stop at unread text or a choice"
	skip_button.pressed.connect(_skip_read_lines)
	controls_panel.add_child(skip_button)
	_auto_timer = Timer.new()
	_auto_timer.one_shot = true
	_auto_timer.timeout.connect(_on_auto_timeout)
	add_child(_auto_timer)
	dialogue_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	dialogue_panel.gui_input.connect(_on_dialogue_gui_input)
	set_process_unhandled_key_input(true)
	visibility_changed.connect(func() -> void:
		if not is_visible_in_tree(): _stop_auto())

	pilot_note = _label(11, Color("f7e7cb"))
	pilot_note.name = "VNArtStatus"
	pilot_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pilot_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(pilot_note)


## A reviewed bundle is injected explicitly; never read editor user:// exports.
## Cast and line IDs are bound to the same canonical scene, not user-supplied paths.
func configure_reviewed_fx(beat_id: String, line_ids: Array, bundle: Dictionary) -> String:
	var allowed_actor_ids: Array = []
	for line_id in line_ids:
		for cast: Dictionary in Characters.cast_for_scene(beat_id, str(line_id)):
			var actor_id: String = str(cast.get("characterId", ""))
			if not actor_id.is_empty() and not allowed_actor_ids.has(actor_id):
				allowed_actor_ids.append(actor_id)
	var error: String = _fx.configure(beat_id, line_ids, allowed_actor_ids, bundle)
	if not error.is_empty():
		_reset_fx_visuals()
	return error


func set_fx_accessibility(reduced_motion: bool, skipping: bool = false) -> void:
	_fx_reduced_motion = reduced_motion
	_fx_skipping = skipping
	for actor in actors:
		if actor["node"] is PortraitRig:
			actor["node"].set_reduced_motion(reduced_motion)
	if reduced_motion or skipping:
		_reset_fx_visuals()


func clear_reviewed_fx() -> void:
	_fx.clear()
	_reset_fx_visuals()


func _process(delta: float) -> void:
	# The small sign that the page can be turned keeps nudging the reader.
	_more.pivot_offset = _more.size * 0.5
	_more.scale = Vector2.ONE * (1.0 if _fx_reduced_motion else 1.0 + 0.14 * sin(Time.get_ticks_msec() * 0.005))
	if not _fx.configured():
		return
	_apply_fx_samples(_fx.step(delta, _fx_skipping, _fx_reduced_motion))


func _reset_fx_visuals() -> void:
	if background == null:
		return
	background.position = Vector2.ZERO
	_layout_actors()
	background.scale = Vector2.ONE
	background.modulate = Color.WHITE
	for actor in actors:
		var visual: Control = actor["node"]
		if is_instance_valid(visual):
			visual.scale = Vector2.ONE
			visual.modulate = Color.WHITE


func _apply_fx_samples(samples: Dictionary) -> void:
	# Always start at canonical layout to avoid transform drift or stale line alpha.
	_reset_fx_visuals()
	if background == null:
		return
	var bg: Dictionary = samples.get("background/background", {})
	if not bg.is_empty():
		_apply_fx_to(background, bg)
	for actor in actors:
		var visual: Control = actor["node"]
		var active: Dictionary = samples.get("actor/" + str(actor["characterId"]), {})
		if is_instance_valid(visual) and not active.is_empty():
			_apply_fx_to(visual, active)


func _apply_fx_to(control: Control, sample: Dictionary) -> void:
	control.pivot_offset = control.size * 0.5
	control.position += sample["offset"]
	control.scale *= sample["scale"]
	var tint: Color = control.modulate
	tint.a *= float(sample["alpha"])
	control.modulate = tint


func set_header_actions(on_menu: Callable, on_settings: Callable, history_lines: Array[Dictionary]) -> void:
	_menu_callback = on_menu
	_settings_callback = on_settings
	_history_lines = history_lines.duplicate(true)


func _show_history() -> void:
	# UPDS history is read-only. Raven supplies already-viewed canonical lines;
	# this view never advances the campaign or writes progress.
	set_interaction_blocked(true)
	var popup := AcceptDialog.new()
	popup.title = {"ru": "История", "be": "Гісторыя", "en": "History"}.get(_display_locale, "History")
	var log := RichTextLabel.new()
	log.bbcode_enabled = false
	log.custom_minimum_size = Vector2(290, 340)
	log.fit_content = false
	for entry in _history_lines:
		log.add_text(str(entry.get("speaker", "")) + ": " + str(entry.get("text", "")) + "\n\n")
	popup.add_child(log)
	add_child(popup)
	popup.ok_button_text = {"ru": "Закрыть", "be": "Закрыць", "en": "Close"}.get(_display_locale, "Close")
	popup.popup_centered_ratio(0.8)
	popup.tree_exited.connect(func() -> void: set_interaction_blocked(false))
	popup.confirmed.connect(popup.queue_free)
	popup.canceled.connect(popup.queue_free)


func show_beat(beat_id: String, speaker: String, line_text: String, line_progress: String,
		on_next: Callable, explicit_line_id: String = "", locale: String = "ru") -> void:
	if scene_id != beat_id:
		_fx.reset_clocks()
		_clear_actors()
	scene_id = beat_id
	_advance_callback = on_next
	_display_locale = Copy.normalize_locale(locale)
	_refresh_control_copy()
	_full_text = line_text
	_line_progress = line_progress
	_page_index = 0
	chapter.text = Copy.scene_title(beat_id, _display_locale)
	nameplate.text = speaker.to_upper()
	next_button.text = {"ru": "Далее ›", "be": "Далей ›", "en": "Next ›"}.get(_display_locale, "Next ›")
	var texture: Texture2D = Backgrounds.texture_for_scene(beat_id)
	background.texture = texture
	background.visible = texture != null
	missing_background.visible = texture == null
	var entry: Dictionary = Backgrounds.entry_for_scene(beat_id)
	missing_background.text = "ART PENDING · %s" % str(entry.get("id", beat_id))
	var resolved_line_id: String = explicit_line_id if not explicit_line_id.is_empty() else Characters.line_id_for_text(beat_id, line_text)
	_fill_actors(beat_id, resolved_line_id)
	_fx.enter_line(beat_id, resolved_line_id)
	pilot_note.text = ""
	_layout()
	_repaginate()
	_perform_line()
	_schedule_auto()
	if _fx.configured():
		_apply_fx_samples(_fx.step(0.0, _fx_skipping, _fx_reduced_motion))


func _clear_actors() -> void:
	for child in actor_layer.get_children():
		actor_layer.remove_child(child)
		child.queue_free()
	actors.clear()


## A character that stays on stage keeps its node from line to line, so breathing
## does not start again and a new pose does not jump in.
func _fill_actors(beat_id: String, line_id: String = "") -> void:
	var previous := {}
	for actor in actors:
		if actor["node"] is PortraitRig:
			previous[actor["characterId"]] = actor["node"]
		else:
			actor["node"].queue_free()
	actors.clear()
	var moved := {}
	_staged_cast = Characters.cast_for_scene(beat_id, line_id)
	for cast: Dictionary in _staged_cast:
		var character_id := str(cast.get("characterId", ""))
		var slot := str(cast.get("slot", "center"))
		var x := float(cast.get("x", PortraitLayout.slot_x(slot)))
		var resolved: Dictionary = Characters.for_actor(cast)
		var art: Texture2D = Characters.texture_for_entry(resolved.get("entry", {}))
		var face: Dictionary = Characters.face_for(resolved.get("entry", {}), str(cast.get("emotion", "neutral")))
		var visual: Control
		if art != null and previous.has(character_id):
			visual = previous[character_id]
			previous.erase(character_id)
			moved[visual] = visual.get_rect().get_center()
			visual.change_pose(art, face)
		elif art != null:
			visual = PortraitRig.new()
			actor_layer.add_child(visual)
			visual.set_reduced_motion(_fx_reduced_motion)
			visual.enter(art, signf(snappedf(x - 0.5, 0.1)), face)
			visual.set_listening(_listens(cast), true)
		else:
			var marker := _label(12, Color("f3daba"))
			marker.text = "%s\nART PENDING" % character_id.trim_prefix("RM-CHAR-")
			marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			visual = marker
			actor_layer.add_child(visual)
		# Later in the cast is nearer to the reader, and who speaks is nearest.
		actor_layer.move_child(visual, -1)
		actors.append({"node": visual, "slot": slot, "pilot": art != null,
			"characterId": character_id, "asset": resolved.get("entry", {}), "exact": resolved.get("exact", false),
			"x": x, "y": cast.get("y", 0.5), "cast": cast, "face": face})
	for actor in actors:
		if bool(actor["cast"].get("speaking", false)):
			actor_layer.move_child(actor["node"], -1)
	for gone: Control in previous.values():
		gone.leave()
	_layout_actors()
	for visual: Control in moved:
		visual.move_from(moved[visual] - visual.get_rect().get_center())


## Only a line with a speaker on stage puts the others in the shade.
func _listens(cast: Dictionary) -> bool:
	return _speaker_on_stage() and not bool(cast.get("speaking", false))


func _speaker_on_stage() -> bool:
	return _staged_cast.any(func(cast: Dictionary) -> bool: return bool(cast.get("speaking", false)))


## Light, reactions and gestures of the new line, once everybody has their place.
func _perform_line() -> void:
	for actor in actors:
		if not actor["node"] is PortraitRig:
			continue
		var rig: PortraitRig = actor["node"]
		var cast: Dictionary = actor["cast"]
		rig.set_listening(_listens(cast))
		if cast.has("react"):
			rig.react(str(cast["react"]))
		elif cast.has("gesture"):
			_gesture(rig, actor, str(cast["gesture"]))


## The signature gestures of character_performance.json. A drawn one needs free hands.
func _gesture(rig: PortraitRig, actor: Dictionary, gesture: String) -> void:
	var known: Dictionary = GESTURES.get(gesture, {})
	var over: Array = known.get("over", [])
	if actor["asset"].get("variant") in over or (over.has("base") and str(actor["asset"].get("variant", "")).begins_with("base_")):
		var entry: Dictionary = Characters.body_entry(actor["characterId"], known["body"])
		if not entry.is_empty():
			rig.gesture(Characters.texture_for_entry(entry), Characters.face_for(entry, str(actor["cast"].get("emotion", "neutral"))))
			return
	rig.react(str(known.get("react", "")))


## About as long as it takes to say the words on this page.
func _talk_page() -> void:
	for actor in actors:
		if actor["node"] is PortraitRig:
			var speaks: bool = bool(actor["cast"].get("speaking", false)) and not _fx_skipping
			actor["node"].talk(clampf(dialogue.text.length() * 0.055, 0.5, 4.5) if speaks else 0.0)


func _layout_actors() -> void:
	var canvas := Vector2(maxf(1.0, size.x), maxf(1.0, size.y))
	for item: Dictionary in actors:
		var visual := item["node"] as Control
		var slot := str(item["slot"])
		if bool(item["pilot"]):
			visual.size = PortraitLayout.actor_size(canvas, actors.size())
			visual.position = PortraitLayout.position_for(canvas, actors.size(), Vector2(float(item["x"]), float(item["y"])))
		else:
			visual.size = Vector2(canvas.x * 0.29, 58)
			visual.position = Vector2(canvas.x * (0.02 if slot == "left" else 0.68 if slot == "right" else 0.35), canvas.y * 0.48)


func _layout() -> void:
	if background == null:
		return
	var w := maxf(1.0, size.x)
	var h := maxf(1.0, size.y)
	(get_node("PendingArtBackground") as ColorRect).size = Vector2(w, h)
	background.size = Vector2(w, h)
	(get_node("VNReadabilityShade") as ColorRect).size = Vector2(w, h)
	_layout_actors()
	missing_background.position = Vector2(w * 0.05, h * 0.28)
	missing_background.size = Vector2(w * 0.90, 70)
	var insets := safe_insets
	if OS.has_feature("mobile") and not OS.has_feature("web"):
		insets = MobileLayout.native_safe_insets(get_viewport().get_visible_rect().size,
			DisplayServer.screen_get_size(), DisplayServer.get_display_safe_area())
	var layout: Dictionary = ShellLayout.geometry(Vector2(w, h), insets)
	_place(get_node("VNHeadingBar"), (layout.title as Rect2).grow_individual(0, -3, 0, -3))
	_place(header_menu, layout.menu)
	_place(header_settings, layout.settings)
	_place(header_history, layout.history)
	_place(chapter, layout.title)
	_fit_title()
	_place(dialogue_panel, layout.dialogue)
	# Nobody shows below the panel, where the legs would come out again.
	actor_layer.size = Vector2(w, (layout.dialogue as Rect2).end.y - 16.0)
	_place(nameplate, layout.nameplate)
	_place(dialogue, layout.text)
	_place(progress, layout.progress)
	_place(_more, Rect2(layout.dialogue.size - Vector2(44, 40), Vector2(18, 18)))
	_place(controls_panel, layout.controls)
	for button: Button in [skip_button, auto_button, next_button]:
		button.add_theme_font_size_override("font_size", 14 if w <= 340 else 20)
	_place(skip_button, layout.buttons[0])
	_place(auto_button, layout.buttons[1])
	_place(next_button, layout.buttons[2])
	dialogue.add_theme_font_size_override("font_size", 15 if w <= 340 else 18)
	pilot_note.hide()
	# Reflow on viewport resize, without advancing a line or replaying cues.
	if not _full_text.is_empty() and _paging_box_size != dialogue.size:
		_repaginate()


## A long scene title gets smaller letters, then a second line, before it would
## lose its end.
func _fit_title() -> void:
	var letters := TITLE_SIZE
	while letters > TITLE_SIZE_MIN and _title_size(letters, -1.0).x > chapter.size.x:
		letters -= 1
	var one_line := _title_size(letters, -1.0).x <= chapter.size.x
	while not one_line and letters > 10 and _title_size(letters, chapter.size.x).y > chapter.size.y:
		letters -= 1
	chapter.autowrap_mode = TextServer.AUTOWRAP_OFF if one_line else TextServer.AUTOWRAP_WORD_SMART
	chapter.add_theme_font_size_override("font_size", letters)


func _title_size(letters: int, width: float) -> Vector2:
	return UI.TITLE_FONT.get_multiline_string_size(chapter.text, HORIZONTAL_ALIGNMENT_LEFT, width, letters)


func _fits_dialogue(candidate: String) -> bool:
	var font: Font = dialogue.get_theme_font("font")
	var font_size: int = dialogue.get_theme_font_size("font_size")
	var bounds: Vector2 = font.get_multiline_string_size(candidate,
		HORIZONTAL_ALIGNMENT_LEFT, maxf(40.0, dialogue.size.x - 6), font_size)
	# UPDS _paginate_dialogue: two-line reading window, even on tall screens.
	return bounds.y <= minf(font_size * (1.34 if size.x <= 340 else 1.42) * 2.0 + 7.0,
		maxf(24.0, dialogue.size.y - 6))


func _repaginate() -> void:
	_paging_box_size = dialogue.size
	_pages = Paging.paginate(_full_text, Callable(self, "_fits_dialogue"), _display_locale)
	_page_index = mini(_page_index, maxi(0, _pages.size() - 1))
	_show_page()


func _show_page() -> void:
	if _pages.is_empty():
		if skip_button != null: skip_button.disabled = true
		dialogue.text = ""
		progress.text = _line_progress
		return
	dialogue.text = Paging.continuation(_pages[_page_index], _page_index < _pages.size() - 1)
	progress.text = _line_progress
	if skip_button != null: skip_button.disabled = not _can_skip or _at_checkpoint
	_talk_page()
	_schedule_auto()


func set_playback_context(on_skip: Callable, can_skip: bool, at_checkpoint: bool) -> void:
	_skip_callback = on_skip
	_can_skip = can_skip
	_at_checkpoint = at_checkpoint
	skip_button.disabled = not can_skip or at_checkpoint
	_schedule_auto()


func _skip_read_lines() -> void:
	if _interaction_blocked or _at_checkpoint or not _can_skip or not is_visible_in_tree():
		return
	_stop_auto()
	if _skip_callback.is_valid(): _skip_callback.call()


func _toggle_auto() -> void:
	_auto_mode = not _auto_mode
	auto_button.text = _auto_caption()
	_schedule_auto()


func _stop_auto() -> void:
	_auto_mode = false
	if _auto_timer != null: _auto_timer.stop()
	if auto_button != null: auto_button.text = _auto_caption()


func _schedule_auto() -> void:
	if _auto_timer == null: return
	_auto_timer.stop()
	if _auto_mode and is_visible_in_tree() and not _interaction_blocked and not _at_checkpoint and _advance_callback.is_valid():
		# Enough reading time for short/long pages; never fire in same frame.
		_auto_timer.start(2.5 + minf(1800.0, maxf(0.0, dialogue.text.length() - 28) * 18.0) / 1000.0)


func _on_auto_timeout() -> void:
	if _auto_mode and is_visible_in_tree() and not _interaction_blocked and not _at_checkpoint: _next()


func _next() -> void:
	if _interaction_blocked or _at_checkpoint or not is_visible_in_tree():
		return
	if _page_index < _pages.size() - 1:
		_page_index += 1
		_show_page()
	elif _advance_callback.is_valid():
		_advance_callback.call()


func _label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _place(control: Control, rect: Rect2) -> void:
	control.position = rect.position
	control.size = rect.size


func set_interaction_blocked(blocked: bool) -> void:
	_interaction_blocked = blocked
	_schedule_auto()


func _on_dialogue_gui_input(event: InputEvent) -> void:
	# Same 120ms guard as UPDS _next: emulated mouse must not double a touch.
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		_advance_from_input()
		get_viewport().set_input_as_handled()


func _advance_from_input() -> void:
	if Time.get_ticks_msec() - _last_input_msec < 120:
		return
	_last_input_msec = Time.get_ticks_msec()
	_next()


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and not event.is_echo() and event.is_action_pressed("ui_accept"):
		_advance_from_input()
		get_viewport().set_input_as_handled()


func _auto_caption() -> String:
	var caption: String = {"ru": "Авто", "be": "Аўта", "en": "Auto"}.get(_display_locale, "Auto")
	return caption + (" +" if _auto_mode else "")


func _refresh_control_copy() -> void:
	# The Web font has no menu/history/gear glyphs, so the header uses icons.
	header_menu.tooltip_text = {"ru": "Меню", "be": "Меню", "en": "Menu"}.get(_display_locale, "Menu")
	header_history.tooltip_text = {"ru": "История", "be": "Гісторыя", "en": "History"}.get(_display_locale, "History")
	header_settings.tooltip_text = {"ru": "Настройки", "be": "Налады", "en": "Settings"}.get(_display_locale, "Settings")
	skip_button.text = {"ru": "Пропуск", "be": "Пропуск", "en": "Skip"}.get(_display_locale, "Skip")
	skip_button.tooltip_text = {"ru": "Только прочитанные реплики; остановка перед новым текстом и выбором", "be": "Толькі прачытаныя рэплікі; прыпынак перад новым тэкстам і выбарам", "en": "Previously read lines only; stop at unread text and choices"}.get(_display_locale, "")
	auto_button.text = _auto_caption()
	auto_button.tooltip_text = {"ru": "Автоматическое чтение", "be": "Аўтаматычнае чытанне", "en": "Automatic reading"}.get(_display_locale, "Auto")
