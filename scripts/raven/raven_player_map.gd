extends Node2D
## GAME-LOOP-02: normal-game production map view. Only the existing G2 host
## controls Evelyn, routes, physical handoffs, story events and persistence.
## This view accepts no QA fixture, raw screen destinations or injected plan.
const Host = preload("res://scripts/raven/raven_gameplay_host.gd")
const Entry = preload("res://scripts/raven/raven_player_map_entry.gd")
const Source = preload("res://scripts/raven/manor_navigation_source.gd")
const Director = preload("res://scripts/raven/raven_slice_director.gd")
const Later = preload("res://scripts/raven/raven_later_chapters.gd")
const People = preload("res://scripts/raven/raven_map_people.gd")
const Storm = preload("res://scripts/raven/raven_map_storm.gd")
const Guidance = preload("res://scripts/raven/raven_map_guidance.gd")
const Walls = preload("res://scripts/raven/raven_map_walls.gd")
const Notice = preload("res://scripts/raven/raven_map_notice.gd")
const Bridge = preload("res://scripts/raven/raven_hotspot_gameplay_bridge.gd")
const Store = preload("res://scripts/raven/raven_campaign_store.gd")
const SettingsDialog = preload("res://scripts/raven/raven_settings_dialog.gd")
const MobileLayout = preload("res://scripts/match3/match3_mobile_layout.gd")

const UI = preload("res://scripts/raven/raven_ui.gd")
const Doors = preload("res://scripts/raven/raven_map_doors.gd")
const FreeFloor = preload("res://scripts/raven/raven_free_floor.gd")
const Fortune = preload("res://scripts/raven/raven_fortune_screen.gd")
const Beacon = preload("res://scripts/raven/raven_map_beacon.gd")
const Walker = preload("res://scripts/raven/raven_map_walker.gd")
const Marks = preload("res://scripts/raven/raven_map_marks.gd")
const Glint = preload("res://scripts/raven/raven_map_glint.gd")
const Life = preload("res://scripts/raven/raven_map_life.gd")
const Hud = preload("res://scripts/raven/raven_map_hud.gd")

const MENU := "res://scenes/raven/main_menu.tscn"
const LABELS := {
	"ru": ["Поместье", "Пауза", "Продолжить", "Остановиться", "Настройки", "Меню", "Сцена",
		"Карта сейчас не открывается. Вернитесь в меню и попробуйте ещё раз.", "Эвелин остановилась",
		"Сейчас туда не пройти.", "Холл", "Коридор", "Спальня",
		"Не удалось прочитать или записать сохранение. Вернитесь в меню и попробуйте ещё раз.",
		"Ванная", "Кухня", "Идти", "Библиотека", "Сад", "Оранжерея"],
	"be": ["Маёнтак", "Паўза", "Працягнуць", "Спыніцца", "Налады", "Меню", "Сцэна",
		"Мапа зараз не адкрываецца. Вярніцеся ў меню і паспрабуйце яшчэ раз.", "Эвелін спынілася",
		"Зараз туды не прайсці.", "Хол", "Калідор", "Спальня",
		"Не ўдалося прачытаць або запісаць захаванне. Вярніцеся ў меню і паспрабуйце яшчэ раз.",
		"Ванная", "Кухня", "Ісці", "Бібліятэка", "Сад", "Аранжарэя"],
	"en": ["Manor", "Pause", "Resume", "Stop", "Settings", "Menu", "Scene",
		"The map cannot be opened right now. Return to the menu and try again.", "Evelyn has stopped",
		"She cannot go there right now.", "Hall", "Corridor", "Bedroom",
		"The save could not be read or written. Return to the menu and try again.",
		"Bathroom", "Kitchen", "Go", "Library", "Garden", "Conservatory"],
}
const HOTSPOT_NAMES := {
	"RM-HS-005": {"ru": "Дверь спальни", "be": "Дзверы спальні", "en": "Bedroom access"},
	"RM-HS-002": {"ru": "Обустройство", "be": "Аднаўленне", "en": "Restore bedroom"},
	"RM-HS-003": {"ru": "Ванная", "be": "Ванная", "en": "Bathroom"},
	"RM-HS-004": {"ru": "Вещь из детства", "be": "Рэч з дзяцінства", "en": "Childhood keepsake"},
	"RM-HS-TEA-TABLE": {"ru": "Чай с Адой", "be": "Гарбата з Адай", "en": "Tea with Ada"},
	"RM-HS-ROWAN": {"ru": "Роуэн", "be": "Роўэн", "en": "Rowan"},
	"RM-HS-LEDGER": {"ru": "Книга на столе", "be": "Кніга на стале", "en": "Book on the table"},
	"RM-HS-KITCHEN-SAFETY": {"ru": "Электрик", "be": "Электрык", "en": "Electrician"},
	"RM-HS-KITCHEN-MEAL": {"ru": "Обед с Адой", "be": "Абед з Адай", "en": "Meal with Ada"},
	"RM-HS-LIBRARY-DOOR": {"ru": "Библиотека", "be": "Бібліятэка", "en": "Library"},
	"RM-HS-LIBRARY-SHELF": {"ru": "Столяр", "be": "Сталяр", "en": "Carpenter"},
	"RM-HS-ALBUM": {"ru": "Альбом", "be": "Альбом", "en": "Album"},
	"RM-HS-POSTCARDS": {"ru": "Открытки", "be": "Паштоўкі", "en": "Postcards"},
	"RM-HS-LUCAS": {"ru": "Лукас", "be": "Лукас", "en": "Lucas"},
	"RM-HS-LIBRARY-DRAWER": {"ru": "Ящик стола", "be": "Шуфляда стала", "en": "Desk drawer"},
	"RM-HS-GARDEN-ROWAN": {"ru": "Роуэн", "be": "Роўэн", "en": "Rowan"},
	"RM-HS-CONSERVATORY-GLASS": {"ru": "Стекольщик", "be": "Шкляр", "en": "Glazier"},
	"RM-HS-CONSERVATORY": {"ru": "Роуэн", "be": "Роўэн", "en": "Rowan"},
	"RM-HS-CONSERVATORY-BENCH": {"ru": "Коробка", "be": "Скрынка", "en": "Old box"},
	"RM-HS-CHILD-MAP": {"ru": "Детская карта", "be": "Дзіцячая карта", "en": "Child's map"},
	"RM-HS-CONSERVATORY-EVENING": {"ru": "Роуэн", "be": "Роўэн", "en": "Rowan"},
	"RM-HS-HALL-STORM": {"ru": "Ада", "be": "Ада", "en": "Ada"},
	"RM-HS-LIBRARY-WINDOW": {"ru": "Мокрые письма", "be": "Мокрыя лісты", "en": "Wet letters"},
	"RM-HS-OLD-LETTERS": {"ru": "Старые письма", "be": "Старыя лісты", "en": "Old letters"},
	"RM-HS-LIBRARY-NIGHT": {"ru": "Ада", "be": "Ада", "en": "Ada"},
	"RM-HS-HALL-MORNING": {"ru": "Роуэн", "be": "Роўэн", "en": "Rowan"},
	"RM-HS-WINDOW-FRAME": {"ru": "Столяр", "be": "Сталяр", "en": "Carpenter"},
	"RM-HS-ESTATE-PAPERS": {"ru": "Лукас", "be": "Лукас", "en": "Lucas"},
	"RM-HS-ARCHIVE-CABINET": {"ru": "Шкаф", "be": "Шафа", "en": "Cabinet"},
	"RM-HS-ESTATE-PLAN": {"ru": "План дома", "be": "План дома", "en": "House plan"},
	"RM-HS-RESTORATION-PLAN": {"ru": "План дома", "be": "План дома", "en": "House plan"},
	"RM-HS-DIARY": {"ru": "Дневник", "be": "Дзённік", "en": "Diary"},
	"RM-HS-UNTOUCHED-CUP": {"ru": "Чашка чая", "be": "Кубак гарбаты", "en": "Cup of tea"},
}
const TARGET_GAP := 4.0
## How far below or above a floor point its sign hangs. The balloon of a story
## point stands on the point itself, or over the head of whoever is there.
const DOOR_DROP := 4.0
const OVER_HEAD := 84.0
## Half the width of a head on the map.
const FACE_HALF := 15.0
const HEAD_REACH := 46.0
## The bathroom sign hangs over the bathroom itself, the keepsake one over its trunk.
const STORY_LIFT := {"RM-HS-003": 88.0, "RM-HS-004": 40.0}
## What the balloon shows when nobody waits there. A repair is a hammer.
const STORY_PICTURES := {"RM-HS-005": "home", "RM-HS-002": "hammer", "RM-HS-003": "hammer",
	"RM-HS-LEDGER": "book", "RM-HS-ALBUM": "book", "RM-HS-OLD-LETTERS": "book", "RM-HS-DIARY": "book",
	"RM-HS-LIBRARY-WINDOW": "book"}
