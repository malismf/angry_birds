@tool
extends Resource
class_name BlockMaterial

enum Shape { CUBE, BEAM, PILLAR }

## Mass of a 24 x 24 block, scaled by the selected shape's area.
@export_range(0.01, 5.0, 0.01, "or_greater") var mass_per_cell: float = 0.7
## Health of a 24 x 24 block, scaled by the square root of the shape's area in cells.
@export_range(1.0, 2000.0, 1.0, "or_greater") var base_health: float = 420.0
@export_range(0.0, 1.0, 0.01) var friction: float = 0.85

@export_storage var cube_texture: Texture2D
@export_storage var cube_cracked_texture: Texture2D
@export_storage var beam_texture: Texture2D
@export_storage var beam_cracked_texture: Texture2D
@export_storage var pillar_texture: Texture2D
@export_storage var pillar_cracked_texture: Texture2D


func get_block_texture(shape: Shape, cracked := false) -> Texture2D:
	match shape:
		Shape.BEAM:
			return beam_cracked_texture if cracked else beam_texture
		Shape.PILLAR:
			return pillar_cracked_texture if cracked else pillar_texture
		_:
			return cube_cracked_texture if cracked else cube_texture
