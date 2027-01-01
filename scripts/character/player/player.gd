class_name Player extends Node2D

@export var familiar_team : Array[Familiar] = []
@export var stored_familiars : Array[Familiar] = []
@export var pentacle_charms : int = 0
@export var stored_equip_items : Array[EquipItem] = []
var max_stored_equip_items : int = 8

var facing_direction : String = "down"
var walking : bool = false
var moving : bool = false

@onready var body : AnimatedSprite2D = $body
@onready var head : AnimatedSprite2D = $head
@onready var flash_light : PointLight2D = $flashlight
@onready var no_light : PointLight2D = $nolight
@onready var move_collider : Area2D = $move_collider
@onready var location_label : Label = $location_label

var climbing : bool = false
var in_water : bool = false
var in_high_water : bool = false

var move_speed_vect : Vector2 = Vector2(0,0)
var input_frozen = false
var can_move = true

var starting_battle : bool = false
var battle_underway : bool = false
var staged_encounter : Encounter = null
var encounter_on_control_return : Encounter = null

var showing_summary = false
var showing_menu = false

var camera_panning : bool = false
var camera_returning : bool = false
var camera_pan_destination : Vector2 = Vector2(0,0)
var camera_pan_speed : float = 1.0
var camera_panning_timer := Timer.new()

@export var active : bool = true

var can_play_step_sound : bool = true

var grid_aligned_callback_node : Node = null

var play_time_timer := Timer.new()
var play_time_seconds : int = 0

var discovered_familiars : Array[String] = []

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0,0,0,1))
	head.play(facing_direction)
	fade_in()
	add_child(play_time_timer)
	play_time_timer.one_shot = true
	play_time_timer.start(1.0)
	camera_panning_timer.one_shot = true
	add_child(camera_panning_timer)

func add_stored_equip_item(item : EquipItem):
	if(stored_equip_items.size() < max_stored_equip_items):
		stored_equip_items.append(item)

func remove_stored_equip_item(item : EquipItem):
	stored_equip_items.erase(item)

func get_familiars_team() -> Array[Familiar]:
	for familiar in familiar_team:
		familiar.set_roused()
	return familiar_team

func set_familiars_team(in_team : Array[Familiar]):
	familiar_team.clear()
	familiar_team.append_array(in_team)

func get_stored_familiars() -> Array[Familiar]:
	for familiar in stored_familiars:
		familiar.set_stored()
	return stored_familiars

func set_stored_familiars(in_familiars : Array[Familiar]):
	stored_familiars.clear()
	stored_familiars.append_array(in_familiars)

func remove_familiar_from_team(chosen_familiar : Familiar):
	familiar_team.erase(chosen_familiar)
	chosen_familiar.queue_free()

func get_pentacle_charms() -> int:
	return pentacle_charms

func set_pentacle_charms(num : int):
	pentacle_charms = num

func turn_on_flashlight():
	var gamestate : GlobalGamestate = get_tree().get_first_node_in_group("gamestate")
	if gamestate.get_state_map_value("HAS_LAMP") == "TRUE":
		flash_light.enabled = true
	else:
		no_light.enabled = true

func turn_off_flashlight():
	flash_light.enabled = false
	no_light.enabled = false

func freeze_input():
	input_frozen = true

func unfreeze_input():
	input_frozen = false
	if(encounter_on_control_return != null):
		start_encounter(encounter_on_control_return)

func set_encounter_on_unfreeze_input(encounter : Encounter):
	encounter_on_control_return = encounter

func input_is_frozen() -> bool:
	return input_frozen

var frames_pressed : int = 0

