extends Area2D

var opened : bool = false

func _ready() -> void:
	var gamestate : GlobalGamestate = get_tree().get_first_node_in_group("gamestate")
	if(gamestate.get_state_map_value(name) == "OPENED"):
		opened = true
	if(opened):
		$StaticBody2D.disabled = false
		$AnimatedSprite2D.play("opened")
	else:
		$StaticBody2D.disabled = true
		$AnimatedSprite2D.play("closed")


func _on_body_entered(body: Node2D) -> void:
	if(body.is_in_group("player")):
		
