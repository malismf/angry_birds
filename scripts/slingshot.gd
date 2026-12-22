extends Node2D
class_name Slingshot

signal bird_launched(projectile: Bird)
signal aim_started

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
var _drag_pointer_position := Vector2.ZERO

@onready var _band: Line2D = $Band
@onready var _band_surface: Line2D = $Band/Surface
@onready var _rest_band_center: Vector2 = _band.get_point_position(1)


func _ready() -> void:
	slingshot_center = global_position
	_band_surface.points = _band.points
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
	if event is InputEventMouseMotion and is_dragging:
		_drag_pointer_position = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var mouse_position: Vector2 = get_canvas_transform().affine_inverse() * event.position
			if bird and slingshot_center.distance_to(mouse_position) < 80.0:
				drag_origin_on_screen = get_global_transform_with_canvas().origin
				_drag_pointer_position = event.position
				is_dragging = true
				aim_started.emit()
		elif is_dragging:
			_update_drag()
			launch_bird()


func rebase_aim_cursor() -> void:
	drag_origin_on_screen = _drag_pointer_position
	if OS.has_feature("windows") or OS.has_feature("macos") or OS.has_feature("linux"):
		drag_origin_on_screen = get_global_transform_with_canvas().origin.round()
		_drag_pointer_position = drag_origin_on_screen
		get_viewport().warp_mouse(drag_origin_on_screen)


func _process(_delta: float) -> void:
	_update_drag()


func _update_drag() -> void:
	if not is_dragging or not is_instance_valid(bird):
		return

	var screen_pull := _drag_pointer_position - drag_origin_on_screen
	# A cursor warp is rounded to screen pixels.
	if screen_pull.length_squared() <= 1.0:
		screen_pull = Vector2.ZERO
	var tension_vector := get_canvas_transform().affine_inverse().basis_xform(screen_pull)

	bird.global_position = slingshot_center + tension_vector.limit_length(max_tension)
	_set_band_center(_band.to_local(bird.global_position))


func launch_bird() -> void:
	is_dragging = false
	if not bird:
		return

	var launch_vector = slingshot_center - bird.global_position

	bird.launch(launch_vector * impulse_force)


func _on_bird_launched(projectile: Bird) -> void:
	bird = null
	is_dragging = false
	_set_band_center(_rest_band_center)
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
	_set_band_center(_band.to_local(bird.global_position))
	bird.launched.connect(_on_bird_launched.bind(bird), CONNECT_ONE_SHOT)


func _set_band_center(center: Vector2) -> void:
	_band.set_point_position(1, center)
	_band_surface.set_point_position(1, center)
