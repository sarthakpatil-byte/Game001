class_name MainMenuController
extends Control
## Entry main menu with Start, Settings (reusing PauseMenu), and Quit.
## Supports touch input and Android Back (closes Settings without quitting).

const GAME_SCENE := "res://scenes/main/main.tscn"

@onready var menu_panel: Control = %MenuPanel
@onready var start_button: Button = %StartButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton
@onready var settings_menu: PauseMenuController = %SettingsMenu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameStateManager.prepare_for_main_menu()

	start_button.pressed.connect(_on_start_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	settings_menu.settings_closed.connect(_on_settings_closed)

	start_button.grab_focus()


func _on_start_pressed() -> void:
	GameStateManager.prepare_for_main_menu()
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_settings_pressed() -> void:
	menu_panel.visible = false
	settings_menu.open_settings()


func _on_settings_closed() -> void:
	menu_panel.visible = true
	start_button.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()
