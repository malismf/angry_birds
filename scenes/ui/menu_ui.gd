extends CanvasLayer

const GAME_SCENE_PATH := "res://scenes/main.tscn"

@onready var play_button: Button = $CenterContainer/VBoxContainer/PlayButton


func _ready() -> void:
	play_button.grab_focus()


func _on_play_button_pressed() -> void:
	var error := get_tree().change_scene_to_file(GAME_SCENE_PATH)
	if error != OK:
		push_error("Could not open %s (%s)." % [GAME_SCENE_PATH, error_string(error)])


func _on_exit_button_pressed() -> void:
	get_tree().quit()
