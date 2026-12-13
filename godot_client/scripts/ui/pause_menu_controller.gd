class_name PauseMenuController
extends Control
## Pause menu supporting resume, Android quality presets, render scaling,
## touch sensitivity, audio bus volumes, and scene/player reset.

@onready var resume_button: Button = %ResumeButton
@onready var preset_option: OptionButton = %QualityPresetOption
@onready var render_scale_slider: HSlider = %RenderScaleSlider
@onready var render_scale_value: Label = %RenderScaleValue
@onready var sensitivity_slider: HSlider = %SensitivitySlider
@onready var sensitivity_value: Label = %SensitivityValue
@onready var invert_y_check: CheckButton = %InvertYCheck
@onready var desktop_touch_check: CheckButton = %DesktopTouchCheck
@onready var master_vol_slider: HSlider = %MasterVolumeSlider
@onready var sfx_vol_slider: HSlider = %SFXVolumeSlider
@onready var ambient_vol_slider: HSlider = %AmbientVolumeSlider
@onready var reset_pos_button: Button = %ResetPositionButton
@onready var reload_scene_button: Button = %ReloadSceneButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	preset_option.clear()
	preset_option.add_item("Low (Battery / Entry Android)", GraphicsSettings.QualityPreset.LOW)
	preset_option.add_item("Medium (Balanced Android)", GraphicsSettings.QualityPreset.MEDIUM)
	preset_option.add_item("High (Flagship Android)", GraphicsSettings.QualityPreset.HIGH)

	resume_button.pressed.connect(_on_resume_pressed)
	preset_option.item_selected.connect(_on_preset_selected)
	render_scale_slider.value_changed.connect(_on_render_scale_changed)
	sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
	invert_y_check.toggled.connect(_on_invert_y_toggled)
	desktop_touch_check.toggled.connect(_on_desktop_touch_toggled)
	master_vol_slider.value_changed.connect(_on_master_volume_changed)
	sfx_vol_slider.value_changed.connect(_on_sfx_volume_changed)
	ambient_vol_slider.value_changed.connect(_on_ambient_volume_changed)
	reset_pos_button.pressed.connect(_on_reset_position_pressed)
	reload_scene_button.pressed.connect(_on_reload_scene_pressed)

	GameStateManager.state_changed.connect(_on_game_state_changed)
	GraphicsSettings.settings_applied.connect(_on_settings_applied)
	_sync_controls_from_settings()


func _sync_controls_from_settings() -> void:
	preset_option.selected = int(GraphicsSettings.current_preset)
	render_scale_slider.set_value_no_signal(GraphicsSettings.render_scale)
	render_scale_value.text = "%d%%" % int(round(GraphicsSettings.render_scale * 100.0))
	sensitivity_slider.set_value_no_signal(GraphicsSettings.touch_sensitivity)
	sensitivity_value.text = "%.2f" % GraphicsSettings.touch_sensitivity
	invert_y_check.set_pressed_no_signal(GraphicsSettings.invert_y)
	desktop_touch_check.set_pressed_no_signal(GraphicsSettings.show_touch_controls_on_desktop)
	master_vol_slider.set_value_no_signal(AudioManager.master_volume)
	sfx_vol_slider.set_value_no_signal(AudioManager.sfx_volume)
	ambient_vol_slider.set_value_no_signal(AudioManager.ambient_volume)


func _on_game_state_changed(_prev: GameStateManager.GameState, next_state: GameStateManager.GameState) -> void:
	visible = next_state == GameStateManager.GameState.PAUSED
	if visible:
		_sync_controls_from_settings()
		resume_button.grab_focus()


func _on_settings_applied(_preset: GraphicsSettings.QualityPreset) -> void:
	_sync_controls_from_settings()


func _on_resume_pressed() -> void:
	GameStateManager.set_state(GameStateManager.GameState.PLAYING)


func _on_preset_selected(index: int) -> void:
	GraphicsSettings.apply_preset(index as GraphicsSettings.QualityPreset)


func _on_render_scale_changed(value: float) -> void:
	GraphicsSettings.apply_render_scale(value)
	render_scale_value.text = "%d%%" % int(round(value * 100.0))


func _on_sensitivity_changed(value: float) -> void:
	GraphicsSettings.touch_sensitivity = value
	sensitivity_value.text = "%.2f" % value


func _on_invert_y_toggled(enabled: bool) -> void:
	GraphicsSettings.invert_y = enabled


func _on_desktop_touch_toggled(enabled: bool) -> void:
	GraphicsSettings.show_touch_controls_on_desktop = enabled


func _on_master_volume_changed(value: float) -> void:
	AudioManager.set_bus_volume(AudioManager.Bus.MASTER, value)


func _on_sfx_volume_changed(value: float) -> void:
	AudioManager.set_bus_volume(AudioManager.Bus.SFX, value)


func _on_ambient_volume_changed(value: float) -> void:
	AudioManager.set_bus_volume(AudioManager.Bus.AMBIENT, value)


func _on_reset_position_pressed() -> void:
	GameStateManager.request_player_reset()
	GameStateManager.set_state(GameStateManager.GameState.PLAYING)


func _on_reload_scene_pressed() -> void:
	GameStateManager.set_state(GameStateManager.GameState.PLAYING)
	get_tree().reload_current_scene()
