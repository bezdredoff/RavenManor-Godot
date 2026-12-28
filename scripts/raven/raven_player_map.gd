extends Node2D
## GAME-LOOP-02: normal-game production map view. Only the existing G2 host
## controls Evelyn, routes, physical handoffs, story events and persistence.
## This view accepts no QA fixture, raw screen destinations or injected plan.
const Host = preload("res://scripts/raven/raven_gameplay_host.gd")
const Entry = preload("res://scripts/raven/raven_player_map_entry.gd")
const Source = preload("res://scripts/raven/manor_navigation_source.gd")
const Director = preload("res://scripts/raven/raven_slice_director.gd")
const Guidance = preload("res://scripts/raven/raven_map_guidance.gd")
const Notice = preload("res://scripts/raven/raven_map_notice.gd")
const Bridge = preload("res://scripts/raven/raven_hotspot_gameplay_bridge.gd")
const Store = preload("res://scripts/raven/raven_campaign_store.gd")
const SettingsDialog = preload("res://scripts/raven/raven_settings_dialog.gd")
const MobileLayout = preload("res://scripts/match3/match3_mobile_layout.gd")

const UI = preload("res://scripts/raven/raven_ui.gd")
const ICON_ARROW = preload("res://assets/raven/ui/icons/arrow.svg")
const ICON_LOCK = preload("res://assets/raven/ui/icons/lock.svg")

const MENU := "res://scenes/raven/main_menu.tscn"
const LABELS := {
	"ru": ["Поместье", "Пауза", "Продолжить", "Остановиться", "Настройки", "Меню", "Сцена",
		"Карта сейчас не открывается. Вернитесь в меню и попробуйте ещё раз.", "Эвелин остановилась",
		"Сейчас туда не пройти.", "Холл", "Коридор", "Спальня",
		"Не удалось прочитать или записать сохранение. Вернитесь в меню и попробуйте ещё раз."],
	"be": ["Маёнтак", "Паўза", "Працягнуць", "Спыніцца", "Налады", "Меню", "Сцэна",
		"Мапа зараз не адкрываецца. Вярніцеся ў меню і паспрабуйце яшчэ раз.", "Эвелін спынілася",
		"Зараз туды не прайсці.", "Хол", "Калідор", "Спальня",
		"Не ўдалося прачытаць або запісаць захаванне. Вярніцеся ў меню і паспрабуйце яшчэ раз."],
	"en": ["Manor", "Pause", "Resume", "Stop", "Settings", "Menu", "Scene",
		"The map cannot be opened right now. Return to the menu and try again.", "Evelyn has stopped",
		"She cannot go there right now.", "Hall", "Corridor", "Bedroom",
		"The save could not be read or written. Return to the menu and try again."],
}
const HOTSPOT_NAMES := {
	"RM-HS-005": {"ru": "Дверь спальни", "be": "Дзверы спальні", "en": "Bedroom access"},
	"RM-HS-002": {"ru": "Обустройство", "be": "Аднаўленне", "en": "Restore bedroom"},
	"RM-HS-003": {"ru": "Ванная", "be": "Ванная", "en": "Bathroom"},
	"RM-HS-004": {"ru": "Вещь из детства", "be": "Рэч з дзяцінства", "en": "Childhood keepsake"},
	"RM-HS-TEA-TABLE": {"ru": "Чайный столик", "be": "Чайны столік", "en": "Tea table"},
}
const TARGET_BUTTON_SIZE := Vector2(136, 50)
const TARGET_BUTTON_GAP := 6.0
## Buttons sit just below the target's floor point, so they do not hide Evelyn
## when she stands there. The bathroom button is drawn over the bathroom itself,
## and the keepsake button above its trunk.
const TARGET_BUTTON_DROP := 12.0
const HOTSPOT_BUTTON_DROP := {"RM-HS-003": -132.0, "RM-HS-004": -84.0}
const SAVE_PROBLEM := 13
const CHAPTER_COMPLETE_NOTICE := "chapter-complete"
const ROOM_NAMES := {
	"RM-ROOM-HALL": 10,
	"RM-ROOM-CORRIDOR": 11,
	"RM-ROOM-BEDROOM": 12,
}

