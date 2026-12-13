class_name LightSwitchInteractable
extends Interactable
## Wall switch controlling one or more OmniLight3D / SpotLight3D room lights.

@export var target_lights: Array[Light3D] = []
@export var switch_rocker: Node3D
@export var starts_on: bool = false

var _is_on: bool = false


func _ready() -> void:
	_is_on = starts_on
	_apply_light_state()


func _on_interact(_actor: Node) -> void:
	_is_on = not _is_on
	AudioManager.play_sfx("switch_click", 0.04, -5.0)
	_apply_light_state()


func _apply_light_state() -> void:
	for light in target_lights:
		if light != null:
			light.visible = _is_on
	if switch_rocker != null:
		switch_rocker.rotation_degrees.x = -18.0 if _is_on else 18.0
	set_prompt_text("Turn Off Room Light" if _is_on else "Turn On Room Light")
