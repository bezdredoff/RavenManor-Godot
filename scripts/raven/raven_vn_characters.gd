@tool
extends RefCounted
## Shared, approved VN art registry. Does not own story, save or map state.
const Catalog = preload("res://data/raven/production/vn_character_catalog.json")
const Staging = preload("res://data/raven/production/vn_staging.json")
const Cues = preload("res://data/raven/production/line_performance_cues.json")
const Dialogue = preload("res://data/raven/production/season1_dialogue_catalog.json")
## Per line: expression, drawing, reaction and what the listeners do. Goes over the cues.
const Direction = preload("res://data/raven/production/vn_direction.json")
## Expressions, closed eyes and open mouths cut out for laying over a drawing, plus the
## extra arm poses. Written by tools/vn-faces/pack.py.
const Faces = preload("res://data/raven/production/vn_faces.json")
static var _textures: Dictionary = {}


static func all_entries() -> Array:
	return Catalog.data.get("entries", [])


static func entries_for(character_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Dictionary in all_entries():
		if item.get("characterId") == character_id:
			result.append(item)
	return result


static func entry_for_id(asset_id: String) -> Dictionary:
	for item: Dictionary in all_entries():
		if item.get("id") == asset_id:
			return item
	return {}


static func resolve(character_id: String, pose: String, emotion: String, asset_id: String = "", prop_id: String = "", allow_fallback: bool = true) -> Dictionary:
	if not asset_id.is_empty():
		var explicit: Dictionary = entry_for_id(asset_id)
		if explicit.get("characterId") != character_id or explicit.get("pose") != pose or explicit.get("emotion") != emotion:
			return {"entry": {}, "exact": false, "reason": "invalid_asset"}
		return {"entry": explicit, "exact": true, "reason": "selected"}
	var candidates: Array[Dictionary] = entries_for(character_id)
	var pose_neutral: Dictionary = {}
	for item: Dictionary in candidates:
		if item.get("pose") != pose:
			continue
		var matches_prop: bool = not prop_id.is_empty() and prop_id in item.get("propIds", [])
		if not matches_prop and (not prop_id.is_empty() or not item.get("defaultForPose", false)):
			continue
		if item.get("emotion") == emotion:
			return {"entry": item, "exact": true, "reason": "exact"}
		if item.get("emotion") == "neutral" and pose_neutral.is_empty():
			pose_neutral = item
	if not allow_fallback:
		return {"entry": {}, "exact": false, "reason": "not_generated"}
	if not pose_neutral.is_empty():
		return {"entry": pose_neutral, "exact": false, "reason": "neutral_expression"}
	# A cue may name a scene-level object owned by another actor. Never borrow
	# that actor's image or silently put its prop into this character's hands.
	if not prop_id.is_empty():
		var without_prop: Dictionary = resolve(character_id, pose, emotion)
		without_prop["exact"] = false
		without_prop["reason"] = "prop_not_available"
		return without_prop
	for item: Dictionary in candidates:
		if item.get("pose") == pose and item.get("emotion") == "neutral" and item.get("defaultForPose", false):
			return {"entry": item, "exact": false, "reason": "neutral_expression"}
	return {"entry": {}, "exact": false, "reason": "not_generated"}


static func texture_for_entry(item: Dictionary) -> Texture2D:
	var path: String = str(item.get("path", ""))
	if not path.begins_with("res://assets/raven/characters/") or not ResourceLoader.exists(path):
		return null
	if not _textures.has(path):
		if _textures.size() >= 8:
			_textures.erase(_textures.keys()[0])
		_textures[path] = load(path) as Texture2D
	return _textures[path] as Texture2D


## A drawing by its short name in vn_direction.json: an accepted one or an extra arm pose.
static func body_entry(character_id: String, variant: String) -> Dictionary:
	for list: Array in [all_entries(), Faces.data.get("bodies", [])]:
		for item: Dictionary in list:
			if item.get("characterId") == character_id and item.get("variant") == variant:
				return item
	return {}


## What to lay over the drawing `item` so that it shows `emotion`, blinks and talks:
## {sheet, face, lids, mouth}. `face` is missing when the drawing already looks like that.
static func face_for(item: Dictionary, emotion: String) -> Dictionary:
	var head := str(Faces.data["heads"].get(item.get("id", ""), ""))
	var patches: Dictionary = Faces.data["patches"].get(head + "/" + emotion, {})
	if patches.is_empty():
		emotion = str(item.get("emotion", "neutral"))
		patches = Faces.data["patches"].get(head + "/" + emotion, {})
	if patches.is_empty():
		return {}
	var result := {"sheet": load(Faces.data["sheets"][item["characterId"]]), "emotion": emotion}
	for part: String in ["face", "lids", "mouth"]:
		if patches.has(part) and not (part == "face" and emotion == item.get("emotion")):
			var at: Array = patches[part]["at"]
			var cut: Array = patches[part]["cut"]
			result[part] = {"at": Vector4(at[0], at[1], at[2], at[3]), "cut": Vector4(cut[0], cut[1], cut[2], cut[3])}
	return result


static func for_actor(actor: Dictionary, allow_fallback: bool = true) -> Dictionary:
	if actor.has("body"):
		var drawn := body_entry(str(actor.get("characterId", "")), str(actor["body"]))
		if not drawn.is_empty():
			return {"entry": drawn, "exact": true, "reason": "directed"}
	return resolve(str(actor.get("characterId", "")), str(actor.get("pose", "")), str(actor.get("emotion", "neutral")), str(actor.get("assetId", "")), str(actor.get("propId", "")), allow_fallback)


static func texture_for_actor(actor: Dictionary) -> Texture2D:
	return texture_for_entry(for_actor(actor).get("entry", {}))


static func line_id_for_text(scene_id: String, text: String) -> String:
	# Current RM-VS-01 lines do not all carry canonical line IDs. Match the
	# unchanged original text, never invent an ID from an array position.
	var found: String = ""
	for item: Dictionary in Dialogue.data.get("entries", []):
		if item.get("sceneId") == scene_id and item.get("localized", {}).get("ru", {}).get("text") == text:
			if not found.is_empty():
				return ""
			found = str(item.get("id", ""))
	return found


## Who is on stage at this line and how they look. A character keeps the look of their
## last line until the next one, so nobody falls back to a blank face while listening.
static func cast_for_scene(scene_id: String, line_id: String = "") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for shot: Dictionary in Staging.data.get("sceneShots", []):
		if shot.get("sceneId") != scene_id:
			continue
		for original: Dictionary in shot.get("cast", []):
			result.append(original.duplicate(true))
		break
	if line_id.is_empty():
		return result
	var spoken: Array = Cues.data.get("cues", []).filter(func(cue: Dictionary) -> bool: return cue.get("sceneId") == scene_id)
	var last: int = spoken.find_custom(func(cue: Dictionary) -> bool: return cue.get("lineId") == line_id)
	for index in range(last + 1):
		var cue: Dictionary = spoken[index]
		var now: bool = index == last
		var direction: Dictionary = Direction.data["lines"].get(cue.get("lineId", ""), {})
		for actor in result:
			var id := str(actor.get("characterId", ""))
			var speaks: bool = cue.get("speakerId") == id
			if now:
				actor["speaking"] = speaks
			if speaks:
				_apply_cue(actor, cue, now)
				_apply_direction(actor, direction, now)
			else:
				_apply_direction(actor, direction.get("listeners", {}).get(id, {}), now)
	return result


static func _apply_cue(actor: Dictionary, cue: Dictionary, now: bool) -> void:
	for key: String in ["assetId", "propId", "body"]:
		actor.erase(key)
	if cue.get("poseId") is String:
		actor["pose"] = cue["poseId"]
	if cue.get("emotionId") is String:
		actor["emotion"] = cue["emotionId"]
	if cue.get("propOverlayId") is String:
		actor["propId"] = cue["propOverlayId"]
	if now and cue.get("microOnEnter") is String:
		actor["gesture"] = cue["microOnEnter"]


static func _apply_direction(actor: Dictionary, direction: Dictionary, now: bool) -> void:
	for key: String in ["pose", "emotion", "body"]:
		if direction.has(key):
			actor[key] = direction[key]
	if now and direction.has("react"):
		actor["react"] = direction["react"]
