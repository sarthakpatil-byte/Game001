class_name CameraController
extends Node3D
## First-person camera controller handling yaw/pitch rotation, crouch eye
## height smoothing, and subtle walking head-bob.

@export var min_pitch_deg: float = -82.0
@export var max_pitch_deg: float = 82.0
@export var standing_eye_height: float = 1.62
@export var crouching_eye_height: float = 1.02
@export var height_lerp_speed: float = 10.0
@export var bob_frequency: float = 9.5
@export var bob_amplitude: float = 0.032

@onready var camera: Camera3D = $Camera3D

var _pitch: float = 0.0
var _yaw: float = 0.0
var _bob_timer: float = 0.0
var _current_eye_height: float = 1.62


func _ready() -> void:
	_current_eye_height = standing_eye_height
	position.y = _current_eye_height


func apply_look_delta(look_delta: Vector2) -> void:
	_yaw -= look_delta.x
	_pitch = clampf(
		_pitch - look_delta.y,
		deg_to_rad(min_pitch_deg),
		deg_to_rad(max_pitch_deg)
	)
	rotation.y = _yaw
	camera.rotation.x = _pitch


func update_posture_and_bob(horizontal_speed: float, is_crouching: bool, is_grounded: bool, delta: float) -> void:
	var target_height := crouching_eye_height if is_crouching else standing_eye_height
	_current_eye_height = lerpf(_current_eye_height, target_height, clampf(height_lerp_speed * delta, 0.0, 1.0))

	var bob_offset := Vector3.ZERO
	if is_grounded and horizontal_speed > 0.35:
		_bob_timer += delta * bob_frequency * clampf(horizontal_speed / 3.4, 0.6, 1.5)
		bob_offset.y = sin(_bob_timer) * bob_amplitude
		bob_offset.x = cos(_bob_timer * 0.5) * (bob_amplitude * 0.45)
	else:
		_bob_timer = 0.0

	position.y = _current_eye_height + bob_offset.y
	camera.position.x = lerpf(camera.position.x, bob_offset.x, clampf(12.0 * delta, 0.0, 1.0))


func get_yaw_basis() -> Basis:
	return Basis(Vector3.UP, _yaw)


func get_camera() -> Camera3D:
	return camera


func reset_orientation(yaw_rad: float = 0.0) -> void:
	_yaw = yaw_rad
	_pitch = 0.0
	rotation.y = _yaw
	camera.rotation.x = 0.0
