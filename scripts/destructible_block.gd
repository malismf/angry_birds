@tool
extends "res://scripts/impact_body.gd"

const CELL_SIZE := 24.0
const DEFAULT_MATERIAL := preload("res://assets/blocks/wood/wood.tres")

@export var block_shape: BlockMaterial.Shape = BlockMaterial.Shape.CUBE:
	set(value):
		block_shape = value
		if Engine.is_editor_hint():
			_update_geometry()

@export var block_material: BlockMaterial = DEFAULT_MATERIAL:
	set(value):
		block_material = value if value != null else DEFAULT_MATERIAL
		if Engine.is_editor_hint():
			_update_geometry()

var _max_health := 0.0
var _health := 0.0

@onready var _sprite: Sprite2D = $BlockSprite
@onready var _rectangle: RectangleShape2D = $CollisionShape2D.shape


func _ready() -> void:
	_update_geometry()
	if Engine.is_editor_hint():
		return

	var block_size := _rectangle.size
	var area_in_cells := block_size.x * block_size.y / (CELL_SIZE * CELL_SIZE)
	mass = block_material.mass_per_cell * area_in_cells
	_max_health = block_material.base_health * sqrt(area_in_cells)
	_health = _max_health

	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = block_material.friction
	super._ready()


func _update_geometry() -> void:
	if _sprite == null or _rectangle == null:
		return

	_sprite.texture = block_material.get_block_texture(block_shape)
	match block_shape:
		BlockMaterial.Shape.BEAM:
			_rectangle.size = Vector2(3.0, 1.0) * CELL_SIZE
		BlockMaterial.Shape.PILLAR:
			_rectangle.size = Vector2(1.0, 3.0) * CELL_SIZE
		_:
			_rectangle.size = Vector2.ONE * CELL_SIZE


func _apply_damage(damage: float) -> void:
	_health = maxf(_health - damage, 0.0)
	if _health == 0.0:
		for body in get_colliding_bodies():
			if body is RigidBody2D and body.sleeping:
				body.set_deferred("sleeping", false)
		var block_size := _rectangle.size
		var poof_scale := clampf(maxf(block_size.x, block_size.y) / 60.0, 0.65, 1.3)
		_disappear_with_poof(global_position, poof_scale)
	elif _health <= _max_health * 0.5:
		_sprite.texture = block_material.get_block_texture(block_shape, true)
