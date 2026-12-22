@tool
extends RigidBody2D

const POOF_SCENE := preload("res://scenes/poof.tscn")

# Let the solver settle the loaded stacks before damage starts.
const SETTLING_TIME := 0.35
const MIN_IMPACT_SPEED := 300.0
const MIN_IMPACT_IMPULSE := 120.0

var damage_start_frame := 0

var _approaching_bodies: Dictionary[RID, bool] = {}
var _pending_impacts: Dictionary[RID, float] = {}


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	damage_start_frame = Engine.get_physics_frames() + ceili(SETTLING_TIME * Engine.physics_ticks_per_second)
	max_contacts_reported = 16
	contact_monitor = true


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if (
		Engine.is_editor_hint()
		or Engine.get_physics_frames() < damage_start_frame
		or is_queued_for_deletion()
		or state.inverse_mass == 0.0
	):
		return

	var impulses: Dictionary[RID, float] = {}
	var approaching_bodies: Dictionary[RID, bool] = {}
	var impact_estimates: Dictionary[RID, float] = {}
	for index in state.get_contact_count():
		var collider := state.get_contact_collider(index)
		var normal := state.get_contact_local_normal(index)
		var normal_impulse := absf(state.get_contact_impulse(index).dot(normal))
		impulses[collider] = impulses.get(collider, 0.0) + normal_impulse

		var relative_velocity := state.get_contact_local_velocity_at_position(index)
		relative_velocity -= state.get_contact_collider_velocity_at_position(index)
		var closing_speed := -relative_velocity.dot(normal)
		if closing_speed < MIN_IMPACT_SPEED:
			continue
		approaching_bodies[collider] = true
		if _approaching_bodies.has(collider):
			continue

		var inverse_mass := state.inverse_mass
		var other_body := state.get_contact_collider_object(index) as RigidBody2D
		if other_body != null and not other_body.freeze:
			inverse_mass += 1.0 / other_body.mass
		var estimate := closing_speed / inverse_mass
		impact_estimates[collider] = maxf(impact_estimates.get(collider, 0.0), estimate)

	var damage := 0.0
	for collider in _pending_impacts:
		var estimate: float = _pending_impacts[collider]
		var reported: float = impulses.get(collider, 0.0)
		# A fast rebound may already be out of contact. The estimate also caps warm-started reports.
		var impulse := estimate if is_zero_approx(reported) else minf(reported, estimate)
		damage += maxf(impulse - MIN_IMPACT_IMPULSE, 0.0)

	_pending_impacts.clear()
	for collider in impact_estimates:
		var impulse := impulses[collider]
		if impulse > MIN_IMPACT_IMPULSE:
			# A sleeping block may first see the contact after the solver has recorded the hit.
			damage += impulse - MIN_IMPACT_IMPULSE
		else:
			_pending_impacts[collider] = impact_estimates[collider]
	_approaching_bodies = approaching_bodies
	if damage > 0.0:
		_apply_damage(damage)


func _apply_damage(_damage: float) -> void:
	pass


func _disappear_with_poof(world_position: Vector2, scale_multiplier := 1.0) -> void:
	if is_queued_for_deletion():
		return

	var poof := POOF_SCENE.instantiate() as AnimatedSprite2D
	poof.scale *= scale_multiplier
	get_parent().call_deferred(&"add_child", poof)
	poof.set_deferred(&"global_position", world_position)
	queue_free()
