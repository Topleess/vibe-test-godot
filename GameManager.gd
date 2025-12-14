extends Node

## Global game state manager and scene transition handler
## Handles scene transitions with optional loading screen

# Game state variables
var selected_squad_ids: Array[int] = []

# Scene paths
const MAIN_MENU_PATH: String = "res://scenes/MainMenu.tscn"
const LOADING_SCREEN_PATH: String = "res://scenes/LoadingScreen.tscn"
const HUB_SCREEN_PATH: String = "res://scenes/HubScreen.tscn"
const GAMEPLAY_LEVEL_PATH: String = "res://scenes/GameplayLevel.tscn"

# Target scene path for loading screen
var pending_scene_path: String = ""

# Signal emitted when scene transition starts
signal scene_changing(new_scene_path: String)
signal scene_changed(new_scene_path: String)

## Changes the current scene to the specified path
## @param path: The path to the scene resource
## @param show_loading: Whether to show the loading screen during transition
func change_scene(path: String, show_loading: bool = true) -> void:
	if path.is_empty():
		push_error("GameManager.change_scene: Path is empty!")
		return
	
	if not ResourceLoader.exists(path):
		push_error("GameManager.change_scene: Scene path does not exist: " + path)
		return
	
	emit_signal("scene_changing", path)
	
	if show_loading:
		# Store target path and show loading screen
		pending_scene_path = path
		get_tree().change_scene_to_file(LOADING_SCREEN_PATH)
	else:
		# Direct transition without loading screen
		get_tree().change_scene_to_file(path)
	
	emit_signal("scene_changed", path)

## Resets game state (useful when returning to menu)
func reset_game_state() -> void:
	selected_squad_ids.clear()

## Called by LoadingScreen to complete the transition
func complete_scene_transition() -> void:
	if pending_scene_path.is_empty():
		push_error("GameManager.complete_scene_transition: No pending scene path!")
		return
	
	var target_path: String = pending_scene_path
	pending_scene_path = ""
	
	# Load and switch to target scene
	get_tree().change_scene_to_file(target_path)