func handle_input():
	var frames_until_walk = 5
	if(not input_is_frozen() and not fader_is_fading()):
		if(Input.is_action_pressed("up")):
			if(facing_direction == "up"):
				frames_pressed = frames_pressed + 1
			if(grid_aligned()):
				facing_direction = "up"
				if(frames_pressed > frames_until_walk):
					walking = true
		elif(Input.is_action_pressed("down")):
			if(facing_direction == "down"):
				frames_pressed = frames_pressed + 1
			if(grid_aligned()):
				facing_direction = "down"
				if(frames_pressed > frames_until_walk):
					walking = true
		elif(Input.is_action_pressed("left")):
			if(facing_direction == "left"):
				frames_pressed = frames_pressed + 1
			if(grid_aligned()):
				facing_direction = "left"
				if(frames_pressed > frames_until_walk):
					walking = true
		elif(Input.is_action_pressed("right")):
			if(facing_direction == "right"):
				frames_pressed = frames_pressed + 1
			if(grid_aligned()):
				facing_direction = "right"
				if(frames_pressed > frames_until_walk):
					walking = true
		else:
			frames_pressed = 0
			walking = false
		if(Input.is_action_just_pressed("dev")):
			pan_camera(global_position + Vector2(0,400),2)
		if(Input.is_action_pressed("select")):
			activate_summary()
		if(Input.is_action_pressed("menu")):
			if(not showing_menu && $input_timer.is_stopped()):
				if(get_tree().get_first_node_in_group("rain_effect") != null):
					var rain_effect = get_tree().get_first_node_in_group("rain_effect")
					if(rain_effect.is_active()):
						rain_effect.visible = false
				showing_menu = true
				show_pause_menu()
				get_tree().paused = true
				$input_timer.start(0.5)
			elif(showing_menu):
				if(get_tree().get_first_node_in_group("rain_effect") != null):
					var rain_effect = get_tree().get_first_node_in_group("rain_effect")
					if(rain_effect.is_active()):
						rain_effect.visible = true
				showing_menu = false
				$AudioStreamPlayer.stream = load("res://audio/effects/bell_quick.ogg")
				$AudioStreamPlayer.play()
		if(Input.is_action_just_pressed("action_1")):
			if(grid_aligned() and $input_timer.is_stopped()):
				handle_interact()

func deactivate_summary():
	if(showing_summary):
		if(get_tree().get_first_node_in_group("rain_effect") != null):
			var rain_effect = get_tree().get_first_node_in_group("rain_effect")
			if(rain_effect.is_active()):
				rain_effect.visible = true
		showing_summary = false
		$AudioStreamPlayer.stream = load("res://audio/effects/bell_quick.ogg")
		$AudioStreamPlayer.play()

func activate_summary():
	if(familiar_team.size() > 0):
		if(not showing_summary && $input_timer.is_stopped()):
			if(get_tree().get_first_node_in_group("rain_effect") != null):
				var rain_effect = get_tree().get_first_node_in_group("rain_effect")
				if(rain_effect.is_active()):
					rain_effect.visible = false
			showing_summary = true
			show_summary()
			get_tree().paused = true
			$input_timer.start(0.5)
		elif(showing_summary):
			if(get_tree().get_first_node_in_group("rain_effect") != null):
				var rain_effect = get_tree().get_first_node_in_group("rain_effect")
				if(rain_effect.is_active()):
					rain_effect.visible = true
			showing_summary = false
			$AudioStreamPlayer.stream = load("res://audio/effects/bell_quick.ogg")
			$AudioStreamPlayer.play()

func exit_pause_menu():
	if(showing_menu):
		if(get_tree().get_first_node_in_group("rain_effect") != null):
			var rain_effect = get_tree().get_first_node_in_group("rain_effect")
			if(rain_effect.is_active()):
				rain_effect.visible = true
		showing_menu = false
		$AudioStreamPlayer.stream = load("res://audio/effects/bell_quick.ogg")
		$AudioStreamPlayer.play()

func play_sound(stream : AudioStream):
	$AudioStreamPlayer.stream = stream
	$AudioStreamPlayer.play()

func start_input_timer(time : float):
	$input_timer.start(time)

