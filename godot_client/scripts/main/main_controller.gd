class_name MainController
extends Node3D
## Scene composition root wiring Player, Environment, UI, and Debug systems
## together via signals without creating circular dependencies.

@onready var player: PlayerController = $Player
@onready var world_environment: WorldEnvironment = $TestHouse/WorldEnvironment
@onready var fullbright_light: DirectionalLight3D = $DebugFullbrightLight
@onready var hud: HUDController = $UILayer/HUD
@onready var touch_controls: TouchControlsController = $UILayer/TouchControls
@onready var pause_menu: PauseMenuController = $UILayer/PauseMenu
@onready var debug_overlay: DebugOverlayController = $UILayer/DebugOverlay


func _ready() -> void:
	GraphicsSettings.register_world_environment(world_environment)

	# Wire Input -> Touch Controls
	touch_controls.bind_input_provider(player.input_provider)

	# Wire Interaction & Equipment -> HUD and Touch Controls
	player.interaction_raycast.target_changed.connect(_on_interaction_target_changed)
	player.equipment_manager.flashlight_state_changed.connect(_on_flashlight_state_changed)

	# Wire Debug Fullbright toggle
	DebugManager.fullbright_changed.connect(_on_fullbright_changed)
	fullbright_light.visible = DebugManager.fullbright_enabled

	# Sync initial states
	_on_flashlight_state_changed(player.equipment_manager.get_flashlight_state())
	GameStateManager.start_investigation()


func _on_interaction_target_changed(_interactable: Interactable, prompt: String) -> void:
	hud.set_interaction_prompt(prompt)
	touch_controls.set_interact_prompt(prompt)


func _on_flashlight_state_changed(is_on: bool) -> void:
	hud.set_flashlight_state(is_on)
	touch_controls.set_flashlight_state(is_on)


func _on_fullbright_changed(enabled: bool) -> void:
	fullbright_light.visible = enabled
