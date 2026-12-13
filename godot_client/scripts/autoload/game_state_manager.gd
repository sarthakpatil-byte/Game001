extends Node
## Central game state, session context, ghost target selection, and investigation
## progress manager. Designed to remain decoupled from UI, rendering, and input.

enum GameState {
	BOOT,
	PLAYING,
	PAUSED,
	INSPECTING,
	JOURNAL,
	RESULT,
	GAME_OVER,
}

enum SessionMode {
	OFFLINE_SOLO,
	CLIENT_NETWORKED, # Reserved for future authoritative server integration
}

signal state_changed(previous_state: GameState, new_state: GameState)
signal room_changed(room_name: String)
signal evidence_collected(item_id: String, total_collected: int, total_target: int)
signal inspection_requested(title: String, body: String)
signal inspection_closed()
signal journal_opened()
signal journal_closed()
signal investigation_submitted(selected_ghost: GhostTypeData, actual_ghost: GhostTypeData, is_correct: bool, elapsed_seconds: float)
signal investigation_failed(actual_ghost: GhostTypeData, elapsed_seconds: float, reason: String)
signal reset_player_requested()

const GHOST_RESOURCES: Array[GhostTypeData] = [
	preload("res://resources/ghosts/echo_shade.tres"),
	preload("res://resources/ghosts/static_wraith.tres"),
	preload("res://resources/ghosts/frost_poltergeist.tres"),
]

var current_state: GameState = GameState.BOOT
var session_mode: SessionMode = SessionMode.OFFLINE_SOLO
var current_room: String = "Entry Foyer"
var total_evidence_target: int = 3
var target_ghost: GhostTypeData = null
var investigation_elapsed_sec: float = 0.0

var _collected_evidence_ids: Array[String] = []
var _collected_evidence_entries: Array[Dictionary] = []
var _local_peer_id: int = 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_quit_on_go_back(false)
	randomize()


func _process(delta: float) -> void:
	if current_state == GameState.PLAYING or current_state == GameState.INSPECTING or current_state == GameState.JOURNAL:
		investigation_elapsed_sec += delta


func start_investigation() -> void:
	DebugManager.reset_all()
	_collected_evidence_ids.clear()
	_collected_evidence_entries.clear()
	investigation_elapsed_sec = 0.0
	current_room = "Entry Foyer"
	target_ghost = GHOST_RESOURCES[randi() % GHOST_RESOURCES.size()]
	set_state(GameState.PLAYING)
	room_changed.emit(current_room)


func prepare_for_main_menu() -> void:
	DebugManager.reset_all()
	_collected_evidence_ids.clear()
	_collected_evidence_entries.clear()
	investigation_elapsed_sec = 0.0
	target_ghost = null
	current_room = "Entry Foyer"
	set_state(GameState.BOOT)


func set_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	var previous_state := current_state
	current_state = new_state

	match new_state:
		GameState.BOOT:
			get_tree().paused = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		GameState.PAUSED:
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		GameState.INSPECTING, GameState.JOURNAL:
			get_tree().paused = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		GameState.PLAYING:
			get_tree().paused = false
			_apply_active_mouse_mode()
		GameState.RESULT, GameState.GAME_OVER:
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_:
			get_tree().paused = false

	state_changed.emit(previous_state, new_state)


func toggle_pause() -> void:
	if current_state == GameState.PLAYING:
		set_state(GameState.PAUSED)
	elif current_state == GameState.PAUSED:
		set_state(GameState.PLAYING)
	elif current_state == GameState.INSPECTING:
		close_inspection()
	elif current_state == GameState.JOURNAL:
		close_journal()


func open_journal() -> void:
	if current_state != GameState.PLAYING:
		return
	set_state(GameState.JOURNAL)
	journal_opened.emit()


func close_journal() -> void:
	if current_state != GameState.JOURNAL:
		return
	set_state(GameState.PLAYING)
	journal_closed.emit()


func toggle_journal() -> void:
	if current_state == GameState.PLAYING:
		open_journal()
	elif current_state == GameState.JOURNAL:
		close_journal()


func submit_identification(selected_ghost: GhostTypeData) -> void:
	if selected_ghost == null or target_ghost == null:
		return
	if get_collected_evidence_count() < total_evidence_target:
		return
	var is_correct := selected_ghost.ghost_id == target_ghost.ghost_id
	set_state(GameState.RESULT)
	investigation_submitted.emit(selected_ghost, target_ghost, is_correct, investigation_elapsed_sec)


func fail_investigation_caught(actual_ghost: GhostTypeData = null) -> void:
	if current_state == GameState.RESULT or current_state == GameState.BOOT:
		return
	var resolved_ghost := actual_ghost if actual_ghost != null else target_ghost
	var ghost_name := resolved_ghost.display_name if resolved_ghost != null else "Unknown Entity"
	set_state(GameState.RESULT)
	investigation_failed.emit(
		resolved_ghost,
		investigation_elapsed_sec,
		"You were caught by the %s during a hunt." % ghost_name
	)


func get_ghost_catalog() -> Array[GhostTypeData]:
	return GHOST_RESOURCES


func get_clue_for_evidence(evidence_id: String, fallback_note: String) -> String:
	if target_ghost == null:
		return fallback_note
	match evidence_id:
		"case_briefing":
			return target_ghost.briefing_clue
		"emf_log":
			return target_ghost.emf_clue
		"evp_recorder":
			return target_ghost.tape_clue
		_:
			return fallback_note


func set_current_room(room_name: String) -> void:
	if current_room == room_name:
		return
	current_room = room_name
	room_changed.emit(room_name)


func register_evidence(item_id: String, title: String = "", note: String = "") -> bool:
	if item_id in _collected_evidence_ids:
		return false
	_collected_evidence_ids.append(item_id)
	_collected_evidence_entries.append({
		"id": item_id,
		"title": title if not title.is_empty() else item_id,
		"note": note,
	})
	evidence_collected.emit(item_id, _collected_evidence_ids.size(), total_evidence_target)
	return true


func get_collected_evidence_count() -> int:
	return _collected_evidence_ids.size()


func get_collected_evidence_entries() -> Array[Dictionary]:
	return _collected_evidence_entries.duplicate(true)


func has_evidence(item_id: String) -> bool:
	return item_id in _collected_evidence_ids


func open_inspection(title: String, body: String) -> void:
	if current_state != GameState.PLAYING:
		return
	set_state(GameState.INSPECTING)
	inspection_requested.emit(title, body)


func close_inspection() -> void:
	if current_state != GameState.INSPECTING:
		return
	set_state(GameState.PLAYING)
	inspection_closed.emit()


func request_player_reset() -> void:
	reset_player_requested.emit()


func is_gameplay_active() -> bool:
	return current_state == GameState.PLAYING


func get_state_name(state: GameState = current_state) -> String:
	match state:
		GameState.BOOT:
			return "BOOT"
		GameState.PLAYING:
			return "PLAYING"
		GameState.PAUSED:
			return "PAUSED"
		GameState.INSPECTING:
			return "INSPECTING"
		GameState.JOURNAL:
			return "JOURNAL"
		GameState.RESULT:
			return "RESULT"
		GameState.GAME_OVER:
			return "GAME_OVER"
		_:
			return "UNKNOWN"


func get_local_peer_id() -> int:
	return _local_peer_id


func _apply_active_mouse_mode() -> void:
	if DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
