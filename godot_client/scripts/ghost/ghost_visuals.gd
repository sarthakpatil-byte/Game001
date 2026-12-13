class_name GhostVisuals
extends Node3D
## Client-side visual apparition and positional 3D audio presentation.
## Listens purely to GhostAIController signals so simulation remains headless-ready.

@export var ai_controller_path: NodePath = NodePath("..")

@onready var body_pivot: Node3D = $BodyPivot
@onready var core_mesh: MeshInstance3D = $BodyPivot/MonolithCore
@onready var crown_mesh: MeshInstance3D = $BodyPivot/CrownDiamond
@onready var halo_mesh: MeshInstance3D = $BodyPivot/OrbitHalo
@onready var left_fin: MeshInstance3D = $BodyPivot/LeftShard
@onready var right_fin: MeshInstance3D = $BodyPivot/RightShard
@onready var manifest_light: OmniLight3D = $BodyPivot/ManifestLight
@onready var positional_audio: AudioStreamPlayer3D = $PositionalAudio

var _ai: GhostAIController = null
var _base_color: Color = Color(0.52, 0.85, 1.0, 1.0)
var _core_material: StandardMaterial3D = null
var _accent_material: StandardMaterial3D = null
var _is_manifested: bool = false
var _is_hunting: bool = false
var _time_accum: float = 0.0
var _hunt_audio_timer: float = 0.0


func _ready() -> void:
	_setup_materials()
	_ai = get_node_or_null(ai_controller_path) as GhostAIController
	if _ai != null:
		_ai.profile_changed.connect(_on_profile_changed)
		_ai.manifest_changed.connect(_on_manifest_changed)
		_ai.event_triggered.connect(_on_event_triggered)
		_ai.hunt_warning_started.connect(_on_hunt_warning_started)
		_ai.hunt_chase_started.connect(_on_hunt_chase_started)
		_ai.hunt_ended.connect(_on_hunt_ended)
		if _ai.target_ghost != null:
			_on_profile_changed(_ai.target_ghost)
	_apply_visual_state(false, false)


func _process(delta: float) -> void:
	if not GameStateManager.is_gameplay_active():
		return

	_time_accum += delta
	var bob_speed := 5.6 if _is_hunting else 1.8
	var bob_amp := 0.09 if _is_hunting else 0.06
	body_pivot.position.y = 0.14 + sin(_time_accum * bob_speed) * bob_amp

	crown_mesh.rotation.y += delta * (3.2 if _is_hunting else 0.85)
	halo_mesh.rotation.z += delta * (4.0 if _is_hunting else 1.1)
	halo_mesh.rotation.x = 0.35 * sin(_time_accum * 1.4)

	if _is_hunting:
		var jitter_x := sin(_time_accum * 37.0) * 0.035
		var jitter_z := cos(_time_accum * 43.0) * 0.035
		body_pivot.position.x = jitter_x
		body_pivot.position.z = jitter_z
		manifest_light.visible = int(_time_accum * 16.0) % 2 == 0

		_hunt_audio_timer -= delta
		if _hunt_audio_timer <= 0.0:
			_hunt_audio_timer = 2.1
			_play_positional("ghost_hunt_alert", 0.92, -3.5)
	else:
		body_pivot.position.x = 0.0
		body_pivot.position.z = 0.0


func _setup_materials() -> void:
	_core_material = StandardMaterial3D.new()
	_core_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_core_material.roughness = 0.25
	_core_material.emission_enabled = true

	_accent_material = StandardMaterial3D.new()
	_accent_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_accent_material.roughness = 0.2
	_accent_material.emission_enabled = true

	core_mesh.set_surface_override_material(0, _core_material)
	crown_mesh.set_surface_override_material(0, _accent_material)
	halo_mesh.set_surface_override_material(0, _accent_material)
	left_fin.set_surface_override_material(0, _accent_material)
	right_fin.set_surface_override_material(0, _accent_material)


func _on_profile_changed(ghost_data: GhostTypeData) -> void:
	if ghost_data != null:
		_base_color = ghost_data.manifest_color
	_apply_visual_state(_is_manifested, _is_hunting)


func _on_manifest_changed(is_manifested: bool, is_hunting: bool) -> void:
	_apply_visual_state(is_manifested, is_hunting)


func _on_event_triggered(event_type: String, _world_pos: Vector3, _room_name: String) -> void:
	match event_type:
		"positional_sound":
			_play_positional("ghost_whisper", randf_range(0.88, 1.08), -2.0)
		"light_flicker":
			_play_positional("ghost_whisper", 1.24, -7.0)
		"door_move":
			_play_positional("ghost_whisper", 0.78, -6.5)


func _on_hunt_warning_started(_warning_duration_sec: float) -> void:
	_hunt_audio_timer = 1.6
	_play_positional("ghost_hunt_alert", 1.04, -1.5)


func _on_hunt_chase_started() -> void:
	_hunt_audio_timer = 0.2


func _on_hunt_ended() -> void:
	_apply_visual_state(false, false)


func _apply_visual_state(is_manifested: bool, is_hunting: bool) -> void:
	_is_manifested = is_manifested
	_is_hunting = is_hunting

	var tint := Color(0.95, 0.24, 0.28, 1.0) if is_hunting else _base_color
	var alpha := 0.20
	var emission_strength := 0.35

	if is_hunting:
		alpha = 0.92
		emission_strength = 2.6
	elif is_manifested:
		alpha = 0.78
		emission_strength = 1.65

	_core_material.albedo_color = Color(tint.r * 0.45, tint.g * 0.45, tint.b * 0.55, alpha)
	_core_material.emission = tint
	_core_material.emission_energy_multiplier = emission_strength

	_accent_material.albedo_color = Color(tint.r, tint.g, tint.b, minf(alpha + 0.08, 1.0))
	_accent_material.emission = tint
	_accent_material.emission_energy_multiplier = emission_strength * 1.35

	manifest_light.light_color = tint
	manifest_light.light_energy = 1.9 if is_hunting else 1.15
	manifest_light.visible = is_manifested or is_hunting


func _play_positional(stream_id: String, pitch: float, volume_db: float) -> void:
	var stream := AudioManager.get_stream(stream_id)
	if stream == null:
		return
	positional_audio.stop()
	positional_audio.stream = stream
	positional_audio.pitch_scale = pitch
	positional_audio.volume_db = volume_db
	positional_audio.play()