const SAVE_PROBLEM := 13
const TREETOPS := 220.0
const ROOM_NAMES := {
	"RM-ROOM-HALL": 10,
	"RM-ROOM-CORRIDOR": 11,
	"RM-ROOM-BEDROOM": 12,
	"RM-ROOM-BATHROOM": 14,
	"RM-ROOM-KITCHEN": 15,
	"RM-ROOM-ARCHIVE": 17,
	"RM-ROOM-GARDEN": 18,
	"RM-ROOM-CONSERVATORY": 19,
}
## Where the story continues when the current step is a walk.
const STEP_HOTSPOTS := {"access": "RM-HS-005", "restore1": "RM-HS-002",
	"restore2": "RM-HS-003", "clue": "RM-HS-004"}
const HOTSPOT_ROOMS := {"RM-HS-005": "RM-ROOM-CORRIDOR", "RM-HS-002": "RM-ROOM-BEDROOM",
	"RM-HS-003": "RM-ROOM-CORRIDOR", "RM-HS-004": "RM-ROOM-BEDROOM"}
const LOOK_SIZE := 44.0
const FACES := {"RM-CHAR-ADA": "ada_round", "RM-CHAR-ROWAN": "rowan_round", "RM-CHAR-LUCAS": "lucas_round"}
## Evelyn is this close to a doorway when its leaf starts to move.
const DOOR_REACH := 64.0
## Evelyn gathers speed over a few steps and slows down before her stop.
const PACE_START := 0.4
const PACE_SECONDS := 0.35
const SLOW_DOWN_PX := 18.0
## How quickly the camera catches up with her, per second.
const CAMERA_FOLLOW := 5.0
## The view stands closer than the plan of the house and the player may change that.
const CLOSER := 1.24
const PINCH_MIN := 0.72
const PINCH_MAX := 1.55
const WHEEL_STEP := 1.1
## It looks a little ahead of a walk and leans in when she meets somebody.
const LOOK_AHEAD := 0.42
const LEAN_IN := 1.10
const LEAN_REACH := 70.0
## A flick lets the map glide on.
const GLIDE_STOP := 5.0
const LANDING_FADE := 0.25
## The floor line of the raised landing, in pixels of the door layer.
const LANDING_FRONT := 480.0
const DRAG_THRESHOLD := 10.0

