class_name LightSwitchInteractable
extends Interactable
## Wall switch controlling one or more OmniLight3D / SpotLight3D room lights.

@export var target_lights: Array[Light3D] = []
@export var switch_rocker: Node3D
@export var starts_on: bool = false

var _is_on: bool = false
var _flicker_remaining: float = 0.0
var _flicker_step_timer: float = 0.0


func _ready() -> void:
	add_to_group("light_switches")
	_is_on = starts_on
	_apply_light_state()


func _process(delta: float) -> void:
	if _flicker_remaining <= 0.0:
		return
	_flicker_remaining -= delta
	_flicker_step_timer -= delta
	if _flicker_remaining <= 0.0:
		_flicker_remaining = 0.0
		_apply_light_state()
		return
	if _flicker_step_timer <= 0.0:
		_flicker_step_timer = randf_range(0.05, 0.14)
		var pulse_on := randf() > 0.45
		for light in target_lights:
			if light != null:
				light.visible = pulse_on


func _on_interact(_actor: Node) -> void:
	_is_on = not _is_on
	_flicker_remaining = 0.0
	AudioManager.play_sfx("switch_click", 0.04, -5.0)
	_apply_light_state()


func flicker(duration: float = 1.6) -> void:
	if target_lights.is_empty():
		return
	_flicker_remaining = maxf(_flicker_remaining, duration)
	_flicker_step_timer = 0.0


func get_world_position() -> Vector3:
	for light in target_lights:
		if light != null:
			return light.global_position
	var parent_3d := get_parent() as Node3D
	return parent_3d.global_position if parent_3d != null else Vector3.ZERO


func _apply_light_state() -> void:
	for light in target_lights:
		if light != null:
			light.visible = _is_on
	if switch_rocker != null:
		switch_rocker.rotation_degrees.x = -18.0 if _is_on else 18.0
	set_prompt_text("Turn Off Room Light" if _is_on else "Turn On Room Light")
