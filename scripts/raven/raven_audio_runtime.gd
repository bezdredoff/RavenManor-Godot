extends Node
## Everything the player hears. Screens say where Evelyn is and what happened;
## data/raven/raven_soundscape.json says how that sounds. Nothing is saved here.
## The haptics, focus and autoplay rules come from UPDS scripts/ui/menu_audio.gd.
const Preferences = preload("res://scripts/raven/raven_production_localization.gd")
const Layer = preload("res://scripts/raven/raven_audio_layer.gd")
const SOUNDSCAPE = preload("res://data/raven/raven_soundscape.json")
const VOICES := 8
## A button may name another cue than the common click in this metadata.
const BUTTON_CUE := "raven_cue"
## A chain of cascades climbs this scale, in semitones.
const CHAIN_STEPS := [0, 2, 4, 5, 7, 9, 12]
## The default 32% of the music slider must still be heard from a phone.
const MUSIC_GAIN := 1.4
## Air is quieter behind the board, so that the feedback stays clear.
const AIR_BEHIND_BOARD := 0.6
const THUNDER_PAUSE := Vector2(16.0, 30.0)
const STORM_AIR := ["air_storm", "air_downpour"]

var preferences: Variant = Preferences.new()
var music := Layer.new()
var air := Layer.new()
## The voice that started last.
var effects: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _activated := false
var _focused := true
var _haptic_generation := 0
var _scene := ""
var _step_cue := "stepWood"
var _line := ""
var _chain := 0
var _cue_frame := -1
var _streams := {}
var _until_thunder := 6.0
var _since_thunder := 0.0
var haptics_supported: bool:
	get:
		if OS.has_feature("web"):
			return bool(JavaScriptBridge.eval("typeof navigator.vibrate === 'function'"))
		return OS.get_name() in ["Android", "iOS"]


func _ready() -> void:
	music.name = "RavenMusic"
	air.name = "RavenAir"
	add_child(music)
	add_child(air)
	for index in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "RavenEffects%d" % index
		add_child(voice)
		_voices.append(voice)
	effects = _voices[0]
	preferences.audio_changed.connect(_apply_settings)
	get_tree().node_added.connect(_on_node_added)
	set_scene("menu")
	_apply_settings()


func _input(event: InputEvent) -> void:
	if not _activated and event.is_pressed() and (event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch):
		activate()


func activate() -> void:
	_activated = true
	_apply_settings()


## A whole screen: "menu", "vn", "match" or "ending".
func set_scene(scene: String) -> void:
	if scene == _scene or not SOUNDSCAPE.data.themes.has(scene):
		return
	_scene = scene
	var theme: Dictionary = SOUNDSCAPE.data.themes[scene]
	music.change(str(theme.music))
	if theme.has("air"):
		air.change(str(theme.air))
	_apply_settings()


## A story scene, by its RM-BEAT id.
func enter_scene(beat_id: String) -> void:
	var place: Dictionary = SOUNDSCAPE.data.scenes.get(beat_id, {})
	if not place.is_empty():
		_enter(place.music, place.air)


## A room of the manor map; `hours` is the night the story has there, or empty.
func enter_room(room_id: String, hours: String = "") -> void:
	var place: Dictionary = SOUNDSCAPE.data.rooms.get(room_id, {})
	if place.is_empty():
		return
	_step_cue = place.step
	var night: Dictionary = SOUNDSCAPE.data.hours.get(hours, {})
	if night.is_empty():
		_enter(place.music, place.air)
	else:
		_enter(night.music, night.outside if room_id in SOUNDSCAPE.data.outside else night.air)


## A level keeps the air of the room it was opened in.
func enter_level(from_map: bool) -> void:
	set_scene("match")
	if not from_map:
		air.change("")


func _enter(theme: String, surroundings: String) -> void:
	_scene = "vn"
	music.change(theme)
	air.change(surroundings)
	_apply_settings()


## The sound of a stage direction, once when its line appears.
func say_line(line_id: String) -> void:
	if line_id == _line:
		return
	_line = line_id
	if SOUNDSCAPE.data.lines.has(line_id):
		play_effect(SOUNDSCAPE.data.lines[line_id])


func notice(id: String, is_chapter: bool) -> void:
	play_effect("chapter" if is_chapter else str(SOUNDSCAPE.data.notices.get(id, "done")))


func step() -> void:
	play_effect(_step_cue)


