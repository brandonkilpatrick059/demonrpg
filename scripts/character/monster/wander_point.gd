@tool
extends Area2D

@export var up : bool = false
@export var down : bool = false
@export var left : bool = false
@export var right : bool = false
@export var queue_free_wanderer : bool = false
@export var second_check_group : String = ""

var available_directions : Array[String] = []

func _ready() -> void:
	if(up):
		if(Engine.is_editor_hint()):
			$arrow_up.visible = true
		available_directions.append("up")
	if(down):
		if(Engine.is_editor_hint()):
			$arrow_down.visible = true
		available_directions.append("down")
	if(left):
		if(Engine.is_editor_hint()):
			$arrow_left.visible = true
		available_directions.append("left")
	if(right):
		if(Engine.is_editor_hint()):
			$arrow_right.visible = true
		available_directions.append("right")

func _on_area_entered(area: Area2D) -> void:
	if(area.get_parent().is_in_group("wandering_monster")):
		if(second_check_group == "" || area.get_parent().is_in_group(second_check_group)):
			if(queue_free_wanderer):
				area.get_parent().queue_free()
			else:
				area.get_parent().set_change_direction(available_directions)
