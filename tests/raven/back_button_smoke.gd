extends SceneTree
## Android Back must never close the game in the middle of play.
const MENU := "res://scenes/raven/main_menu.tscn"
const SLICE := "res://scenes/raven/vertical_slice.tscn"

var back: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	assert(ProjectSettings.get_setting("application/config/quit_on_go_back") == false, "Godot would close the game on Back")
	assert(ProjectSettings.get_setting("display/window/handheld/orientation") == DisplayServer.SCREEN_PORTRAIT, "The phone screen must stay upright")
	back = root.get_node("RavenBackButton")
	await _open(MENU)
	current_scene._show_settings()
	assert(is_instance_valid(current_scene.settings_container))
	await _press_back()
	assert(current_scene.column.visible and current_scene.settings_container == null, "Back must close the settings")
	current_scene._show_onboarding()
	assert(current_scene.onboarding_dialog.visible)
	await _press_back()
	assert(not is_instance_valid(current_scene.onboarding_dialog) or not current_scene.onboarding_dialog.visible, "Back must close the guide")
	assert(not current_scene.go_back(), "With nothing open, Back in the menu may leave the game")

	await _open(SLICE)
	await _press_back()
	assert(current_scene.scene_file_path == SLICE and current_scene.pause_dialog.visible, "Back in a scene must open the pause")
	await _press_back()
	assert(current_scene.scene_file_path == SLICE and not current_scene.pause_dialog.visible, "The second Back must return to the scene")

	set_meta("raven_open_match3_campaign_from_main_menu", true)
	await _open(SLICE)
	assert(current_scene.optional_campaign and current_scene.technical_shell.visible)
	await _press_back()
	await process_frame
	assert(current_scene.scene_file_path == MENU, "Back in the level list must return to the menu")
	print("Raven Android Back button smoke passed")
	quit()


func _open(path: String) -> void:
	assert(change_scene_to_file(path) == OK)
	await process_frame
	await process_frame
	assert(current_scene.scene_file_path == path)


## The same notification that Android sends through the main window.
func _press_back() -> void:
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await process_frame
	await process_frame
