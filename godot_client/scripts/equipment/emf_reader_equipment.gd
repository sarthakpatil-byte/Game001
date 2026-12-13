class_name EMFReaderEquipment
extends EquipmentItem
## Handheld 5-LED EMF reader reacting to distance from EMFSpot nodes.

signal level_changed(level: int)

const LED_COLORS := [
	Color(0.22, 0.92, 0.36, 1.0),
	Color(0.62, 0.92, 0.22, 1.0),
	Color(0.98, 0.86, 0.2, 1.0),
	Color(0.98, 0.52, 0.14, 1.0),
	Color(0.96, 0.18, 0.18, 1.0),
]
const BEEP_INTERVALS := [0.0, 0.95, 0.65, 0.40, 0.22, 0.11]

@onready var led_meshes: Array[MeshInstance3D] = [
	$Chassis/LED1,
	$Chassis/LED2,
	$Chassis/LED3,
	$Chassis/LED4,
	$Chassis/LED5,
]

var current_level: int = 0
var _led_materials: Array[StandardMaterial3D] = []
var _beep_timer: float = 0.0


func _ready() -> void:
	item_id = "emf_reader"
	display_name = "EMF Reader"
	_init_led_materials()
	_apply_led_visuals(0)


func _init_led_materials() -> void:
	_led_materials.clear()
	for i in range(led_meshes.size()):
		var mat := StandardMaterial3D.new()
		var col: Color = LED_COLORS[i]
		mat.albedo_color = col * 0.35
		mat.roughness = 0.35
		mat.emission = col
		mat.emission_enabled = false
		mat.emission_energy_multiplier = 0.0
		led_meshes[i].set_surface_override_material(0, mat)
		_led_materials.append(mat)


func equip() -> void:
	super.equip()
	set_active(true)
	_beep_timer = 0.05


func unequip() -> void:
	set_active(false)
	super.unequip()
	_set_level(0)


func _process(delta: float) -> void:
	if not is_equipped or not is_active or not GameStateManager.is_gameplay_active():
		return

	var sampled_level := _sample_nearby_emf()
	_set_level(sampled_level)

	if current_level > 0:
		_beep_timer -= delta
		if _beep_timer <= 0.0:
			AudioManager.play_emf_beep(current_level)
			_beep_timer = BEEP_INTERVALS[clampi(current_level, 1, 5)]
	else:
		_beep_timer = 0.05


func _sample_nearby_emf() -> int:
	var best := 0
	for node in get_tree().get_nodes_in_group("emf_spots"):
		if node is EMFSpot:
			var lvl := (node as EMFSpot).sample_level(global_position)
			if lvl > best:
				best = lvl
	for ghost_node in get_tree().get_nodes_in_group("ghost_ai"):
		if ghost_node.has_method("get_emf_level_at"):
			var ghost_lvl := int(ghost_node.call("get_emf_level_at", global_position))
			if ghost_lvl > best:
				best = ghost_lvl
	return best


func _set_level(new_level: int) -> void:
	if current_level == new_level:
		return
	current_level = new_level
	_apply_led_visuals(current_level)
	level_changed.emit(current_level)


func _apply_led_visuals(level: int) -> void:
	for i in range(_led_materials.size()):
		var active := i < level
		var mat := _led_materials[i]
		var col: Color = LED_COLORS[i]
		mat.albedo_color = col if active else col * 0.25
		mat.emission_enabled = active
		mat.emission_energy_multiplier = 2.6 if active else 0.0
