class_name HUDController
extends Control
## Gameplay heads-up display: center reticle, interaction prompt, current room,
## evidence count, flashlight indicator, and note inspection modal.

@onready var reticle: ColorRect = %Reticle
@onready var prompt_label: Label = %PromptLabel
@onready var room_label: Label = %RoomLabel
@onready var evidence_label: Label = %EvidenceLabel
@onready var flashlight_label: Label = %FlashlightLabel
@onready var equipment_label: Label = %EquipmentLabel
@onready var hunt_warning_label: Label = %HuntWarningLabel
@onready var inspection_panel: PanelContainer = %InspectionPanel
@onready var inspection_title: Label = %InspectionTitle
@onready var inspection_body: Label = %InspectionBody
@onready var inspection_close_button: Button = %InspectionCloseButton

var _active_tool_id: String = "flashlight"
var _active_tool_name: String = "Flashlight"
var _emf_level: int = 0


func _ready() -> void:
	prompt_label.visible = false
	inspection_panel.visible = false
	hunt_warning_label.visible = false

	GameStateManager.room_changed.connect(_on_room_changed)
	GameStateManager.evidence_collected.connect(_on_evidence_collected)
	GameStateManager.inspection_requested.connect(_on_inspection_requested)
	GameStateManager.inspection_closed.connect(_on_inspection_closed)
	GameStateManager.state_changed.connect(_on_state_changed)
	inspection_close_button.pressed.connect(_on_close_inspection_pressed)

	_on_room_changed(GameStateManager.current_room)
	_update_evidence_label(GameStateManager.get_collected_evidence_count(), GameStateManager.total_evidence_target)
	_refresh_equipment_label()


func set_interaction_prompt(prompt: String) -> void:
	if prompt.is_empty():
		prompt_label.visible = false
		reticle.color = Color(0.92, 0.95, 0.98, 0.55)
		reticle.custom_minimum_size = Vector2(5, 5)
	else:
		prompt_label.text = "[E / Tap] %s" % prompt
		prompt_label.visible = true
		reticle.color = Color(0.38, 0.85, 0.98, 0.95)
		reticle.custom_minimum_size = Vector2(8, 8)


func set_flashlight_state(is_on: bool) -> void:
	flashlight_label.text = "Flashlight: ON" if is_on else "Flashlight: OFF"


func set_active_tool(item: EquipmentItem) -> void:
	if item == null:
		return
	_active_tool_id = item.item_id
	_active_tool_name = item.display_name
	_refresh_equipment_label()


func set_emf_level(level: int) -> void:
	_emf_level = level
	_refresh_equipment_label()


func set_hunt_warning(active: bool, is_chase: bool = false) -> void:
	hunt_warning_label.visible = active
	if active:
		hunt_warning_label.text = (
			"ENTITY HUNTING — EVADE!" if is_chase
			else "WARNING: HUNT STARTING — CREATE DISTANCE!"
		)


func _refresh_equipment_label() -> void:
	if _active_tool_id == "emf_reader":
		equipment_label.text = "Tool [Q]: EMF Reader (Level %d / 5)" % _emf_level
	else:
		equipment_label.text = "Tool [Q]: %s" % _active_tool_name


func _on_room_changed(room_name: String) -> void:
	room_label.text = "Location: %s" % room_name


func _on_evidence_collected(_item_id: String, collected: int, target: int) -> void:
	_update_evidence_label(collected, target)


func _update_evidence_label(collected: int, target: int) -> void:
	evidence_label.text = "Evidence: %d / %d" % [collected, target]


func _on_inspection_requested(title: String, body: String) -> void:
	inspection_title.text = title
	inspection_body.text = body
	inspection_panel.visible = true
	inspection_close_button.grab_focus()


func _on_inspection_closed() -> void:
	inspection_panel.visible = false


func _on_close_inspection_pressed() -> void:
	GameStateManager.close_inspection()


func _on_state_changed(_prev: GameStateManager.GameState, next_state: GameStateManager.GameState) -> void:
	visible = next_state == GameStateManager.GameState.PLAYING or next_state == GameStateManager.GameState.INSPECTING
