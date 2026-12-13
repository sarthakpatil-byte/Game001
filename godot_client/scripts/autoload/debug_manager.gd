extends Node
## Runtime debugging state & developer shortcuts for test builds.

signal debug_toggled(visible: bool)
signal fullbright_changed(enabled: bool)
signal noclip_changed(enabled: bool)

var debug_visible: bool = false
var fullbright_enabled: bool = false
var noclip_enabled: bool = false

var current_target_label: String = "None"
var player_position: Vector3 = Vector3.ZERO
var player_velocity: Vector3 = Vector3.ZERO
var flashlight_on: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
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
