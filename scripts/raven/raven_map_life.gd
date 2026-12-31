extends Node2D
## The house is lived in: lamps breathe, the fountain runs, fireflies drift over the
## garden and dust floats in the lamplight. Pictures only; nothing here is saved.

## Flames of the painting: x, y and radius in its own pixels.
const FLAMES := [Vector3(366, 205, 46), Vector3(255, 236, 36), Vector3(254, 347, 36), Vector3(615, 182, 34),
	Vector3(753, 282, 46), Vector3(946, 282, 46), Vector3(682, 360, 46), Vector3(311, 458, 54), Vector3(501, 456, 54),
	Vector3(231, 572, 50), Vector3(466, 637, 40), Vector3(648, 468, 54), Vector3(1016, 468, 54), Vector3(833, 548, 46),
	Vector3(652, 682, 54), Vector3(1017, 682, 54), Vector3(740, 826, 50), Vector3(931, 826, 50), Vector3(720, 906, 36),
	Vector3(950, 906, 36), Vector3(633, 45, 56), Vector3(1038, 45, 56), Vector3(113, 726, 56), Vector3(1551, 724, 56),
	Vector3(1256, 562, 34), Vector3(1398, 584, 60), Vector3(1350, 104, 50), Vector3(1497, 76, 50), Vector3(1410, 160, 46)]
const HEARTH := 25
const FOUNTAIN := Vector2(837, 100)
const WARM := Color(1.0, 0.62, 0.26)
const GARDENS := [Rect2(620, 20, 440, 200), Rect2(60, 700, 620, 220), Rect2(1000, 780, 560, 140), Rect2(1480, 230, 130, 420), Rect2(60, 330, 110, 380)]
const ROOMS := [Rect2(250, 190, 240, 180), Rect2(700, 270, 310, 110), Rect2(270, 480, 280, 190), Rect2(640, 470, 370, 260), Rect2(1090, 480, 340, 200)]
const FIREFLIES := 26
const DUST := 30

var still := false
var _time := 0.0
var _glows: Array[Sprite2D] = []
var _motes: Array[Dictionary] = []
var _water: Node2D


func setup(origin: Vector2) -> void:
	position = origin
	z_index = 12
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var disc := _disc()
	for flame: Vector3 in FLAMES:
		var glow := Sprite2D.new()
		glow.texture = disc
		glow.material = light
		glow.position = Vector2(flame.x, flame.y)
		glow.scale = Vector2.ONE * flame.z / 32.0
		add_child(glow)
		_glows.append(glow)
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for index in FIREFLIES + DUST:
		var firefly := index < FIREFLIES
		var area: Rect2 = GARDENS[index % GARDENS.size()] if firefly else ROOMS[index % ROOMS.size()]
		var mote := Sprite2D.new()
		mote.texture = disc
		mote.material = light
		mote.scale = Vector2.ONE * (random.randf_range(0.10, 0.17) if firefly else random.randf_range(0.03, 0.06))
		add_child(mote)
		_motes.append({"node": mote, "home": area.position + Vector2(random.randf(), random.randf()) * area.size,
			"a": random.randf_range(0.0, TAU), "speed": random.randf_range(0.25, 0.6), "reach": random.randf_range(14.0, 34.0),
			"color": Color("#e4ff8a") if firefly else Color("#ffdca0"), "firefly": firefly})
	_water = Node2D.new()
	_water.material = light
	_water.position = FOUNTAIN
	_water.draw.connect(_draw_water)
	add_child(_water)
	_tick(0.0)
	set_process(not still)


static func _disc() -> Texture2D:
	var texture := GradientTexture2D.new()
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = Gradient.new()
	texture.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	texture.gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
	return texture


func _process(delta: float) -> void:
	# A refused map has nothing to light.
	if _water != null:
		_tick(delta)


func _tick(delta: float) -> void:
	_time += delta
	for index in _glows.size():
		var seed_at := index * 1.73
		var flicker := 0.5 + 0.22 * sin(_time * 2.1 + seed_at) + 0.16 * sin(_time * 5.3 + seed_at * 2.0) + 0.12 * sin(_time * 11.7 + seed_at * 3.0)
		if index == HEARTH:
			flicker *= 1.35
		_glows[index].modulate = Color(WARM, 0.14 + 0.16 * flicker)
	for mote in _motes:
		var a: float = mote.a + _time * mote.speed
		mote.node.position = mote.home + Vector2(sin(a) + 0.5 * sin(a * 2.3), 0.7 * cos(a * 1.3)) * mote.reach
		var shine := pow(maxf(0.0, sin(a * (2.6 if mote.firefly else 1.1))), 2.0)
		mote.node.modulate = Color(mote.color, (0.85 if mote.firefly else 0.45) * shine)
	_water.queue_redraw()


## Rings on the basin and drops that fall from the statue.
func _draw_water() -> void:
	for ring in 3:
		var share := fmod(_time * 0.35 + ring / 3.0, 1.0)
		_water.draw_set_transform(Vector2(0, 6), 0.0, Vector2(1.0, 0.55))
		_water.draw_arc(Vector2.ZERO, 12.0 + 22.0 * share, 0.0, TAU, 40, Color(0.6, 0.9, 1.0, 0.34 * (1.0 - share)), 1.6, true)
	_water.draw_set_transform(Vector2.ZERO)
	for drop in 12:
		var share := fmod(_time * 0.85 + drop * 0.618, 1.0)
		var side := cos(drop * 2.4)
		var at := Vector2(side * 26.0 * share, -24.0 - 26.0 * share + 58.0 * share * share)
		_water.draw_circle(at, 1.5, Color(0.75, 0.95, 1.0, 0.7 * (1.0 - share * 0.6)), true, -1.0, true)
