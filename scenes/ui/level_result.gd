extends CanvasLayer

var _next_level := ""

@onready var _title: Label = %Title
@onready var _next: Button = %Next
@onready var _retry: Button = %Retry


func open(won: bool, next_level: String) -> void:
	_next_level = next_level
	_title.text = "Уровень пройден!" if won else "Уровень не пройден!"
	_next.visible = won and not next_level.is_empty()
	_retry.text = "Переиграть" if won else "Попробовать снова"
	show()
	if _next.visible:
		_next.grab_focus()
	else:
		_retry.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("open_menu"):
		get_viewport().set_input_as_handled()
		_on_menu_pressed()


func _on_next_pressed() -> void:
	get_tree().change_scene_to_file(_next_level)


func _on_retry_pressed() -> void:
	get_tree().reload_current_scene()


func _on_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/menu_ui.tscn")