## Light first, then thunder. Most flashes are too far away to be heard.
func lightning() -> void:
	if _since_thunder > THUNDER_PAUSE.x:
		_until_thunder = randf_range(1.2, 2.4)


func preview_music() -> void:
	activate()
	music.restart()


func preview_effects() -> void:
	activate()
	play_effect("match")


func play_effect(cue: String = "uiClick") -> void:
	if not SOUNDSCAPE.data.cues.has(cue) or not _focused or not _activated:
		return
	_cue_frame = Engine.get_process_frames()
	_pulse(cue)
	var settings: Dictionary = preferences.audio
	if settings.muted or settings.effectsVolume <= 0:
		return
	if cue == "cascade":
		_chain += 1
	elif cue == "match" or cue == "swap":
		_chain = 0
	var files: Array = SOUNDSCAPE.data.cues[cue].files
	effects = _free_voice()
	effects.stream = _stream(files.pick_random())
	effects.pitch_scale = pow(2.0, CHAIN_STEPS[mini(_chain - 1, CHAIN_STEPS.size() - 1)] / 12.0) if cue == "cascade" else 1.0
	effects.volume_db = linear_to_db(float(settings.effectsVolume))
	effects.play()


func _free_voice() -> AudioStreamPlayer:
	for voice in _voices:
		if not voice.playing:
			return voice
	# All are busy: the one that has played longest is closest to silence.
	var oldest := _voices[0]
	for voice in _voices:
		if voice.get_playback_position() > oldest.get_playback_position():
			oldest = voice
	return oldest


func _stream(file: String) -> AudioStream:
	if not _streams.has(file):
		_streams[file] = load(Layer.FOLDER % file)
	return _streams[file]


## Every button answers. One that already caused a sound of its own does not
## click as well.
func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(_on_button_pressed.bind(node)):
		node.pressed.connect(_on_button_pressed.bind(node))


func _on_button_pressed(button: BaseButton) -> void:
	_click.call_deferred(str(button.get_meta(BUTTON_CUE, "uiClick")))


func _click(cue: String) -> void:
	if _cue_frame != Engine.get_process_frames():
		play_effect(cue)


func _process(delta: float) -> void:
	if not _is_audible() or not air.track in STORM_AIR:
		return
	_since_thunder += delta
	_until_thunder -= delta
	if _until_thunder <= 0.0:
		_since_thunder = 0.0
		_until_thunder = randf_range(THUNDER_PAUSE.x, THUNDER_PAUSE.y)
		play_effect("thunderFar")


func _is_audible() -> bool:
	return _activated and _focused and not preferences.audio.muted


func _pulse(cue: String) -> void:
	var pattern: Array = SOUNDSCAPE.data.cues[cue].get("haptic", [])
	# Thunder or a step must not cut off the answer to a move.
	if pattern.is_empty() or not preferences.audio.hapticsEnabled or not haptics_supported or not _focused:
		return
	_haptic_generation += 1
	var generation := _haptic_generation
	if OS.has_feature("web"):
		# Submit the complete pattern atomically; browser policy may reject it.
		JavaScriptBridge.eval("try { navigator.vibrate(%s); } catch (_) {}" % JSON.stringify(pattern))
		return
	var tree := get_tree()
	for index in pattern.size():
		if generation != _haptic_generation or not preferences.audio.hapticsEnabled or not _focused:
			return
		if index % 2 == 0:
			Input.vibrate_handheld(int(pattern[index]))
		if index + 1 < pattern.size():
			await tree.create_timer(float(pattern[index]) / 1000.0).timeout


func _apply_settings() -> void:
	if not is_inside_tree():
		return
	var settings: Dictionary = preferences.audio
	if not settings.hapticsEnabled or not _focused:
		_haptic_generation += 1
		if haptics_supported:
			if OS.has_feature("web"):
				JavaScriptBridge.eval("try { navigator.vibrate(0); } catch (_) {}")
			else:
				Input.vibrate_handheld(0)
	music.set_level(float(settings.musicVolume) * MUSIC_GAIN, _is_audible())
	air.set_level(float(settings.effectsVolume) * (AIR_BEHIND_BOARD if _scene == "match" else 1.0), _is_audible())
	if settings.muted or not _focused or settings.effectsVolume <= 0:
		for voice in _voices:
			voice.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused = false
		_apply_settings()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused = true
		_apply_settings()
