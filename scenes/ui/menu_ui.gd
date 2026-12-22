extends CanvasLayer

const LEVEL_SCENES: Array[PackedScene] = [
	preload("res://scenes/levels/level_01.tscn"),
	preload("res://scenes/levels/level_02.tscn"),
	preload("res://scenes/levels/level_03.tscn"),
]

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
	var level_index := level_number - 1
	if level_index < 0 or level_index >= LEVEL_SCENES.size():
		return
	var error := get_tree().change_scene_to_packed(LEVEL_SCENES[level_index])
	if error != OK:
		push_error("Could not open level %d (%s)." % [level_number, error_string(error)])


func _on_back_button_pressed() -> void:
	level_menu.hide()
	start_menu.show()
	play_button.grab_focus()


func _on_exit_button_pressed() -> void:
	get_tree().quit()
