extends Area2D

func _on_body_entered(body: Node2D) -> void:
	if(body.is_in_group("player")):
		body.start_climbing()

func _on_body_exited(body: Node2D) -> void:
	if(body.is_in_group("player")):
		body.stop_climbing()

func _on_area_entered(area: Node2D) -> void:
	if(area.is_in_group("wandering_monster")):
		area.start_climbing()

func _on_area_exited(area: Node2D) -> void:
	if(area.is_in_group("wandering_monster")):
		area.stop_climbing()
