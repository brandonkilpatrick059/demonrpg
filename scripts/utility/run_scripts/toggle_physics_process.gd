extends Node

@export var toggle_node : Node = null
@export var enabled : bool = false

func run_script():
	toggle_node.set_physics_process(enabled)
