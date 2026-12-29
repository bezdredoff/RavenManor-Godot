extends Node2D
## Dark hours on the manor map. The house is dim except around lights and Evelyn.
## In the storm it is darker, rain falls outside and a far flash lights the
## garden now and then. It is only a picture. Nothing here decides or saves anything.

signal flashed

## The outer walls and the conservatory, in pixels of the painting.
const HOUSE := [Vector2(203, 176), Vector2(312, 164), Vector2(355, 134), Vector2(490, 134),
	Vector2(516, 158), Vector2(545, 144), Vector2(648, 144), Vector2(658, 176), Vector2(700, 178),
	Vector2(702, 236), Vector2(1028, 234), Vector2(1030, 208), Vector2(1086, 186), Vector2(1092, 172),
	Vector2(1262, 172), Vector2(1250, 56), Vector2(1300, 14), Vector2(1525, 14), Vector2(1580, 100),
	Vector2(1578, 196), Vector2(1456, 220), Vector2(1478, 290), Vector2(1478, 452), Vector2(1500, 462),
	Vector2(1498, 672), Vector2(1476, 726), Vector2(1412, 730), Vector2(1400, 768), Vector2(1080, 768),
	Vector2(1028, 820), Vector2(645, 820), Vector2(592, 766), Vector2(545, 734), Vector2(520, 780),
	Vector2(486, 798), Vector2(372, 798), Vector2(330, 756), Vector2(228, 750), Vector2(222, 706),
	Vector2(166, 654), Vector2(166, 500), Vector2(218, 462), Vector2(184, 390), Vector2(186, 268), Vector2(203, 262)]
const MARGIN := 320.0
const MAX_LIGHTS := 6
const EVELYN_LIGHT := 92.0
## One soft pulse at a time, far apart: never a flicker.
const FLASH_EVERY := 11.0
const FLASH_SECONDS := 1.1
const FLASH := 0.38
const CALM := Vector3(0.5, 0.52, 0.72)
const NIGHT := """shader_type canvas_item;
render_mode blend_mul;
uniform vec3 lights[6];
uniform int light_count = 0;
uniform float flash = 0.0;
uniform vec3 dark = vec3(0.33, 0.38, 0.6);
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	float glow = 0.0;
	for (int i = 0; i < light_count; i++) {
		float d = distance(at, lights[i].xy) / max(lights[i].z, 1.0);
		glow = max(glow, 1.0 - smoothstep(0.15, 1.0, d));
	}
	vec3 night = mix(dark, vec3(0.78, 0.84, 1.0), flash);
	COLOR = vec4(mix(night, vec3(1.0, 0.95, 0.84), glow), 1.0);
}"""
const RAIN := """shader_type canvas_item;
uniform float clock = 0.0;
varying vec2 at;
void vertex() { at = VERTEX; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float layer(vec2 p, float size, float speed) {
	p.x += p.y * 0.18;
	float column = floor(p.x / size);
	float y = p.y / (size * 9.0) - clock * speed * (0.8 + 0.4 * hash(vec2(column, size)));
	float drop = hash(vec2(column, floor(y)));
	float along = fract(y);
	float across = abs(fract(p.x / size) - 0.5) * size;
	return step(0.45, drop) * smoothstep(0.0, 0.5, along) * (1.0 - smoothstep(0.5, 0.62, along)) * (1.0 - smoothstep(0.3, 0.9, across));
}
void fragment() {
	float rain = layer(at, 9.0, 4.2) * 0.42 + layer(at + vec2(31.0, 7.0), 14.0, 3.1) * 0.3;
	COLOR = vec4(0.72, 0.82, 1.0, rain);
}"""

var kind := ""
var _night: Polygon2D
var _rain: Polygon2D
var _origin := Vector2.ZERO
var _time := 0.0


func setup(origin: Vector2, painting: Vector2, hours := "storm") -> void:
	kind = hours
	name = "Storm"
	_origin = origin
	_night = Polygon2D.new()
	_night.name = "Night"
	var area := Rect2(origin, painting).grow(MARGIN)
	_night.polygon = [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
	_night.material = _material(NIGHT)
	add_child(_night)
	if kind != "storm":
		_night.material.set_shader_parameter("dark", CALM)
		return
	_rain = Polygon2D.new()
	_rain.name = "Rain"
	_rain.polygon = HOUSE.map(func(point: Vector2) -> Vector2: return origin + point)
	_rain.invert_enabled = true
	_rain.invert_border = MARGIN
	_rain.material = _material(RAIN)
	add_child(_rain)


func _material(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var result := ShaderMaterial.new()
	result.shader = shader
	return result


## `lamps` holds x, y and radius of every lantern in sight.
func light(actor_feet: Vector2, lamps: Array, delta: float, reduced_motion: bool) -> void:
	var before := flash_at(_time)
	_time = 0.0 if reduced_motion else _time + delta
	if _rain != null and before == 0.0 and flash_at(_time) > 0.0:
		flashed.emit()
	var lights := PackedVector3Array([Vector3(actor_feet.x, actor_feet.y - 28.0, EVELYN_LIGHT)])
	for lamp: Vector3 in lamps.slice(0, MAX_LIGHTS - 1):
		lights.append(lamp)
	var count := lights.size()
	lights.resize(MAX_LIGHTS)
	_night.material.set_shader_parameter("lights", lights)
	_night.material.set_shader_parameter("light_count", count)
	if _rain == null:
		return
	_night.material.set_shader_parameter("flash", flash_at(_time))
	_rain.material.set_shader_parameter("clock", _time)


static func flash_at(time: float) -> float:
	var into := fmod(time, FLASH_EVERY) - (FLASH_EVERY - FLASH_SECONDS)
	return 0.0 if into <= 0.0 else sin(PI * into / FLASH_SECONDS) * FLASH
