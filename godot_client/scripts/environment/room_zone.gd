class_name RoomZone
extends Area3D
## Spatial trigger defining an indoor room boundary. Updates GameStateManager
## and AudioManager ambient profile when the local player enters.

@export var room_name: String = "Unnamed Room"


@onready var _collision_shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group("room_zones")
	body_entered.connect(_on_body_entered)


func contains_world_point(world_pos: Vector3) -> bool:
	if _collision_shape == null or not (_collision_shape.shape is BoxShape3D):
		return false
	var box := _collision_shape.shape as BoxShape3D
	var local_pos := _collision_shape.to_local(world_pos)
	var half := box.size * 0.5
	return (
		absf(local_pos.x) <= half.x
		and absf(local_pos.y) <= half.y
		and absf(local_pos.z) <= half.z
	)


func _on_body_entered(body: Node3D) -> void:
	if body is PlayerController:
		GameStateManager.set_current_room(room_name)
		AudioManager.set_ambient_room_profile(room_name)
