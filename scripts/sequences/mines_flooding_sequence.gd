extends Node2D

#-1 = off (sequence not started)
#0 = beginning (light flooding)
#1 = middle (medium flooding)
#2 = end (high flooding, player frozen, animates, fade-out)

var sequence_state : int = -1
var player_ref : Player = null

var timer := Timer.new()
var can_run : bool = false
var start_timer_amt : float = 0.0

func _ready() -> void:
	timer.one_shot = true
	add_child(timer)

func run_script():
	if(sequence_state == -1):
		sequence_state = 0
		timer.start(2.0)
		player_ref = get_tree().get_first_node_in_group("player")
		can_run = true

func _physics_process(delta: float) -> void:
	if(player_ref == null):
		player_ref = get_tree().get_first_node_in_group("player")
	$drowning_head.global_position = player_ref.global_position + Vector2(13,-12)
	if(timer.is_stopped() and can_run):
		if(sequence_state == 0):
			player_ref.play_texts([$drowning_text_1])
			sequence_state = 1
			can_run = false
			$tunnel_plug.visible = true
			start_timer_amt = 10.0
			$tunnel_plug/plug_wall/CollisionShape2D.disabled = false
		elif(sequence_state == 1):
			var texts : Array[Text] = [$drowning_text_2, $drowning_text_3]
			player_ref.play_texts(texts)
			player_ref.start_in_water()
			$TileMapLayer_water2.visible = true
			$water_area.set_active()
			sequence_state = 2
			start_timer_amt = 10.0
			can_run = false
		elif(sequence_state == 2):
			player_ref.stop()
			player_ref.freeze_input()
			$TileMapLayer_water3.visible = true
			player_ref.set_body_invisible()
			$drowning_head.visible = true
			$drowning_head.play("drown")
			sequence_state = 3
			start_timer_amt = 5.0
			can_run = true
			timer.start(start_timer_amt)
		elif(sequence_state == 3):
			sequence_state = 4
			player_ref.fade_out()
	if(player_ref != null and not player_ref.input_is_frozen() and can_run == false):
		can_run = true
		timer.start(start_timer_amt)
	
