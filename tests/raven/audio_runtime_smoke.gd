extends SceneTree
## Music, air and effects follow the place, the settings and the focus, and
## raven_soundscape.json names only sounds, rooms, scenes and lines that exist.

const Preferences = preload("res://scripts/raven/raven_production_localization.gd")
const Runtime = preload("res://scripts/raven/raven_audio_runtime.gd")
const Layer = preload("res://scripts/raven/raven_audio_layer.gd")
const Settings = preload("res://scripts/raven/raven_settings_dialog.gd")
const Dialogue = preload("res://data/raven/production/season1_dialogue_catalog.json")
const Later = preload("res://scripts/raven/raven_later_chapters.gd")
const Guidance = preload("res://scripts/raven/raven_map_guidance.gd")
const PlayerMap = preload("res://scripts/raven/raven_player_map.gd")
const Storm = preload("res://scripts/raven/raven_map_storm.gd")

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_soundscape()
	var path := "user://raven_audio_runtime_%d.cfg" % Time.get_ticks_usec()
	var preferences := Preferences.new(path)
	var runtime := Runtime.new()
	runtime.preferences = preferences
	root.add_child(runtime)
	await process_frame
	assert(not runtime.music.playing and not runtime.air.playing, "Sound waits for the first user gesture")
	runtime.play_effect("match")
	assert(not runtime.effects.playing)
	runtime.activate()
	assert(runtime.music.playing and runtime.music.track == "music_menu", "User activation should start menu music")
	assert((runtime.music.stream as AudioStreamOggVorbis).loop)
	assert(is_equal_approx(db_to_linear(runtime.music.volume_db), 0.32 * Runtime.MUSIC_GAIN))
	preferences.update_audio({"musicVolume": 0.61, "effectsVolume": 0.27})
	assert(is_equal_approx(db_to_linear(runtime.music.volume_db), 0.61 * Runtime.MUSIC_GAIN))
	runtime.preview_effects()
	assert(runtime.effects.playing and is_equal_approx(db_to_linear(runtime.effects.volume_db), 0.27))
	await _check_settings(preferences, runtime)

	preferences.update_audio({"muted": true})
	assert(not runtime.music.playing and not runtime.air.playing and not runtime.effects.playing)
	runtime.preview_music()
	runtime.preview_effects()
	assert(not runtime.music.playing and not runtime.effects.playing, "Preview must respect mute")
	preferences.update_audio({"muted": false})
	assert(runtime.music.playing and runtime.air.playing, "Unmute should resume the active scene theme")
	preferences.update_audio({"effectsVolume": 0.0})
	runtime.preview_effects()
	assert(not runtime.effects.playing and not runtime.air.playing, "Zero effect volume must silence effects and air")
	preferences.update_audio({"musicVolume": 0.0})
	assert(not runtime.music.playing, "Zero music volume must stop the theme")
	preferences.update_audio({"musicVolume": 0.4, "effectsVolume": 0.8})
	assert(runtime.music.playing)
	runtime._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(not runtime.music.playing and not runtime.air.playing and not runtime.effects.playing, "Focus loss must stop playback")
	runtime._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert(runtime.music.playing, "Focus regain should resume the active theme")
	runtime.set_scene("unknown")
	assert(runtime._scene == "menu", "Unknown music route must be ignored")
	runtime.play_effect("not-a-cue") # Invalid cue fails closed.

	await _check_places(runtime)
	await _check_cues(runtime)
	assert(preferences.set_locale("be") == OK)
	var restored := Preferences.new(path)
	assert(restored.audio == preferences.audio and restored.locale == "be")
	assert(restored.accessibility == preferences.accessibility)
	runtime.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Raven soundscape, audio runtime, preference gating and focus smoke passed")
	quit()


func _check_soundscape() -> void:
	var data: Dictionary = Runtime.SOUNDSCAPE.data
	var used := {}
	for group in ["themes", "rooms", "hours", "scenes"]:
		for place: Dictionary in data[group].values():
			for key in ["music", "air", "outside"]:
				if not str(place.get(key, "")).is_empty():
					used[place[key]] = true
			if place.has("step"):
				assert(data.cues.has(place.step))
	for cue: Dictionary in data.cues.values():
		for file: String in cue.files:
			used[file] = true
	for file: String in used:
		var stream := load(Layer.FOLDER % file) as AudioStreamOggVorbis
		assert(stream != null and stream.get_length() > 0.04, "Missing sound: " + file)
	for file in ResourceLoader.list_directory("res://assets/raven/audio"):
		if file.ends_with(".ogg"):
			assert(used.has(file.get_basename()), "Nobody plays " + file)
	for scene: Dictionary in Dialogue.data.scenes:
		assert(data.scenes.has(scene.sceneId), "No sound for the scene " + str(scene.sceneId))
	var lines: Array = Dialogue.data.entries.map(func(entry: Dictionary) -> String: return entry.id)
	for line: String in data.lines:
		assert(line in lines and data.cues.has(data.lines[line]), "Bad line cue: " + line)
	for room: String in PlayerMap.ROOM_NAMES:
		assert(data.rooms.has(room) or room == "RM-ROOM-BATHROOM", "No sound for the room " + room)
	for hours: Dictionary in Later.NIGHTS:
		assert(data.hours.has(hours.kind))
	for id: String in data.notices:
		assert(data.cues.has(data.notices[id]) and not Guidance.notice(id, "ru").is_empty(), "Bad notice: " + id)


