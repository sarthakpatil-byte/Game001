class_name Interactable
extends Node
## Reusable interaction contract attached to or extended by interactive
## world objects (doors, light switches, evidence items, notes, gear).

signal interacted(actor: Node)
signal prompt_updated(new_prompt: String)

@export var prompt_text: String = "Interact"
@export var interaction_enabled: bool = true
@export var one_shot: bool = false

var _has_triggered: bool = false


func can_interact(_actor: Node) -> bool:
	if not interaction_enabled:
		return false
	if one_shot and _has_triggered:
		return false
	return true


func get_prompt(_actor: Node) -> String:
	return prompt_text


func interact(actor: Node) -> void:
	if not can_interact(actor):
		return
	_has_triggered = true
	_on_interact(actor)
	interacted.emit(actor)


func set_prompt_text(new_text: String) -> void:
	prompt_text = new_text
	prompt_updated.emit(new_text)


## Override in subclasses for object-specific behavior.
func _on_interact(_actor: Node) -> void:
	pass
