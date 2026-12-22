extends Node2D
class_name Slingshot

signal bird_launched(projectile: Bird)
signal aim_started

const BIRD_SCENE := preload("res://scenes/bird.tscn")
const RESERVE_SPACING := 54.0
const RESERVE_COLUMNS := 2
const GRAB_RADIUS := 32.0
const AIM_GROUND_CLEARANCE := 10.0
const EMPTY_POCKET_POSITION := Vector2(0, -23)

@export var total_birds: int = 3

@export var min_tension: float = 15.0
@export var max_tension: float = 150.0
@export var impulse_force: float = 10.0

var ground_y := INF
var bird: Bird
var reserve_birds: Array[Bird] = []
var is_dragging: bool = false
var slingshot_center: Vector2
var drag_origin_on_screen: Vector2
var _drag_pointer_position := Vector2.ZERO
var _tension := Vector2.ZERO

@onready var _left_band: Line2D = $LeftBand
@onready var _right_band: Line2D = $RightBand
@onready var _pocket: Line2D = $Pocket
@onready var _pocket_offset := _pocket.position


func _ready() -> void:
	slingshot_center = global_position
	var first_bird: Bird = $Bird
	if total_birds <= 0:
		first_bird.queue_free()
		_place_pocket(EMPTY_POCKET_POSITION)
		return

	var reserve_container: Node2D = $ReserveBirds
	for index in range(total_birds - 1):
		var reserve_bird := BIRD_SCENE.instantiate() as Bird
		var column := index % RESERVE_COLUMNS
		var row := floori(float(index) / RESERVE_COLUMNS)
		reserve_bird.position = -Vector2(column, row) * RESERVE_SPACING
		reserve_container.add_child(reserve_bird)
		reserve_birds.append(reserve_bird)
	_seat_bird(first_bird)


func set_ground_height(surface_y: float) -> void:
	ground_y = surface_y
	if is_instance_valid(bird):
		$ReserveBirds.global_position.y = ground_y - bird.bottom_offset()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and is_dragging:
		_drag_pointer_position = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var mouse_position: Vector2 = get_canvas_transform().affine_inverse() * event.position
			if bird and slingshot_center.distance_to(mouse_position) <= GRAB_RADIUS:
				drag_origin_on_screen = event.position
				_drag_pointer_position = event.position
				is_dragging = true
				aim_started.emit()
		elif is_dragging:
			_drag_pointer_position = event.position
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
	var pull := get_canvas_transform().affine_inverse().basis_xform(screen_pull)
	_tension = pull.limit_length(max_tension)

	# Scale the visible draw along steep rays so the bird keeps moving up to full power.
	var max_drop := maxf(0.0, ground_y - slingshot_center.y - bird.bottom_offset() - AIM_GROUND_CLEARANCE)
	var full_drop := _tension.normalized().y * max_tension
	var offset := _tension
	if full_drop > max_drop:
		offset *= max_drop / full_drop
	bird.global_position = slingshot_center + offset
	for reserve in reserve_birds:
		var distance := bird.global_position.distance_to(reserve.global_position)
		reserve.modulate.a = smoothstep(0.0, 48.0, distance)
	_place_pocket(to_local(bird.global_position) + _pocket_offset)


func launch_bird() -> void:
	is_dragging = false
	if not bird:
		return

	if _tension.length() < min_tension:
		cancel_aim()
		return
	bird.launch(-_tension * impulse_force)


func cancel_aim() -> void:
	_reset_drag()
	if is_instance_valid(bird):
		bird.global_position = slingshot_center
		_place_pocket(_pocket_offset)


func _reset_drag() -> void:
	is_dragging = false
	_tension = Vector2.ZERO
	for reserve in reserve_birds:
		reserve.modulate.a = 1.0


func _on_bird_launched(projectile: Bird) -> void:
	projectile.z_index = 0
	bird = null
	_reset_drag()
	_place_pocket(EMPTY_POCKET_POSITION)
	bird_launched.emit(projectile)
	if reserve_birds.is_empty():
		return

	var next_bird: Bird = reserve_birds.pop_front()
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(next_bird, "global_position", slingshot_center, 0.3)
	tween.tween_callback(_seat_bird.bind(next_bird))


func _seat_bird(next_bird: Bird) -> void:
	bird = next_bird
	bird.z_index = 1
	bird.global_position = slingshot_center
	_place_pocket(_pocket_offset)
	bird.launched.connect(_on_bird_launched.bind(bird), CONNECT_ONE_SHOT)


func _place_pocket(at_position: Vector2) -> void:
	_pocket.position = at_position
	# Only the drawing order changes. Each fork keeps its own end of the pouch.
	_left_band.z_index = 0 if at_position.x < 0.0 else 2
	_right_band.z_index = 2 if at_position.x < 0.0 else 0
	_left_band.set_point_position(1, at_position + _pocket.get_point_position(0))
	$LeftBand/Surface.points = _left_band.points
	var last := _pocket.get_point_count() - 1
	_right_band.set_point_position(1, at_position + _pocket.get_point_position(last))
	$RightBand/Surface.points = _right_band.points
