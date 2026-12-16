extends Node2D
class_name Slingshot

signal bird_launched(projectile: Bird)

const BIRD_SCENE := preload("res://scenes/bird.tscn")
const RESERVE_START := Vector2(-94.0, 52.0)
const RESERVE_SPACING := 54.0
const RESERVE_COLUMNS := 2

@export var total_birds: int = 3

@export var max_tension: float = 150.0
@export var impulse_force: float = 10.0

var bird: Bird
var reserve_birds: Array[Bird] = []
var is_dragging: bool = false
var slingshot_center: Vector2
var drag_origin_on_screen: Vector2


func _ready() -> void:
	slingshot_center = global_position
	var first_bird: Bird = $Bird
	if total_birds <= 0:
		first_bird.queue_free()
		return

	var reserve_container: Node2D = $ReserveBirds
	for index in range(total_birds - 1):
		var reserve_bird := BIRD_SCENE.instantiate() as Bird
		var column := index % RESERVE_COLUMNS
		var row := floori(float(index) / RESERVE_COLUMNS)
		reserve_bird.position = RESERVE_START - Vector2(column, row) * RESERVE_SPACING
		reserve_container.add_child(reserve_bird)
		reserve_birds.append(reserve_bird)
	_seat_bird(first_bird)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if bird and slingshot_center.distance_to(get_global_mouse_position()) < 80.0:
				drag_origin_on_screen = get_global_transform_with_canvas().origin
				is_dragging = true
		elif is_dragging:
			launch_bird()


func _process(_delta: float) -> void:
	if is_dragging and bird:
		var screen_pull := get_viewport().get_mouse_position() - drag_origin_on_screen
		var tension_vector := get_canvas_transform().affine_inverse().basis_xform(screen_pull)

		if tension_vector.length() > max_tension:
			tension_vector = tension_vector.limit_length(max_tension)

		bird.global_position = slingshot_center + tension_vector


func launch_bird() -> void:
	is_dragging = false
	if not bird:
		return

	var launch_vector = slingshot_center - bird.global_position

	bird.launch(launch_vector * impulse_force)


func _on_bird_launched(projectile: Bird) -> void:
	bird = null
	is_dragging = false
	bird_launched.emit(projectile)
	if reserve_birds.is_empty():
		return

	var next_bird: Bird = reserve_birds.pop_front()
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(next_bird, "global_position", slingshot_center, 0.3)
	tween.tween_callback(_seat_bird.bind(next_bird))


func _seat_bird(next_bird: Bird) -> void:
	bird = next_bird
	bird.global_position = slingshot_center
	bird.launched.connect(_on_bird_launched.bind(bird), CONNECT_ONE_SHOT)