var host
var camera: Camera2D
var background: Sprite2D
var _treetops: Sprite2D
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
var hud: Hud
var _walker: Walker
var _life: Life
var _pinch := 1.0
var _lean := 1.0
var _ahead := Vector2.ZERO
var _glide := Vector2.ZERO
var _touches := {}
var _hud_top: Control
var _hud_bottom: Control
var _door_art: Node2D
var _door_foreground: Node2D
var _doors: Node2D
var _looks: Node2D
var _beacon: Beacon
## Where Evelyn was sent by a tap on the floor.
var _mark: Beacon
var _people: Node2D
## Only during the dark hours.
var _storm: Node2D
## Lanterns in sight: x, y and radius.
var _lamps: Array[Vector3] = []
var _go_button: Button
## Legs still ahead on a walk through several rooms, then the last action.
var _legs: Array[Callable] = []
var _pan := Vector2.ZERO
var _pace := PACE_START
var _camera_ready := false
var _press := Vector2.INF
var _dragging := false
## A finger that went down on the picture and not on a button.
var _tap := Vector2.INF
var _steps := 0
var _middle := Vector2.ZERO
var _middle_room := ""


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
	_doors = Node2D.new()
	_doors.name = "Doors"
	add_child(_doors)
	for spec: Dictionary in Source.doors():
		var door := Doors.new()
		door.setup(spec)
		_doors.add_child(door)
	_beacon = Beacon.new()
	_beacon.name = "Beacon"
	add_child(_beacon)
	_mark = Beacon.new()
	_mark.name = "WalkMark"
	_mark.scale_down = 0.6
	add_child(_mark)
	_looks = Node2D.new()
	_looks.name = "Looks"
	_looks.z_index = 13
	add_child(_looks)
	_people = Node2D.new()
	_people.name = "People"
	add_child(_people)
	targets = Node2D.new()
	targets.z_index = 14 # Above the z 12 door foreground, which must not cover buttons.
	add_child(targets)
	_life = Life.new()
	_life.name = "Life"
	add_child(_life)
	_walker = Walker.new()
	_walker.name = "Evelyn"
	_walker.z_index = 8
	_walker.dress("evelyn")
	add_child(_walker)
	camera = Camera2D.new()
	add_child(camera)
	camera.make_current()
	get_viewport().size_changed.connect(_resize_camera)
	get_viewport().size_changed.connect(_fit_hud)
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
	# The approved actor keeps walking the route; the walker is what the player sees.
	host.navigation.actor.visible = false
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
	hud = Hud.new()
	hud.still = bool(prefs.accessibility.reducedMotion)
	ui_layer.add_child(hud)
	hud.build(insets)
	_hud_top = hud.top
	_hud_bottom = hud.bottom
	heading = hud.heading
	status = hud.status
	objective = hud.objective
	_go_button = hud.go_button
	resume_button = hud.resume_button
	pause_button = hud.pause_button
	cancel_button = hud.cancel_button
	settings_button = hud.settings_button
	menu_button = hud.menu_button
	hud.menu_pressed.connect(_request_menu)
	hud.settings_pressed.connect(_show_settings)
	hud.go_pressed.connect(_go_to_objective)
	hud.resume_pressed.connect(_resume_presentation)
	hud.find_pressed.connect(_open_find)
	hud.pause_pressed.connect(_toggle_pause)
	hud.cancel_pressed.connect(_cancel)
	_refresh_controls()
	settings = SettingsDialog.new()
	settings.setup(prefs, audio_runtime)
	settings.locale_selected.connect(func(_locale: String) -> void: _refresh_room())
	settings.visibility_changed.connect(func() -> void:
		_refresh_controls())
	ui_layer.add_child(settings)


func _fit_hud() -> void:
	if hud != null:
		hud.fit()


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
	if path == Walls.ORIGINAL.resource_path:
		texture = Walls.PAINTING
	background.texture = texture
	background.position = Vector2(float(bounds[0]), float(bounds[1]))
	background.scale = Vector2(float(bounds[2]), float(bounds[3])) / texture.get_size()
	_grow_treetops(texture)
	_zoom = clampf(float(visual.get("cameraZoom", 1.0)), 0.1, 4.0)
	if _life.get_child_count() == 0:
		_life.still = bool(prefs.accessibility.reducedMotion)
		_life.setup(background.position)
	if str(visual.get("artLayer", "")) in ["hc-cb-v3", "hc-cb-v4"]:
		# V4 preserves the same renderer/layer contract with owner-corrected door art.
		if not is_instance_valid(_door_art):
			var layer := Walls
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
	heading.text = _room_name(room)
	_refresh_ui_copy()
	_rebuild_targets()
	_resize_camera()
	return true


## The garden lies at the very top of the painting, under the card with the
## objective. The view may go up by the height of that card, and the strip it
## uncovers behind the card is the mirrored upper edge of the same painting.
func _grow_treetops(texture: Texture2D) -> void:
	if not is_instance_valid(_treetops):
		_treetops = Sprite2D.new()
		_treetops.name = "Treetops"
		_treetops.centered = false
		_treetops.flip_v = true
		_treetops.region_enabled = true
		_treetops.modulate = Color(0.45, 0.45, 0.5)
		_treetops.z_index = -10
		add_child(_treetops)
	_treetops.texture = texture
	_treetops.scale = background.scale
	_treetops.region_rect = Rect2(0.0, 0.0, texture.get_size().x, TREETOPS / background.scale.y)
	_treetops.position = background.position - Vector2(0.0, TREETOPS)


func _refresh_ui_copy() -> void:
	# Status survives room/locale refreshes; translate its existing meaning too.
	for index in [0, 7, 8, 9, SAVE_PROBLEM]:
		if status.text in [LABELS.ru[index], LABELS.be[index], LABELS.en[index]]:
			status.text = _copy(index)
			break
	for entry: Array in [[pause_button, 2 if _paused else 1], [cancel_button, 3], [settings_button, 4], [menu_button, 5]]:
		entry[0].tooltip_text = _copy(entry[1])
		entry[0].accessibility_name = _copy(entry[1])
	resume_button.text = _copy(6)
	_refresh_objective()


func _refresh_objective() -> void:
	_go_button.text = _copy(16)
	hud.show_task(Guidance.objective(host.current_activity(), str(prefs.locale)),
		load("res://assets/raven/ui/busts/%s.webp" % _task_giver()))
	_refresh_finds()
	var progress := Later.chapter_progress(host.state)
	hud.show_progress(int(progress.chapter), float(progress.done) / maxf(1.0, progress.total))
	_refresh_controls()


## What Evelyn has found lies on the right, always at hand.
func _refresh_finds() -> void:
	var kinds: Array[String] = []
	for item: Dictionary in Source.finds():
		if host.state.get("storyFlags", []).has(str(item.flagId)):
			kinds.append(str(item.opens))
	hud.show_finds(kinds, str(prefs.locale))


## Whoever waits at the next point of the story, or Evelyn on her own errands.
func _task_giver() -> String:
	var hotspot := str(host.current_activity().get("hotspot", ""))
	for person: Dictionary in Source.people():
		if hotspot in person.hotspots and Source.present_in(person, host.state):
			return str(FACES.get(str(person.characterId), "evelyn_round"))
	return "evelyn_round"


