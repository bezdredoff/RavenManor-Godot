extends Control
## Short lights over the Match-3 board: sparks, rings, beams and items flying to
## their goal. One node draws everything, so a big cascade adds no scene nodes.
## Purely visual: it never reads or changes the game.

const GOLD := Color("ffdf9a")
const MAX_SPARKS := 260

var _sparks: Array[Dictionary] = []
var _lights: Array[Dictionary] = []
var _flights: Array[Dictionary] = []
var _glow: Control
var _soft: GradientTexture2D
var _hoop: GradientTexture2D
var _bar: GradientTexture2D


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_soft = _radial([0.0, 0.25, 1.0], [Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	_hoop = _radial([0.0, 0.62, 0.8, 1.0], [Color(1, 1, 1, 0), Color(1, 1, 1, 0.08), Color.WHITE, Color(1, 1, 1, 0)])
	_bar = _radial([0.0, 0.42, 0.58, 1.0], [Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	_bar.fill = GradientTexture2D.FILL_LINEAR
	_bar.fill_from = Vector2(0.5, 0.0)
	_bar.fill_to = Vector2(0.5, 1.0)
	_glow = Control.new()
	_glow.name = "Glow"
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = light
	_glow.draw.connect(_draw_glow)
	add_child(_glow)
	set_process(false)


func clear() -> void:
	_sparks.clear()
	_lights.clear()
	_flights.clear()
	_redraw()


func is_busy() -> bool:
	return not (_sparks.is_empty() and _lights.is_empty() and _flights.is_empty())


## A few embers thrown out of a cleared cell.
func burst(center: Vector2, cell: float, color: Color, count: int = 7) -> void:
	for _index in mini(count, MAX_SPARKS - _sparks.size()):
		var angle := randf() * TAU
		_sparks.append({"at": center + Vector2.from_angle(angle) * cell * 0.12,
			"speed": Vector2.from_angle(angle) * cell * randf_range(1.6, 4.2) + Vector2(0, -cell * 1.2),
			"fall": cell * 9.0, "age": 0.0, "life": randf_range(0.32, 0.62),
			"size": cell * randf_range(0.10, 0.22), "color": color.lerp(GOLD, randf_range(0.2, 0.7))})
	_wake()


func flash(center: Vector2, size_px: float, color: Color, life: float = 0.28, delay: float = 0.0) -> void:
	_light("flash", center, Vector2(size_px, size_px), color, life, delay)


func ring(center: Vector2, diameter: float, color: Color, life: float = 0.42, delay: float = 0.0) -> void:
	_light("ring", center, Vector2(diameter, diameter), color, life, delay)


## Light running along a whole row or column out of the item that cleared it.
func beam(center: Vector2, length: Vector2, color: Color) -> void:
	_light("beam", center, length, color, 0.42, 0.0)


## A copy of an item flies to its goal; `landed` runs when it gets there.
func fly(texture: Texture2D, from: Vector2, to: Vector2, size_px: float, delay: float, landed: Callable) -> void:
	var side := Vector2(randf_range(-0.35, 0.35), -0.25) * from.distance_to(to)
	_flights.append({"texture": texture, "from": from, "to": to, "bend": from.lerp(to, 0.35) + side,
		"size": size_px, "age": -delay, "life": 0.52, "landed": landed})
	_wake()


func _light(kind: String, center: Vector2, extent: Vector2, color: Color, life: float, delay: float) -> void:
	_lights.append({"kind": kind, "at": center, "extent": extent, "color": color, "life": life, "age": -delay})
	_wake()


func _process(delta: float) -> void:
	# A slow frame must not make a whole effect jump past.
	var step := minf(delta, 0.05)
	for index in range(_sparks.size() - 1, -1, -1):
		var spark := _sparks[index]
		spark.age += step
		spark.speed.y += spark.fall * step
		spark.at += spark.speed * step
		if spark.age >= spark.life:
			_sparks.remove_at(index)
	for index in range(_lights.size() - 1, -1, -1):
		_lights[index].age += step
		if _lights[index].age >= _lights[index].life:
			_lights.remove_at(index)
	var landed: Array[Callable] = []
	for index in range(_flights.size() - 1, -1, -1):
		_flights[index].age += step
		if _flights[index].age >= _flights[index].life:
			var flight: Dictionary = _flights.pop_at(index)
			flash(flight.to, flight.size * 0.8, Color(GOLD, 0.25), 0.22)
			landed.append(flight.landed)
	for call in landed:
		if call.is_valid():
			call.call()
	_redraw()
	if not is_busy():
		set_process(false)


func _wake() -> void:
	set_process(true)


func _redraw() -> void:
	queue_redraw()
	_glow.queue_redraw()


func _draw() -> void:
	for flight in _flights:
		if flight.age < 0.0:
			continue
		var t: float = flight.age / flight.life
		var eased := t * t * (3.0 - 2.0 * t)
		var at := _on_path(flight, eased)
		# The item swells as it lifts off, then shrinks to the size of the goal icon.
		var size_px: float = flight.size * (1.0 + 0.25 * sin(minf(t * 2.2, 1.0) * PI)) * lerpf(1.0, 0.45, eased)
		draw_texture_rect(flight.texture, Rect2(at - Vector2.ONE * size_px * 0.5, Vector2.ONE * size_px), false)


func _draw_glow() -> void:
	for light in _lights:
		if light.age < 0.0:
			continue
		var t: float = light.age / light.life
		var color: Color = light.color
		var grown := 1.0 - pow(1.0 - t, 3.0)
		match str(light.kind):
			"beam":
				color.a *= 1.0 - t * t
				var along: Vector2 = light.extent
				var across := lerpf(1.0, 0.35, t)
				var extent := Vector2(along.x * lerpf(0.35, 1.0, minf(grown * 1.3, 1.0)), along.y * across) if along.x > along.y \
					else Vector2(along.x * across, along.y * lerpf(0.35, 1.0, minf(grown * 1.3, 1.0)))
				_stamp(_bar, light.at, extent, Color(color, color.a * 0.6), along.y > along.x)
				var core := Vector2(extent.x, extent.y * 0.3) if along.x > along.y else Vector2(extent.x * 0.3, extent.y)
				_stamp(_bar, light.at, core, Color(1, 0.95, 0.8, color.a * 0.6), along.y > along.x)
			"ring":
				color.a *= 1.0 - t
				_stamp(_hoop, light.at, light.extent * lerpf(0.25, 1.0, grown), color)
			_:
				color.a *= sin(minf(t * 2.6, 1.0) * PI * 0.5) * (1.0 - t)
				_stamp(_soft, light.at, light.extent * lerpf(0.7, 1.1, grown), color)
	for spark in _sparks:
		var color: Color = spark.color
		color.a = 1.0 - pow(spark.age / spark.life, 2.0)
		_stamp(_soft, spark.at, Vector2.ONE * spark.size * 1.6, color)
	for flight in _flights:
		if flight.age >= 0.0:
			var t: float = flight.age / flight.life
			for back in 4:
				var earlier := maxf(0.0, t - back * 0.05)
				_stamp(_soft, _on_path(flight, earlier * earlier * (3.0 - 2.0 * earlier)),
					Vector2.ONE * flight.size * (0.9 - back * 0.17), Color(GOLD, (0.34 - back * 0.07) * (1.0 - t * t)))


func _on_path(flight: Dictionary, t: float) -> Vector2:
	return flight.from.lerp(flight.bend, t).lerp(flight.bend.lerp(flight.to, t), t)


func _stamp(texture: Texture2D, center: Vector2, extent: Vector2, color: Color, turned: bool = false) -> void:
	if turned:
		_glow.draw_set_transform(center, PI * 0.5)
		_glow.draw_texture_rect(texture, Rect2(Vector2(extent.y, extent.x) * -0.5, Vector2(extent.y, extent.x)), false, color)
		_glow.draw_set_transform(Vector2.ZERO)
		return
	_glow.draw_texture_rect(texture, Rect2(center - extent * 0.5, extent), false, color)


static func _radial(offsets: Array, colors: Array) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(offsets)
	gradient.colors = PackedColorArray(colors)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture
