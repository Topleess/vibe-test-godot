extends Control

## Loading screen that handles scene transitions
## Automatically transitions to the target scene after a brief delay

func _ready() -> void:
	# Wait a moment for the loading screen to be visible
	await get_tree().create_timer(0.5).timeout
	
	# Complete the transition via GameManager
	if GameManager:
		GameManager.complete_scene_transition()
	else:
		push_error("LoadingScreen: GameManager not found!")

