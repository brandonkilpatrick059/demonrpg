extends Node2D

var ready_to_delete : bool = false

func run_script():
	ready_to_delete = true

func _physics_process(delta: float) -> void:
	if(ready_to_delete):
		var player : Player = get_tree().get_first_node_in_group("player")
		if(player.is_in_battle()):
			queue_free()
	
