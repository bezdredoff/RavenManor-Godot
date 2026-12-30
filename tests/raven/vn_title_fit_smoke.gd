extends SceneTree
## GAME-UI-04: no scene title loses its end, on any phone and in any language.
const GameView = preload("res://scripts/raven/raven_vn_game_view.gd")
const Copy = preload("res://scripts/raven/raven_production_localization.gd")
const STORY := "res://data/raven/production/vn_staging.json"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_size = Vector2i.ZERO
	var beats: Array = []
	for shot: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(STORY)).sceneShots:
		if not beats.has(str(shot.sceneId)):
			beats.append(str(shot.sceneId))
	assert(beats.size() == 28, str(beats.size()))
	for window in [Vector2i(320, 568), Vector2i(390, 844), Vector2i(430, 932)]:
		root.size = window
		var view := GameView.new()
		root.add_child(view)
		view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		await process_frame
		for beat: String in beats:
			for locale: String in Copy.SUPPORTED_LOCALES:
				view.show_beat(beat, "", "…", "", Callable(), "", locale)
				await process_frame
				var title := view.chapter
				assert(title.text == Copy.scene_title(beat, locale) and not title.text.is_empty())
				var wrapped := title.autowrap_mode != TextServer.AUTOWRAP_OFF
				var needed := view._title_size(title.get_theme_font_size("font_size"), title.size.x if wrapped else -1.0)
				assert(needed.x <= title.size.x + 1.0 and needed.y <= title.size.y + 1.0, "Cut title: %s at %s" % [title.text, window])
				assert(title.get_visible_line_count() == title.get_line_count(), title.text)
		view.queue_free()
		await process_frame
	print("Raven VN scene titles fit smoke passed")
	quit()
