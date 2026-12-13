class_name MainController
extends Node3D
## Scene composition root wiring Player, Environment, UI, and Debug systems
## together via signals without creating circular dependencies.

@onready var player: PlayerController = $Player
@onready var ghost: GhostAIController = $Ghost
@onready var world_environment: WorldEnvironment = $TestHouse/WorldEnvironment
@onready var house_navigation: HouseNavigationRegion = $TestHouse/HouseNavigation
@onready var ghost_waypoints_root: Node3D = $TestHouse/GhostWaypoints
@onready var fullbright_light: DirectionalLight3D = $DebugFullbrightLight
@onready var hud: HUDController = $UILayer/HUD
@onready var touch_controls: TouchControlsController = $UILayer/TouchControls
@onready var pause_menu: PauseMenuController = $UILayer/PauseMenu
@onready var journal_menu: JournalController = $UILayer/JournalMenu
@onready var result_screen: ResultScreenController = $UILayer/ResultScreen
@onready var debug_overlay: DebugOverlayController = $UILayer/DebugOverlay


func _ready() -> void:
	GraphicsSettings.register_world_environment(world_environment)

	# Wire Input -> Touch Controls & Journal
	touch_controls.bind_input_provider(player.input_provider)
	player.input_provider.journal_toggle_requested.connect(_on_journal_toggle_requested)

	# Wire Interaction & Equipment -> HUD and Touch Controls
	player.interaction_raycast.target_changed.connect(_on_interaction_target_changed)
	player.equipment_manager.flashlight_state_changed.connect(_on_flashlight_state_changed)
	player.equipment_manager.active_equipment_changed.connect(_on_active_equipment_changed)
	player.equipment_manager.emf_level_changed.connect(_on_emf_level_changed)

	# Wire Debug Fullbright toggle
	DebugManager.fullbright_changed.connect(_on_fullbright_changed)

	# Start fresh investigation & roll target ghost before initializing Ghost AI
	GameStateManager.start_investigation()
	fullbright_light.visible = DebugManager.fullbright_enabled

	# Sync initial HUD / Equipment states
	_on_flashlight_state_changed(player.equipment_manager.get_flashlight_state())
	_on_active_equipment_changed(player.equipment_manager.get_active_equipment())
	_on_emf_level_changed(0)

	# Initialize decoupled Ghost AI + wire Hunt HUD warning
	var waypoints: Array[Marker3D] = []
	for child in ghost_waypoints_root.get_children():
		if child is Marker3D:
			waypoints.append(child as Marker3D)
	ghost.hunt_warning_started.connect(_on_ghost_hunt_warning_started)
	ghost.hunt_chase_started.connect(_on_ghost_hunt_chase_started)
	ghost.hunt_ended.connect(_on_ghost_hunt_ended)
	ghost.initialize(player, house_navigation, waypoints, GameStateManager.target_ghost)


func _on_interaction_target_changed(_interactable: Interactable, prompt: String) -> void:
	hud.set_interaction_prompt(prompt)
	touch_controls.set_interact_prompt(prompt)


func _on_flashlight_state_changed(is_on: bool) -> void:
	hud.set_flashlight_state(is_on)
	touch_controls.set_flashlight_state(is_on)


func _on_active_equipment_changed(item: EquipmentItem) -> void:
	hud.set_active_tool(item)
	touch_controls.set_active_tool(item)


func _on_emf_level_changed(level: int) -> void:
	hud.set_emf_level(level)


func _on_journal_toggle_requested() -> void:
	GameStateManager.toggle_journal()


func _on_ghost_hunt_warning_started(_warning_duration_sec: float) -> void:
	hud.set_hunt_warning(true, false)


func _on_ghost_hunt_chase_started() -> void:
	hud.set_hunt_warning(true, true)


func _on_ghost_hunt_ended() -> void:
	hud.set_hunt_warning(false, false)


func _on_fullbright_changed(enabled: bool) -> void:
	fullbright_light.visible = enabled