var host
var camera: Camera2D
var background: Sprite2D
var targets: Node2D
var _props: Node2D
var ui_layer: CanvasLayer
var status: Label
var objective: Label
var notice: Control
var heading: Label
var resume_button: Button
var pause_button: Button
var cancel_button: Button
var settings_button: Button
var menu_button: Button
var settings
var overlay: Control
var audio_runtime: Variant
var prefs: Variant
var _moving := false
var _paused := false
var _exit_requested := false
var _presentation_dismissed := false
var _ready_for_input := false
var _room_id := ""
var _zoom := 1.0
var _hud_top: Control
var _hud_bottom: Control
var _door_art: Node2D
var _door_foreground: Node2D


func _ready() -> void:
	# Consume the normal-menu scene-routing flag before any future Prototype
	# Lab entry; it is navigation metadata, never story or save state.
	if get_tree().has_meta("raven_normal_gameplay_from_menu"):
		get_tree().remove_meta("raven_normal_gameplay_from_menu")
	audio_runtime = get_node("/root/RavenAudio")
	prefs = audio_runtime.preferences
	audio_runtime.set_scene("vn")
	background = Sprite2D.new()
	background.centered = false
	background.z_index = -10
	add_child(background)
	if host == null:
		host = Host.new()
	add_child(host)
	targets = Node2D.new()
	targets.z_index = 14 # Above the z 12 door foreground, which must not cover buttons.
	add_child(targets)
	camera = Camera2D.new()
	add_child(camera)
	camera.make_current()
	get_viewport().size_changed.connect(_resize_camera)
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	_build_hud()
	var stored: RefCounted = host.store
	var snapshot: Dictionary = stored.load_campaign()
	if str(stored.last_load_report.get("status", "")) == "recovered-corrupt" or \
			str(stored.last_load_report.get("detail", "")) == "storage-read-failed":
		_hold("save-unreadable")
		return
	if not Entry.can_enter(snapshot):
		_hold("map-entry-refused")
		return
	var start: Dictionary = host.configure({"schemaVersion": Source.SCHEMA_VERSION, "kind": Source.REQUEST_KIND,
		"mode": Source.MODE_PRODUCTION, "locale": str(prefs.locale)})
	if not bool(start.get("ok", false)):
		_hold(str(start.get("error", "map-start-refused")))
		return
	host.save_refused.connect(_on_save_refused)
	host.room_changed.connect(func(_room: Dictionary) -> void: call_deferred("_refresh_room"))
	prefs.locale_changed.connect(func(_locale: String) -> void: _refresh_room())
	_ready_for_input = true
	if not _refresh_room():
		_hold("approved-room-visual-unavailable")
		return
	_set_status(_copy(0))
	_maybe_open_presentation()


func _build_hud() -> void:
	var insets := Vector4.ZERO
	if OS.has_feature("mobile") and not OS.has_feature("web"):
		insets = MobileLayout.native_safe_insets(
			get_viewport().get_visible_rect().size, DisplayServer.screen_get_size(),
			DisplayServer.get_display_safe_area())
	var surface := Control.new()
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(surface)
	var top := PanelContainer.new()
	top.anchor_right = 1.0
	top.offset_left = 8.0
	top.offset_top = 8.0 + insets.y
	top.offset_right = -8.0
	surface.add_child(top)
	_hud_top = top
	var top_column := VBoxContainer.new()
	top.add_child(top_column)
	heading = Label.new()
	heading.add_theme_font_override("font", UI.TITLE_FONT)
	heading.add_theme_color_override("font_color", Color("#f3dca2"))
	heading.add_theme_font_size_override("font_size", 21)
	top_column.add_child(heading)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 12)
	top_column.add_child(status)
	objective = Label.new()
	objective.name = "MapObjective"
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective.add_theme_font_size_override("font_size", 15)
	objective.add_theme_color_override("font_color", Color("#f0d9a8"))
	top_column.add_child(objective)
	var bottom := PanelContainer.new()
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = 8.0
	bottom.offset_right = -8.0
	bottom.offset_top = -8.0 - insets.w
	bottom.offset_bottom = -8.0 - insets.w
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	surface.add_child(bottom)
	_hud_bottom = bottom
	# One row: walking controls while Evelyn moves, the rest when she stands.
	var controls := HBoxContainer.new()
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_theme_constant_override("separation", 6)
	bottom.add_child(controls)
	resume_button = _hud_button(controls, _copy(6), _resume_presentation)
	resume_button.visible = false
	pause_button = _hud_button(controls, _copy(1), _toggle_pause)
	cancel_button = _hud_button(controls, _copy(3), _cancel)
	settings_button = _hud_button(controls, _copy(4), _show_settings)
	menu_button = _hud_button(controls, _copy(5), _request_menu)
	_refresh_controls()
	settings = SettingsDialog.new()
	settings.setup(prefs, audio_runtime)
	settings.locale_selected.connect(func(_locale: String) -> void: _refresh_room())
	settings.visibility_changed.connect(func() -> void:
		_refresh_controls())
	ui_layer.add_child(settings)


