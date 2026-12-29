extends SceneTree
## The licence screen opens from the settings, fits a small phone and holds the
## texts. Run inside a package it also proves that the export kept the files.
const MENU := "res://scenes/raven/main_menu.tscn"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for screen: Vector2i in [Vector2i(320, 568), Vector2i(390, 844)]:
		root.size = screen
		await process_frame
		# A short phone gets a wider logical screen: the game is scaled down.
		var area := root.get_visible_rect().size
		for locale in ["ru", "be", "en"]:
			var menu: Control = load(MENU).instantiate()
			root.add_child(menu)
			await process_frame
			menu.prefs.locale = locale
			menu._show_settings()
			await process_frame
			await process_frame
			var button := menu.find_child("Licenses", true, false) as Button
			var back := menu.find_child("SettingsBack", true, false) as Button
			for item: Button in [button, back]:
				var box := item.get_global_rect()
				assert(box.position.x >= 0.0 and box.end.x <= area.x, "%s leaves the screen at %s" % [item.name, screen])
			button.pressed.emit()
			await process_frame
			await process_frame
			var dialog := menu.get_node("RavenLicenses") as Window
			assert(dialog.visible and dialog.size.x <= area.x and dialog.size.y <= area.y)
			assert(dialog.title == dialog.COPY[locale][0])
			var shown := ""
			for label: Label in dialog.find_children("*", "Label", true, false):
				shown += label.text + "\n"
			for expected in ["Cormorant Project Authors", "EB Garamond Project Authors", "Grenze Gotisch Project Authors", "SIL OPEN FONT LICENSE", "Frank Wen", "Godot Engine contributors", "FreeType"]:
				assert(shown.contains(expected), "Missing in the licences: " + expected)
			(dialog.find_child("RavenLicensesClose", true, false) as Button).pressed.emit()
			await process_frame
			assert(not menu.has_node("RavenLicenses") and is_instance_valid(menu.settings_container), "Closing returns to the settings")
			menu.queue_free()
			await process_frame
	print("Raven licences screen smoke passed")
	quit()
