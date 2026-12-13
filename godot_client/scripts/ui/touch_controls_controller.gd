class_name TouchControlsController
extends Control
## Manages Android touchscreen controls: left virtual joystick, right-side
## multi-touch camera drag pad, and tactile action buttons.

@onready var joystick: VirtualJoystick = %VirtualJoystick
@onready var interact_button: Button = %InteractButton
@onready var flashlight_button: Button = %FlashlightButton
@onready var crouch_button: Button = %CrouchButton
@onready var sprint_button: Button = %SprintButton
@onready var pause_button: Button = %PauseButton
@onready var debug_button: Button = %DebugButton
@onready var look_zone: Control = %LookZone

var _input_provider: InputProvider = null
var _look_touch_index: int = -1
var _sprint_toggled: bool = false
var _crouch_toggled: bool = false


func _ready() -> void:
	joystick.output_changed.connect(_on_joystick_output)
	interact_button.pressed.connect(_on_interact_pressed)
	flashlight_button.pressed.connect(_on_flashlight_pressed)
	crouch_button.pressed.connect(_on_crouch_pressed)
	sprint_button.pressed.connect(_on_sprint_pressed)
	pause_button.pressed.connect(_on_pause_pressed)
	debug_button.pressed.connect(_on_debug_pressed)

	interact_button.visible = false
	GameStateManager.state_changed.connect(_on_game_state_changed)
	_refresh_visibility()


func bind_input_provider(provider: InputProvider) -> void:
	_input_provider = provider


func set_interact_prompt(prompt_text: String) -> void:
	if prompt_text.is_empty():
		interact_button.visible = false
	else:
		interact_button.text = prompt_text
		interact_button.visible = true


func set_flashlight_state(is_on: bool) -> void:
	flashlight_button.text = "LIGHT: ON" if is_on else "LIGHT: OFF"


func _input(event: InputEvent) -> void:
	if not visible or not GameStateManager.is_gameplay_active():
		_look_touch_index = -1
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _look_touch_index == -1 and _is_valid_look_touch(touch.position):
				_look_touch_index = touch.index
		elif touch.index == _look_touch_index:
			_look_touch_index = -1

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _look_touch_index and _input_provider != null:
			_input_provider.add_touch_look_delta(drag.relative)


func _is_valid_look_touch(pos: Vector2) -> bool:
	if not look_zone.get_global_rect().has_point(pos):
		return false
	for btn in [interact_button, flashlight_button, crouch_button, sprint_button, pause_button, debug_button]:
		if btn.visible and btn.get_global_rect().has_point(pos):
			return false
	return true


func _on_joystick_output(vec: Vector2) -> void:
	if _input_provider != null:
		_input_provider.set_touch_move_vector(vec)


func _on_interact_pressed() -> void:
	if _input_provider != null:
		_input_provider.trigger_touch_interact()


func _on_flashlight_pressed() -> void:
	if _input_provider != null:
		_input_provider.trigger_touch_flashlight()


func _on_crouch_pressed() -> void:
	_crouch_toggled = not _crouch_toggled
	crouch_button.text = "STAND" if _crouch_toggled else "CROUCH"
	if _input_provider != null:
		_input_provider.trigger_touch_crouch()


func _on_sprint_pressed() -> void:
	_sprint_toggled = not _sprint_toggled
	sprint_button.text = "SPRINT: ON" if _sprint_toggled else "SPRINT"
	if _input_provider != null:
		_input_provider.set_touch_sprint(_sprint_toggled)


func _on_pause_pressed() -> void:
	if _input_provider != null:
		_input_provider.trigger_touch_pause()


func _on_debug_pressed() -> void:
	DebugManager.toggle_debug_overlay()


func _on_game_state_changed(_prev: GameStateManager.GameState, _next: GameStateManager.GameState) -> void:
	_refresh_visibility()


func _refresh_visibility() -> void:
	var is_playing := GameStateManager.is_gameplay_active()
	var touch_enabled := DisplayServer.is_touchscreen_available() or GraphicsSettings.show_touch_controls_on_desktop
	visible = is_playing and touch_enabled
