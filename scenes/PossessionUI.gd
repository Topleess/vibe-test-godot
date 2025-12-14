extends CanvasLayer

## UI overlay for unit possession system
## Shows unit info and possession button when unit is selected

@onready var panel: Panel = $Panel
@onready var unit_name_label: Label = $Panel/VBoxContainer/UnitNameLabel
@onready var possess_button: Button = $Panel/VBoxContainer/PossessButton
@onready var hint_label: Label = $HintLabel

var player_controller: Node = null

func _ready() -> void:
	# Find player controller
	player_controller = get_node_or_null("../PlayerController")
	if player_controller:
		player_controller.unit_selected.connect(_on_unit_selected)
		player_controller.unit_possessed.connect(_on_unit_possessed)
		player_controller.possession_ended.connect(_on_possession_ended)
	
	# Connect button
	if possess_button:
		possess_button.pressed.connect(_on_possess_button_pressed)
	
	# Hide UI initially
	panel.visible = false
	update_hint_text()

func _on_unit_selected(unit: CharacterBody3D) -> void:
	if unit:
		show_unit_panel(unit)
	else:
		hide_unit_panel()

func show_unit_panel(unit: CharacterBody3D) -> void:
	panel.visible = true
	if unit_name_label:
		unit_name_label.text = "Unit: " + unit.name
	
	# Position panel near mouse
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	panel.position = mouse_pos + Vector2(20, 20)

func hide_unit_panel() -> void:
	panel.visible = false

func _on_possess_button_pressed() -> void:
	if player_controller and player_controller.has_method("possess_unit"):
		player_controller.possess_unit()

func _on_unit_possessed(unit: CharacterBody3D) -> void:
	hide_unit_panel()
	update_hint_text()

func _on_possession_ended() -> void:
	update_hint_text()

func update_hint_text() -> void:
	if not hint_label:
		return
	
	if not player_controller:
		hint_label.visible = false
		return
	
	# Access enum through the script reference
	var unit_mode_value: int = 1  # UNIT_MODE
	var rts_mode_value: int = 0   # RTS_MODE
	
	if player_controller.current_mode == unit_mode_value:
		hint_label.text = "WASD - Move | Mouse - Look | LMB - Shoot | ESC - Exit"
		hint_label.visible = true
	elif player_controller.current_mode == rts_mode_value:
		hint_label.text = "WASD - Camera | Mouse Wheel - Zoom | LMB - Select | RMB - Move"
		hint_label.visible = true
	else:
		hint_label.visible = false