func show_summary():
	if(familiar_team.size() > 0):
		var summary : FamiliarSummary = load("res://interface/familiar_summary.tscn").instantiate()
		get_parent().add_child(summary)
		var summarize_familiars : Array[Familiar] = []
		summarize_familiars.append_array(get_familiars_team())
		summarize_familiars.push_front($L0girl)
		summary.set_familiars(summarize_familiars)
		var camera : Camera2D = get_tree().get_first_node_in_group("camera")
		var pos : Vector2 = camera.get_screen_center_position()
		summary.global_position = pos

func show_pause_menu():
	var pause_menu= load("res://menu/pause_menu.tscn").instantiate()
	var camera : Camera2D = get_tree().get_first_node_in_group("camera")
	var pos : Vector2 = camera.get_screen_center_position()
	pause_menu.global_position = pos
	get_parent().add_child(pause_menu)

func start_climbing():
	climbing = true

func stop_climbing():
	climbing = false

func start_in_water():
	in_water = true

func end_in_water():
	in_water = false
	end_in_high_water()

func start_in_high_water():
	in_high_water = true
	var except_head : bool = true
	set_body_invisible(except_head)

func end_in_high_water():
	in_high_water = false
	set_body_visible()

func handle_animation():
	var animation_name : String = ""
	if(moving):
		head.speed_scale = 3.0
		if(not climbing):
			animation_name =str("walk_",facing_direction)
		else:
			animation_name = "climbing"
		if(in_water):
			animation_name = str(animation_name,"_water")
		if(body.animation != animation_name):
			body.play(animation_name)
			body.frame = 0
		if(body.frame == 1 || body.frame == 3):
			if(can_play_step_sound):
				$footfall_player.stream = load("res://audio/effects/step.ogg")
				$footfall_player.play()
				can_play_step_sound = false
		else:
			can_play_step_sound = true
	else:
		head.speed_scale = 1.0
		if(not climbing):
			animation_name =str("stand_",facing_direction)
			if(in_water):
				animation_name = str(animation_name,"_water")
		else:
			animation_name = "climbing_stationary"
		if(body.animation != animation_name):
			body.play(animation_name)
	var head_animation_name : String = facing_direction
	if(in_high_water):
		head_animation_name = str(head_animation_name,"_water")
	if(head.animation != head_animation_name):
		var keep_frame : int = head.frame
		var keep_progress : float = head.frame_progress
		if(not climbing):
			head.play(head_animation_name)
		else:
			head.play("up")
		head.frame = keep_frame
		head.frame_progress = keep_progress

func start_encounter(encounter :Encounter):
	if(starting_battle == false):
		starting_battle = true
		staged_encounter = encounter
		can_move = false
		fade_out()
		$AudioStreamPlayer.stream = load("res://audio/effects/encounter.ogg")
		$AudioStreamPlayer.play()

func fader_is_fading() -> bool:
	var is_fading : bool = false
	if($fade_to_black.get_child_count() > 0):
		is_fading = true
	return is_fading

func is_in_battle():
	return battle_underway

func start_battle():
	battle_underway = true
	starting_battle = false
	disable_overworld()
	var opponent_familiars : Array[Familiar] = staged_encounter.get_opponents()
	var input_familiars : Array[Familiar] = []
	for familiar in opponent_familiars:
		add_child(familiar)
		input_familiars.append(familiar)
	#for familiar in familiar_team:
		#add_child(familiar)
	var battle_system : BattleSystemManager = load("res://battle/battle_system.tscn").instantiate()
	get_parent().add_child(battle_system)
	var camera : Camera2D = get_tree().get_first_node_in_group("camera")
	var pos : Vector2 = camera.get_screen_center_position()
	battle_system.global_position = pos
	battle_system.establish_origin()
	battle_system.play_music(staged_encounter.get_music())
	var player_input_familiars : Array[Familiar] = []
	for familiar in familiar_team:
		player_input_familiars.append(familiar)
	battle_system.set_familiars(player_input_familiars,input_familiars)
	var battle_is_escapable : bool = staged_encounter.is_escapable()
	battle_system.set_is_escapable(battle_is_escapable)
	set_inactive()

