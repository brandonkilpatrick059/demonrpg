extends Node2D

func _physics_process(delta: float) -> void:
	handle_input()

func handle_input():
	var speed : int = 2
	if(Input.is_action_pressed("up")):
		global_position = global_position + Vector2(0,speed)
	if(Input.is_action_pressed("down")):
		global_position = global_position + Vector2(0,-speed)
	if(Input.is_action_pressed("left")):
		global_position = global_position + Vector2(speed,0)
	if(Input.is_action_pressed("right")):
		global_position = global_position + Vector2(-speed,0)
