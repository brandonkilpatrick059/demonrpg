extends Area2D

@export var active : bool = false

func set_active():
	active = true

func set_inactive():
	active = false

func _on_body_entered(body: Node2D) -> void:
	if(active):
		if(body.is_in_group("player")):
			body.start_in_water()

func _on_body_exited(body: Node2D) -> void:
	if(active):
		if(body.is_in_group("player")):
			body.end_in_water()
