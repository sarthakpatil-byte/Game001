extends Node
## Runtime debugging state & developer shortcuts for test builds.

signal debug_toggled(visible: bool)
signal fullbright_changed(enabled: bool)
signal noclip_changed(enabled: bool)
signal force_hunt_requested()

var debug_visible: bool = false
var fullbright_enabled: bool = false
var noclip_enabled: bool = false

var current_target_label: String = "None"
var player_position: Vector3 = Vector3.ZERO
var player_velocity: Vector3 = Vector3.ZERO
var flashlight_on: bool = false
var ghost_state_name: String = "IDLE"
var ghost_room_name: String = "Unknown"
var ghost_type_name: String = "None"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		if GameStateManager.current_state == GameStateManager.GameState.BOOT:
			return
		toggle_debug_overlay()


func toggle_debug_overlay() -> void:
	debug_visible = not debug_visible
	debug_toggled.emit(debug_visible)


func set_fullbright(enabled: bool) -> void:
	if fullbright_enabled == enabled:
		return
	fullbright_enabled = enabled
	fullbright_changed.emit(enabled)


func toggle_fullbright() -> void:
	set_fullbright(not fullbright_enabled)


func set_noclip(enabled: bool) -> void:
	if noclip_enabled == enabled:
		return
	noclip_enabled = enabled
	noclip_changed.emit(enabled)


func toggle_noclip() -> void:
	set_noclip(not noclip_enabled)


func request_force_hunt() -> void:
	force_hunt_requested.emit()


func reset_all() -> void:
	if debug_visible:
		debug_visible = false
		debug_toggled.emit(false)
	set_fullbright(false)
	set_noclip(false)
	current_target_label = "None"
	player_position = Vector3.ZERO
	player_velocity = Vector3.ZERO
	flashlight_on = false
	ghost_state_name = "IDLE"
	ghost_room_name = "Unknown"
	ghost_type_name = "None"
