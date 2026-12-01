class_name EvolTree extends Node2D

@export var border_size : int = 640

func _physics_process(delta: float) -> void:
	handle_input()

func center_on_name(center_name : String):
	var name_vect : Vector2 = get_node(center_name).global_position
	global_position = global_position - name_vect

func handle_input():
	var speed : int = 2
	if(Input.is_action_pressed("up") and not exceeds_border(Vector2(0,speed))):
		global_position = global_position + Vector2(0,speed)
	if(Input.is_action_pressed("down") and not exceeds_border(Vector2(0,-speed))):
		global_position = global_position + Vector2(0,-speed)
	if(Input.is_action_pressed("left") and not exceeds_border(Vector2(speed,0))):
		global_position = global_position + Vector2(speed,0)
	if(Input.is_action_pressed("right") and not exceeds_border(Vector2(-speed,0))):
		global_position = global_position + Vector2(-speed,0)

func exceeds_border(add_vect : Vector2) -> bool:
	var test_position = global_position + add_vect
	var camera : Camera2D = get_tree().get_first_node_in_group("camera")
	var screen_center_pos : Vector2 = camera.get_screen_center_position()
	if(test_position.distance_to(screen_center_pos) >= border_size):
		return true
	else:
		return false 
