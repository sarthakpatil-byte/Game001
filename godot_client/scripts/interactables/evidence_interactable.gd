class_name EvidenceInteractable
extends Interactable
## Collectible or inspectable paranormal evidence object in the test house.

@export var evidence_id: String = "emf_log_01"
@export var evidence_title: String = "Field Recorder"
@export_multiline var inspection_note: String = "An abandoned audio recorder still warm to the touch."
@export var collect_on_interact: bool = true
@export var visual_root: Node3D

var _collected: bool = false


func _ready() -> void:
	set_prompt_text("Collect: %s" % evidence_title if collect_on_interact else "Inspect: %s" % evidence_title)


func can_interact(actor: Node) -> bool:
	if collect_on_interact and _collected:
		return false
	return super.can_interact(actor)


func _on_interact(_actor: Node) -> void:
	var resolved_note := GameStateManager.get_clue_for_evidence(evidence_id, inspection_note)
	if collect_on_interact:
		_collected = true
		GameStateManager.register_evidence(evidence_id, evidence_title, resolved_note)
		AudioManager.play_sfx("evidence_pickup", 0.04, -3.0)
		if visual_root != null:
			visual_root.visible = false
		var collider := get_parent() as CollisionObject3D
		if collider != null:
			collider.collision_layer = 0
		GameStateManager.open_inspection(evidence_title, resolved_note)
	else:
		AudioManager.play_sfx("switch_click", 0.03, -7.0)
		GameStateManager.open_inspection(evidence_title, resolved_note)
