extends Node

@export var scene : PackedScene = null
@export var parent_node : Node = null
@export var add_to_group : String = ""

func run_script():
	var inst_scene = scene.instantiate()
	if(add_to_group != ""):
		var add_to : Node2D = get_tree().get_first_node_in_group(add_to_group)
		add_to.add_child(inst_scene)
	else:
		parent_node.add_child(inst_scene)
	inst_scene.position = Vector2(0,0)
