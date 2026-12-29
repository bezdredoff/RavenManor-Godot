extends Node
## One continuous layer of sound, music or air. A new track fades in while the
## old one fades out, and a track heard before goes on from where it was left.
const FOLDER := "res://assets/raven/audio/%s.ogg"
const SILENT_DB := -80.0

var track := ""
var fade_seconds := 1.6
var playing: bool:
	get:
		return _front.playing
var stream: AudioStream:
	get:
		return _front.stream
var volume_db: float:
	get:
		return _front.volume_db
var _front := AudioStreamPlayer.new()
var _back := AudioStreamPlayer.new()
var _share := 1.0
var _level := 0.0
var _audible := false
var _left_at := {}


func _ready() -> void:
	for player: AudioStreamPlayer in [_front, _back]:
		# On the Web a sample is unpacked whole before it starts: a long track would
		# stop the game for a moment and has a gap where it repeats.
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(player)
	set_process(false)


func change(next: String) -> void:
	if next == track:
		return
	_remember()
	track = next
	_back.stop()
	var leaving := _front
	_front = _back
	_back = leaving
	_front.stream = _load(next)
	_share = 0.0 if _back.playing else 1.0
	_start()
	_apply()
	set_process(true)


## `level` is linear. An inaudible layer stops and later resumes its place.
func set_level(level: float, audible: bool) -> void:
	_level = level
	_audible = audible and level > 0.0
	if _audible:
		_start()
	else:
		_remember()
		_front.stop()
		_back.stop()
	_apply()


func restart() -> void:
	if _front.playing:
		_front.play(0.0)


func _load(name_of_track: String) -> AudioStream:
	if name_of_track.is_empty():
		return null
	var loaded := load(FOLDER % name_of_track) as AudioStreamOggVorbis
	loaded.loop = true
	return loaded


func _start() -> void:
	if _audible and _front.stream != null and not _front.playing:
		_front.play(float(_left_at.get(track, 0.0)))


func _remember() -> void:
	if _front.playing:
		_left_at[track] = _front.get_playback_position()


func _process(delta: float) -> void:
	_share = move_toward(_share, 1.0, delta / fade_seconds)
	_apply()
	if _share >= 1.0:
		_back.stop()
		_back.stream = null
		set_process(false)


func _apply() -> void:
	# Equal power: the sum does not sink in the middle of the change.
	_front.volume_db = _decibels(_level * sin(_share * PI * 0.5))
	_back.volume_db = _decibels(_level * cos(_share * PI * 0.5))


static func _decibels(value: float) -> float:
	return maxf(SILENT_DB, linear_to_db(maxf(value, 0.0001)))
