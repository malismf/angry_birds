extends Node2D
class_name Slingshot

signal bird_launched(projectile: Bird)

@export var max_tension: float = 150.0
@export var impulse_force: float = 10.0

var bird: Bird
var reserve_birds: Array[Bird] = []
var is_dragging: bool = false
var slingshot_center: Vector2


func _ready() -> void:
	slingshot_center = global_position
	reserve_birds.assign($ReserveBirds.get_children())
	_seat_bird($Bird)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if bird and slingshot_center.distance_to(get_global_mouse_position()) < 80.0:
				is_dragging = true
		elif is_dragging:
			launch_bird()


func _process(_delta: float) -> void:
	if is_dragging and bird:
		var mouse_pos = get_global_mouse_position()
		var tension_vector = mouse_pos - slingshot_center

		if tension_vector.length() > max_tension:
			tension_vector = tension_vector.limit_length(max_tension)

		bird.global_position = slingshot_center + tension_vector


func launch_bird() -> void:
	is_dragging = false
	if not bird:
		return

	var launch_vector = slingshot_center - bird.global_position

	bird.launch(launch_vector * impulse_force)


<<<<<<< Updated upstream
func _on_bird_launched() -> void:
	bird = null
	is_dragging = false
=======
func _on_bird_launched(projectile: Bird) -> void:
	bird = null
	is_dragging = false
	bird_launched.emit(projectile)
>>>>>>> Stashed changes
	if reserve_birds.is_empty():
		return

	var next_bird: Bird = reserve_birds.pop_front()
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(next_bird, "global_position", slingshot_center, 0.3)
	tween.tween_callback(_seat_bird.bind(next_bird))


func _seat_bird(next_bird: Bird) -> void:
	bird = next_bird
	bird.global_position = slingshot_center
<<<<<<< Updated upstream
	bird.launched.connect(_on_bird_launched, CONNECT_ONE_SHOT)
=======
	bird.launched.connect(_on_bird_launched.bind(bird), CONNECT_ONE_SHOT)
>>>>>>> Stashed changes
