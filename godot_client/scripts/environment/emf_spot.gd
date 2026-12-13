class_name EMFSpot
extends Marker3D
## Spatial electromagnetic anomaly spot sampled by EMFReaderEquipment.

@export var max_range: float = 6.0
@export_range(1, 5) var peak_level: int = 5
@export var respect_ghost_emf_cap: bool = true


func _ready() -> void:
	add_to_group("emf_spots")


func sample_level(world_pos: Vector3) -> int:
	var dist := global_position.distance_to(world_pos)
	if dist >= max_range:
		return 0

	var effective_peak := peak_level
	if respect_ghost_emf_cap and GameStateManager.target_ghost != null:
		effective_peak = mini(effective_peak, GameStateManager.target_ghost.max_emf_level)

	var proximity := clampf(1.0 - (dist / maxf(max_range, 0.01)), 0.0, 1.0)
	return clampi(int(ceil(proximity * float(effective_peak))), 1, effective_peak)
