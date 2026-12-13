class_name PlayerController
extends CharacterBody3D
## First-person CharacterBody3D controller.
## Simulation is separated from hardware input via InputProvider so future
## authoritative server reconciliation can drive apply_movement() directly.

signal step_taken(is_sprinting: bool)
signal crouch_changed(is_crouching: bool)

@export var walk_speed: float = 3.2
@export var sprint_speed: float = 5.1
@export var crouch_speed: float = 1.9
@export var acceleration: float = 12.0
@export var friction: float = 10.0
@export var gravity: float = 18.0
@export var noclip_speed: float = 7.0

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var camera_controller: CameraController = $CameraController
@onready var input_provider: InputProvider = $InputProvider
@onready var equipment_manager: EquipmentManager = $CameraController/Camera3D/EquipmentMount/EquipmentManager
@onready var interaction_raycast: InteractionRaycast = $CameraController/Camera3D/InteractionRaycast

var is_crouching: bool = false
var _spawn_transform: Transform3D
var _step_distance_accum: float = 0.0
var _standing_capsule_height: float = 1.75
var _crouch_capsule_height: float = 1.15


func _ready() -> void:
	_spawn_transform = global_transform
	input_provider.crouch_toggle_requested.connect(_on_crouch_toggle_requested)
	input_provider.flashlight_toggle_requested.connect(_on_flashlight_toggle_requested)
	input_provider.tool_switch_requested.connect(_on_tool_switch_requested)
	input_provider.interact_requested.connect(_on_interact_requested)
	input_provider.pause_requested.connect(_on_pause_requested)

	DebugManager.noclip_changed.connect(_on_noclip_changed)
	GameStateManager.reset_player_requested.connect(reset_to_spawn)

	step_taken.connect(_on_step_taken)
	interaction_raycast.set_actor(self)


func _process(delta: float) -> void:
	if not GameStateManager.is_gameplay_active():
		return

	var look_delta := input_provider.consume_look_delta()
	if look_delta.length_squared() > 0.0:
		camera_controller.apply_look_delta(look_delta)

	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	camera_controller.update_posture_and_bob(horiz_speed, is_crouching, is_on_floor(), delta)
	DebugManager.player_position = global_position
	DebugManager.player_velocity = velocity


func _physics_process(delta: float) -> void:
	if not GameStateManager.is_gameplay_active():
		return

	var move_input := input_provider.get_move_vector()
	var wants_sprint := input_provider.is_sprinting() and not is_crouching
	apply_movement(move_input, wants_sprint, delta)


func apply_movement(move_input: Vector2, wants_sprint: bool, delta: float) -> void:
	if DebugManager.noclip_enabled:
		var cam_basis := camera_controller.get_camera().global_transform.basis
		var fly_dir := (cam_basis * Vector3(move_input.x, 0.0, move_input.y)).normalized()
		global_position += fly_dir * noclip_speed * delta
		velocity = Vector3.ZERO
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	var yaw_basis := camera_controller.get_yaw_basis()
	var wish_dir := (yaw_basis * Vector3(move_input.x, 0.0, move_input.y)).normalized()

	var target_speed := walk_speed
	if is_crouching:
		target_speed = crouch_speed
	elif wants_sprint and move_input.y < -0.1:
		target_speed = sprint_speed

	var target_vel := wish_dir * target_speed
	var accel := acceleration if wish_dir.length_squared() > 0.001 else friction
	velocity.x = lerpf(velocity.x, target_vel.x, clampf(accel * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, target_vel.z, clampf(accel * delta, 0.0, 1.0))

	move_and_slide()

	if is_on_floor():
		var horiz_speed := Vector2(velocity.x, velocity.z).length()
		if horiz_speed > 0.4:
			_step_distance_accum += horiz_speed * delta
			var step_stride := 1.45 if wants_sprint else 1.2
			if _step_distance_accum >= step_stride:
				_step_distance_accum = 0.0
				step_taken.emit(wants_sprint)
		else:
			_step_distance_accum = 0.35


func reset_to_spawn() -> void:
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	camera_controller.reset_orientation(0.0)


func _on_crouch_toggle_requested() -> void:
	is_crouching = not is_crouching
	var capsule := collision_shape.shape as CapsuleShape3D
	if capsule != null:
		capsule.height = _crouch_capsule_height if is_crouching else _standing_capsule_height
		collision_shape.position.y = capsule.height * 0.5
	crouch_changed.emit(is_crouching)


func _on_flashlight_toggle_requested() -> void:
	equipment_manager.trigger_flashlight_toggle()


func _on_tool_switch_requested() -> void:
	equipment_manager.cycle_tool()


func _on_interact_requested() -> void:
	interaction_raycast.try_interact()


func _on_pause_requested() -> void:
	GameStateManager.toggle_pause()


func _on_noclip_changed(enabled: bool) -> void:
	collision_shape.disabled = enabled


func _on_step_taken(is_sprinting: bool) -> void:
	var vol := -3.5 if is_sprinting else -8.0
	AudioManager.play_sfx("footstep", 0.09, vol)
