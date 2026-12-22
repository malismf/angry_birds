extends RigidBody2D
class_name Bird

signal launched

const REST_SPEED := 32.0
const REST_DRIFT := 5.0
const CONTACT_GRACE := 0.1

@export_range(0.0, 10.0, 0.1, "or_greater") var disappear_delay: float = 1.5

var is_launched: bool = false
var _rest_time: float = 0.0
var _rest_position := Vector2.ZERO
var _time_without_contact: float = INF

@onready var _bird_sprite: Sprite2D = $BirdSprite
@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _poof: AnimatedSprite2D = $Poof


func _ready() -> void:
	freeze = true
	set_physics_process(false)


func bottom_offset() -> float:
	var circle := _collision_shape.shape as CircleShape2D
	return _collision_shape.position.y + circle.radius


func _physics_process(delta: float) -> void:
	if sleeping or get_contact_count() > 0:
		_time_without_contact = 0.0
	else:
		_time_without_contact += delta

	# A stationary bird can stay awake while touching another active body.
	if not sleeping and (
		_time_without_contact > CONTACT_GRACE
		or linear_velocity.length_squared() > REST_SPEED * REST_SPEED
	):
		_rest_time = 0.0
		return

	if _rest_time == 0.0 or global_position.distance_squared_to(_rest_position) > REST_DRIFT * REST_DRIFT:
		_rest_position = global_position
		_rest_time = 0.0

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