func _resize_camera() -> void:
	if camera == null:
		return
	var viewport_width := get_viewport_rect().size.x
	camera.zoom = Vector2.ONE * _zoom * CLOSER * _pinch * _lean * clampf(viewport_width / 390.0, 1.0, 1.1)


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
		if not Source.present_in(prop, host.state):
			continue
		# The conservatory has a painted roof; it opens only around Evelyn.
		if prop.get("inside", false) and str(prop.roomId) != _room_id:
			continue
		var searched: bool = host.state.get("recordedClues", []).has(str(prop.get("clueId", "")))
		var sprite := Sprite2D.new()
		sprite.name = str(prop.id)
		sprite.centered = false
		sprite.texture = Walls.sharp(str(prop.texture if prop.has("texture") else prop.openTexture if searched else prop.closedTexture))
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var area: Array = prop.worldRect
		sprite.position = Vector2(float(area[0]), float(area[1]))
		sprite.scale = Vector2(float(area[2]), float(area[3])) / sprite.texture.get_size()
		_props.add_child(sprite)


## The night is read from the saved scenes, like everything else on the map.
func _refresh_storm() -> void:
	_lamps.clear()
	var hours := Later.night(host.state)
	if is_instance_valid(_storm) and _storm.kind != hours:
		_storm.queue_free()
		_storm = null
	if hours.is_empty():
		return
	for item: Dictionary in Source.story_props() + Source.people():
		if item.has("light") and Source.present_in(item, host.state):
			var at := Vector2(float(item.position[0]), float(item.position[1]) - 30.0) if item.has("position") \
				else Rect2(float(item.worldRect[0]), float(item.worldRect[1]), float(item.worldRect[2]), float(item.worldRect[3])).get_center()
			_lamps.append(Vector3(at.x, at.y, float(item.light)))
	if not is_instance_valid(_storm):
		_storm = Storm.new()
		_storm.flashed.connect(audio_runtime.lightning)
		_storm.setup(background.position, background.texture.get_size() * background.scale, hours)
		# Over the people and the shut doors, under everything one can tap.
		_storm.z_index = 13
		add_child(_storm)
		move_child(_storm, _doors.get_index() + 1)


func _rebuild_targets() -> void:
	_refresh_props()
	_refresh_storm()
	for child in targets.get_children():
		child.queue_free()
	_beacon.still = prefs != null and bool(prefs.accessibility.reducedMotion)
	_beacon.show_at(Vector2.INF)
	if not _ready_for_input:
		return
	if not is_instance_valid(overlay):
		audio_runtime.enter_room(_room_id, Later.night(host.state))
	_rebuild_looks()
	_rebuild_people()
	_refresh_doors(false)
	var room_data: Dictionary = {}
	for candidate in host.source.get("contract", {}).get("rooms", []):
		if str(candidate.get("id", "")) == _room_id:
			room_data = candidate
			break
	for anchor in room_data.get("graph", {}).get("anchors", []):
		var hotspot_id := str(anchor.get("hotspotId", ""))
		var scene_step := Later.scene_at(hotspot_id)
		if not scene_step.is_empty():
			# Later scenes stay hidden until their turn, so they spoil nothing.
			# Only progress counts: Evelyn may still be walking in from a door.
			if Later.next_step(host.state) == scene_step:
				_world_button(anchor.get("position", []),
					str(HOTSPOT_NAMES[hotspot_id].get(str(prefs.locale), _copy(6))),
					Callable(self, "_request_runtime").bind(hotspot_id), true, hotspot_id)
			continue
		_add_story_button(anchor)
	for transition in host.source.get("contract", {}).get("transitions", []):
		if str(transition.get("sourceRoomId", "")) != _room_id:
			continue
		var approach := str(transition.get("approachAnchorId", ""))
		var door_id := str(transition.get("doorId", ""))
		var unlocked: bool = host.state.get("unlockedDoors", []).has(door_id)
		# A shut door with a story point or something to read needs no second button.
		if not unlocked and (door_id != "RM-DOOR-CORRIDOR-BEDROOM" or Bridge.story_available(host.state, "RM-HS-005")):
			continue
		var room_label := _room_name(str(transition.get("destinationRoomId", "")))
		for anchor in room_data.get("graph", {}).get("anchors", []):
			if str(anchor.get("id", "")) == approach:
				var transition_id := str(transition.get("id", ""))
				_door_button(anchor.get("position", []), room_label,
					Callable(self, "_request_door").bind(transition_id), unlocked)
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
			Callable(self, "_request_story").bind(story_id), allowed, story_id)


## The place of the story: a balloon with whoever or whatever waits there.
func _world_button(coords: Variant, caption: String, action: Callable, enabled: bool, hotspot: String = "") -> void:
	if not coords is Array or coords.size() != 2:
		return
	var floor_point := Vector2(float(coords[0]), float(coords[1]))
	var picture: Texture2D = UI.object_picture(_story_picture(hotspot))
	var tip := floor_point - Vector2(0.0, float(STORY_LIFT.get(hotspot, 0.0)))
	var in_person := false
	for person: Dictionary in Source.people():
		if hotspot in person.hotspots and str(person.roomId) == _room_id and Source.present_in(person, host.state):
			picture = load("res://assets/raven/ui/busts/%s.webp" % FACES.get(str(person.characterId), "evelyn_round"))
			tip = Vector2(float(person.position[0]), float(person.position[1]) - OVER_HEAD)
			in_person = true
			break
	if enabled:
		_beacon.show_at(floor_point)
	var button := Marks.story(caption, picture, enabled)
	button.set_meta("tip", tip)
	if in_person:
		button.set_meta("face", tip)
	button.set_meta("floor", floor_point)
	_add_target(button, action, enabled)


func _door_button(coords: Variant, caption: String, action: Callable, enabled: bool) -> void:
	if not coords is Array or coords.size() != 2:
		return
	var button := Marks.door(caption, enabled)
	button.set_meta("tip", Vector2(float(coords[0]), float(coords[1]) + DOOR_DROP + button.size.y))
	_add_target(button, action, enabled)


func _story_picture(hotspot: String) -> String:
	for step: Dictionary in Later.STEPS:
		if step.has("restoration") and str(step.hotspot) == hotspot:
			return "hammer"
	return str(STORY_PICTURES.get(hotspot, "lens"))


