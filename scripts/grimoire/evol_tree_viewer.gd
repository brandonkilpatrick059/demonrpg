class_name EvolTreeViewer extends Node2D

func load_evol_tree(path : String, center_on_name : String):
	var evol_tree :EvolTree = load(path).instantiate()
	evol_tree.center_on_name(center_on_name)
	add_child(evol_tree)

func _physics_process(delta: float) -> void:
	if(Input.is_action_just_pressed("action_2")):
		get_parent().evol_tree_callback()
		queue_free()
