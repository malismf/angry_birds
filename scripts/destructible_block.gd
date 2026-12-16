extends RigidBody2D

const MATERIALS := {
	"ice": {"mass_per_cell": 0.55, "health": 200.0},
	"wood": {"mass_per_cell": 1.0, "health": 650.0},
	"stone": {"mass_per_cell": 1.65, "health": 1500.0},
}
const MIN_IMPACT_SPEED := 300.0
const MIN_IMPACT_IMPULSE := 120.0

var damage_start_frame := 0

var _max_health := 0.0
var _health := 0.0
var _sprite: Sprite2D
var _cracked_texture: Texture2D
var _approaching_bodies: Dictionary[RID, bool] = {}
var _pending_impacts: Dictionary[RID, float] = {}


func configure(material: String, intact: Texture2D, cracked: Texture2D, cell_size: float) -> void:
	var properties: Dictionary = MATERIALS[material]
	var size := intact.get_size()
	var area_in_cells := size.x * size.y / (cell_size * cell_size)
	mass = properties.mass_per_cell * area_in_cells
	_max_health = properties.health * sqrt(area_in_cells)
	_health = _max_health
	_cracked_texture = cracked
	max_contacts_reported = 16
	contact_monitor = true

	_sprite = Sprite2D.new()
	_sprite.name = "BlockSprite"
	_sprite.texture = intact
	add_child(_sprite)

	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = rectangle
	add_child(collision)


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if Engine.get_physics_frames() < damage_start_frame or _health <= 0.0 or state.inverse_mass == 0.0:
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


func _apply_damage(damage: float) -> void:
	_health = maxf(_health - damage, 0.0)
	if _health == 0.0:
		for body in get_colliding_bodies():
			if body is RigidBody2D and body.sleeping:
				body.set_deferred("sleeping", false)
		queue_free()
	elif _health <= _max_health * 0.5:
		_sprite.texture = _cracked_texture