func end_battle(end_player_familiars : Array[Familiar]):
	familiar_team.clear()
	for familiar in end_player_familiars:
		familiar_team.append(familiar)
		familiar.reparent(self)
		familiar.set_inactive()
	var battle_system : = get_tree().get_first_node_in_group("battle_system")
	battle_system.queue_free()
	staged_encounter.queue_free()
	var evolving_familiars : Array[Familiar] = get_familiars_ready_to_evolve()
	if(evolving_familiars.size() > 0):
		handle_evolultions(evolving_familiars)
	else:
		return_to_overworld()
		battle_underway = false

func set_body_invisible(body_only : bool = false):
	$body.visible = false
	if(not body_only):
		$head.visible = false

func set_body_visible():
	$body.visible = true
	$head.visible = true


func play_body_animation(name : String):
	body.play(name)

func play_head_animation(name : String):
	head.play(name)

func check_and_handle_evolutions():
	var evolving_familiars : Array[Familiar] = get_familiars_ready_to_evolve()
	if(evolving_familiars.size() > 0):
		handle_evolultions(evolving_familiars)

func get_familiars_ready_to_evolve() -> Array[Familiar]:
	var evolving_familiars : Array[Familiar] = []
	for familiar in familiar_team:
		if(familiar.is_ready_to_evolve()):
			evolving_familiars.append(familiar)
	return evolving_familiars

func handle_evolultions(evolving_familiars : Array[Familiar]):
	if(evolving_familiars.size() > 0):
		var evolution_interface : FamiliarEvolve
		evolution_interface = load("res://interface/familiar_evolve.tscn").instantiate()
		var camera : Camera2D = get_tree().get_first_node_in_group("camera")
		var pos : Vector2 = camera.get_screen_center_position()
		evolution_interface.global_position = pos
		get_parent().add_child(evolution_interface)
		evolution_interface.set_evolving_familiars(evolving_familiars)

func return_to_overworld():
	var global_modulate = get_tree().get_first_node_in_group("global_modulate")
	if(global_modulate != null):
		global_modulate.visible = true
	var global_music = get_tree().get_nodes_in_group("global_music_player")
	for music in global_music:
		if(not music.is_in_group("no_restart")):
			music.play()
	set_active()
	can_move = true
	fade_in()

func disable_overworld():
	var global_modulate = get_tree().get_first_node_in_group("global_modulate")
	if(global_modulate != null):
		global_modulate.visible = false
	var global_music = get_tree().get_nodes_in_group("global_music_player")
	for music in global_music:
		music.stop()

func fade_in(start_faded_out : bool = false):
	if(start_faded_out):
		$fade_to_black.modulate = Color(1,1,1,1)
	var fade_node : FadeNode = load("res://utility/faders/fade_node.tscn").instantiate()
	var fade_out = Color(1,1,1,0)
	fade_node.set_target_modulate(fade_out,0.2,0.2)
	$fade_to_black.add_child(fade_node)

func fade_out(start_faded_in : bool = false):
	if(start_faded_in):
		$fade_to_black.modulate = Color(1,1,1,0)
	var fade_node : FadeNode = load("res://utility/faders/fade_node.tscn").instantiate()
	var fade_out = Color(1,1,1,1)
	fade_node.set_target_modulate(fade_out,0.2,0.2)
	$fade_to_black.add_child(fade_node)

func handle_interact():
	match facing_direction:
		"up":
			if($move_collider_up.get_overlapping_bodies().size() > 0):
				for body in $move_collider_up.get_overlapping_bodies():
					if body.is_in_group("interactable"):
						interact_with(body)
		"down":
			if($move_collider_down.get_overlapping_bodies().size() > 0):
				for body in $move_collider_down.get_overlapping_bodies():
					if body.is_in_group("interactable"):
						interact_with(body)
		"left":
			if($move_collider_left.get_overlapping_bodies().size() > 0):
				for body in $move_collider_left.get_overlapping_bodies():
					if body.is_in_group("interactable"):
						interact_with(body)
		"right":
			if($move_collider_right.get_overlapping_bodies().size() > 0):
				for body in $move_collider_right.get_overlapping_bodies():
					if body.is_in_group("interactable"):
						interact_with(body)