## A locked target must be disabled for touch, keyboard and accessibility too.
func _add_target(button: Button, action: Callable, enabled: bool) -> void:
	button.position = button.get_meta("tip") - Vector2(button.size.x * 0.5, button.size.y)
	button.disabled = not enabled
	button.pressed.connect(func() -> void: audio_runtime.play_effect("uiClick"))
	button.pressed.connect(action)
	targets.add_child(button)


## A room is wider than a portrait phone. Keep every target on screen: one that
## lies outside the view is pinned to the nearest edge between the two HUD panels,
## its arrow shows the way, and signs never cover each other.
func _layout_targets(delta: float) -> void:
	var to_world := get_viewport().get_canvas_transform().affine_inverse()
	var top_left: Vector2 = to_world * Vector2(8.0, _hud_top.get_global_rect().end.y + 6.0)
	var bottom_right: Vector2 = to_world * Vector2(get_viewport_rect().size.x - 8.0,
		_hud_bottom.get_global_rect().position.y - 6.0)
	# The world is drawn larger, so the signs are drawn smaller and keep their size.
	var size_on_map := minf(1.0, 1.0 / camera.zoom.x)
	var feet: Vector2 = _walker.position
	var body := Rect2(feet - Vector2(16, 76), Vector2(32, 78))
	var calm: bool = bool(prefs.accessibility.reducedMotion)
	var time := Time.get_ticks_msec() * 0.001
	var placed: Array[Rect2] = []
	if hud.shelf.visible and hud.shelf.get_child_count() > 0:
		placed.append(to_world * hud.shelf.get_global_rect())
	for button: Button in targets.get_children():
		if button.is_queued_for_deletion() or not button.has_meta("tip"):
			continue
		button.scale = Vector2.ONE * size_on_map
		var size := button.size * size_on_map
		var tip: Vector2 = button.get_meta("tip")
		# Over her head while she stands at the point herself.
		if button.has_meta("floor") and tip.distance_to(button.get_meta("floor")) < 60.0:
			var near: float = 1.0 - smoothstep(HEAD_REACH * 0.5, HEAD_REACH, feet.distance_to(button.get_meta("floor")))
			tip = tip.lerp(feet - Vector2(0.0, OVER_HEAD), near)
		var home := tip - Vector2(size.x * 0.5, size.y)
		var last := (bottom_right - size).max(top_left)
		var rect := Rect2(home.clamp(top_left, last), size)
		# Pressed down by the top panel, the balloon would cover the face it belongs to.
		if button.has_meta("face") and rect.end.y > button.get_meta("face").y + 6.0:
			var face: Vector2 = button.get_meta("face")
			var aside := (Marks.PIN_SIZE.x * 0.5) * size_on_map + FACE_HALF
			var way := -1.0 if feet.x > face.x else 1.0
			if face.x + way * aside - size.x * 0.5 < top_left.x or face.x + way * aside + size.x * 0.5 > bottom_right.x:
				way = -way
			if absf(rect.get_center().x - face.x) < aside:
				rect.position.x = face.x + way * aside - size.x * 0.5
		# Step away from taken space; go upwards if the bottom panel is close.
		var direction := -1.0 if rect.end.y + TARGET_GAP > last.y else 1.0
		for _attempt in placed.size():
			for other in placed:
				if rect.intersects(other):
					rect.position.y = other.position.y + (other.size.y + TARGET_GAP if direction > 0.0 else -rect.size.y - TARGET_GAP)
		placed.append(rect)
		button.position = rect.position
		var away := home + size * 0.5 - rect.get_center()
		Marks.point(button, away if away.length() > 12.0 else tip - Vector2(0, DOOR_DROP + size.y) - _room_middle())
		var picture := button.get_node("Body") as Control
		if button.has_meta("floor") and not calm:
			picture.position.y = -3.0 * absf(sin(time * 2.6))
		# A sign must not hide Evelyn while she passes behind it.
		var in_the_way: bool = _moving and rect.intersects(body)
		button.modulate.a = move_toward(button.modulate.a, 0.0 if in_the_way else 1.0, delta * 4.0)


## The middle of what one can do in this room; the arrows at its doors point away from it.
func _room_middle() -> Vector2:
	if _room_id != _middle_room:
		_middle_room = _room_id
		_middle = Vector2.ZERO
		for room: Dictionary in host.source.contract.rooms:
			if str(room.id) == _room_id:
				var anchors: Array = room.graph.anchors
				for anchor: Dictionary in anchors:
					_middle += Vector2(float(anchor.position[0]), float(anchor.position[1])) / anchors.size()
	return _middle


func _request_story(hotspot_id: String) -> void:
	_start(func() -> Dictionary: return host.request_story_hotspot(hotspot_id))


func _request_door(transition_id: String) -> void:
	_start(func() -> Dictionary: return host.request_transition(transition_id))


func _request_look(item: Dictionary) -> void:
	# The card opens only after Evelyn has reached the thing.
	# A stop is a place of the plan; "standAt" is any free floor beside the thing.
	_start(func() -> Dictionary:
		return host.request_floor(Vector2(float(item.standAt[0]), float(item.standAt[1]))) if item.has("standAt") \
			else host.request_stop(str(item.stopHotspotId)),
		[_show_look.bind(item)])


func _show_look(item: Dictionary) -> void:
	var locale := str(prefs.locale)
	_walker.attend(Rect2(float(item.worldRect[0]), float(item.worldRect[1]), float(item.worldRect[2]), float(item.worldRect[3])).get_center())
	if item.has("opens"):
		_take(item)
		return
	audio_runtime.play_effect("dossier")
	_open_notice([item.title.get(locale, item.title.ru), item.text.get(locale, item.text.ru)], ["close"])


## The thing leaves the room and stays with Evelyn. It is saved before the card opens.
func _take(item: Dictionary) -> void:
	var result: Dictionary = host.record_find(str(item.flagId))
	if not bool(result.get("ok", false)):
		_report_problem(str(result.get("error", "find-refused")))
		return
	_rebuild_targets()
	_refresh_finds()
	audio_runtime.play_effect("clue")
	var locale := str(prefs.locale)
	_open_notice([item.title.get(locale, item.title.ru), item.text.get(locale, item.text.ru)], ["try", "later"])
	notice.action_selected.connect(func(action: String) -> void:
		if action == "try":
			_open_find.call_deferred(str(item.opens)))


