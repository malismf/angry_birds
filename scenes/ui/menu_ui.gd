extends CanvasLayer

const GAME_SCENE := preload("res://scenes/main.tscn")

@onready var start_menu: VBoxContainer = $CenterContainer/VBoxContainer
@onready var play_button: Button = $CenterContainer/VBoxContainer/PlayButton
@onready var level_menu: VBoxContainer = $CenterContainer/LevelSelect
@onready var first_level_button: Button = $CenterContainer/LevelSelect/LevelButtons/Level1Button


func _ready() -> void:
	play_button.grab_focus()


func _on_play_button_pressed() -> void:
	start_menu.hide()
	level_menu.show()
	first_level_button.grab_focus()


func _on_level_button_pressed(level_number: int) -> void:
	var level := GAME_SCENE.instantiate() as GameLevel
	level.level_number = level_number
	var error := get_tree().change_scene_to_node(level)
	if error != OK:
		level.free()
		push_error("Could not open level %d (%s)." % [level_number, error_string(error)])


func _on_back_button_pressed() -> void:
	level_menu.hide()
	start_menu.show()
	play_button.grab_focus()


func _on_exit_button_pressed() -> void:
	get_tree().quit()
