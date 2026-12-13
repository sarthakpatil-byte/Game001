class_name InputProvider
extends Node
## Unified input abstraction combining desktop (keyboard/mouse) and Android
## touchscreen controls. Keeps movement, camera, interaction, and equipment
## decoupled from hardware-specific input events.

signal interact_requested()
signal flashlight_toggle_requested()
signal crouch_toggle_requested()
signal tool_switch_requested()
signal journal_toggle_requested()
signal pause_requested()

@export var mouse_sensitivity: float = 0.0024

var _touch_move_vector: Vector2 = Vector2.ZERO
var _touch_look_delta: Vector2 = Vector2.ZERO
var _mouse_look_delta: Vector2 = Vector2.ZERO
var _touch_sprint_held: bool = false
var _last_pause_frame: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_emit_pause_requested()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_emit_pause_requested()
		get_viewport().set_input_as_handled()
		return

	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_BACK:
			_emit_pause_requested()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("toggle_journal"):
		var state := GameStateManager.current_state
		if state == GameStateManager.GameState.PLAYING or state == GameStateManager.GameState.JOURNAL:
			journal_toggle_requested.emit()
			get_viewport().set_input_as_handled()
			return

	if not GameStateManager.is_gameplay_active():
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		_mouse_look_delta += motion.relative * mouse_sensitivity

	if event.is_action_pressed("interact"):
		interact_requested.emit()
	elif event.is_action_pressed("toggle_flashlight"):
		flashlight_toggle_requested.emit()
	elif event.is_action_pressed("crouch"):
		crouch_toggle_requested.emit()
	elif event.is_action_pressed("switch_tool"):
		tool_switch_requested.emit()


func get_move_vector() -> Vector2:
	if not GameStateManager.is_gameplay_active():
		return Vector2.ZERO

	var keyboard_move := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if keyboard_move.length_squared() > 0.001:
		return keyboard_move.limit_length(1.0)
	return _touch_move_vector.limit_length(1.0)


func is_sprinting() -> bool:
	if not GameStateManager.is_gameplay_active():
		return false
	return Input.is_action_pressed("sprint") or _touch_sprint_held


func consume_look_delta() -> Vector2:
	if not GameStateManager.is_gameplay_active():
		_mouse_look_delta = Vector2.ZERO
		_touch_look_delta = Vector2.ZERO
		return Vector2.ZERO

	var touch_rad := _touch_look_delta * (GraphicsSettings.touch_sensitivity * 0.015)
	var combined := _mouse_look_delta + touch_rad
	_mouse_look_delta = Vector2.ZERO
	_touch_look_delta = Vector2.ZERO

	if GraphicsSettings.invert_y:
		combined.y = -combined.y
	return combined


func set_touch_move_vector(vec: Vector2) -> void:
	_touch_move_vector = vec


func add_touch_look_delta(delta: Vector2) -> void:
	_touch_look_delta += delta


func set_touch_sprint(active: bool) -> void:
	_touch_sprint_held = active


func trigger_touch_interact() -> void:
	if GameStateManager.is_gameplay_active():
		interact_requested.emit()


func trigger_touch_flashlight() -> void:
	if GameStateManager.is_gameplay_active():
		flashlight_toggle_requested.emit()


func trigger_touch_crouch() -> void:
	if GameStateManager.is_gameplay_active():
		crouch_toggle_requested.emit()


func trigger_touch_switch_tool() -> void:
	if GameStateManager.is_gameplay_active():
		tool_switch_requested.emit()


func trigger_touch_journal() -> void:
	var state := GameStateManager.current_state
	if state == GameStateManager.GameState.PLAYING or state == GameStateManager.GameState.JOURNAL:
		journal_toggle_requested.emit()


func trigger_touch_pause() -> void:
	_emit_pause_requested()


func _emit_pause_requested() -> void:
	var frame := Engine.get_process_frames()
	if _last_pause_frame == frame:
		return
	_last_pause_frame = frame
	pause_requested.emit()