func _hud_button(parent: Control, caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.clip_text = true
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _copy(index: int) -> String:
	return str(LABELS.get(str(prefs.locale) if prefs != null else "ru", LABELS["ru"])[index])


func _room_name(id: String) -> String:
	return _copy(int(ROOM_NAMES.get(id, 0))) if ROOM_NAMES.has(id) else id


## Only approved source visuals define world coordinates, texture and scale.
## 'bounds' means [world_left, world_top, world_width, world_height].
func _refresh_room() -> bool:
	if not _ready_for_input or host.navigation == null:
		return false
	var room := str(host.navigation.controller.room_id())
	var visual: Dictionary = host.source.get("visuals", {}).get(room, {})
	var path := str(visual.get("texturePath", ""))
	var bounds: Variant = visual.get("bounds", [])
	if not path.begins_with("res://") or not ResourceLoader.exists(path) or \
			not bounds is Array or bounds.size() != 4 or float(bounds[2]) <= 0.0 or float(bounds[3]) <= 0.0:
		return false
	var texture := load(path) as Texture2D
	if texture == null or texture.get_size().x <= 0.0 or texture.get_size().y <= 0.0:
		return false
	# Keep portrait framing inside the approved painting. A smaller phone must
	# retain enough pixel scale for Evelyn to stay above the bottom controls.
	camera.limit_left = int(bounds[0])
	camera.limit_top = int(bounds[1])
	camera.limit_right = int(float(bounds[0]) + float(bounds[2]))
	camera.limit_bottom = int(float(bounds[1]) + float(bounds[3]))
	background.texture = texture
	background.position = Vector2(float(bounds[0]), float(bounds[1]))
	background.scale = Vector2(float(bounds[2]), float(bounds[3])) / texture.get_size()
	_zoom = clampf(float(visual.get("cameraZoom", 1.0)), 0.1, 4.0)
	if str(visual.get("artLayer", "")) in ["hc-cb-v3", "hc-cb-v4"]:
		# V4 preserves the same renderer/layer contract with owner-corrected door art.
		if not is_instance_valid(_door_art):
			var layer = load("res://scripts/raven/map_prod_01_hc_cb_art.gd")
			_door_art = layer.new()
			_door_art.z_index = 2
			add_child(_door_art)
			_door_foreground = layer.new()
			_door_foreground.foreground = true
			_door_foreground.z_index = 12
			add_child(_door_foreground)
		var origin: Array = visual.artOrigin
		_door_art.position = Vector2(float(origin[0]), float(origin[1]))
		_door_foreground.position = _door_art.position
	_room_id = room
	heading.text = _copy(0) + " · " + _room_name(room)
	_refresh_ui_copy()
	_rebuild_targets()
	_resize_camera()
	return true


func _refresh_ui_copy() -> void:
	# Status survives room/locale refreshes; translate its existing meaning too.
	for index in [0, 7, 8, 9, SAVE_PROBLEM]:
		if status.text in [LABELS.ru[index], LABELS.be[index], LABELS.en[index]]:
			status.text = _copy(index)
			break
	pause_button.text = _copy(2) if _paused else _copy(1)
	cancel_button.text = _copy(3)
	settings_button.text = _copy(4)
	menu_button.text = _copy(5)
	resume_button.text = _copy(6)
	_refresh_objective()


func _refresh_objective() -> void:
	objective.text = Guidance.objective(host.current_activity(), str(prefs.locale))
	objective.visible = not objective.text.is_empty()


func _resize_camera() -> void:
	if camera == null:
		return
	var viewport_width := get_viewport_rect().size.x
	camera.zoom = Vector2.ONE * _zoom * clampf(viewport_width / 390.0, 1.0, 1.1)


## Things the story put into the rooms. A searched one stays open, and that is
## read from the saved clue, so the picture can never disagree with the save.
func _refresh_props() -> void:
	if not is_instance_valid(_props):
		_props = Node2D.new()
		_props.name = "StoryProps"
		_props.z_index = 1
		add_child(_props)
	for child in _props.get_children():
		_props.remove_child(child)
		child.queue_free()
	for prop: Dictionary in Source.story_props():
		var searched: bool = host.state.get("recordedClues", []).has(str(prop.clueId))
		var sprite := Sprite2D.new()
		sprite.name = str(prop.id)
		sprite.centered = false
		sprite.texture = load(str(prop.openTexture if searched else prop.closedTexture))
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var area: Array = prop.worldRect
		sprite.position = Vector2(float(area[0]), float(area[1]))
		sprite.scale = Vector2(float(area[2]), float(area[3])) / sprite.texture.get_size()
		_props.add_child(sprite)


func _rebuild_targets() -> void:
	_refresh_props()
	for child in targets.get_children():
		child.queue_free()
	if not _ready_for_input:
		return
	var room_data: Dictionary = {}
	for candidate in host.source.get("contract", {}).get("rooms", []):
		if str(candidate.get("id", "")) == _room_id:
			room_data = candidate
			break
	for anchor in room_data.get("graph", {}).get("anchors", []):
		var hotspot_id := str(anchor.get("hotspotId", ""))
		if hotspot_id == "RM-HS-TEA-TABLE":
			var tea_available: bool = host.runtime_hotspot_available(hotspot_id)
			var tea_caption: String = str(HOTSPOT_NAMES[hotspot_id].get(str(prefs.locale), _copy(6)))
			_world_button(anchor.get("position", []),
				tea_caption,
				Callable(self, "_request_runtime").bind(hotspot_id), tea_available)
			continue
		_add_story_button(anchor)
	for transition in host.source.get("contract", {}).get("transitions", []):
		if str(transition.get("sourceRoomId", "")) != _room_id:
			continue
		var approach := str(transition.get("approachAnchorId", ""))
		var door_id := str(transition.get("doorId", ""))
		var unlocked: bool = host.state.get("unlockedDoors", []).has(door_id)
		var room_label := _room_name(str(transition.get("destinationRoomId", "")))
		for anchor in room_data.get("graph", {}).get("anchors", []):
			if str(anchor.get("id", "")) == approach:
				var transition_id := str(transition.get("id", ""))
				_world_button(anchor.get("position", []), room_label,
					Callable(self, "_request_door").bind(transition_id), unlocked,
					TARGET_BUTTON_DROP, ICON_ARROW)
				break


## Show the point where the story continues, or a lock on the bedroom work that
## is still ahead. Finished points disappear; the bathroom and the keepsake
## stay hidden until their step so they do not spoil it.
func _add_story_button(anchor: Dictionary) -> void:
	var anchor_hotspot := str(anchor.get("hotspotId", ""))
	for story_id: String in Bridge.HOTSPOT_STEPS:
		if host.story_map_hotspot(story_id) != anchor_hotspot:
			continue
		var allowed := Bridge.story_available(host.state, story_id)
		var ahead: bool = story_id == "RM-HS-002" and not host.state.get("completedRestorations", []).has("RM-REST-001")
		if not allowed and not ahead:
			continue
		var caption := str(HOTSPOT_NAMES[story_id].get(str(prefs.locale), story_id))
		_world_button(anchor.get("position", []), caption,
			Callable(self, "_request_story").bind(story_id), allowed,
			float(HOTSPOT_BUTTON_DROP.get(story_id, TARGET_BUTTON_DROP)))


func _world_button(coords: Variant, caption: String, action: Callable, enabled: bool,
		drop: float = TARGET_BUTTON_DROP, icon: Texture2D = null) -> void:
	if not coords is Array or coords.size() != 2:
		return
	var button := Button.new()
	button.text = caption
	button.add_theme_font_size_override("font_size", 14)
	# The Web font has no arrow or lock glyph, so both are drawn icons.
	if icon != null or not enabled:
		UI.set_icon(button, icon if enabled else ICON_LOCK, 16)
	button.custom_minimum_size = TARGET_BUTTON_SIZE
	button.position = Vector2(float(coords[0]) - TARGET_BUTTON_SIZE.x * 0.5, float(coords[1]) + drop)
	button.set_meta("home", button.position)
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, _target_style(state))
	button.modulate = Color.WHITE if enabled else Color(0.92, 0.9, 0.92, 0.95)
	# Visual dimming alone still leaves a focusable/clickable button. A locked
	# authored target must be disabled for touch, keyboard and accessibility.
	button.disabled = not enabled
	button.pressed.connect(action)
	targets.add_child(button)


