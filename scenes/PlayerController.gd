extends Node

## Player controller managing input states: RTS mode vs Unit possession mode
## Handles unit selection, possession, and input routing

enum ControlMode {
	RTS_MODE,      # Free-roaming camera, can select units
	UNIT_MODE      # Controlling a specific unit
}

var current_mode: ControlMode = ControlMode.RTS_MODE
var possessed_unit: CharacterBody3D = null
var selected_unit: CharacterBody3D = null

# References
var rts_camera: Node3D = null
var possession_camera: Camera3D = null

# Signals
signal unit_selected(unit: CharacterBody3D)
signal unit_possessed(unit: CharacterBody3D)
signal possession_ended()

func _ready() -> void:
	# Find camera references
	rts_camera = get_node_or_null("../RTSCamera")
	if not rts_camera:
		push_error("PlayerController: RTSCamera not found!")

func _unhandled_input(event: InputEvent) -> void:
	if current_mode == ControlMode.RTS_MODE:
		handle_rts_input(event)
	elif current_mode == ControlMode.UNIT_MODE:
		handle_unit_input(event)

## Handles input in RTS mode (unit selection)
func handle_rts_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		
		# Left click to select units
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			attempt_select_unit()
		
		# Right click to command selected units to move
		elif mouse_event.button_index == MOUSE_BUTTON_RIGHT and mouse_event.pressed:
			attempt_command_move()

## Attempts to select a unit via raycast
func attempt_select_unit() -> void:
	if not rts_camera:
		push_error("PlayerController: RTS camera not found!")
		return
	
	var camera: Camera3D = rts_camera.get_node_or_null("Camera3D")
	if not camera:
		push_error("PlayerController: Camera3D not found in RTSCamera!")
		return
	
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var from: Vector3 = camera.project_ray_origin(mouse_pos)
	var to: Vector3 = from + camera.project_ray_normal(mouse_pos) * 1000.0
	
	print("PlayerController: Raycast from ", from, " to ", to)
	
	# Perform raycast
	var space_state: PhysicsDirectSpaceState3D = camera.get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	
	var result: Dictionary = space_state.intersect_ray(query)
	
	if result.is_empty():
		print("PlayerController: Raycast hit nothing")
		deselect_unit()
		return
	
	var collider: Object = result.get("collider")
	print("PlayerController: Raycast hit ", collider)
	
	if collider and collider is CharacterBody3D:
		var body: CharacterBody3D = collider as CharacterBody3D
		print("PlayerController: Hit CharacterBody3D, groups: ", body.get_groups())
		
		# Check if it's a player unit (not enemy)
		if body.is_in_group("player_units"):
			select_unit(body)
		else:
			print("PlayerController: Not a player unit")
			deselect_unit()
	else:
		print("PlayerController: Hit is not a CharacterBody3D")
		deselect_unit()

## Attempts to command selected units to move to clicked location
func attempt_command_move() -> void:
	if not selected_unit:
		return
	
	if not rts_camera:
		return
	
	var camera: Camera3D = rts_camera.get_node_or_null("Camera3D")
	if not camera:
		return
	
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var from: Vector3 = camera.project_ray_origin(mouse_pos)
	var to: Vector3 = from + camera.project_ray_normal(mouse_pos) * 1000.0
	
	# Perform raycast to find ground/floor
	var space_state: PhysicsDirectSpaceState3D = camera.get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	
	var result: Dictionary = space_state.intersect_ray(query)
	
	if result.is_empty():
		print("PlayerController: No valid move target")
		return
	
	var target_position: Vector3 = result.get("position")
	print("PlayerController: Commanding unit to move to ", target_position)
	
	# Command the selected unit to move
	if selected_unit.has_method("command_move_to"):
		selected_unit.command_move_to(target_position)

## Selects a player unit
func select_unit(unit: CharacterBody3D) -> void:
	if selected_unit == unit:
		return
	
	# Deselect previous unit
	if selected_unit and selected_unit.has_method("set_selected"):
		selected_unit.set_selected(false)
	
	selected_unit = unit
	
	# Show selection on new unit
	if selected_unit and selected_unit.has_method("set_selected"):
		selected_unit.set_selected(true)
	
	emit_signal("unit_selected", unit)
	print("PlayerController: Selected unit ", unit.name)

## Deselects current unit
func deselect_unit() -> void:
	if selected_unit:
		# Hide selection ring
		if selected_unit.has_method("set_selected"):
			selected_unit.set_selected(false)
		
		selected_unit = null
		emit_signal("unit_selected", null)

## Handles input when possessing a unit
func handle_unit_input(event: InputEvent) -> void:
	# Press Escape/Tab to unpossess
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and (key_event.keycode == KEY_ESCAPE or key_event.keycode == KEY_TAB):
			unpossess_unit()

## Possesses the selected unit
func possess_unit() -> void:
	if not selected_unit:
		push_warning("PlayerController: No unit selected to possess!")
		return
	
	possessed_unit = selected_unit
	current_mode = ControlMode.UNIT_MODE
	
	# Disable RTS camera
	if rts_camera:
		rts_camera.set_active(false)
	
	# Enable unit's possession camera
	if possessed_unit.has_method("enable_possession_camera"):
		possessed_unit.enable_possession_camera(true)
	
	emit_signal("unit_possessed", possessed_unit)
	print("PlayerController: Possessed unit ", possessed_unit.name)

## Exits possession mode and returns to RTS camera
func unpossess_unit() -> void:
	if not possessed_unit:
		return
	
	# Disable unit's possession camera
	if possessed_unit.has_method("enable_possession_camera"):
		possessed_unit.enable_possession_camera(false)
	
	# Store position for camera transition
	var unit_pos: Vector3 = possessed_unit.global_position
	
	possessed_unit = null
	current_mode = ControlMode.RTS_MODE
	
	# Re-enable RTS camera and move it to unit position
	if rts_camera:
		rts_camera.global_position = unit_pos
		rts_camera.set_active(true)
	
	emit_signal("possession_ended")
	print("PlayerController: Exited possession mode")

## Updates unit movement when possessed
func _process(delta: float) -> void:
	if current_mode == ControlMode.UNIT_MODE and possessed_unit:
		update_possessed_unit_movement()

## Routes player input to possessed unit
func update_possessed_unit_movement() -> void:
	if not possessed_unit or not possessed_unit.has_method("set_move_direction_possessed"):
		return
	
	var move_input: Vector2 = Vector2.ZERO
	
	# Forward/backward
	if Input.is_key_pressed(KEY_W):
		move_input.y += 1.0  # Forward (fixed inversion)
	if Input.is_key_pressed(KEY_S):
		move_input.y -= 1.0  # Backward (fixed inversion)
	
	# Strafe left/right
	if Input.is_key_pressed(KEY_A):
		move_input.x -= 1.0  # Strafe left
	if Input.is_key_pressed(KEY_D):
		move_input.x += 1.0  # Strafe right
	
	possessed_unit.set_move_direction_possessed(move_input)