## A fortune-telling game lies over the map like any other card.
func _open_find(kind: String) -> void:
	if not _can_request():
		return
	_legs.clear()
	notice = Fortune.open(kind, prefs, audio_runtime)
	ui_layer.add_child(notice)
	notice.closed.connect(_close_notice.bind("close"))


## A tap while Evelyn walks changes the goal: she finishes the current step and
## turns. A tap during the few steps out of a doorway waits for its end.
func _start(request: Callable, then: Array[Callable] = []) -> void:
	if not _can_choose():
		return
	_legs = then
	if not _moving:
		_accept_request(request.call())
		return
	_legs = [_accept_request_from.bind(request)]
	_legs.append_array(then)
	if not host.leaving_doorway():
		host.cancel()


func _accept_request_from(request: Callable) -> void:
	_accept_request(request.call())


## A tap on the floor. Another open room is reached through its doors, a closed one
## is only named. Rooms may change under a running walk, so the way is chosen late.
func _walk_to(point: Vector2) -> void:
	if not _can_choose():
		return
	if _moving:
		_legs = [_walk_to.bind(point)]
		if not host.leaving_doorway():
			host.cancel()
		return
	var room := FreeFloor.room_at(point, _room_id)
	if room.is_empty():
		return
	var then: Array[Callable] = []
	if room != _room_id:
		for transition_id: String in _route_through_doors(_room_id, room):
			then.append(_accept_request_from.bind(func() -> Dictionary: return host.request_transition(transition_id)))
		if then.is_empty():
			_set_status(_copy(9))
			return
	then.append(_step_to.bind(point))
	_mark.still = bool(prefs.accessibility.reducedMotion)
	_mark.show_at(point if room != _room_id else Vector2.INF)
	_legs = then
	_next_leg()


func _step_to(point: Vector2) -> void:
	var result: Dictionary = host.request_floor(point)
	if str(result.get("status", "")) == "already-there":
		_mark.show_at(Vector2.INF)
		return
	_accept_request(result)
	_mark.show_at(result.get("goal", Vector2.INF))


## Lead Evelyn to the next story point through every open door on the way.
func _go_to_objective() -> void:
	if not _can_choose() or _moving:
		return
	var activity: Dictionary = host.current_activity()
	var step := str(activity.get("id", ""))
	var hotspot := str(activity.get("hotspot", STEP_HOTSPOTS.get(step, "")))
	var goal := "RM-ROOM-BEDROOM" if step == "travel-bedroom" else str(activity.get("room", HOTSPOT_ROOMS.get(hotspot, "")))
	if goal.is_empty():
		return
	var requests: Array[Callable] = []
	for transition_id: String in _route_through_doors(_room_id, goal):
		requests.append(func() -> Dictionary: return host.request_transition(transition_id))
	if not hotspot.is_empty():
		requests.append(func() -> Dictionary:
			return host.request_story_hotspot(hotspot) if Bridge.HOTSPOT_STEPS.has(hotspot) else host.request_runtime_hotspot(hotspot))
	if requests.is_empty():
		return
	var then: Array[Callable] = []
	for index in range(1, requests.size()):
		then.append(_accept_request_from.bind(requests[index]))
	_start(requests[0], then)


func _route_through_doors(from: String, goal: String) -> Array:
	var routes := {from: []}
	var queue := [from]
	while not queue.is_empty():
		var room: String = queue.pop_front()
		if room == goal:
			return routes[room]
		for transition: Dictionary in host.source.contract.transitions:
			var next := str(transition.destinationRoomId)
			if str(transition.sourceRoomId) == room and not routes.has(next) \
					and host.state.get("unlockedDoors", []).has(str(transition.doorId)):
				routes[next] = routes[room] + [str(transition.id)]
				queue.append(next)
	return []


## Continue a longer walk, or do what Evelyn came for.
func _next_leg() -> bool:
	if _legs.is_empty() or _moving or _exit_requested or is_instance_valid(overlay) or is_instance_valid(notice):
		return false
	var leg: Callable = _legs.pop_front()
	leg.call()
	return true


func _can_request() -> bool:
	return not _moving and _can_choose()


func _can_choose() -> bool:
	return _ready_for_input and not _dragging and not _paused and not _exit_requested \
		and not is_instance_valid(overlay) and not is_instance_valid(notice) and not settings.visible


func _accept_request(result: Dictionary) -> void:
	if not bool(result.get("ok", false)):
		_legs.clear()
		_report_problem(str(result.get("error", "rejected")))
		return
	_moving = true
	_pan = Vector2.ZERO
	_glide = Vector2.ZERO
	_refresh_controls()
	_set_status(_copy(0))


func _process(delta: float) -> void:
	if not _ready_for_input or host.navigation == null:
		return
	if _moving and not _paused:
		var result: Dictionary = host.walk(delta * _walking_pace(delta))
		if not bool(result.get("ok", false)):
			_moving = false
			_legs.clear()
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
					_legs.clear()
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
					if is_instance_valid(overlay):
						_legs.clear()
					_next_leg()
		_refresh_controls()
	if not _moving:
		_pace = PACE_START
		if _legs.is_empty() and _mark.visible:
			_mark.show_at(Vector2.INF)
	if is_instance_valid(host.navigation.actor):
		_walker.still = bool(prefs.accessibility.reducedMotion)
		_walker.follow(host.navigation.actor.position, _moving and not _paused, delta)
		_hear_steps()
		_follow(delta)
		_cover_with_landing(delta)
		for figure in _people.get_children():
			figure.stand_with(_walker.position, delta, bool(prefs.accessibility.reducedMotion))
		if is_instance_valid(_storm):
			_storm.light(_walker.position, _lamps, delta, bool(prefs.accessibility.reducedMotion))
		_layout_targets(delta)
		_layout_looks()
		_refresh_doors(true)
	# A wide window shows the dimmed house on both sides of a scene or a level.
	var covered := is_instance_valid(overlay)
	for item in [_hud_top, _hud_bottom, targets, _looks, _people, _walker, _life]:
		if item.visible == covered:
			item.visible = not covered
	if covered:
		var active_step: Variant = overlay.get("step")
		if active_step is Dictionary:
			match str(active_step.get("kind", "")):
				"vn", "vn_production", "match3":
					pass
				_:
					_close_presentation(false)
					_show_notice(str(Later.CHAPTER_CARDS.get(str(active_step.get("id", "")), "")))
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
	var is_chapter: bool = id in Later.CHAPTER_CARDS.values()
	audio_runtime.notice(id, is_chapter)
	if id == Later.CHAPTER_CARDS["after-credits"]:
		audio_runtime.set_scene("ending")
	_open_notice(copy, ["stay", "menu"] if is_chapter else ["continue"])


