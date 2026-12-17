extends Area2D

@export var location_text : String = ""
var location_played : bool = false

func _on_body_entered(body: Node2D) -> void:
	if(body.is_in_group("player") and not location_played):
		location_played = true
		body.display_location_text(location_text)
