extends Control

## Main menu scene script
## Handles navigation to Hub and quitting the game

@onready var start_button: Button = $VBoxContainer/StartButton
@onready var quit_button: Button = $VBoxContainer/QuitButton

func _ready() -> void:
	# Connect button signals
	if start_button:
		start_button.pressed.connect(_on_start_button_pressed)
	else:
		push_error("MainMenu: StartButton not found!")
	
	if quit_button:
		quit_button.pressed.connect(_on_quit_button_pressed)
	else:
		push_error("MainMenu: QuitButton not found!")
	
	# Reset game state when entering main menu
	GameManager.reset_game_state()

func _on_start_button_pressed() -> void:
	GameManager.change_scene(GameManager.HUB_SCREEN_PATH, true)

func _on_quit_button_pressed() -> void:
	get_tree().quit()