func _open_notice(copy: Array, actions: Array) -> void:
	if is_instance_valid(notice) or not _ready_for_input:
		return
	notice = Notice.new()
	notice.name = "RavenMapNotice"
	ui_layer.add_child(notice)
	notice.setup(copy[0], copy[1], actions.map(func(action: String) -> Array:
		return [action, Guidance.action(action, str(prefs.locale))]))
	notice.pop(bool(prefs.accessibility.reducedMotion))
	notice.action_selected.connect(_close_notice)


func _close_notice(action: String) -> void:
	if not is_instance_valid(notice):
		return
	notice.queue_free()
	notice = null
	audio_runtime.enter_room(_room_id, Later.night(host.state))
	if action == "menu":
		_request_menu()
	elif action == "continue" and Later.CHAPTER_CARDS.has(Later.next_step(host.state).get("id", "")):
		# The last thing in the chapter was a piece of work, not a scene.
		_show_notice(Later.CHAPTER_CARDS[Later.next_step(host.state).id])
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
	_legs.clear()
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
	hud.show_paused(_paused)
	pause_button.tooltip_text = _copy(2) if _paused else _copy(1)


func _show_settings() -> void:
	if _ready_for_input and not is_instance_valid(overlay):
		# Do not allow a physical segment to progress under a settings modal.
		if _moving and not _paused:
			_toggle_pause()
		settings.popup_centered(Vector2i(mini(340, int(get_viewport_rect().size.x) - 40),
			mini(600, int(get_viewport_rect().size.y) - 90)))


## Android Back: a scene over the map answers first. A card stays until the
## player presses its button, because the button may open the next scene.
func go_back() -> bool:
	if is_instance_valid(overlay) and overlay.has_method("go_back"):
		return overlay.go_back()
	if not is_instance_valid(notice):
		_request_menu()
	elif notice.has_method("go_back"):
		return notice.go_back()
	return true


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
	_hud_top.show()
	# An empty task card would only look broken; the words above say what to do.
	_hud_bottom.visible = not _room_id.is_empty()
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
	var can_go := false
	if host != null and _ready_for_input:
		can_go = not _moving and str(host.current_activity().get("kind", "")) not in ["vn", "vn_production", "match3", "done"]
	hud.show_walking(_moving, can_go)


func _request_runtime(hotspot_id: String) -> void:
	_start(func() -> Dictionary: return host.request_runtime_hotspot(hotspot_id))


## A leaf opens while Evelyn walks past or through its doorway and then shuts.
func _refresh_doors(animate: bool) -> void:
	var feet: Vector2 = host.navigation.actor.position
	var unlocked: Array = host.state.get("unlockedDoors", [])
	for door in _doors.get_children():
		var near: bool = _moving and unlocked.has(door.door_id()) and feet.distance_to(door.center()) < DOOR_REACH
		if door.set_open(near, animate) and animate:
			audio_runtime.play_effect("door")


## Whoever waits for Evelyn in this room. The portrait is a button as well.
func _rebuild_people() -> void:
	for child in _people.get_children():
		_people.remove_child(child)
		child.queue_free()
	for person: Dictionary in Source.people():
		if str(person.roomId) != _room_id or not Source.present_in(person, host.state):
			continue
		var figure := People.new()
		figure.setup(person)
		figure.chosen.connect(func() -> void:
			var hotspot := str(host.current_activity().get("hotspot", ""))
			if hotspot in person.hotspots and not Later.scene_at(hotspot).is_empty():
				_request_runtime(hotspot))
		_people.add_child(figure)


## Things to look at: the picture itself is the button, with a small lens on it.
func _rebuild_looks() -> void:
	for child in _looks.get_children():
		_looks.remove_child(child)
		child.queue_free()
	for item: Dictionary in Source.inspections() + Source.finds():
		if str(item.roomId) != _room_id or not Source.present_in(item, host.state):
			continue
		# The bathroom door leads the story on while its step is active.
		if str(item.id) == "LOOK-BATHROOM-DOOR" and Bridge.story_available(host.state, "RM-HS-003"):
			continue
		var area := Rect2(float(item.worldRect[0]), float(item.worldRect[1]), float(item.worldRect[2]), float(item.worldRect[3]))
		var size := area.size.max(Vector2(LOOK_SIZE, LOOK_SIZE))
		var button := Button.new()
		button.name = str(item.id)
		button.position = area.get_center() - size * 0.5
		button.size = size
		button.tooltip_text = str(item.title.get(str(prefs.locale), item.title.ru))
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		for state in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state, _look_style(state))
		button.pressed.connect(_request_look.bind(item))
		var glint := Glint.new()
		glint.name = "Glint"
		glint.still = bool(prefs.accessibility.reducedMotion)
		glint.size = Vector2(34, 34)
		glint.position = (size - glint.size) * 0.5
		if item.has("opens"):
			# A small thing to take must be seen itself, so the glint sits on its edge.
			glint.position += Vector2(11, -11)
		button.add_child(glint)
		_looks.add_child(button)


func _look_style(state: String) -> StyleBox:
	if state == "normal":
		return StyleBoxEmpty.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.93, 0.68, 0.12 if state != "pressed" else 0.34)
	style.set_corner_radius_all(16)
	style.shadow_color = Color(1.0, 0.86, 0.5, 0.18 if state != "pressed" else 0.4)
	style.shadow_size = 6
	return style


