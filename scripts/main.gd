extends Node2D

const MAX_CAMERA_PAN := 96.0
const FLIGHT_MARGIN := 64.0

var flight_bird: Bird

@onready var slingshot: Slingshot = $Node2D
@onready var camera: Camera2D = $FlightCamera


func _process(delta: float) -> void:
	if slingshot.is_dragging:
		return

	var target_x := 0.0
	if is_instance_valid(flight_bird):
		var view_size := get_viewport_rect().size
		var outside_view := (
			flight_bird.global_position.x > view_size.x + MAX_CAMERA_PAN + FLIGHT_MARGIN
			or flight_bird.global_position.y > view_size.y + FLIGHT_MARGIN
		)
		if flight_bird.sleeping or outside_view:
			flight_bird = null
		else:
			var distance := flight_bird.global_position.x - slingshot.global_position.x
			target_x = clampf(distance * 0.25, 0.0, MAX_CAMERA_PAN)

	camera.position.x = lerpf(camera.position.x, target_x, 1.0 - exp(-7.0 * delta))


func _on_bird_launched(projectile: Bird) -> void:
	flight_bird = projectile
