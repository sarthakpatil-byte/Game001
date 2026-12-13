class_name TouchControlsController
extends Control
## Manages Android touchscreen controls: left virtual joystick, right-side
## multi-touch camera drag pad, and tactile action buttons.

@onready var joystick: TouchVirtualJoystick = %VirtualJoystick
@onready var interact_button: Button = %InteractButton
@onready var flashlight_button: Button = %FlashlightButton
@onready var tool_button: Button = %ToolButton
@onready var crouch_button: Button = %CrouchButton
@onready var sprint_button: Button = %SprintButton
@onready var journal_button: Button = %JournalButton
@onready var pause_button: Button = %PauseButton
@onready var debug_button: Button = %DebugButton
@onready var look_zone: Control = %LookZone

var _input_provider: InputProvider = null
var _look_touch_index: int = -1
var _button_touches: Dictionary = {}
var _last_touch_press_msec: Dictionary = {}
var _sprint_toggled: bool = false
var _crouch_toggled: bool = false


func _ready() -> void:
	joystick.output_changed.connect(_on_joystick_output)
	interact_button.pressed.connect(_on_interact_pressed)
	flashlight_button.pressed.connect(_on_flashlight_pressed)
	tool_button.pressed.connect(_on_tool_pressed)
	crouch_button.pressed.connect(_on_crouch_pressed)
	sprint_button.pressed.connect(_on_sprint_pressed)
	journal_button.pressed.connect(_on_journal_pressed)
	pause_button.pressed.connect(_on_pause_pressed)
	debug_button.pressed.connect(_on_debug_pressed)

	if DisplayServer.is_touchscreen_available():
		for btn in _get_action_buttons():
			btn.mouse_filter = Control.MOUSE_FILTER_IGNORE

	interact_button.visible = false
	GameStateManager.state_changed.connect(_on_game_state_changed)
	_refresh_visibility()


func bind_input_provider(provider: InputProvider) -> void:
	_input_provider = provider


func set_interact_prompt(prompt_text: String) -> void:
	if prompt_text.is_empty():
		interact_button.visible = false
		_release_button_touches_for(interact_button)
	else:
		interact_button.text = prompt_text
		interact_button.visible = true


func set_flashlight_state(is_on: bool) -> void:
	flashlight_button.text = "LIGHT: ON" if is_on else "LIGHT: OFF"


func set_active_tool(item: EquipmentItem) -> void:
	if item == null:
		return
	tool_button.text = "TOOL: EMF" if item.item_id == "emf_reader" else "TOOL: FLASH"


func _input(event: InputEvent) -> void:
	if not visible or not GameStateManager.is_gameplay_active():
		_clear_active_touches()
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _button_touches.has(touch.index) or touch.index == _look_touch_index:
				return
			var hit_button := _find_button_at(touch.position)
			if hit_button != null:
				_button_touches[touch.index] = hit_button
				_last_touch_press_msec[hit_button] = Time.get_ticks_msec()
				hit_button.self_modulate = Color(1.25, 1.25, 1.25, 1.0)
				_trigger_button_action(hit_button)
				get_viewport().set_input_as_handled()
				return
			if _look_touch_index == -1 and _is_valid_look_touch(touch.position):
				_look_touch_index = touch.index
		else:
			if _button_touches.has(touch.index):
				var released_btn := _button_touches[touch.index] as Button
				_button_touches.erase(touch.index)
				if released_btn != null:
					released_btn.self_modulate = Color.WHITE
				get_viewport().set_input_as_handled()
				return
			if touch.index == _look_touch_index:
				_look_touch_index = -1

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if _button_touches.has(drag.index):
			get_viewport().set_input_as_handled()
			return
		if drag.index == _look_touch_index and _input_provider != null:
			_input_provider.add_touch_look_delta(drag.relative)


func _get_action_buttons() -> Array[Button]:
	return [
		interact_button,
		flashlight_button,
		tool_button,
		crouch_button,
		sprint_button,
		journal_button,
		pause_button,
		debug_button,
	]


func _find_button_at(pos: Vector2) -> Button:
	for btn in _get_action_buttons():
		if btn.is_visible_in_tree() and btn.get_global_rect().has_point(pos):
			return btn
	return null


