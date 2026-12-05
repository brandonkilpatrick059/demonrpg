extends Node2D

@export var child_nodes : Array[Node] = []
@export var distance : float = 100.0

func _physics_process(delta: float) -> void:
	var player : Player = get_tree().get_first_node_in_group("player")
	if(player.global_position.distance_to(global_position) < distance):
		add_children()
	else:
		remove_children()

func remove_children():
	for child in get_children():
		remove_child(child)

func add_children():
	for child in child_nodes:
		add_child(child)
