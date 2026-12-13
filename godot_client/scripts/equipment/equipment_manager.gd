class_name EquipmentManager
extends Node3D
## Manages equipped player gear slots without coupling directly to InputProvider
## or UI elements.

signal active_equipment_changed(item: EquipmentItem)
signal flashlight_state_changed(is_on: bool)

@export var sway_amount: float = 0.015
@export var sway_speed: float = 10.0

@onready var flashlight: FlashlightEquipment = $FlashlightEquipment

var _slots: Array[EquipmentItem] = []
var _active_index: int = 0
var _base_position: Vector3 = Vector3.ZERO


func _ready() -> void:
	_base_position = position
	for child in get_children():
		if child is EquipmentItem:
			var item := child as EquipmentItem
			_slots.append(item)
			item.unequip()

	if flashlight != null:
		flashlight.state_changed.connect(_on_flashlight_state_changed)

	if not _slots.is_empty():
		equip_slot(0)


func equip_slot(index: int) -> void:
	if index < 0 or index >= _slots.size():
		return
	for i in range(_slots.size()):
		if i == index:
			_slots[i].equip()
		else:
			_slots[i].unequip()
	_active_index = index
	active_equipment_changed.emit(_slots[_active_index])


func trigger_primary_action() -> void:
	if _slots.is_empty():
		return
	_slots[_active_index].primary_action()


func get_flashlight_state() -> bool:
	return flashlight != null and flashlight.is_active


func _on_flashlight_state_changed(is_on: bool) -> void:
	flashlight_state_changed.emit(is_on)
