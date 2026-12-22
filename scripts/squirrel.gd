extends "res://scripts/impact_body.gd"
class_name Squirrel

@export_range(1.0, 500.0, 1.0, "or_greater") var max_health: float = 140.0

@onready var _health: float = max_health


func _apply_damage(damage: float) -> void:
	_health = maxf(_health - damage, 0.0)
	if _health == 0.0:
		_disappear_with_poof($CollisionShape2D.global_position)
