class_name EquipmentItem
extends Node3D
## Reusable base class for handheld investigation gear (Flashlight, EMF Reader,
## Spirit Box, UV Light, etc.).

signal state_changed(is_active: bool)

@export var item_id: String = "equipment_base"
@export var display_name: String = "Equipment"

var is_equipped: bool = false
var is_active: bool = false


func equip() -> void:
	is_equipped = true
	visible = true


func unequip() -> void:
	is_equipped = false
	visible = false


func primary_action() -> void:
	set_active(not is_active)


func secondary_action() -> void:
	pass


func set_active(active: bool) -> void:
	if is_active == active:
		return
	is_active = active
	state_changed.emit(is_active)
