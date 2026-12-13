class_name GhostAIController
extends Node3D
## Pure ghost AI simulation & state machine (Idle, Roam, Event, Hunt, Cooldown).
## Decoupled from client rendering and 3D audio so an authoritative server can
## drive the exact same logic and emit replicated state events later.

enum State {
	IDLE,
	ROAM,
	EVENT,
	HUNT,
	COOLDOWN,
}

signal state_changed(previous_state: State, new_state: State)
signal room_changed(room_name: String)
signal profile_changed(ghost_data: GhostTypeData)
signal manifest_changed(is_manifested: bool, is_hunting: bool)
signal event_triggered(event_type: String, world_pos: Vector3, room_name: String)
signal hunt_warning_started(warning_duration_sec: float)
signal hunt_chase_started()
signal hunt_ended()
signal player_caught()

const NO_HUNT_GRACE_SEC := 90.0
const HUNT_DURATION_SEC := 20.0
const HUNT_WARNING_SEC := 3.0
const EVENT_DURATION_SEC := 2.6
const COOLDOWN_DURATION_SEC := 22.0
const HUNT_COOLDOWN_SEC := 45.0
const CATCH_RADIUS := 1.05
const DOOR_OPEN_RADIUS := 1.4

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D

var current_state: State = State.IDLE
var current_room: String = "Basement Study"
var target_ghost: GhostTypeData = null

var _player: PlayerController = null
var _nav_region: HouseNavigationRegion = null
var _waypoints: Array[Marker3D] = []
var _room_zones: Array[RoomZone] = []

var _state_timer: float = 2.0
var _event_cooldown_timer: float = 6.0
var _hunt_cooldown_timer: float = 0.0
var _hunt_elapsed: float = 0.0
var _is_chase_active: bool = false
var _repath_timer: float = 0.0
var _hunt_flicker_timer: float = 0.0
var _last_waypoint: Marker3D = null


func _ready() -> void:
	add_to_group("ghost_ai")
	DebugManager.force_hunt_requested.connect(force_hunt)


func initialize(
		player: PlayerController,
		nav_region: HouseNavigationRegion,
		waypoints: Array[Marker3D],
		ghost_data: GhostTypeData
) -> void:
	_player = player
	_nav_region = nav_region
	_waypoints = waypoints.duplicate()
	target_ghost = ghost_data

	_room_zones.clear()
	for node in get_tree().get_nodes_in_group("room_zones"):
		if node is RoomZone:
			_room_zones.append(node as RoomZone)

	if _nav_region != null and not _nav_region.is_baked:
		_nav_region.navigation_ready.connect(_on_navigation_ready, CONNECT_ONE_SHOT)

	_place_at_initial_waypoint()
	_event_cooldown_timer = randf_range(_get_event_cooldown_min(), _get_event_cooldown_max())
	_hunt_cooldown_timer = 0.0
	profile_changed.emit(target_ghost)
	_enter_state(State.IDLE)
	_sync_debug_metrics()


func _physics_process(delta: float) -> void:
	if not GameStateManager.is_gameplay_active():
		return
	if _nav_region != null and not _nav_region.is_baked:
		return

	if _event_cooldown_timer > 0.0:
		_event_cooldown_timer = maxf(0.0, _event_cooldown_timer - delta)
	if _hunt_cooldown_timer > 0.0:
		_hunt_cooldown_timer = maxf(0.0, _hunt_cooldown_timer - delta)

	match current_state:
		State.IDLE:
			_tick_idle(delta)
		State.ROAM:
			_tick_roam(delta)
		State.EVENT:
			_tick_event(delta)
		State.HUNT:
			_tick_hunt(delta)
		State.COOLDOWN:
			_tick_cooldown(delta)

	_update_current_room()
	_sync_debug_metrics()


func force_hunt() -> void:
	if not GameStateManager.is_gameplay_active():
		return
	if current_state == State.HUNT:
		return
	_enter_state(State.HUNT)


func get_state_name(state: State = current_state) -> String:
	match state:
		State.IDLE:
			return "IDLE"
		State.ROAM:
			return "ROAM"
		State.EVENT:
			return "EVENT"
		State.HUNT:
			return "HUNT (CHASE)" if _is_chase_active else "HUNT (WARNING)"
		State.COOLDOWN:
			return "COOLDOWN"
		_:
			return "UNKNOWN"