func interact_with(node : Node):
	node.interact()
	walking = false
	moving = false
	move_speed_vect = Vector2(0,0)

func handle_movement():
	if(grid_aligned()):
		grid_aligned_callback()
	if(walking && can_move):
		var speed : float = 1.5
		if(grid_aligned() && can_move):
			match facing_direction:
				"up":
					if($move_collider_up.get_overlapping_bodies().size() == 0):
						move_speed_vect = Vector2(0,-speed)
						moving = true
					else:
						move_speed_vect = Vector2(0,0)
						moving = false
				"down":
					if($move_collider_down.get_overlapping_bodies().size() == 0):
						move_speed_vect = Vector2(0,speed)
						moving = true
					else:
						move_speed_vect = Vector2(0,0)
						moving = false
				"left":
					if($move_collider_left.get_overlapping_bodies().size() == 0):
						move_speed_vect = Vector2(-speed,0)
						moving = true
					else:
						move_speed_vect = Vector2(0,0)
						moving = false
				"right":
					if($move_collider_right.get_overlapping_bodies().size() == 0):
						move_speed_vect = Vector2(speed,0)
						moving = true
					else:
						move_speed_vect = Vector2(0,0)
						moving = false
	else:
		if(grid_aligned()):
			move_speed_vect = Vector2(0,0)
			moving = false
	global_position = global_position + move_speed_vect

func stop():
	walking = false

func grid_aligned() -> bool:
	var pos_x = global_position.x
	var pos_y = global_position.y
	var aligned : bool = fmod(pos_x,24) == 0 && fmod(pos_y,24) == 0
	return aligned

func is_active() -> bool:
	return active

func set_active():
	active = true
	var zone_manager : ZoneManager = get_tree().get_first_node_in_group("zone_manager")
	var zone : LocationZone = zone_manager.get_current_zone()
	if(zone.is_dark()):
		turn_on_flashlight()

func set_inactive():
	active = false
	turn_off_flashlight()

func set_grid_aligned_callback(node : Node):
	grid_aligned_callback_node = node

func grid_aligned_callback():
	if(grid_aligned_callback_node != null):
		grid_aligned_callback_node.grid_aligned_callback()
		grid_aligned_callback_node = null

func end_awaiting_input():
	unfreeze_input()
	start_input_timer(0.5)

func play_texts(texts : Array[Text], dark_texts : Array[bool] = []):
	stop()
	var string_texts : Array[String]
	var script_nodes : Array[Node] = []
	for text : Text in texts:
		var text_string : String = text.get_text("english")
		string_texts.append(text_string)
		script_nodes.append(text.get_script_node())
	freeze_input()
	$InterfaceMessageSpeech.queue_text(string_texts,dark_texts,script_nodes)
	var camera : Camera2D = get_tree().get_first_node_in_group("camera")
	var pos : Vector2 = camera.get_screen_center_position()
	$InterfaceMessageSpeech.global_position = pos + Vector2(-64,80)

func get_save_dictionary() -> Dictionary:
	var stored_equip_items_paths : Array[String] = []
	for item in stored_equip_items:
		stored_equip_items_paths.append(item.get_path_to_self())
	var ret_dictionary : Dictionary = {
		"pentacle_charms" : pentacle_charms,
		"play_time_secs" : play_time_seconds,
		"pos_x" : global_position.x,
		"pos_y" : global_position.y,
		"stored_equip_items" : stored_equip_items_paths
 	}
	return ret_dictionary

