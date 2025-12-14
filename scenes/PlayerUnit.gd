extends CharacterBody3D

## Base player unit (pawn) that can be controlled
## Handles movement and rotation, supports possession mode

# Movement parameters
const MOVE_SPEED: float = 5.0
const ROTATION_SPEED: float = 10.0

var move_direction: Vector3 = Vector3.ZERO
var is_possessed: bool = false
var is_selected: bool = false

# Movement command
var move_target: Vector3 = Vector3.ZERO
var has_move_command: bool = false
var move_path_line: MeshInstance3D = null

# Possession camera
var possession_camera: Camera3D = null

# Selection indicator
var selection_ring: MeshInstance3D = null

# Weapon
var weapon_mesh: MeshInstance3D = null
var muzzle_point: Marker3D = null

func _ready() -> void:
	# Add to player_units group for selection
	add_to_group("player_units")
	
	# Set material color to distinguish from enemies
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color.CYAN
	$MeshInstance3D.material_override = material
	
	# Make direction indicator a different color
	var indicator_material: StandardMaterial3D = StandardMaterial3D.new()
	indicator_material.albedo_color = Color.YELLOW
	$DirectionIndicator.material_override = indicator_material
	
	# Create possession camera (third-person view)
	setup_possession_camera()
	
	# Create selection indicator
	setup_selection_ring()
	
	# Create weapon
	setup_weapon()
	
	# Create path line
	setup_path_line()

func _physics_process(delta: float) -> void:
	# When possessed, use different movement logic
	if is_possessed:
		# FPS-style movement (no auto-rotation)
		if move_direction.length_squared() > 0.01:
			velocity = move_direction * MOVE_SPEED
			move_and_slide()
		else:
			velocity = velocity.lerp(Vector3.ZERO, 10.0 * delta)
			move_and_slide()
	else:
		# RTS-style movement with move commands
		if has_move_command:
			# Move towards target position
			var to_target: Vector3 = move_target - global_position
			var distance: float = to_target.length()
			
			if distance > 0.5:  # Stop when close enough
				move_direction = to_target.normalized()
				velocity = move_direction * MOVE_SPEED
				move_and_slide()
				
				# Rotate towards movement direction
				var target_rotation: float = atan2(move_direction.x, move_direction.z)
				rotation.y = lerp_angle(rotation.y, target_rotation, ROTATION_SPEED * delta)
				
				# Update path line
				update_path_line()
			else:
				# Reached target
				has_move_command = false
				velocity = Vector3.ZERO
				hide_path_line()
				print("PlayerUnit: Reached move target")
		
		# Manual movement (if any)
		elif move_direction.length_squared() > 0.01:
			velocity = move_direction * MOVE_SPEED
			move_and_slide()
			
			# Rotate towards movement direction
			var target_rotation: float = atan2(move_direction.x, move_direction.z)
			rotation.y = lerp_angle(rotation.y, target_rotation, ROTATION_SPEED * delta)
		else:
			velocity = velocity.lerp(Vector3.ZERO, 10.0 * delta)
			move_and_slide()

## Sets the movement direction for this frame (RTS mode)
func set_move_direction(direction: Vector3) -> void:
	move_direction = direction.normalized()

## Sets the movement direction when possessed (FPS mode)
func set_move_direction_possessed(input: Vector2) -> void:
	if input.length_squared() < 0.01:
		move_direction = Vector3.ZERO
		return
	
	# Calculate movement relative to unit's current rotation
	var forward: Vector3 = -global_transform.basis.z.normalized()
	var right: Vector3 = global_transform.basis.x.normalized()
	
	# Combine forward/back and strafe movements
	move_direction = (forward * input.y + right * input.x).normalized()

## Rotates the unit to face a target point
func look_at_target(target_point: Vector3) -> void:
	var direction: Vector3 = (target_point - global_position).normalized()
	if direction.length_squared() > 0.01:
		var target_rotation: float = atan2(direction.x, direction.z)
		rotation.y = target_rotation

## Sets up the possession camera (first-person view)
func setup_possession_camera() -> void:
	possession_camera = Camera3D.new()
	possession_camera.name = "PossessionCamera"
	add_child(possession_camera)
	
	# Position camera at eye level (first-person)
	possession_camera.position = Vector3(0, 1.6, 0)  # Eye level
	possession_camera.rotation_degrees = Vector3(0, 0, 0)
	possession_camera.current = false

## Enables or disables possession camera
func enable_possession_camera(enable: bool) -> void:
	is_possessed = enable
	if possession_camera:
		possession_camera.current = enable
	
	# Show/hide weapon
	if weapon_mesh:
		weapon_mesh.visible = enable
	
	# Capture/release mouse
	if enable:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		camera_x_rotation = 0.0  # Reset camera pitch
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

var mouse_sensitivity: float = 0.002
var camera_x_rotation: float = 0.0

func _process(delta: float) -> void:
	# Rotate camera with mouse when possessed
	if is_possessed and possession_camera:
		handle_camera_rotation(delta)

## Handles camera rotation with mouse when possessed (FPS style)
func _unhandled_input(event: InputEvent) -> void:
	if not is_possessed:
		return
	
	if event is InputEventMouseMotion:
		var mouse_event: InputEventMouseMotion = event as InputEventMouseMotion
		
		# Rotate unit horizontally (Y axis)
		rotate_y(-mouse_event.relative.x * mouse_sensitivity)
		
		# Rotate camera vertically (X axis)
		camera_x_rotation -= mouse_event.relative.y * mouse_sensitivity
		camera_x_rotation = clamp(camera_x_rotation, -PI/2, PI/2)
		
		if possession_camera:
			possession_camera.rotation.x = camera_x_rotation
	
	# Shooting with left mouse button
	elif event is InputEventMouseButton:
		var mouse_button: InputEventMouseButton = event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT and mouse_button.pressed:
			shoot()

