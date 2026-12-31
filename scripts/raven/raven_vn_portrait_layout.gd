@tool
extends RefCounted
## Same portrait bounds and normalized placement in gameplay and Studio.
## Characters are framed down to the thighs: the face is large, the hands are still in
## view, and the legs go on behind the dialogue panel. Like the 128 % portraits of UPDS.

const ART_ASPECT := 1088.0 / 1920.0
## Per number of characters: height against the canvas height, and the most it may be
## against the canvas width, so that neighbours do not cover each other on narrow phones.
const HEIGHT: Array[float] = [1.12, 1.03, 0.90]
const HEIGHT_TO_WIDTH: Array[float] = [2.50, 2.25, 1.95]
## Centre of the left and right character, as a part of the canvas width.
const SIDE: Array[float] = [0.30, 0.25, 0.185]
const TOP: Array[float] = [0.075, 0.105, 0.165]
const TOP_RANGE := 0.13


static func actor_size(canvas: Vector2, count: int) -> Vector2:
	var i := _index(count)
	var height := minf(canvas.y * HEIGHT[i], canvas.x * HEIGHT_TO_WIDTH[i])
	return Vector2(height * ART_ASPECT, height)


static func slot_x(slot: String) -> float:
	return 0.0 if slot == "left" else 1.0 if slot == "right" else 0.5


static func position_for(canvas: Vector2, count: int, normalized: Vector2) -> Vector2:
	var i := _index(count)
	var centre := lerpf(SIDE[i], 1.0 - SIDE[i], normalized.x)
	var top := TOP[i] + (normalized.y - 0.5) * 2.0 * TOP_RANGE
	return Vector2(canvas.x * centre - actor_size(canvas, count).x * 0.5, canvas.y * top)


static func normalize_position(canvas: Vector2, count: int, position: Vector2) -> Vector2:
	var i := _index(count)
	var centre := (position.x + actor_size(canvas, count).x * 0.5) / maxf(1.0, canvas.x)
	var top := position.y / maxf(1.0, canvas.y)
	return Vector2(clampf(inverse_lerp(SIDE[i], 1.0 - SIDE[i], centre), 0.0, 1.0),
		clampf((top - TOP[i]) / (2.0 * TOP_RANGE) + 0.5, 0.0, 1.0))


static func _index(count: int) -> int:
	return clampi(count, 1, 3) - 1
