extends "res://scripts/raven/raven_map_figure.gd"
## Evelyn as the player sees her. The approved route runs in straight legs of a few
## pixels; the walker follows the same floor point through two soft springs, so she
## starts and stops gently, rounds the corners and looks where she really goes.
const SOFTNESS := 0.075
const WALKING_SPEED := 7.0
const JUMP := 90.0
const LOOK_BACK_SECONDS := 2.4

var velocity := Vector2.ZERO
var _between := Vector2.INF
var _rest := 0.0
var _attention := Vector2.INF


## What she looks at once she stands.
func attend(place: Vector2) -> void:
	_attention = place


func follow(feet: Vector2, moving: bool, delta: float) -> void:
	if _between == Vector2.INF or feet.distance_to(position) > JUMP or still:
		velocity = (feet - position) / delta if still and _between != Vector2.INF and delta > 0.0 else Vector2.ZERO
		position = feet
		_between = feet
	elif delta > 0.0:
		var share := 1.0 - exp(-delta / SOFTNESS)
		var before := position
		_between = _between.lerp(feet, share)
		position = position.lerp(_between, share)
		velocity = (position - before) / delta
	var speed := velocity.length()
	var walking := speed > WALKING_SPEED and (moving or feet.distance_to(position) > 1.0)
	if walking:
		_rest = 0.0
		if moving:
			_attention = Vector2.INF
		face(velocity)
	else:
		_rest += delta
		if _attention != Vector2.INF:
			face(_attention - position)
		elif _rest > LOOK_BACK_SECONDS:
			# Left alone she turns to the player.
			face_viewer(signf(_wanted) * PI * 0.25 if absf(_wanted) > 0.2 else 0.0)
	animate(delta, speed * delta, walking)
