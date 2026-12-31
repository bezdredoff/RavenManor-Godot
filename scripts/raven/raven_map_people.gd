extends "res://scripts/raven/raven_map_figure.gd"
## Someone who waits for Evelyn on the map. Nobody but Evelyn walks here; the
## others turn to her when she comes near, breathe and look around.
signal chosen

const BEHIND_ACTOR := 7 # Evelyn is drawn at 8, the door foreground at 12.
const BEFORE_ACTOR := 9
const NOTICE_REACH := 120.0
const GREET_REACH := 64.0
const TALL := {"rowan": 82.0, "lucas": 81.0, "ada": 74.0}

var _greeted := false


func setup(person: Dictionary) -> void:
	name = str(person.id)
	position = Vector2(float(person.position[0]), float(person.position[1]))
	z_index = BEHIND_ACTOR
	# data/raven names the accepted portrait figure; the sheet has the same name.
	var sheet := str(person.figure).get_file().get_basename()
	dress(sheet, float(TALL.get(sheet.get_slice("_", 0), HEIGHT)))
	var touch := Button.new()
	touch.name = "Touch"
	touch.size = Vector2(56, 92)
	touch.position = Vector2(-28, -86)
	touch.focus_mode = Control.FOCUS_NONE
	touch.mouse_filter = Control.MOUSE_FILTER_PASS
	for state in ["normal", "hover", "pressed", "focus"]:
		touch.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	touch.button_down.connect(hop)
	touch.pressed.connect(func() -> void: chosen.emit())
	add_child(touch)


## Whoever stands lower on the floor is nearer and covers the other.
func stand_with(actor_feet: Vector2, delta: float, reduced_motion: bool) -> void:
	still = reduced_motion
	z_index = BEFORE_ACTOR if position.y > actor_feet.y else BEHIND_ACTOR
	var towards := actor_feet - position
	if towards.length() < NOTICE_REACH:
		# They have no drawn back, so somebody behind them is met with a side glance.
		face_viewer(clampf(atan2(towards.x, maxf(towards.y, 0.0) + 8.0), -PI * 0.5, PI * 0.5))
	else:
		face_viewer()
	if towards.length() < GREET_REACH and not _greeted:
		_greeted = true
		hop()
	elif towards.length() > NOTICE_REACH:
		_greeted = false
	animate(delta, 0.0, false)
