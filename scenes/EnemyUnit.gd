extends CharacterBody3D

## Enemy unit that stands as a target
## Can take damage and display HP

# Enemy stats
const MAX_HEALTH: int = 100
var current_health: int = MAX_HEALTH

func _ready() -> void:
	# Add to enemy group
	add_to_group("enemy_units")
	
	# Set red color to distinguish from player units
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color.RED
	$MeshInstance3D.material_override = material
	
	# Direction indicator
	var indicator_material: StandardMaterial3D = StandardMaterial3D.new()
	indicator_material.albedo_color = Color.ORANGE
	$DirectionIndicator.material_override = indicator_material

## Applies damage to this enemy
func take_damage(amount: int) -> void:
	current_health -= amount
	current_health = max(0, current_health)
	
	print("EnemyUnit ", name, " took ", amount, " damage. HP: ", current_health, "/", MAX_HEALTH)
	
	# Update HP bar if it exists
	update_hp_bar()
	
	if current_health <= 0:
		die()

## Updates the HP bar display
func update_hp_bar() -> void:
	var hp_bar: ProgressBar = get_node_or_null("HPBarViewport/SubViewport/HPBar")
	if hp_bar:
		hp_bar.value = (float(current_health) / float(MAX_HEALTH)) * 100.0

## Handles enemy death
func die() -> void:
	print("EnemyUnit ", name, " died!")
	queue_free()

