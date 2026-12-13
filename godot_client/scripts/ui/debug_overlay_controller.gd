class_name DebugOverlayController
extends Control
## Real-time performance & diagnostic overlay with quick developer toggles
## (fullbright, noclip, quality preset cycling, spawn reset).

@onready var metrics_label: Label = %DebugMetricsLabel
@onready var fullbright_button: Button = %FullbrightButton
@onready var noclip_button: Button = %NoclipButton
@onready var cycle_quality_button: Button = %CycleQualityButton
@onready var reset_spawn_button: Button = %DebugResetButton
@onready var force_hunt_button: Button = %ForceHuntButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = DebugManager.debug_visible

	DebugManager.debug_toggled.connect(_on_debug_toggled)
	fullbright_button.pressed.connect(DebugManager.toggle_fullbright)
	noclip_button.pressed.connect(DebugManager.toggle_noclip)
	cycle_quality_button.pressed.connect(GraphicsSettings.cycle_preset)
	reset_spawn_button.pressed.connect(GameStateManager.request_player_reset)
	force_hunt_button.pressed.connect(DebugManager.request_force_hunt)


func _process(_delta: float) -> void:
	if not visible:
		return

	var fps := Engine.get_frames_per_second()
	var frame_ms := 1000.0 / maxf(float(fps), 1.0)
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var objects := int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var pos := DebugManager.player_position
	var speed := Vector2(DebugManager.player_velocity.x, DebugManager.player_velocity.z).length()

	metrics_label.text = (
		"FPS: %d (%.1f ms)\n" % [fps, frame_ms]
		+ "Draw Calls: %d | Objects: %d\n" % [draw_calls, objects]
		+ "Quality: %s (Scale %.0f%%)\n" % [GraphicsSettings.get_preset_label(), GraphicsSettings.render_scale * 100.0]
		+ "State: %s | Room: %s\n" % [GameStateManager.get_state_name(), GameStateManager.current_room]
		+ "Pos: (%.2f, %.2f, %.2f) | Speed: %.2f m/s\n" % [pos.x, pos.y, pos.z, speed]
		+ "Flashlight: %s | Target: %s\n" % ["ON" if DebugManager.flashlight_on else "OFF", DebugManager.current_target_label]
		+ "Ghost: %s | AI: %s | Room: %s" % [DebugManager.ghost_type_name, DebugManager.ghost_state_name, DebugManager.ghost_room_name]
	)

	fullbright_button.text = "Fullbright: ON" if DebugManager.fullbright_enabled else "Fullbright: OFF"
	noclip_button.text = "Noclip: ON" if DebugManager.noclip_enabled else "Noclip: OFF"


func _on_debug_toggled(is_visible: bool) -> void:
	visible = is_visible
