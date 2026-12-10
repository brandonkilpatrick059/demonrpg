class_name NPCArtifactDealer extends StaticBody2D

var awaiting_start_trade : bool = false

var emerging : bool = false
var emerged : bool = true

var active : bool = true

var interact_timer := Timer.new()

func _ready() -> void:
	set_physics_process(false)
	$AnimatedSprite2D.play("retracted")
	interact_timer.one_shot = true
	add_child(interact_timer)

func set_active():
	active = true

func set_inactive():
	active = false

func interact():
	if(active and interact_timer.is_stopped()):
		$greeting_sound.run_script()
		$play_texts.run_script()
		$AnimatedSprite2D.play("emerge")
		emerging = true
		$AudioStreamPlayer2D.stream = load("res://audio/effects/seal_trader_emerge.ogg")
		$AudioStreamPlayer2D.play()
		if(get_compliant_familiars().size() > 0):
			awaiting_start_trade = true
			set_physics_process(true)

func _on_emerge_zone_body_exited(body: Node2D) -> void:
	if(body.is_in_group("player") and emerged):
		$AnimatedSprite2D.play("retract")
		$AudioStreamPlayer2D.stream = load("res://audio/effects/seal_trader_emerge.ogg")
		$AudioStreamPlayer2D.play()
		emerging = false
		emerged = false
		set_physics_process(false)

func open_familiar_choice():
	var compliant_familiars : Array[Familiar] = get_compliant_familiars()
	var familiar_names : Array[String] = []
	for familiar : Familiar in compliant_familiars:
		var familiar_name : String = familiar.get_familiar_name()
		familiar_names.append(familiar_name)
	var action_menu_options : Array[String] = []
	action_menu_options.append_array(familiar_names)
	action_menu_options.append("LEAVE")
	var camera : Camera2D = get_tree().get_first_node_in_group("camera")
	$GenericActionMenu.global_position = camera.get_screen_center_position()
	$GenericActionMenu.set_parent_node(self)
	$GenericActionMenu.set_actions(action_menu_options)
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	player_ref.freeze_input()
	set_inactive()
	$AudioStreamPlayer2D.stream = load("res://audio/effects/bell_quick.ogg")
	$AudioStreamPlayer2D.play()

func take_action(chosen_action : String):
	if(chosen_action == "LEAVE"):
		set_active()
		$GenericActionMenu.set_inactive()
		$AudioStreamPlayer2D.stream = load("res://audio/effects/brush_snare.ogg")
		$AudioStreamPlayer2D.play()
		var player_ref : Player = get_tree().get_first_node_in_group("player")
		player_ref.unfreeze_input()
		interact_timer.start(0.5)
	else:
		var compliant_familiars : Array[Familiar] = get_compliant_familiars()
		var chosen_familiar : Familiar = null
		for familiar : Familiar in compliant_familiars:
			if(familiar.get_familiar_name() == chosen_action):
				chosen_familiar = familiar
				break
		var player_ref : Player = get_tree().get_first_node_in_group("player")
		player_ref.remove_familiar_from_team(chosen_familiar)
		var num_seals : int = player_ref.get_pentacle_charms()
		$GenericActionMenu.set_inactive()
		player_ref.set_pentacle_charms(num_seals + 2)
		player_ref.unfreeze_input()
		player_ref.set_active()
		player_ref.play_sound(load("res://audio/effects/feed.ogg"))
		set_active()
		interact_timer.start(0.5)

func get_compliant_familiars() -> Array[Familiar]:
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var compliant_familiars : Array[Familiar] = []
	for familiar : Familiar in player_ref.get_familiars_team():
		if(not familiar.is_incorporeal()):
			compliant_familiars.append(familiar)
	return compliant_familiars

func _on_animated_sprite_2d_animation_finished() -> void:
	if(emerging):
		$AnimatedSprite2D.play("default")
		emerged = true
	elif(not emerging and emerged):
		$AnimatedSprite2D.play("retracted")

func _physics_process(delta: float) -> void:
	if(active):
		var player_ref : Player = get_tree().get_first_node_in_group("player")
		if not player_ref.input_is_frozen() and awaiting_start_trade:
			awaiting_start_trade = false
			open_familiar_choice()
	else:
		$GenericActionMenu.set_active()
		
