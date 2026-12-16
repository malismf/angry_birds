extends Node2D
class_name LevelBlocks

const CELL_SIZE := 24.0
const SETTLING_TIME := 0.15
const DestructibleBlock := preload("res://scripts/destructible_block.gd")

const WOOD_CUBE := preload("res://assets/blocks/wood/cube_intact.png")
const WOOD_BEAM := preload("res://assets/blocks/wood/beam_intact.png")
const WOOD_PILLAR := preload("res://assets/blocks/wood/pillar_intact.png")
const ICE_CUBE := preload("res://assets/blocks/ice/cube_intact.png")
const ICE_BEAM := preload("res://assets/blocks/ice/beam_intact.png")
const ICE_PILLAR := preload("res://assets/blocks/ice/pillar_intact.png")
const STONE_CUBE := preload("res://assets/blocks/stone/cube_intact.png")
const STONE_BEAM := preload("res://assets/blocks/stone/beam_intact.png")
const STONE_PILLAR := preload("res://assets/blocks/stone/pillar_intact.png")

const CRACKED_TEXTURES := {
	WOOD_CUBE: preload("res://assets/blocks/wood/cube_cracked.png"),
	WOOD_BEAM: preload("res://assets/blocks/wood/beam_cracked.png"),
	WOOD_PILLAR: preload("res://assets/blocks/wood/pillar_cracked.png"),
	ICE_CUBE: preload("res://assets/blocks/ice/cube_cracked.png"),
	ICE_BEAM: preload("res://assets/blocks/ice/beam_cracked.png"),
	ICE_PILLAR: preload("res://assets/blocks/ice/pillar_cracked.png"),
	STONE_CUBE: preload("res://assets/blocks/stone/cube_cracked.png"),
	STONE_BEAM: preload("res://assets/blocks/stone/beam_cracked.png"),
	STONE_PILLAR: preload("res://assets/blocks/stone/pillar_cracked.png"),
}

# Each cell is a block's lower-left corner, counted up from the snow.
const LAYOUTS := {
	1: [
		{"texture": WOOD_PILLAR, "cell": Vector2i(25, 0)},
		{"texture": WOOD_PILLAR, "cell": Vector2i(27, 0)},
		{"texture": WOOD_BEAM, "cell": Vector2i(25, 3)},
		{"texture": WOOD_CUBE, "cell": Vector2i(26, 4)},
	],
	2: [
		{"texture": ICE_PILLAR, "cell": Vector2i(24, 0)},
		{"texture": ICE_PILLAR, "cell": Vector2i(26, 0)},
		{"texture": ICE_BEAM, "cell": Vector2i(24, 3)},
		{"texture": ICE_CUBE, "cell": Vector2i(25, 4)},
		{"texture": WOOD_CUBE, "cell": Vector2i(30, 0)},
		{"texture": WOOD_CUBE, "cell": Vector2i(31, 0)},
		{"texture": WOOD_CUBE, "cell": Vector2i(32, 0)},
		{"texture": WOOD_CUBE, "cell": Vector2i(31, 1)},
	],
	3: [
		{"texture": ICE_CUBE, "cell": Vector2i(24, 0)},
		{"texture": ICE_CUBE, "cell": Vector2i(26, 0)},
		{"texture": ICE_BEAM, "cell": Vector2i(24, 1)},
		{"texture": STONE_CUBE, "cell": Vector2i(29, 0)},
		{"texture": STONE_CUBE, "cell": Vector2i(31, 0)},
		{"texture": STONE_PILLAR, "cell": Vector2i(29, 1)},
		{"texture": STONE_PILLAR, "cell": Vector2i(31, 1)},
		{"texture": STONE_BEAM, "cell": Vector2i(29, 4)},
		{"texture": WOOD_PILLAR, "cell": Vector2i(29, 5)},
		{"texture": WOOD_PILLAR, "cell": Vector2i(31, 5)},
		{"texture": WOOD_BEAM, "cell": Vector2i(29, 8)},
		{"texture": ICE_CUBE, "cell": Vector2i(30, 9)},
	],
}


func build(level_number: int) -> void:
	for placement: Dictionary in LAYOUTS.get(level_number, LAYOUTS[1]):
		_add_block(placement.texture, placement.cell)


func _add_block(texture: Texture2D, cell: Vector2i) -> void:
	var size := texture.get_size()
	var lower_left := Vector2(cell.x, -cell.y) * CELL_SIZE
	var material := texture.resource_path.get_base_dir().get_file()
	var shape_name := texture.resource_path.get_file().get_slice("_", 0)

	var block := DestructibleBlock.new()
	block.name = (material + "_" + shape_name).to_pascal_case()
	block.position = lower_left + Vector2(size.x, -size.y) * 0.5
	block.configure(material, texture, CRACKED_TEXTURES[texture], CELL_SIZE)
	block.damage_start_frame = Engine.get_physics_frames() + ceili(SETTLING_TIME * Engine.physics_ticks_per_second)
	block.sleeping = true
	add_child(block, true)
