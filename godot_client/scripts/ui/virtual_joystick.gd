class_name TouchVirtualJoystick
extends Control
## Multi-touch virtual analog stick rendered via Godot Control._draw().
## Tracks a single touch finger index so camera look on the right side
## operates concurrently without interference.

signal output_changed(vector: Vector2)

@export var max_radius: float = 72.0
@export var knob_radius: float = 28.0
@export var deadzone: float = 0.14
@export var allow_mouse_drag: bool = true

var output_vector: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _mouse_dragging: bool = false
var _knob_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible or not GameStateManager.is_gameplay_active():
		if _touch_index != -1 or _mouse_dragging:
			_reset_stick()
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _touch_index == -1 and _is_point_inside_zone(touch.position):
				_touch_index = touch.index
				_update_stick_from_position(touch.position)
				get_viewport().set_input_as_handled()
		elif touch.index == _touch_index:
			_reset_stick()
			get_viewport().set_input_as_handled()

	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_update_stick_from_position(drag.position)
			get_viewport().set_input_as_handled()

	elif allow_mouse_drag and not DisplayServer.is_touchscreen_available():
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			var mb := event as InputEventMouseButton
			if mb.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
				if _is_point_inside_zone(mb.position):
					_mouse_dragging = true
					_update_stick_from_position(mb.position)
					get_viewport().set_input_as_handled()
			elif not mb.pressed and _mouse_dragging:
				_reset_stick()
		elif event is InputEventMouseMotion and _mouse_dragging:
			_update_stick_from_position((event as InputEventMouseMotion).position)


func _is_point_inside_zone(global_point: Vector2) -> bool:
	return get_global_rect().grow(24.0).has_point(global_point)


func _update_stick_from_position(global_point: Vector2) -> void:
	var center := get_global_rect().get_center()
	var delta := global_point - center
	var clamped := delta.limit_length(max_radius)
	_knob_offset = clamped

	var normalized := clamped / max_radius
	if normalized.length() < deadzone:
		output_vector = Vector2.ZERO
	else:
		# Remap x to strafe (-1..1) and y to forward/backward (-1..1)
		output_vector = normalized
	output_changed.emit(output_vector)
	queue_redraw()


func _reset_stick() -> void:
	_touch_index = -1
	_mouse_dragging = false
	_knob_offset = Vector2.ZERO
	output_vector = Vector2.ZERO
	output_changed.emit(Vector2.ZERO)
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var base_color := Color(0.9, 0.94, 0.98, 0.16)
	var ring_color := Color(0.9, 0.94, 0.98, 0.38)
	var knob_color := Color(0.95, 0.98, 1.0, 0.72 if (_touch_index != -1 or _mouse_dragging) else 0.45)

	draw_circle(center, max_radius, base_color)
	draw_arc(center, max_radius, 0.0, TAU, 48, ring_color, 2.0, true)
	draw_circle(center + _knob_offset, knob_radius, knob_color)
