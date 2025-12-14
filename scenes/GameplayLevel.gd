extends Node3D

## Main gameplay level that spawns player units and manages the game

const PLAYER_UNIT_SCENE_PATH: String = "res://scenes/PlayerUnit.tscn"
const ENEMY_UNIT_SCENE_PATH: String = "res://scenes/EnemyUnit.tscn"

func _ready() -> void:
	# Spawn player units based on GameManager.selected_squad_ids
	spawn_player_units()
	
	# Spawn enemy units
	spawn_enemy_units()

## Spawns player units at the center of the map, slightly spaced out
func spawn_player_units() -> void:
	if GameManager.selected_squad_ids.is_empty():
		push_warning("GameplayLevel: No squad IDs in GameManager, spawning 4 default units")
		GameManager.selected_squad_ids = [0, 1, 2, 3]
	
	var unit_count: int = GameManager.selected_squad_ids.size()
	var spawn_center: Vector3 = Vector3.ZERO
	var spacing: float = 2.5  # Distance between units
	
	# Calculate spawn positions in a square formation
	var side_length: int = ceil(sqrt(unit_count))
	var start_offset: Vector3 = Vector3(
		-(side_length - 1) * spacing * 0.5,
		0.0,
		-(side_length - 1) * spacing * 0.5
	)
	
	# Load the player unit scene
	var player_unit_scene: PackedScene = load(PLAYER_UNIT_SCENE_PATH) as PackedScene
	if player_unit_scene == null:
		push_error("GameplayLevel: Failed to load PlayerUnit scene!")
		return
	
	# Spawn each unit
	for i in range(unit_count):
		var unit: Node3D = player_unit_scene.instantiate() as Node3D
		if unit == null:
			push_error("GameplayLevel: Failed to instantiate PlayerUnit!")
			continue
		
		# Calculate position in grid
		var row: int = i / side_length
		var col: int = i % side_length
		var spawn_pos: Vector3 = spawn_center + start_offset + Vector3(
			col * spacing,
			1.0,  # Spawn slightly above ground
			row * spacing
		)
		
		unit.global_position = spawn_pos
		add_child(unit)
		
		# Verify unit is in player_units group
		await get_tree().process_frame  # Wait for unit to be ready
		print("GameplayLevel: Spawned unit ", unit.name, " at position ", spawn_pos)
		print("  - Groups: ", unit.get_groups())
		print("  - Is player unit: ", unit.is_in_group("player_units"))

## Spawns enemy units for testing
func spawn_enemy_units() -> void:
	var enemy_count: int = 3
	var spawn_center: Vector3 = Vector3(10, 0, 0)  # Spawn enemies to the right
	var spacing: float = 3.0
	
	# Load enemy scene
	var enemy_scene: PackedScene = load(ENEMY_UNIT_SCENE_PATH) as PackedScene
	if enemy_scene == null:
		push_error("GameplayLevel: Failed to load EnemyUnit scene!")
		return
	
	# Spawn enemies in a line
	for i in range(enemy_count):
		var enemy: Node3D = enemy_scene.instantiate() as Node3D
		if enemy == null:
			push_error("GameplayLevel: Failed to instantiate EnemyUnit!")
			continue
		
		var spawn_pos: Vector3 = spawn_center + Vector3(0, 1.0, i * spacing)
		enemy.global_position = spawn_pos
		add_child(enemy)
		
		print("GameplayLevel: Spawned enemy ", i, " at position ", spawn_pos)