func _target_style(state: String) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#7a1f38") if state in ["hover", "pressed"] else Color("#1c1026e8")
	style.border_color = Color("#6d6070") if state == "disabled" else Color("#c9a86a")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	return style


## A room is wider than a portrait phone and the player cannot pan the camera.
## Keep every target on screen: one that lies outside the view is pinned to the
## nearest edge between the two HUD panels, and buttons never cover each other.
func _layout_targets() -> void:
	var to_world := get_viewport().get_canvas_transform().affine_inverse()
	var top_left: Vector2 = to_world * Vector2(8.0, _hud_top.get_global_rect().end.y + 8.0)
	var bottom_right: Vector2 = to_world * Vector2(get_viewport_rect().size.x - 8.0,
		_hud_bottom.get_global_rect().position.y - 8.0)
	var last := bottom_right - TARGET_BUTTON_SIZE
	var placed: Array[Rect2] = []
	for button in targets.get_children():
		if button.is_queued_for_deletion() or not button.has_meta("home"):
			continue
		var home: Vector2 = button.get_meta("home")
		var rect := Rect2(home.clamp(top_left, last.max(top_left)), TARGET_BUTTON_SIZE)
		# Step away from taken space; go upwards if the bottom panel is close.
		var direction := -1.0 if rect.position.y + TARGET_BUTTON_SIZE.y + TARGET_BUTTON_GAP > last.y else 1.0
		for _attempt in placed.size():
			for other in placed:
				if rect.intersects(other):
					rect.position.y = other.position.y + direction * (TARGET_BUTTON_SIZE.y + TARGET_BUTTON_GAP)
		placed.append(rect)
		button.position = rect.position


