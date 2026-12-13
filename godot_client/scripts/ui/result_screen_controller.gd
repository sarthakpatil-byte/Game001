class_name ResultScreenController
extends Control
## Post-investigation Result Screen displaying identification verdict,
## selected vs. actual ghost, elapsed time, and Restart / Main Menu actions.

const MAIN_MENU_SCENE := "res://scenes/ui/main_menu.tscn"

@onready var outcome_label: Label = %OutcomeLabel
@onready var summary_label: Label = %SummaryLabel
@onready var selected_ghost_value: Label = %SelectedGhostValue
@onready var actual_ghost_value: Label = %ActualGhostValue
@onready var time_value: Label = %TimeValue
@onready var evidence_value: Label = %EvidenceValue
@onready var restart_button: Button = %RestartButton
@onready var main_menu_button: Button = %MainMenuButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	restart_button.pressed.connect(_on_restart_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)

	GameStateManager.state_changed.connect(_on_state_changed)
	GameStateManager.investigation_submitted.connect(_on_investigation_submitted)
	GameStateManager.investigation_failed.connect(_on_investigation_failed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		_on_main_menu_pressed()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_on_main_menu_pressed()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == KEY_BACK:
			_on_main_menu_pressed()
			get_viewport().set_input_as_handled()


func _on_state_changed(_prev: GameStateManager.GameState, next_state: GameStateManager.GameState) -> void:
	visible = next_state == GameStateManager.GameState.RESULT
	if visible:
		restart_button.grab_focus()


func _on_investigation_submitted(
		selected_ghost: GhostTypeData,
		actual_ghost: GhostTypeData,
		is_correct: bool,
		elapsed_seconds: float
) -> void:
	if is_correct:
		outcome_label.text = "CORRECT IDENTIFICATION"
		outcome_label.add_theme_color_override("font_color", Color(0.36, 0.92, 0.62, 1.0))
		summary_label.text = "Your evidence and EMF readings matched the entity on site."
	else:
		outcome_label.text = "WRONG IDENTIFICATION"
		outcome_label.add_theme_color_override("font_color", Color(0.96, 0.42, 0.38, 1.0))
		summary_label.text = "The clues pointed to a different entity. Review the logs carefully next run."

	selected_ghost_value.text = selected_ghost.display_name if selected_ghost != null else "None"
	actual_ghost_value.text = actual_ghost.display_name if actual_ghost != null else "Unknown"
	time_value.text = _format_elapsed_time(elapsed_seconds)
	evidence_value.text = "%d / %d" % [
		GameStateManager.get_collected_evidence_count(),
		GameStateManager.total_evidence_target,
	]


func _on_investigation_failed(
		actual_ghost: GhostTypeData,
		elapsed_seconds: float,
		reason: String
) -> void:
	outcome_label.text = "INVESTIGATION FAILED"
	outcome_label.add_theme_color_override("font_color", Color(0.96, 0.34, 0.32, 1.0))
	summary_label.text = reason
	selected_ghost_value.text = "Caught (No Identification)"
	actual_ghost_value.text = actual_ghost.display_name if actual_ghost != null else "Unknown"
	time_value.text = _format_elapsed_time(elapsed_seconds)
	evidence_value.text = "%d / %d" % [
		GameStateManager.get_collected_evidence_count(),
		GameStateManager.total_evidence_target,
	]


func _format_elapsed_time(seconds: float) -> String:
	var total_sec := maxi(0, int(round(seconds)))
	var minutes := total_sec / 60
	var rem_sec := total_sec % 60
	return "%02d:%02d" % [minutes, rem_sec]


func _on_restart_pressed() -> void:
	GameStateManager.start_investigation()
	get_tree().reload_current_scene()


func _on_main_menu_pressed() -> void:
	GameStateManager.prepare_for_main_menu()
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