func get_emf_level_at(world_pos: Vector3) -> int:
	if target_ghost == null:
		return 0
	var max_range := maxf(target_ghost.emf_emission_range, 0.5)
	var dist := global_position.distance_to(world_pos)
	if dist >= max_range:
		return 0

	var state_peak := target_ghost.emf_roam_level
	if current_state == State.EVENT or current_state == State.HUNT:
		state_peak = target_ghost.emf_event_level
	elif current_state == State.COOLDOWN:
		state_peak = 1

	var capped_peak := mini(state_peak, target_ghost.max_emf_level)
	if capped_peak <= 0:
		return 0
	var proximity := clampf(1.0 - (dist / max_range), 0.0, 1.0)
	return clampi(int(ceil(proximity * float(capped_peak))), 1, capped_peak)


func _on_navigation_ready() -> void:
	var nav_map := nav_agent.get_navigation_map()
	if nav_map.is_valid():
		var snapped := NavigationServer3D.map_get_closest_point(nav_map, global_position)
		if snapped != Vector3.ZERO or global_position.distance_to(snapped) < 3.0:
			global_position = Vector3(snapped.x, 0.0, snapped.z)


func _place_at_initial_waypoint() -> void:
	if _waypoints.is_empty():
		return
	var candidates: Array[Marker3D] = []
	for wp in _waypoints:
		if wp.global_position.z < 0.0 or wp.global_position.x > 0.0:
			candidates.append(wp)
	var pool := candidates if not candidates.is_empty() else _waypoints
	var chosen := pool[randi() % pool.size()]
	global_position = Vector3(chosen.global_position.x, 0.0, chosen.global_position.z)
	_last_waypoint = chosen
	_update_current_room()


func _enter_state(next_state: State) -> void:
	var prev_state := current_state
	current_state = next_state

	match next_state:
		State.IDLE:
			_is_chase_active = false
			var min_idle := target_ghost.idle_duration_min if target_ghost != null else 2.0
			var max_idle := target_ghost.idle_duration_max if target_ghost != null else 4.5
			_state_timer = randf_range(min_idle, max_idle)
			manifest_changed.emit(false, false)

		State.ROAM:
			_is_chase_active = false
			_state_timer = 14.0
			manifest_changed.emit(false, false)
			_pick_roam_target()

		State.EVENT:
			_is_chase_active = false
			_state_timer = EVENT_DURATION_SEC
			_event_cooldown_timer = randf_range(_get_event_cooldown_min(), _get_event_cooldown_max())
			manifest_changed.emit(true, false)
			_execute_weighted_event()

		State.HUNT:
			_hunt_elapsed = 0.0
			_is_chase_active = false
			_repath_timer = 0.0
			_hunt_flicker_timer = 0.15
			manifest_changed.emit(true, true)
			hunt_warning_started.emit(HUNT_WARNING_SEC)
			_flicker_nearby_lights(HUNT_WARNING_SEC)

		State.COOLDOWN:
			_is_chase_active = false
			_state_timer = COOLDOWN_DURATION_SEC
			manifest_changed.emit(false, false)
			_pick_retreat_target()

	state_changed.emit(prev_state, next_state)
	_sync_debug_metrics()


func _tick_idle(delta: float) -> void:
	_state_timer -= delta
	if _state_timer > 0.0:
		return

	if _can_start_automatic_hunt() and randf() < _get_hunt_probability():
		_enter_state(State.HUNT)
	elif _event_cooldown_timer <= 0.0 and randf() < 0.55:
		_enter_state(State.EVENT)
	else:
		_enter_state(State.ROAM)


func _tick_roam(delta: float) -> void:
	_state_timer -= delta
	var roam_speed := target_ghost.roam_speed if target_ghost != null else 1.65
	var arrived := _step_along_navigation(roam_speed, delta)
	_open_blocking_doors_along_path()

	if arrived or _state_timer <= 0.0:
		if _can_start_automatic_hunt() and randf() < (_get_hunt_probability() * 0.6):
			_enter_state(State.HUNT)
		elif _event_cooldown_timer <= 0.0 and randf() < 0.45:
			_enter_state(State.EVENT)
		else:
			_enter_state(State.IDLE)