func _request_story(hotspot_id: String) -> void:
	if not _can_request():
		return
	_accept_request(host.request_story_hotspot(hotspot_id))


func _request_door(transition_id: String) -> void:
	if not _can_request():
		return
	_accept_request(host.request_transition(transition_id))


func _can_request() -> bool:
	return _ready_for_input and not _moving and not _paused and not _exit_requested \
		and not is_instance_valid(overlay) and not is_instance_valid(notice) and not settings.visible


func _accept_request(result: Dictionary) -> void:
	if not bool(result.get("ok", false)):
		_report_problem(str(result.get("error", "rejected")))
		return
	_moving = true
	_refresh_controls()
	_set_status(_copy(0))


func _process(delta: float) -> void:
	if not _ready_for_input or host.navigation == null:
		return
	if is_instance_valid(host.navigation.actor):
		camera.position = host.navigation.actor.position
		_layout_targets()
	if _moving and not _paused:
		var result: Dictionary = host.advance(delta)
		if not bool(result.get("ok", false)):
			_moving = false
			_report_problem(str(result.get("error", "movement-rejected")))
		else:
			match str(result.get("status", "")):
				"ready":
					var crossing: Dictionary = host.commit_ready_transition()
					_moving = bool(crossing.get("finishEntryRoute", false))
					if bool(crossing.get("ok", false)):
						if not _refresh_room():
							_hold("approved-room-visual-unavailable")
					else:
						_report_problem(str(crossing.get("error", "handoff-rejected")))
				"action-committed":
					_moving = false
					_rebuild_targets()
					_refresh_objective()
					_show_notice(str(result.get("hotspotId", "")))
					_maybe_open_presentation()
				"runtime-scene-unavailable":
					_moving = false
					_report_problem("scene-approval-pending")
				"arrived", "idle", "cancelled":
					_moving = false
					_maybe_open_presentation()
		_refresh_controls()
	if is_instance_valid(overlay):
		var active_step: Variant = overlay.get("step")
		if active_step is Dictionary:
			var step_id := str(active_step.get("id", ""))
			if step_id in Director.MAP_ACTION_STEPS:
				_close_presentation(false)
			elif step_id == "done":
				_close_presentation(false)
				_show_notice(CHAPTER_COMPLETE_NOTICE)
	if _exit_requested and not _moving and not host.navigation.actor.has_active_segment():
		get_tree().change_scene_to_file(MENU)