func _check_settings(preferences: RefCounted, runtime: Node) -> void:
	var settings := Settings.new()
	settings.setup(preferences, runtime)
	root.add_child(settings)
	await process_frame
	settings.popup_centered(Vector2i(280, 450))
	await process_frame
	assert(settings.haptics_capability.text == ("Haptics available" if runtime.haptics_supported else "Устройство не поддерживает вибрацию"), "Capability copy must follow the runtime device probe")
	(settings.find_child("RavenPreviewMusic", true, false) as Button).pressed.emit()
	assert(runtime.music.playing, "Music preview should use the shared music player")
	(settings.find_child("RavenPreviewEffects", true, false) as Button).pressed.emit()
	assert(runtime.effects.playing, "Effects preview should use the shared effects player")
	settings.hide()
	settings.queue_free()


func _check_places(runtime: Node) -> void:
	runtime.enter_room("RM-ROOM-HALL")
	assert(runtime.music.track == "music_house" and runtime.air.track == "air_house")
	await create_timer(0.4).timeout
	assert(runtime.music._back.playing and runtime.music._front.playing, "One theme fades into the other")
	runtime.enter_room("RM-ROOM-CORRIDOR")
	assert(runtime.music._front.get_playback_position() > 0.2, "The next room with the same music goes on playing it")
	runtime.enter_room("RM-ROOM-HALL", "storm")
	assert(runtime.music.track == "music_storm" and runtime.air.track == "air_storm")
	runtime.enter_room("RM-ROOM-GARDEN", "storm")
	assert(runtime.air.track == "air_downpour")
	runtime.enter_level(true)
	assert(runtime.music.track == "music_match" and runtime.air.track == "air_downpour", "The storm goes on behind the board")
	runtime.enter_scene("RM-BEAT-05-03")
	assert(runtime.music.track == "music_memory" and runtime.air.track == "air_rain")
	runtime.enter_scene("RM-BEAT-00-01")
	assert(not runtime.air.playing, "The apartment is silent")
	await create_timer(1.8).timeout
	assert(not runtime.music._back.playing)

	var storm := Storm.new()
	storm.setup(Vector2.ZERO, Vector2(100, 100))
	root.add_child(storm)
	var flashes := [0]
	storm.flashed.connect(func() -> void: flashes[0] += 1)
	for _tick in 460:
		storm.light(Vector2.ZERO, [], 0.05, false)
	assert(flashes[0] == 2, "Every flash is announced once")
	storm.queue_free()
	runtime.enter_room("RM-ROOM-HALL", "storm")
	runtime._since_thunder = 20.0
	runtime.lightning()
	assert(runtime._until_thunder < 2.5)
	runtime._process(2.5)
	assert(runtime.effects.stream.resource_path.contains("thunder_far"), "Thunder follows the light")


func _check_cues(runtime: Node) -> void:
	runtime.play_effect("match")
	var first: AudioStreamPlayer = runtime.effects
	runtime.play_effect("cascade")
	runtime.play_effect("cascade")
	assert(runtime.effects != first and first.playing, "A new sound does not cut off the last one")
	assert(runtime.effects.pitch_scale > 1.1, "A chain climbs")
	runtime.play_effect("match")
	runtime.play_effect("cascade")
	assert(is_equal_approx(runtime.effects.pitch_scale, 1.0))
	for _index in 20:
		runtime.play_effect("special")
	runtime.say_line("RM-BEAT-05-01-L002")
	var glass: AudioStreamPlayer = runtime.effects
	assert(glass.stream.resource_path.contains("glass"))
	runtime.play_effect("uiClick")
	runtime.say_line("RM-BEAT-05-01-L002")
	assert(not runtime.effects.stream.resource_path.contains("glass"), "A redrawn line stays quiet")

	await process_frame
	var button := Button.new()
	root.add_child(button)
	root.remove_child(button)
	root.add_child(button)
	assert(button.pressed.get_connections().filter(func(link: Dictionary) -> bool: return link.callable.get_object() == runtime).size() == 1)
	runtime.play_effect("hint")
	await process_frame
	button.pressed.emit()
	await process_frame
	assert(runtime.effects.stream.resource_path.contains("ui_click"), "Every button answers")
	button.pressed.connect(func() -> void: runtime.play_effect("hint"))
	button.pressed.emit()
	await process_frame
	assert(runtime.effects.stream.resource_path.contains("hint"), "A button with its own sound does not click")
	button.queue_free()