func handle_camera_rotation(delta: float) -> void:
	# Mouse rotation is handled in _unhandled_input
	pass

## Sets up selection ring indicator
func setup_selection_ring() -> void:
	# Create a torus mesh to show selection
	selection_ring = MeshInstance3D.new()
	selection_ring.name = "SelectionRing"
	add_child(selection_ring)
	
	var torus_mesh: TorusMesh = TorusMesh.new()
	torus_mesh.inner_radius = 0.7
	torus_mesh.outer_radius = 0.9
	selection_ring.mesh = torus_mesh
	
	# Position at ground level
	selection_ring.position = Vector3(0, 0.1, 0)
	selection_ring.rotation_degrees = Vector3(90, 0, 0)
	
	# Make it green and semi-transparent
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0, 1, 0, 0.7)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	selection_ring.material_override = material
	
	# Hide initially
	selection_ring.visible = false

## Shows or hides selection ring
func set_selected(selected: bool) -> void:
	is_selected = selected
	if selection_ring:
		selection_ring.visible = selected
	print("PlayerUnit ", name, " selected: ", selected)

## Sets up weapon mesh (gun)
func setup_weapon() -> void:
	# Create weapon (simple box mesh)
	weapon_mesh = MeshInstance3D.new()
	weapon_mesh.name = "Weapon"
	possession_camera.add_child(weapon_mesh)
	
	var box_mesh: BoxMesh = BoxMesh.new()
	box_mesh.size = Vector3(0.1, 0.15, 0.5)  # Thin rectangle
	weapon_mesh.mesh = box_mesh
	
	# Position weapon in front-right of camera (FPS style)
	weapon_mesh.position = Vector3(0.3, -0.2, -0.4)
	weapon_mesh.rotation_degrees = Vector3(0, 0, 0)
	
	# Make it dark gray
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.2, 0.2, 0.2, 1.0)
	weapon_mesh.material_override = material
	
	# Create muzzle point (where bullets spawn)
	muzzle_point = Marker3D.new()
	muzzle_point.name = "MuzzlePoint"
	weapon_mesh.add_child(muzzle_point)
	muzzle_point.position = Vector3(0, 0, -0.3)  # Front of weapon
	
	# Hide weapon until possessed
	weapon_mesh.visible = false

## Handles shooting
func shoot() -> void:
	if not is_possessed or not muzzle_point:
		return
	
	print("PlayerUnit: Shooting!")
	
	# Get shoot direction from camera
	var camera_forward: Vector3 = -possession_camera.global_transform.basis.z
	var shoot_from: Vector3 = muzzle_point.global_position
	var shoot_to: Vector3 = shoot_from + camera_forward * 100.0
	
	# Perform raycast
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(shoot_from, shoot_to)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [self]  # Don't hit ourselves
	
	var result: Dictionary = space_state.intersect_ray(query)
	
	# Visual feedback: draw debug line
	create_bullet_tracer(shoot_from, shoot_to if result.is_empty() else result.get("position"))
	
	# Check if we hit something
	if not result.is_empty():
		var hit_body: Object = result.get("collider")
		print("  Hit: ", hit_body)
		
		# If enemy has take_damage method, call it
		if hit_body and hit_body.has_method("take_damage"):
			hit_body.take_damage(25)

## Creates a visual bullet tracer
func create_bullet_tracer(from: Vector3, to: Vector3) -> void:
	var tracer: MeshInstance3D = MeshInstance3D.new()
	get_tree().root.add_child(tracer)
	
	# Create line mesh
	var immediate_mesh: ImmediateMesh = ImmediateMesh.new()
	tracer.mesh = immediate_mesh
	
	immediate_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	immediate_mesh.surface_add_vertex(from)
	immediate_mesh.surface_add_vertex(to)
	immediate_mesh.surface_end()
	
	# Yellow color
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color.YELLOW
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tracer.material_override = material
	
	# Remove after short delay
	await get_tree().create_timer(0.1).timeout
	tracer.queue_free()

## Sets up path line visualization
func setup_path_line() -> void:
	move_path_line = MeshInstance3D.new()
	move_path_line.name = "PathLine"
	add_child(move_path_line)
	
	# Will be created dynamically when needed
	move_path_line.visible = false

## Commands unit to move to target position
func command_move_to(target: Vector3) -> void:
	move_target = target
	has_move_command = true
	print("PlayerUnit: Commanded to move to ", target)
	update_path_line()

## Updates the visual path line
func update_path_line() -> void:
	if not has_move_command or not move_path_line:
		return
	
	var from: Vector3 = global_position
	var to: Vector3 = move_target
	
	# Create line mesh
	var immediate_mesh: ImmediateMesh = ImmediateMesh.new()
	move_path_line.mesh = immediate_mesh
	
	immediate_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	immediate_mesh.surface_add_vertex(from)
	immediate_mesh.surface_add_vertex(to)
	immediate_mesh.surface_end()
	
	# Blue color for path
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0, 0.5, 1, 0.8)  # Light blue
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	move_path_line.material_override = material
	
	move_path_line.visible = true

## Hides the path line
func hide_path_line() -> void:
	if move_path_line:
		move_path_line.visible = false

