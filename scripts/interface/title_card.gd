extends Node2D

var ready_to_transition : bool = false

func run_script():
	#var main_music_player = get_tree().get_first_node_in_group("main_music_player")
	#main_music_player.stop()
	for sound_player in get_tree().get_nodes_in_group("main_music_player"):
		sound_player.queue_free()
	visible = true
	ready_to_transition = true
	var player : Player = get_tree().get_first_node_in_group("player")
	player.freeze_input()
	var fade_node : FadeNode = load("res://utility/faders/fade_node.tscn").instantiate()
	fade_node.set_target_modulate(Color(0,0,0,0),0.2,0.2,3.0)
	$Label.add_child(fade_node)
	$AudioStreamPlayer.play()

func _physics_process(delta: float) -> void:
	var camera : Camera2D = get_tree().get_first_node_in_group("camera")
	global_position = camera.get_screen_center_position()
	if($Label.get_child_count() == 0 and ready_to_transition):
		var transition_to_scene = "res://locations/zone_manager_start.tscn"
		get_tree().change_scene_to_packed(load(transition_to_scene))
