extends Node2D
class_name GameLevel

const AIM_PAN_MIN := Vector2(-96.0, -112.0)
const AIM_PAN_MAX := Vector2(96.0, 72.0)
const FLIGHT_PAN_MIN := Vector2(-64.0, -136.0)
const FLIGHT_PAN_MAX := Vector2(192.0, 24.0)
const FLIGHT_MARGIN := 64.0
const AIM_ZOOM := 1.3
const AIM_FOCUS_OFFSET := Vector2(-60.0, 0.0)
const PAN_SPEED := 9.0
const ZOOM_SPEED := 12.0

@export_range(1, 12, 1, "or_greater") var total_birds: int = 3

var flight_bird: Bird
var camera_pan := Vector2.ZERO

@onready var slingshot: Slingshot = $Slingshot
@onready var camera: Camera2D = $FlightCamera


func _enter_tree() -> void:
	var launcher: Slingshot = $Slingshot
	launcher.total_birds = total_birds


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
	if camera.position.is_equal_approx(view_position) and is_equal_approx(camera.zoom.x, zoom_level):
		return

	camera.zoom = Vector2.ONE * zoom_level
	camera.position = view_position
	camera.force_update_scroll()


func _flight_pan_target() -> Vector2:
	if not is_instance_valid(flight_bird):
		return Vector2.ZERO

	var view_size := get_viewport_rect().size
	var bird_position := to_local(flight_bird.global_position)
	var outside_view := (
		bird_position.x < FLIGHT_PAN_MIN.x - FLIGHT_MARGIN
		or bird_position.x > view_size.x + FLIGHT_PAN_MAX.x + FLIGHT_MARGIN
		or bird_position.y > view_size.y + FLIGHT_PAN_MAX.y + FLIGHT_MARGIN
	)
	if flight_bird.sleeping or flight_bird.freeze or outside_view:
		flight_bird = null
		return Vector2.ZERO

	var flight_offset := (bird_position - slingshot.position) * 0.6
	return flight_offset.clamp(FLIGHT_PAN_MIN, FLIGHT_PAN_MAX)


func _on_bird_launched(projectile: Bird) -> void:
	flight_bird = projectile