func _is_valid_look_touch(pos: Vector2) -> bool:
	if not look_zone.get_global_rect().has_point(pos):
		return false
	if joystick.visible and joystick.get_global_rect().grow(24.0).has_point(pos):
		return false
	if _find_button_at(pos) != null:
		return false
	return true


func _release_button_touches_for(target_btn: Button) -> void:
	var to_remove: Array = []
	for touch_idx in _button_touches.keys():
		if _button_touches[touch_idx] == target_btn:
			to_remove.append(touch_idx)
	for touch_idx in to_remove:
		_button_touches.erase(touch_idx)
	target_btn.self_modulate = Color.WHITE


func _clear_active_touches() -> void:
	_look_touch_index = -1
	for btn in _get_action_buttons():
		btn.self_modulate = Color.WHITE
	_button_touches.clear()


func _should_ignore_gui_press(btn: Button) -> bool:
	if not _last_touch_press_msec.has(btn):
		return false
	return (Time.get_ticks_msec() - int(_last_touch_press_msec[btn])) < 250


func _trigger_button_action(btn: Button) -> void:
	if btn == interact_button:
		_perform_interact()
	elif btn == flashlight_button:
		_perform_flashlight()
	elif btn == tool_button:
		_perform_tool_switch()
	elif btn == crouch_button:
		_perform_crouch()
	elif btn == sprint_button:
		_perform_sprint()
	elif btn == journal_button:
		_perform_journal()
	elif btn == pause_button:
		_perform_pause()
	elif btn == debug_button:
		_perform_debug()


func _on_joystick_output(vec: Vector2) -> void:
	if _input_provider != null:
		_input_provider.set_touch_move_vector(vec)


func _on_interact_pressed() -> void:
	if _should_ignore_gui_press(interact_button):
		return
	_perform_interact()


func _on_flashlight_pressed() -> void:
	if _should_ignore_gui_press(flashlight_button):
		return
	_perform_flashlight()


func _on_tool_pressed() -> void:
	if _should_ignore_gui_press(tool_button):
		return
	_perform_tool_switch()


func _on_crouch_pressed() -> void:
	if _should_ignore_gui_press(crouch_button):
		return
	_perform_crouch()


func _on_sprint_pressed() -> void:
	if _should_ignore_gui_press(sprint_button):
		return
	_perform_sprint()


func _on_journal_pressed() -> void:
	if _should_ignore_gui_press(journal_button):
		return
	_perform_journal()


func _on_pause_pressed() -> void:
	if _should_ignore_gui_press(pause_button):
		return
	_perform_pause()


func _on_debug_pressed() -> void:
	if _should_ignore_gui_press(debug_button):
		return
	_perform_debug()


func _perform_interact() -> void:
	if _input_provider != null:
		_input_provider.trigger_touch_interact()


func _perform_flashlight() -> void:
	if _input_provider != null:
		_input_provider.trigger_touch_flashlight()


func _perform_tool_switch() -> void:
	if _input_provider != null:
		_input_provider.trigger_touch_switch_tool()


func _perform_crouch() -> void:
	_crouch_toggled = not _crouch_toggled
	crouch_button.text = "STAND" if _crouch_toggled else "CROUCH"
	if _input_provider != null:
		_input_provider.trigger_touch_crouch()


func _perform_sprint() -> void:
	_sprint_toggled = not _sprint_toggled
	sprint_button.text = "SPRINT: ON" if _sprint_toggled else "SPRINT"
	if _input_provider != null:
		_input_provider.set_touch_sprint(_sprint_toggled)


func _perform_journal() -> void:
	if _input_provider != null:
		_input_provider.trigger_touch_journal()


func _perform_pause() -> void:
	if _input_provider != null:
		_input_provider.trigger_touch_pause()


func _perform_debug() -> void:
	DebugManager.toggle_debug_overlay()


func _on_game_state_changed(_prev: GameStateManager.GameState, _next: GameStateManager.GameState) -> void:
	_refresh_visibility()
	if not visible:
		_clear_active_touches()


func _refresh_visibility() -> void:
	var is_playing := GameStateManager.is_gameplay_active()
	var touch_enabled := DisplayServer.is_touchscreen_available() or GraphicsSettings.show_touch_controls_on_desktop
	visible = is_playing and touch_enabled
