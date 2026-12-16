extends RigidBody2D
class_name Bird

signal launched

@export_range(0.0, 10.0, 0.1, "or_greater") var disappear_delay: float = 1.5

var is_launched: bool = false
var _rest_time: float = 0.0

@onready var _bird_sprite: Sprite2D = $BirdSprite
@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _poof: AnimatedSprite2D = $Poof


func _ready() -> void:
	freeze = true
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not sleeping:
		_rest_time = 0.0
		return

	_rest_time += delta
	if _rest_time >= disappear_delay:
		_play_poof()


func launch(impulse: Vector2) -> void:
	if is_launched:
		return

	if impulse.is_zero_approx():
		return

	is_launched = true
	_collision_shape.set_deferred("disabled", false)
	freeze = false
	sleeping = false

	apply_central_impulse(impulse)
	set_physics_process(true)

	launched.emit()


func _play_poof() -> void:
	set_physics_process(false)
	freeze = true
	_collision_shape.set_deferred("disabled", true)
	_bird_sprite.hide()

	_poof.global_position = global_position
	_poof.show()
	_poof.animation_finished.connect(queue_free, CONNECT_ONE_SHOT)
	_poof.play(&"poof")
