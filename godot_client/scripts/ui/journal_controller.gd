class_name JournalController
extends Control
## Investigation Journal UI: displays collected evidence & dynamic clue notes,
## ghost catalog from GhostTypeData resources, ghost selection, and final
## identification submission (unlocked after all 3 evidence items are found).

@onready var evidence_header: Label = %EvidenceHeader
@onready var evidence_list: VBoxContainer = %EvidenceList
@onready var ghost_list: VBoxContainer = %GhostList
@onready var status_label: Label = %StatusLabel
@onready var close_button: Button = %CloseButton
@onready var submit_button: Button = %SubmitButton

var _selected_ghost: GhostTypeData = null
var _ghost_buttons: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	close_button.pressed.connect(_on_close_pressed)
	submit_button.pressed.connect(_on_submit_pressed)

	GameStateManager.state_changed.connect(_on_state_changed)
	GameStateManager.evidence_collected.connect(_on_evidence_collected)

	_build_ghost_catalog()
	_refresh_journal()


func _on_state_changed(_prev: GameStateManager.GameState, next_state: GameStateManager.GameState) -> void:
	if next_state == GameStateManager.GameState.BOOT or next_state == GameStateManager.GameState.RESULT:
		_selected_ghost = null

	visible = next_state == GameStateManager.GameState.JOURNAL
	if visible:
		_refresh_journal()
		close_button.grab_focus()


func _on_evidence_collected(_item_id: String, _collected: int, _target: int) -> void:
	if visible:
		_refresh_evidence_list()
		_update_submit_state()


func _build_ghost_catalog() -> void:
	for child in ghost_list.get_children():
		child.queue_free()
	_ghost_buttons.clear()

	for ghost in GameStateManager.get_ghost_catalog():
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_bottom", 10)
		card.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 6)
		margin.add_child(vbox)

		var header_row := HBoxContainer.new()
		header_row.add_theme_constant_override("separation", 10)
		vbox.add_child(header_row)

		var name_label := Label.new()
		name_label.text = ghost.display_name
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 17)
		header_row.add_child(name_label)

		var select_btn := Button.new()
		select_btn.toggle_mode = true
		select_btn.custom_minimum_size = Vector2(118, 44)
		select_btn.text = "Select"
		select_btn.pressed.connect(_on_ghost_button_pressed.bind(ghost))
		header_row.add_child(select_btn)
		_ghost_buttons[ghost] = select_btn

		var summary_label := Label.new()
		summary_label.text = ghost.summary
		summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		summary_label.add_theme_font_size_override("font_size", 13)
		summary_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.93, 0.92))
		vbox.add_child(summary_label)

		var traits_label := Label.new()
		traits_label.text = "Matching Evidence: %s" % ", ".join(ghost.matching_evidence)
		traits_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		traits_label.add_theme_font_size_override("font_size", 13)
		traits_label.add_theme_color_override("font_color", Color(0.62, 0.85, 0.98, 0.95))
		vbox.add_child(traits_label)

		ghost_list.add_child(card)


func _refresh_journal() -> void:
	_refresh_evidence_list()
	_sync_ghost_buttons()
	_update_submit_state()


func _refresh_evidence_list() -> void:
	for child in evidence_list.get_children():
		child.queue_free()

	var entries := GameStateManager.get_collected_evidence_entries()
	evidence_header.text = "Collected Evidence (%d / %d)" % [entries.size(), GameStateManager.total_evidence_target]

	if entries.is_empty():
		var empty_label := Label.new()
		empty_label.text = "No evidence collected yet.\n\nExplore the house and inspect clue objects (Case Briefing, EMF Log, and EVP Tape) while monitoring the EMF Reader."
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_label.add_theme_font_size_override("font_size", 14)
		empty_label.add_theme_color_override("font_color", Color(0.76, 0.82, 0.88, 0.85))
		evidence_list.add_child(empty_label)
		return

	for entry in entries:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_top", 10)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_bottom", 10)
		card.add_child(margin)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 4)
		margin.add_child(vbox)

		var title_label := Label.new()
		title_label.text = str(entry.get("title", "Evidence"))
		title_label.add_theme_font_size_override("font_size", 16)
		title_label.add_theme_color_override("font_color", Color(0.75, 0.9, 1.0, 0.98))
		vbox.add_child(title_label)

		var note_label := Label.new()
		note_label.text = str(entry.get("note", ""))
		note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note_label.add_theme_font_size_override("font_size", 13)
		note_label.add_theme_color_override("font_color", Color(0.88, 0.91, 0.95, 0.92))
		vbox.add_child(note_label)

		evidence_list.add_child(card)


func _on_ghost_button_pressed(ghost: GhostTypeData) -> void:
	var btn := _ghost_buttons.get(ghost) as Button
	if btn != null and not btn.button_pressed:
		_selected_ghost = null
	else:
		_selected_ghost = ghost
	_sync_ghost_buttons()
	_update_submit_state()


func _sync_ghost_buttons() -> void:
	for ghost in _ghost_buttons.keys():
		var btn := _ghost_buttons[ghost] as Button
		if btn == null:
			continue
		var is_selected: bool = ghost == _selected_ghost
		btn.set_pressed_no_signal(is_selected)
		btn.text = "Selected" if is_selected else "Select"


func _update_submit_state() -> void:
	var collected := GameStateManager.get_collected_evidence_count()
	var target := GameStateManager.total_evidence_target
	var has_all := collected >= target

	submit_button.disabled = not (has_all and _selected_ghost != null)

	if not has_all:
		status_label.text = "Collect all %d evidence items to unlock identification (%d / %d)." % [target, collected, target]
		submit_button.text = "Submit Identification (%d/%d)" % [collected, target]
	elif _selected_ghost == null:
		status_label.text = "All evidence collected. Select a ghost type on the right."
		submit_button.text = "Submit Identification"
	else:
		status_label.text = "Selected Ghost: %s" % _selected_ghost.display_name
		submit_button.text = "Submit: %s" % _selected_ghost.display_name


func _on_close_pressed() -> void:
	GameStateManager.close_journal()


func _on_submit_pressed() -> void:
	if _selected_ghost == null:
		return
	GameStateManager.submit_identification(_selected_ghost)