func _tick_event(delta: float) -> void:
	_state_timer -= delta
	if _state_timer > 0.0:
		return

	if _can_start_automatic_hunt() and randf() < (_get_hunt_probability() * 0.5):
		_enter_state(State.HUNT)
	else:
		_enter_state(State.IDLE)


func _tick_hunt(delta: float) -> void:
	_hunt_elapsed += delta

	if _hunt_elapsed < HUNT_WARNING_SEC:
		_hunt_flicker_timer -= delta
		if _hunt_flicker_timer <= 0.0:
			_hunt_flicker_timer = 1.4
			_flicker_nearby_lights(1.3)
		return

	if not _is_chase_active:
		_is_chase_active = true
		hunt_chase_started.emit()
		_sync_debug_metrics()

	_repath_timer -= delta
	if _repath_timer <= 0.0 and _player != null:
		_repath_timer = 0.2
		nav_agent.target_position = Vector3(_player.global_position.x, 0.0, _player.global_position.z)

	var hunt_speed := target_ghost.hunt_speed if target_ghost != null else 2.85
	_step_along_navigation(hunt_speed, delta)
	_open_blocking_doors_along_path()

	_hunt_flicker_timer -= delta
	if _hunt_flicker_timer <= 0.0:
		_hunt_flicker_timer = 1.8
		_flicker_nearby_lights(1.4)

	if _check_player_caught():
		return

	if _hunt_elapsed >= HUNT_DURATION_SEC:
		_hunt_cooldown_timer = HUNT_COOLDOWN_SEC
		hunt_ended.emit()
		_enter_state(State.COOLDOWN)


func _tick_cooldown(delta: float) -> void:
	_state_timer -= delta
	if not nav_agent.is_navigation_finished():
		_step_along_navigation(1.15, delta)
		_open_blocking_doors_along_path()

	if _state_timer <= 0.0:
		_enter_state(State.IDLE)


func _step_along_navigation(speed: float, delta: float) -> bool:
	if nav_agent.is_navigation_finished():
		return true

	var next_pos := nav_agent.get_next_path_position()
	var to_next := Vector3(next_pos.x - global_position.x, 0.0, next_pos.z - global_position.z)
	var dist := to_next.length()

	if dist < 0.05:
		return nav_agent.is_navigation_finished()

	var dir := to_next / dist
	var step := minf(speed * delta, dist)
	global_position += dir * step
	global_position.y = 0.0

	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(8.0 * delta, 0.0, 1.0))

	var target_dist := Vector2(
		nav_agent.target_position.x - global_position.x,
		nav_agent.target_position.z - global_position.z
	).length()
	return target_dist <= nav_agent.target_desired_distance


func _pick_roam_target() -> void:
	if _waypoints.is_empty():
		return

	var preferred: Array[Marker3D] = []
	for wp in _waypoints:
		if wp == _last_waypoint:
			continue
		var wp_room := _find_room_at(wp.global_position)
		if wp_room != current_room:
			preferred.append(wp)

	var pool := preferred if not preferred.is_empty() else _waypoints
	var chosen := pool[randi() % pool.size()]
	if chosen == _last_waypoint and pool.size() > 1:
		chosen = pool[(pool.find(chosen) + 1) % pool.size()]

	_last_waypoint = chosen
	nav_agent.target_position = Vector3(chosen.global_position.x, 0.0, chosen.global_position.z)


func _pick_retreat_target() -> void:
	if _waypoints.is_empty() or _player == null:
		_pick_roam_target()
		return

	var best_wp := _waypoints[0]
	var best_dist := -1.0
	for wp in _waypoints:
		var d := wp.global_position.distance_to(_player.global_position)
		if d > best_dist:
			best_dist = d
			best_wp = wp

	_last_waypoint = best_wp
	nav_agent.target_position = Vector3(best_wp.global_position.x, 0.0, best_wp.global_position.z)