## A named button must stay tappable where it lies over a thing to look at.
func _layout_looks() -> void:
	var taken: Array[Rect2] = []
	for button in targets.get_children():
		if not button.is_queued_for_deletion():
			taken.append(Rect2(button.position, button.size * button.scale))
	for look in _looks.get_children():
		var lens := Rect2(look.position + look.size * 0.5 - Vector2(13, 13), Vector2(26, 26))
		look.visible = not taken.any(func(rect: Rect2) -> bool: return rect.intersects(lens))


## The view follows Evelyn. While she stands, a drag looks around the house.
func _walking_pace(delta: float) -> float:
	_pace = move_toward(_pace, 1.0, delta * (1.0 - PACE_START) / PACE_SECONDS)
	if _legs.is_empty():
		return minf(_pace, lerpf(PACE_START, 1.0, clampf(host.navigation.route_left() / SLOW_DOWN_PX, 0.0, 1.0)))
	return _pace


## Evelyn walks under the landing on her way to the corridor. In front of it she
## must be whole, and she never stops unseen behind it. The painting
## below shows the same wall, so nothing but Evelyn changes when the layer fades.
func _cover_with_landing(delta: float) -> void:
	if not is_instance_valid(_door_foreground):
		return
	var feet: float = host.navigation.actor.position.y - _door_foreground.position.y
	_door_foreground.modulate.a = move_toward(_door_foreground.modulate.a,
		0.0 if feet > LANDING_FRONT or not _moving else 1.0, delta / LANDING_FADE)


## A step sounds when the drawn foot meets the floor, twice in a walk cycle.
func _hear_steps() -> void:
	var steps := floori(_walker.phase() * 2.0) if _walker.is_walking() else _steps
	if steps != _steps and _moving and not _paused:
		audio_runtime.step()
	_steps = steps


## The view glides after Evelyn. A hand on the map moves it at once.
func _follow(delta: float) -> void:
	camera.limit_top = int(background.position.y - minf(_hud_top.get_global_rect().end.y / camera.zoom.y, TREETOPS))
	camera.limit_bottom = int(background.position.y + background.texture.get_size().y * background.scale.y)
	var calm := bool(prefs.accessibility.reducedMotion)
	_lean_in(delta, calm)
	if not _dragging and _glide.length() > GLIDE_STOP and not _moving and not calm:
		_pan -= _glide * delta
		_glide *= exp(-4.2 * delta)
	_ahead = _ahead.lerp(_walker.velocity * LOOK_AHEAD if _moving and not calm else Vector2.ZERO, 1.0 - exp(-2.2 * delta))
	var goal := _camera_focus()
	if _dragging or not _camera_ready or calm:
		camera.position = goal
	else:
		camera.position = camera.position.lerp(goal, 1.0 - exp(-CAMERA_FOLLOW * delta))
	_camera_ready = true


## The view comes a little closer when she stands with somebody.
func _lean_in(delta: float, calm: bool) -> void:
	var wanted := 1.0
	if not _moving and _pan == Vector2.ZERO and not calm:
		for person: Node2D in _people.get_children():
			if person.position.distance_to(_walker.position) < LEAN_REACH:
				wanted = LEAN_IN
	var next := lerpf(_lean, wanted, 1.0 - exp(-3.0 * delta))
	if absf(next - _lean) > 0.0002:
		_lean = next
		_resize_camera()


func _camera_focus() -> Vector2:
	# The middle of the free part of the screen, between the two panels.
	var screen := get_viewport_rect().size
	var free := (_hud_top.get_global_rect().end.y + _hud_bottom.get_global_rect().position.y) * 0.5
	var feet: Vector2 = _walker.position + _ahead + Vector2(0.0, (screen.y * 0.5 - free) / camera.zoom.y - 30.0)
	var half := screen / camera.zoom * 0.5
	var low := Vector2(camera.limit_left, camera.limit_top) + half
	var high := (Vector2(camera.limit_right, camera.limit_bottom) - half).max(low)
	if _pan == Vector2.ZERO:
		return feet.clamp(low, high)
	# Without this the hand would first have to undo a drag beyond the edge.
	_pan = (feet + _pan).clamp(low, high) - feet.clamp(low, high)
	return feet.clamp(low, high) + _pan


func _zoom_by(amount: float) -> void:
	_pinch = clampf(_pinch * amount, PINCH_MIN, PINCH_MAX)
	_resize_camera()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		if _touches.size() == 2 and _can_choose_while_dragging():
			var points: Array = _touches.values()
			var before: float = points[0].distance_to(points[1])
			_touches[event.index] = event.position
			points = _touches.values()
			if before > 20.0:
				_dragging = true
				_zoom_by(points[0].distance_to(points[1]) / before)
		_touches[event.index] = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if _can_choose_while_dragging():
			_zoom_by(WHEEL_STEP if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / WHEEL_STEP)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.position if _on_map(event.position) and _can_request() else Vector2.INF
			_glide = Vector2.ZERO
		else:
			_press = Vector2.INF
			# The button under the hand sees this release after us. It must still
			# find the drag active, or the drag would end with a tap on it.
			set_deferred("_dragging", false)
	elif event is InputEventMouseMotion and _press != Vector2.INF:
		if not _dragging and event.position.distance_to(_press) > DRAG_THRESHOLD:
			_dragging = true
		if _dragging and _touches.size() < 2:
			_pan -= event.relative / camera.zoom
			_glide = _glide.lerp((event.velocity if event.velocity != Vector2.ZERO else Vector2.ZERO) / camera.zoom, 0.5)


## Buttons take their own taps first; what is left was meant for the house itself.
func _unhandled_input(event: InputEvent) -> void:
	if event is not InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		_tap = event.position if _on_map(event.position) else Vector2.INF
		return
	var tapped: bool = _tap != Vector2.INF and event.position.distance_to(_tap) <= DRAG_THRESHOLD and _touches.size() < 2
	_tap = Vector2.INF
	if tapped and not _dragging:
		_walk_to(get_canvas_transform().affine_inverse() * event.position)


func _on_map(at: Vector2) -> bool:
	return at.y > _hud_top.get_global_rect().end.y and at.y < _hud_bottom.get_global_rect().position.y


func _can_choose_while_dragging() -> bool:
	return _ready_for_input and not is_instance_valid(overlay) and not is_instance_valid(notice) and not settings.visible
