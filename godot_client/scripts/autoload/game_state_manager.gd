extends Node
## Central game state, session context, and investigation progress manager.
## Designed to remain decoupled from UI, rendering, and input systems.
## Future multiplayer integration can hook SessionMode.CLIENT_NETWORKED
## into an authoritative server replication layer without refactoring callers.

enum GameState {
	BOOT,
	PLAYING,
	PAUSED,
	INSPECTING,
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
signal reset_player_requested()

var current_state: GameState = GameState.BOOT
var session_mode: SessionMode = SessionMode.OFFLINE_SOLO
var current_room: String = "Entry Foyer"
var total_evidence_target: int = 3

var _collected_evidence_ids: Array[String] = []
var _local_peer_id: int = 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func start_investigation() -> void:
	_collected_evidence_ids.clear()
	current_room = "Entry Foyer"
	set_state(GameState.PLAYING)
	room_changed.emit(current_room)


func set_state(new_state: GameState) -> void:
	if current_state == new_state:
		return
	var previous_state := current_state
	current_state = new_state

	match new_state:
		GameState.PAUSED:
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		GameState.INSPECTING:
			get_tree().paused = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		GameState.PLAYING:
			get_tree().paused = false
			_apply_active_mouse_mode()
		GameState.GAME_OVER:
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


func set_current_room(room_name: String) -> void:
	if current_room == room_name:
		return
	current_room = room_name
	room_changed.emit(room_name)


func register_evidence(item_id: String) -> bool:
	if item_id in _collected_evidence_ids:
		return false
	_collected_evidence_ids.append(item_id)
	evidence_collected.emit(item_id, _collected_evidence_ids.size(), total_evidence_target)
	return true


func get_collected_evidence_count() -> int:
	return _collected_evidence_ids.size()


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
