class_name FlashlightEquipment
extends EquipmentItem
## Tactical paranormal investigation flashlight with SpotLight3D cone,
## subtle sway damping, and scalable shadow support.

@export var default_on: bool = true
@export var light_energy: float = 4.2
@export var light_range: float = 22.0
@export var spot_angle_deg: float = 34.0

@onready var spot_light: SpotLight3D = $SpotLight3D
@onready var flashlight_body: MeshInstance3D = $FlashlightBody
@onready var lens_mesh: MeshInstance3D = $FlashlightBody/LensMesh


func _ready() -> void:
	item_id = "flashlight"
	display_name = "Flashlight"
	spot_light.light_energy = light_energy
	spot_light.spot_range = light_range
	spot_light.spot_angle = spot_angle_deg
	spot_light.shadow_enabled = GraphicsSettings.shadows_enabled
	GraphicsSettings.settings_applied.connect(_on_graphics_settings_applied)
	set_active(default_on, false)


func equip() -> void:
	is_equipped = true
	visible = true
	if flashlight_body != null:
		flashlight_body.visible = true


func unequip() -> void:
	is_equipped = false
	visible = true
	if flashlight_body != null:
		flashlight_body.visible = false


func set_active(active: bool, play_audio: bool = true) -> void:
	if is_active == active and spot_light.visible == active:
		return
	is_active = active
	spot_light.visible = is_active
	DebugManager.flashlight_on = is_active
	_update_lens_emission()
	if play_audio:
		AudioManager.play_sfx("flashlight_click", 0.05, -5.0)
	state_changed.emit(is_active)


func _update_lens_emission() -> void:
	if lens_mesh == null:
		return
	var mat := lens_mesh.get_active_material(0) as StandardMaterial3D
	if mat != null:
		mat.emission_enabled = is_active
		mat.emission_energy_multiplier = 2.2 if is_active else 0.0


func _on_graphics_settings_applied(_preset: GraphicsSettings.QualityPreset) -> void:
	spot_light.shadow_enabled = GraphicsSettings.shadows_enabled
