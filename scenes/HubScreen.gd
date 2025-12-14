extends Control

## Hub screen for squad selection and deployment
## Automatically sets up 4 units and transitions to gameplay

@onready var start_button: Button = $VBoxContainer/StartButton

func _ready() -> void:
	if start_button:
		start_button.pressed.connect(_on_start_button_pressed)
	else:
		push_error("HubScreen: StartButton not found!")

func _on_start_button_pressed() -> void:
	# Set up 4 units for the squad (simple IDs for now)
	GameManager.selected_squad_ids = [0, 1, 2, 3]
	
	# Transition to gameplay level
	GameManager.change_scene(GameManager.GAMEPLAY_LEVEL_PATH, true)

