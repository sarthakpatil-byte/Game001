extends Node
## Scalable graphics configuration for heterogeneous Android hardware.
## Adjusts viewport scaling, shadow quality, MSAA, and environment effects.

enum QualityPreset {
	LOW,
	MEDIUM,
	HIGH,
}

signal settings_applied(preset: QualityPreset)

const SETTINGS_PATH := "user://settings.cfg"

const PRESET_NAMES := {
	QualityPreset.LOW: "Low (Battery / Entry Android)",
	QualityPreset.MEDIUM: "Medium (Balanced Android)",
	QualityPreset.HIGH: "High (Flagship Android)",
}

var current_preset: QualityPreset = QualityPreset.MEDIUM
var render_scale: float = 0.85
var shadows_enabled: bool = true
var target_fps: int = 60
var touch_sensitivity: float = 0.28
var invert_y: bool = false
var show_touch_controls_on_desktop: bool = true

var _world_environment: WorldEnvironment = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()


func load_settings() -> void:
	var default_preset := QualityPreset.MEDIUM if OS.has_feature("android") else QualityPreset.HIGH
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		apply_preset(default_preset, false)
		return

	var saved_preset := clampi(int(cfg.get_value("graphics", "preset", int(default_preset))), 0, 2) as QualityPreset
	apply_preset(saved_preset, false)

	if cfg.has_section_key("graphics", "render_scale"):
		apply_render_scale(float(cfg.get_value("graphics", "render_scale", render_scale)), false)

	touch_sensitivity = clampf(float(cfg.get_value("controls", "touch_sensitivity", touch_sensitivity)), 0.1, 0.8)
	invert_y = bool(cfg.get_value("controls", "invert_y", invert_y))
	show_touch_controls_on_desktop = bool(cfg.get_value("controls", "show_touch_controls_on_desktop", show_touch_controls_on_desktop))
	settings_applied.emit(current_preset)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("graphics", "preset", int(current_preset))
	cfg.set_value("graphics", "render_scale", render_scale)
	cfg.set_value("controls", "touch_sensitivity", touch_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("controls", "show_touch_controls_on_desktop", show_touch_controls_on_desktop)
	cfg.save(SETTINGS_PATH)


func register_world_environment(world_env: WorldEnvironment) -> void:
	_world_environment = world_env
	_apply_environment_settings()


func apply_preset(preset: QualityPreset, save: bool = true) -> void:
	current_preset = preset
	match preset:
		QualityPreset.LOW:
			render_scale = 0.65
			shadows_enabled = false
			target_fps = 30
			_set_viewport_msaa(Viewport.MSAA_DISABLED)
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
		QualityPreset.MEDIUM:
			render_scale = 0.85
			shadows_enabled = true
			target_fps = 60
			_set_viewport_msaa(Viewport.MSAA_DISABLED)
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
		QualityPreset.HIGH:
			render_scale = 1.0
			shadows_enabled = true
			target_fps = 60
			_set_viewport_msaa(Viewport.MSAA_2X)
			RenderingServer.directional_shadow_atlas_set_size(4096, true)

	apply_render_scale(render_scale, false)
	Engine.max_fps = target_fps
	_apply_environment_settings()
	_apply_scene_light_shadows()
	if save:
		save_settings()
	settings_applied.emit(current_preset)


func apply_render_scale(scale_value: float, save: bool = true) -> void:
	render_scale = clampf(scale_value, 0.5, 1.0)
	var viewport := get_viewport()
	if viewport != null:
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		viewport.scaling_3d_scale = render_scale
	if save:
		save_settings()


func set_touch_sensitivity(value: float, save: bool = true) -> void:
	touch_sensitivity = clampf(value, 0.1, 0.8)
	if save:
		save_settings()


func set_invert_y(enabled: bool, save: bool = true) -> void:
	invert_y = enabled
	if save:
		save_settings()


func set_show_touch_controls_on_desktop(enabled: bool, save: bool = true) -> void:
	show_touch_controls_on_desktop = enabled
	if save:
		save_settings()


func cycle_preset() -> void:
	var next_index := (int(current_preset) + 1) % 3
	apply_preset(next_index as QualityPreset)


func get_preset_label() -> String:
	return PRESET_NAMES.get(current_preset, "Medium")


func _set_viewport_msaa(msaa_mode: Viewport.MSAA) -> void:
	var viewport := get_viewport()
	if viewport != null:
		viewport.msaa_3d = msaa_mode


func _apply_environment_settings() -> void:
	if _world_environment == null or _world_environment.environment == null:
		return
	var env := _world_environment.environment
	match current_preset:
		QualityPreset.LOW:
			env.glow_enabled = false
			env.ssao_enabled = false
			env.fog_enabled = true
		QualityPreset.MEDIUM:
			env.glow_enabled = true
			env.ssao_enabled = false
			env.fog_enabled = true
		QualityPreset.HIGH:
			env.glow_enabled = true
			env.ssao_enabled = true
			env.fog_enabled = true


func _apply_scene_light_shadows() -> void:
	var root := get_tree().current_scene
	if root == null:
		return
	_toggle_shadows_recursive(root)


func _toggle_shadows_recursive(node: Node) -> void:
	if node is Light3D:
		var light := node as Light3D
		if light.has_meta("always_cast_shadow") and bool(light.get_meta("always_cast_shadow")):
			light.shadow_enabled = shadows_enabled
		elif light is SpotLight3D:
			light.shadow_enabled = shadows_enabled
	for child in node.get_children():
		_toggle_shadows_recursive(child)
