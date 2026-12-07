extends StaticBody2D
@export var gamestate_name : String = ""
@export var pickup_texts : Array[Text] = []
@export var sound : AudioStream = null

func _ready() -> void:
	var gamestate : GlobalGamestate = get_tree().get_first_node_in_group("gamestate")
	if(gamestate.get_state_map_value(gamestate_name) == "GATHERED"):
		queue_free()

func interact():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var gamestate : GlobalGamestate = get_tree().get_first_node_in_group("gamestate")
	player_ref.play_texts(pickup_texts)
	gamestate.set_state_map_value(gamestate_name,"GATHERED")
	player_ref.play_sound(sound)
	queue_free()
