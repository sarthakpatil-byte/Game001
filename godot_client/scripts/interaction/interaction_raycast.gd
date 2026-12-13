class_name InteractionRaycast
extends RayCast3D
## Casts from the player camera along forward aim to detect Interactable
## objects on physics layer 3 ("Interactables") or child Interactable nodes.

signal target_changed(interactable: Interactable, prompt: String)

var _actor: Node = null
var _current_target: Interactable = null
var _last_prompt: String = ""


func _ready() -> void:
	enabled = true
	collide_with_areas = true
	collide_with_bodies = true


func set_actor(actor: Node) -> void:
	_actor = actor


func _physics_process(_delta: float) -> void:
	if not GameStateManager.is_gameplay_active():
		_clear_target()
		return

	force_raycast_update()
	var found: Interactable = null
	if is_colliding():
		var collider := get_collider()
		found = _resolve_interactable(collider)

	if found != null and not found.can_interact(_actor):
		found = null

	var next_prompt := found.get_prompt(_actor) if found != null else ""
	if found != _current_target or next_prompt != _last_prompt:
		_current_target = found
		_last_prompt = next_prompt
		DebugManager.current_target_label = found.name if found != null else "None"
		target_changed.emit(_current_target, _last_prompt)


func try_interact() -> void:
	if _current_target != null and _current_target.can_interact(_actor):
		_current_target.interact(_actor)
		var refreshed_prompt := _current_target.get_prompt(_actor) if _current_target.can_interact(_actor) else ""
		_last_prompt = refreshed_prompt
		target_changed.emit(_current_target if not refreshed_prompt.is_empty() else null, refreshed_prompt)


func _resolve_interactable(collider: Object) -> Interactable:
	if collider is Interactable:
		return collider as Interactable
	if collider is Node:
		var node := collider as Node
		for child in node.get_children():
			if child is Interactable:
				return child as Interactable
		var parent := node.get_parent()
		if parent is Interactable:
			return parent as Interactable
		if parent != null:
			for sibling in parent.get_children():
				if sibling is Interactable:
					return sibling as Interactable
	return null


func _clear_target() -> void:
	if _current_target != null or not _last_prompt.is_empty():
		_current_target = null
		_last_prompt = ""
		DebugManager.current_target_label = "None"
		target_changed.emit(null, "")
