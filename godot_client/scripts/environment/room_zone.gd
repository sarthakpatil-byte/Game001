class_name RoomZone
extends Area3D
## Spatial trigger defining an indoor room boundary. Updates GameStateManager
## and AudioManager ambient profile when the local player enters.

@export var room_name: String = "Unnamed Room"


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is PlayerController:
		GameStateManager.set_current_room(room_name)
		AudioManager.set_ambient_room_profile(room_name)