func _execute_weighted_event() -> void:
	var w_light := target_ghost.light_event_weight if target_ghost != null else 0.34
	var w_door := target_ghost.door_event_weight if target_ghost != null else 0.33
	var w_sound := target_ghost.sound_event_weight if target_ghost != null else 0.33
	var total := maxf(w_light + w_door + w_sound, 0.001)

	var roll := randf() * total
	var event_type := "positional_sound"
	if roll < w_light:
		event_type = "light_flicker"
	elif roll < (w_light + w_door):
		event_type = "door_move"

	match event_type:
		"light_flicker":
			_flicker_nearby_lights(2.1)
		"door_move":
			_move_nearest_door()
		_:
			pass

	event_triggered.emit(event_type, global_position, current_room)


func _flicker_nearby_lights(duration: float) -> void:
	var switches := get_tree().get_nodes_in_group("light_switches")
	var best_switch: LightSwitchInteractable = null
	var best_dist := INF
	var any_flickered := false

	for node in switches:
		if node is LightSwitchInteractable:
			var sw := node as LightSwitchInteractable
			var d := sw.get_world_position().distance_to(global_position)
			if d <= 7.0:
				sw.flicker(duration)
				any_flickered = true
			if d < best_dist:
				best_dist = d
				best_switch = sw

	if not any_flickered and best_switch != null:
		best_switch.flicker(duration)


func _move_nearest_door() -> void:
	var doors := get_tree().get_nodes_in_group("doors")
	var best_unlocked: DoorInteractable = null
	var best_unlocked_dist := INF
	var fallback_door: DoorInteractable = null
	var fallback_dist := INF

	for node in doors:
		if node is DoorInteractable:
			var door := node as DoorInteractable
			var d := door.get_world_position().distance_to(global_position)
			if not door.is_locked and d < best_unlocked_dist:
				best_unlocked_dist = d
				best_unlocked = door
			if d < fallback_dist:
				fallback_dist = d
				fallback_door = door

	if best_unlocked != null:
		best_unlocked.ghost_trigger_move()
	elif fallback_door != null:
		fallback_door.ghost_trigger_move()


func _open_blocking_doors_along_path() -> void:
	for node in get_tree().get_nodes_in_group("doors"):
		if node is DoorInteractable:
			var door := node as DoorInteractable
			if not door.is_locked and door.get_world_position().distance_to(global_position) <= DOOR_OPEN_RADIUS:
				door.ghost_ensure_open()


func _check_player_caught() -> bool:
	if _player == null or DebugManager.noclip_enabled:
		return false
	var horiz_dist := Vector2(
		global_position.x - _player.global_position.x,
		global_position.z - _player.global_position.z
	).length()
	var height_diff := absf(global_position.y - _player.global_position.y)
	if horiz_dist <= CATCH_RADIUS and height_diff < 2.2:
		player_caught.emit()
		hunt_ended.emit()
		GameStateManager.fail_investigation_caught(target_ghost)
		return true
	return false


func _can_start_automatic_hunt() -> bool:
	if GameStateManager.investigation_elapsed_sec < NO_HUNT_GRACE_SEC:
		return false
	if _hunt_cooldown_timer > 0.0:
		return false
	return true


func _get_hunt_probability() -> float:
	var base_chance := target_ghost.hunt_chance if target_ghost != null else 0.22
	return clampf(base_chance * 0.45, 0.04, 0.45)


func _get_event_cooldown_min() -> float:
	return target_ghost.event_cooldown_min if target_ghost != null else 8.0


func _get_event_cooldown_max() -> float:
	return target_ghost.event_cooldown_max if target_ghost != null else 15.0


func _update_current_room() -> void:
	var detected := _find_room_at(global_position + Vector3(0.0, 1.0, 0.0))
	if not detected.is_empty() and detected != current_room:
		current_room = detected
		room_changed.emit(current_room)


func _find_room_at(world_pos: Vector3) -> String:
	var probe := Vector3(world_pos.x, 1.2, world_pos.z)
	for zone in _room_zones:
		if zone.contains_world_point(probe):
			return zone.room_name
	return current_room


func _sync_debug_metrics() -> void:
	DebugManager.ghost_state_name = get_state_name()
	DebugManager.ghost_room_name = current_room
	DebugManager.ghost_type_name = target_ghost.display_name if target_ghost != null else "Unknown"
