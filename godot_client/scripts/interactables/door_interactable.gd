class_name DoorInteractable
extends Interactable
## Hinged door controller supporting open/close swing tweening and locked state.

@export var hinge_node: Node3D
@export var open_angle_deg: float = 92.0
@export var swing_duration: float = 0.42
@export var is_locked: bool = false
@export var starts_open: bool = false

var _is_open: bool = false
var _tween: Tween = null


func _ready() -> void:
	add_to_group("doors")
	_is_open = starts_open
	if hinge_node != null and _is_open:
		hinge_node.rotation_degrees.y = open_angle_deg
	_refresh_prompt()


func _on_interact(_actor: Node) -> void:
	if is_locked:
		AudioManager.play_sfx("locked_rattle", 0.05, -5.0)
		GameStateManager.open_inspection("Locked Front Door", "The heavy entry door is bolted from the outside. Finish documenting the interior rooms.")
		return

	_is_open = not _is_open
	AudioManager.play_sfx("door_creak", 0.08, -4.0)
	_animate_hinge()
	_refresh_prompt()


func ghost_trigger_move() -> void:
	if is_locked:
		AudioManager.play_sfx("locked_rattle", 0.06, -6.0)
		return
	_is_open = not _is_open
	AudioManager.play_sfx("door_creak", 0.12, -5.0)
	_animate_hinge()
	_refresh_prompt()


func ghost_ensure_open() -> void:
	if is_locked or _is_open:
		return
	_is_open = true
	AudioManager.play_sfx("door_creak", 0.1, -7.0)
	_animate_hinge()
	_refresh_prompt()


func get_world_position() -> Vector3:
	if hinge_node != null:
		return hinge_node.global_position
	var parent_3d := get_parent() as Node3D
	return parent_3d.global_position if parent_3d != null else Vector3.ZERO


func _animate_hinge() -> void:
	if hinge_node == null:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_CUBIC)
	_tween.set_ease(Tween.EASE_OUT)
	var target_y := open_angle_deg if _is_open else 0.0
	_tween.tween_property(hinge_node, "rotation_degrees:y", target_y, swing_duration)


func _refresh_prompt() -> void:
	if is_locked:
		set_prompt_text("Check Locked Door")
	elif _is_open:
		set_prompt_text("Close Door")
	else:
		set_prompt_text("Open Door")