func _maybe_open_presentation() -> void:
	if not _ready_for_input or _presentation_dismissed or is_instance_valid(overlay) or is_instance_valid(notice):
		return
	var activity: Dictionary = host.current_activity()
	if str(activity.get("kind", "")) not in ["vn", "vn_production", "match3"]:
		resume_button.visible = false
		return
	overlay = host.mount_presentation(ui_layer, str(prefs.locale))
	if is_instance_valid(overlay):
		overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		overlay.connect("map_return_requested", _dismiss_presentation)
		resume_button.visible = false
	else:
		_report_problem("presentation-unavailable")


## Tell the player what just happened. The result is already saved, so leaving
## the game while the card is open loses nothing.
func _show_notice(id: String) -> void:
	var copy: Array = Guidance.notice(id, str(prefs.locale))
	if copy.is_empty() or is_instance_valid(notice) or not _ready_for_input:
		return
	var actions: Array = ["stay", "menu"] if id == CHAPTER_COMPLETE_NOTICE else ["continue"]
	notice = Notice.new()
	notice.name = "RavenMapNotice"
	ui_layer.add_child(notice)
	notice.setup(copy[0], copy[1], actions.map(func(action: String) -> Array:
		return [action, Guidance.action(action, str(prefs.locale))]))
	notice.action_selected.connect(_close_notice)


func _close_notice(action: String) -> void:
	if not is_instance_valid(notice):
		return
	notice.queue_free()
	notice = null
	if action == "menu":
		_request_menu()
	else:
		_maybe_open_presentation()


func _dismiss_presentation() -> void:
	_close_presentation(true)


func _close_presentation(dismissed: bool) -> void:
	if not is_instance_valid(overlay):
		return
	var result: Dictionary = host.close_presentation()
	overlay = null
	_presentation_dismissed = dismissed
	if not bool(result.get("ok", false)):
		_hold(str(result.get("error", "presentation-save-unreadable")))
		return
	resume_button.visible = dismissed and str(host.current_activity().get("kind", "")) in ["vn", "vn_production", "match3"]
	_rebuild_targets()
	_refresh_objective()


func _resume_presentation() -> void:
	if _ready_for_input and not _moving and not _paused:
		_presentation_dismissed = false
		_maybe_open_presentation()


func _cancel() -> void:
	if not _ready_for_input:
		return
	if _paused:
		_toggle_pause()
	var answer: Dictionary = host.cancel()
	if bool(answer.get("ok", false)):
		_set_status(_copy(8))
	else:
		_report_problem(str(answer.get("error", "cancel-refused")))
	if not bool(answer.get("finishCurrentSegment", false)):
		_moving = false
	_refresh_controls()


func _toggle_pause() -> void:
	if not _ready_for_input:
		return
	_paused = not _paused
	host.set_paused(_paused)
	pause_button.text = _copy(2) if _paused else _copy(1)


func _show_settings() -> void:
	if _ready_for_input and not is_instance_valid(overlay):
		# Do not allow a physical segment to progress under a settings modal.
		if _moving and not _paused:
			_toggle_pause()
		settings.popup_centered(Vector2i(mini(340, int(get_viewport_rect().size.x) - 40),
			mini(600, int(get_viewport_rect().size.y) - 90)))


func _request_menu() -> void:
	if _moving:
		_exit_requested = true
		_cancel()
	else:
		get_tree().change_scene_to_file(MENU)


func _on_save_refused(reason: String) -> void:
	_hold(reason)


func _hold(reason: String) -> void:
	_ready_for_input = false
	_moving = false
	push_warning("Manor map stopped: " + reason)
	_set_status(_copy(SAVE_PROBLEM if reason.contains("save") else 7))
	_refresh_controls()
	if is_instance_valid(pause_button):
		pause_button.disabled = true
	if is_instance_valid(resume_button):
		resume_button.disabled = true


func _set_status(message: String) -> void:
	if is_instance_valid(status):
		status.text = message
		# The heading already names the manor; show this line only for news.
		status.visible = not message.is_empty() and message != _copy(0)


## The player sees a plain sentence. The technical reason goes to the log.
func _report_problem(code: String) -> void:
	push_warning("Manor map request refused: " + code)
	_set_status(_copy(9))


func _refresh_controls() -> void:
	pause_button.visible = _moving
	cancel_button.visible = _moving
	settings_button.visible = not _moving
	menu_button.visible = not _moving


func _request_runtime(hotspot_id: String) -> void:
	if _can_request():
		_accept_request(host.request_runtime_hotspot(hotspot_id))
