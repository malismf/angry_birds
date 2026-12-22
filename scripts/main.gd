extends Node2D
class_name GameLevel

const AIM_PAN_MIN := Vector2(-96.0, -112.0)
const AIM_PAN_MAX := Vector2(96.0, 72.0)
const FLIGHT_PAN_MIN := Vector2(-64.0, -136.0)
const FLIGHT_PAN_MAX := Vector2(192.0, 24.0)
const EXIT_MARGIN := 48.0
const AIM_ZOOM := 1.3
const AIM_FOCUS_OFFSET := Vector2(-60.0, 0.0)
const PAN_SPEED := 9.0
const ZOOM_SPEED := 12.0
const SETTLE_TIME := 1.0
const SETTLE_SPEED := 8.0
const FINAL_SHOT_TIMEOUT := 12.0

@export_range(1, 12, 1, "or_greater") var total_birds: int = 3
@export_file("*.tscn") var next_level := ""

var flight_bird: Bird
var camera_pan := Vector2.ZERO
var _bounds: Rect2
var _shots_fired := 0
var _quiet_time := 0.0
var _final_shot_time := 0.0
var _finished := false

@onready var slingshot: Slingshot = $Slingshot
@onready var camera: Camera2D = $FlightCamera
@onready var _result: CanvasLayer = $LevelResult
@onready var _bodies := find_children("*", "RigidBody2D", true, false)


func _enter_tree() -> void:
	var launcher: Slingshot = $Slingshot
	launcher.total_birds = total_birds


func _ready() -> void:
	var ground: TileMapLayer = $Ground
	var cells := ground.get_used_rect()
	var tile_size := ground.tile_set.tile_size
	var first := ground.position + Vector2(cells.position * tile_size)
	first.y = FLIGHT_PAN_MIN.y
	var end := ground.position + Vector2(cells.end * tile_size)
	_bounds = Rect2(first, end - first)
	var floor_shape: CollisionShape2D = $GroundCollision/CollisionShape2D
	var floor_rect := floor_shape.shape as RectangleShape2D
	slingshot.set_ground_height(floor_shape.global_position.y - floor_rect.size.y * 0.5)
	for body in _bodies:
		body.tree_exiting.connect(func(): _bodies.erase(body))
	get_viewport().size_changed.connect(_on_viewport_resized)
	_set_camera_view(Vector2.ZERO, 1.0)


func _on_viewport_resized() -> void:
	_set_camera_view(camera.position, camera.zoom.x)


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("open_menu"):
		get_tree().change_scene_to_file("res://scenes/ui/menu_ui.tscn")
		return

	var is_aiming := slingshot.is_dragging and is_instance_valid(slingshot.bird)
	var target_pan: Vector2
	if is_aiming:
		var pull := to_local(slingshot.bird.global_position) - slingshot.position
		target_pan = pull.clamp(AIM_PAN_MIN, AIM_PAN_MAX)
	else:
		target_pan = _flight_pan_target()
	camera_pan = camera_pan.lerp(target_pan, 1.0 - exp(-PAN_SPEED * delta))

	var target_zoom := AIM_ZOOM if is_aiming else 1.0
	var zoom_level := lerpf(camera.zoom.x, target_zoom, 1.0 - exp(-ZOOM_SPEED * delta))
	if absf(zoom_level - target_zoom) < 0.001:
		zoom_level = target_zoom

	_set_camera_view(camera_pan + _aim_zoom_offset(zoom_level), zoom_level)


func _aim_zoom_offset(zoom_level: float) -> Vector2:
	# The normal aiming view keeps its original left-shifted pivot.
	return (slingshot.position + AIM_FOCUS_OFFSET) * (1.0 - 1.0 / zoom_level)


func _on_aim_started() -> void:
	if not is_instance_valid(flight_bird):
		return

	flight_bird = null
	camera_pan = Vector2.ZERO
	_set_camera_view(_aim_zoom_offset(AIM_ZOOM), AIM_ZOOM)
	slingshot.rebase_aim_cursor()


func _set_camera_view(view_position: Vector2, zoom_level: float) -> void:
	var viewport_size := get_viewport_rect().size
	# A very wide or tall window must not expose space beyond the map.
	var minimum_zoom := viewport_size / _bounds.size
	zoom_level = maxf(zoom_level, maxf(minimum_zoom.x, minimum_zoom.y))
	var visible_size := viewport_size / zoom_level
	# FlightCamera uses the top-left corner as its anchor.
	var last_origin := (_bounds.end - visible_size).max(_bounds.position)
	view_position = view_position.clamp(_bounds.position, last_origin)

	if camera.position.is_equal_approx(view_position) and is_equal_approx(camera.zoom.x, zoom_level):
		return

	camera.zoom = Vector2.ONE * zoom_level
	camera.position = view_position
	camera.force_update_scroll()


func _flight_pan_target() -> Vector2:
	if not is_instance_valid(flight_bird):
		return Vector2.ZERO

	var bird_position := to_local(flight_bird.global_position)
	if flight_bird.sleeping or flight_bird.freeze or _outside_level(bird_position):
		flight_bird = null
		return Vector2.ZERO

	var flight_offset := (bird_position - slingshot.position) * 0.6
	var pan := flight_offset.clamp(FLIGHT_PAN_MIN, FLIGHT_PAN_MAX)
	# Keep following the bird when only part of the level fits in the window.
	var width := get_viewport_rect().size.x / camera.zoom.x
	var margin := minf(96.0, width * 0.25)
	pan.x = clampf(pan.x, bird_position.x - width + margin, bird_position.x - margin)
	return pan


func _on_bird_launched(projectile: Bird) -> void:
	flight_bird = projectile
	_shots_fired += 1


func _outside_level(point: Vector2) -> bool:
	# A high shot can still fall back into the level.
	return (
		point.x < _bounds.position.x - EXIT_MARGIN
		or point.x > _bounds.end.x + EXIT_MARGIN
		or point.y > _bounds.end.y + EXIT_MARGIN
	)


func _physics_process(delta: float) -> void:
	if _finished:
		return

	var squirrels_left := 0
	var moving := false
	for body: RigidBody2D in _bodies:
		if body.is_queued_for_deletion():
			continue
		if _outside_level(to_local(body.global_position)):
			body.queue_free()
			continue
		if body is Squirrel:
			squirrels_left += 1
		if not body.freeze and not body.sleeping and (
			body.linear_velocity.length_squared() > SETTLE_SPEED * SETTLE_SPEED
			or absf(body.angular_velocity) > 0.3
		):
			moving = true

	if squirrels_left == 0 and has_node("Squirrels"):
		_finish_level(true)
		return
	if _shots_fired < total_birds:
		return

	# All launched birds and collapsing structures can still hit a squirrel.
	_final_shot_time += delta
	_quiet_time = 0.0 if moving else _quiet_time + delta
	if _quiet_time >= SETTLE_TIME or _final_shot_time >= FINAL_SHOT_TIMEOUT:
		_finish_level(false)


func _finish_level(won: bool) -> void:
	_finished = true
	slingshot.set_process_input(false)
	slingshot.cancel_aim()
	if won:
		await get_tree().create_timer(0.5).timeout
	_result.open(won, next_level)
	process_mode = Node.PROCESS_MODE_DISABLED
