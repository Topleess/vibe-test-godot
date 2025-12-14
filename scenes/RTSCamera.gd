extends Node3D

## RTS-style camera controller with WASD movement and zoom
## Provides top-down view of the battlefield

# Camera settings
const MOVE_SPEED: float = 15.0
const ZOOM_SPEED: float = 2.0
const MIN_ZOOM: float = 5.0
const MAX_ZOOM: float = 30.0

# Camera bounds (optional, can be expanded later)
const BOUNDS_X: float = 40.0
const BOUNDS_Z: float = 40.0

@onready var camera: Camera3D = $Camera3D

var camera_height: float = 15.0
var is_active: bool = true

func _ready() -> void:
	update_camera_position()

func _process(delta: float) -> void:
	if not is_active:
		return
	
	handle_movement(delta)

func _input(event: InputEvent) -> void:
	if not is_active:
		return
	
	handle_zoom_input(event)

## Handles WASD camera movement
func handle_movement(delta: float) -> void:
	var move_input: Vector3 = Vector3.ZERO
	
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		move_input.x -= 1.0
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		move_input.x += 1.0
	if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W):
		move_input.z -= 1.0
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		move_input.z += 1.0
	
	if move_input.length_squared() > 0.0:
		move_input = move_input.normalized()
		global_position += move_input * MOVE_SPEED * delta
		
		# Clamp to bounds
		global_position.x = clamp(global_position.x, -BOUNDS_X, BOUNDS_X)
		global_position.z = clamp(global_position.z, -BOUNDS_Z, BOUNDS_Z)

## Handles mouse wheel zoom
func handle_zoom_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		
		# Mouse wheel up = zoom in (decrease height)
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP and mouse_event.pressed:
			camera_height -= ZOOM_SPEED
			camera_height = clamp(camera_height, MIN_ZOOM, MAX_ZOOM)
			update_camera_position()
		
		# Mouse wheel down = zoom out (increase height)
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse_event.pressed:
			camera_height += ZOOM_SPEED
			camera_height = clamp(camera_height, MIN_ZOOM, MAX_ZOOM)
			update_camera_position()

## Updates camera position based on height
func update_camera_position() -> void:
	if camera:
		camera.position = Vector3(0, camera_height, camera_height * 0.7)
		camera.look_at(global_position, Vector3.UP)

## Enables or disables camera input
func set_active(active: bool) -> void:
	is_active = active

## Smoothly moves camera to a target position
func move_to_position(target_pos: Vector3, duration: float = 1.0) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(self, "global_position", target_pos, duration)

