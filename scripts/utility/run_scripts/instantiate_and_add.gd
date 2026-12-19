extends Node

@export var scene : PackedScene = null
@export var parent_node : Node = null

func run_script():
	var inst_scene = scene.instantiate()
	parent_node.add_child(inst_scene)
	inst_scene.position = Vector2(0,0)
