extends Node
## The Android Back button and gesture. By default Godot closes the game on Back.
## Here it closes the top dialog, then asks the open screen, and leaves the game
## only from the main menu.
const MENU := "res://scenes/raven/main_menu.tscn"


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Godot is still walking the scene tree here, so a screen cannot change yet.
		go_back.call_deferred()


func go_back() -> void:
	if _close_top_dialog():
		return
	var screen := get_tree().current_scene
	if screen != null and screen.has_method("go_back") and screen.go_back():
		return
	if screen == null or screen.scene_file_path == MENU:
		get_tree().quit()
	else:
		get_tree().change_scene_to_file(MENU)


func _close_top_dialog() -> bool:
	var dialogs := get_tree().root.get_embedded_subwindows()
	for index in range(dialogs.size() - 1, -1, -1):
		var dialog: Window = dialogs[index]
		if not dialog.visible:
			continue
		# The same two steps as a click on the window's own close button.
		dialog.notification(NOTIFICATION_WM_CLOSE_REQUEST)
		dialog.close_requested.emit()
		if dialog is Popup:
			dialog.hide()
		return true
	return false
