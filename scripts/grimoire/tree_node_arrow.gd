class_name TreeNodeArrow extends Area2D
@onready var sprite : Sprite2D = $arrow
@onready var box : Sprite2D = $box
@onready var label : Label = $Label

var active : bool = false

func set_label(text : String):
	label.text = text
	active = true




func _on_body_entered(body: Node2D) -> void:
	sprite.modulate = Color(1,0,0)
	box.visible = true
	label.visible = true
	if(active):
		$AudioStreamPlayer.stream = load("res://audio/effects/text_type.ogg")
		$AudioStreamPlayer.play()


func _on_body_exited(body: Node2D) -> void:
	sprite.modulate = Color(1,1,1)
	box.visible = false
	label.visible = false