func load_from_dictionary(dictionary : Dictionary):
	pentacle_charms = dictionary.get("pentacle_charms")
	play_time_seconds = dictionary.get("play_time_secs")
	var pos_x : float = float(dictionary.get("pos_x"))
	var pos_y : float = float(dictionary.get("pos_y"))
	var pos : Vector2 = Vector2(pos_x,pos_y)
	global_position = pos
	var equip_item_paths = dictionary.get("stored_equip_items")
	if(equip_item_paths != null):
		for item_path in equip_item_paths:
			var item : EquipItem = load(item_path).instantiate()
			add_child(item)
			stored_equip_items.append(item)

func display_location_text(text : String):
	location_label.display_text(text)

func hide_location_text():
	location_label.hide_text()

func pan_camera(destination : Vector2, speed : float):
	location_label.visible = false
	camera_panning = true
	freeze_input()
	camera_returning = false
	camera_pan_destination = destination
	camera_pan_speed = speed

func has_equip_items():
	var has_them : bool = false
	if(stored_equip_items.size() > 0):
		has_them = true
	else:
		for familiar : Familiar in familiar_team:
			if(familiar.get_equipped_item() != null):
				has_them = true
		for familiar : Familiar in stored_familiars:
			if(familiar.get_equipped_item() != null):
				has_them = true
	return has_them

func has_equipped_items():
	var has_them : bool = false
	for familiar : Familiar in familiar_team:
		if(familiar.get_equipped_item() != null):
			has_them = true
	for familiar : Familiar in stored_familiars:
		if(familiar.get_equipped_item() != null):
			has_them = true
	return has_them

func get_combined_levels() -> int:
	var all_familiars : Array[Familiar] = []
	all_familiars.append_array(familiar_team)
	all_familiars.append_array(stored_familiars)
	var total_level : int = 0
	for familiar : Familiar in all_familiars:
		total_level = total_level + familiar.get_level()
	return total_level

func get_combined_current_hp() -> int:
	var all_familiars : Array[Familiar] = []
	all_familiars.append_array(familiar_team)
	all_familiars.append_array(stored_familiars)
	var total_current_hp : int = 0
	for familiar : Familiar in all_familiars:
		total_current_hp = total_current_hp + familiar.get_current_hp()
	return total_current_hp

func get_stored_equip_items() -> Array[EquipItem]:
	return stored_equip_items

func has_stored_equip_items():
	return stored_equip_items.size() > 0

func get_max_stored_equip_items() -> int:
	return max_stored_equip_items

func handle_camera_panning():
	if(camera_panning_timer.is_stopped()):
		var camera_ref : Camera2D = get_tree().get_first_node_in_group("camera")
		if(camera_returning):
			var cam_pos = camera_ref.global_position
			if(cam_pos.distance_to(global_position) <= camera_pan_speed):
				camera_panning = false
				unfreeze_input()
			else:
				freeze_input()
				var to_vect : Vector2 = global_position - cam_pos
				var normal_to_vect = to_vect.normalized()
				var speed_to_vect = normal_to_vect * camera_pan_speed
				camera_ref.global_position = cam_pos + speed_to_vect
				camera_panning_timer.start(0.005)
		else:
			freeze_input()
			var cam_pos = camera_ref.global_position
			if(cam_pos.distance_to(camera_pan_destination) <= camera_pan_speed):
				camera_returning = true
				camera_panning_timer.start(2.0)
			else:
				var to_vect : Vector2 = camera_pan_destination - cam_pos
				var normal_to_vect = to_vect.normalized()
				var speed_to_vect = normal_to_vect * camera_pan_speed
				camera_ref.global_position = cam_pos + speed_to_vect
				camera_panning_timer.start(0.005)

func add_discovered_familiar_name(familiar_name : String):
	discovered_familiars.append(familiar_name)

func get_discovered_familiars() -> Array[String]:
	return discovered_familiars

func _physics_process(delta: float) -> void:
	if(camera_panning):
		handle_camera_panning()
	if(active):
		handle_input()
		handle_animation()
		handle_movement()
	if(starting_battle && not fader_is_fading()):
		start_battle()
	if(play_time_timer.is_stopped()):
		play_time_timer.start(1.0)
		play_time_seconds = play_time_seconds + 1
	
	
	
