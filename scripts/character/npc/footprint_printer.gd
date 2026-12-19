extends Node2D

func _physics_process(delta: float) -> void:
	if(get_parent().grid_aligned and $Timer.is_stopped()):
		var direction : String = get_parent().get_facing_direction()
		var footprints : AnimatedSprite2D = load("res://npc/footprints.tscn").instantiate()
		get_parent().get_parent().add_child(footprints)
		footprints.global_position = get_parent().global_position
		footprints.play(direction)
		$Timer.start(0.25)
