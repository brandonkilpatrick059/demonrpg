class_name BattleSystemManager extends Node2D

@onready var action_menu : BattleActionMenu = $BattleActionMenu
@onready var message : BattleMessage = $BattleMessage
@onready var status : BattleStatus = $BattleStatus
@onready var hp_gauge : HPGauge = $hp_gauge
@onready var capture_dialog : CaptureDialog = $CaptureDialog

@export var opponent_familiars : Array[Familiar] = []
@export var player_familiars : Array[Familiar] = []
@export var music : AudioStream = null
@export var is_sandbox : bool = false

var text := BattleText.new()

@onready var action_capture = $ActionCapture

@onready var opponent_positions : Array[FamiliarSlot] = [
	$"familiars/opponent/1",
	$"familiars/opponent/2",
	$"familiars/opponent/3",
	$"familiars/opponent/4"
]

@onready var player_positions : Array[FamiliarSlot] = [
	$"familiars/player/1",
	$"familiars/player/2",
	$"familiars/player/3",
	$"familiars/player/4"
]

var wait_timer := Timer.new()
var input_gate_timer := Timer.new()

@onready var music_player = $AudioStreamPlayer
var audio_players : Array[AudioStreamPlayer] = []

var is_escapable : bool = false

#STATE INFO
enum BattlePhase {START,INPUT,INPUT_TARGET,INPUT_CAPTURE,BATTLE,END}
var current_phase : BattlePhase = BattlePhase.START
var awaiting_input : bool = false
var familiars_initialized : bool = false
var input_phase_entered : bool = false
var battle_closed : bool = false

var player_deployed : bool = false

#CAMERA SHAKE
var shake_degree : int = 0
var shake_timer := Timer.new()
var shake_right : bool = true
var origin : Vector2

class ActionQueueItem:
	var actor : Familiar = null
	var action : BattleAction = null
	var targets : Array[Familiar] = []
	
	func _init(in_actor : Familiar,
	in_action : BattleAction,
	in_targets : Array[Familiar]) -> void:
		actor = in_actor
		action = in_action
		targets.append_array(in_targets)
	
	func get_actor() -> Familiar:
		return actor
	
	func get_action() -> BattleAction:
		return action
	
	func get_targets() -> Array[Familiar]:
		return targets

var player_action_queue : Array[ActionQueueItem] = []
var opponent_action_queue : Array[ActionQueueItem] = []
var forced_action_queue : Array[ActionQueueItem] = []
var combined_action_queue : Array[ActionQueueItem] = []
var special_action_queue : Array[ActionQueueItem] = []

func _ready() -> void:
	wait_timer.one_shot = true
	input_gate_timer.one_shot = true
	shake_timer.one_shot = true
	add_child(wait_timer)
	add_child(input_gate_timer)
	add_child(shake_timer)
	hide_all_interface()
	set_up_audio()
	add_to_group("battle_system")
	if(music != null):
		play_music(music)
	wait_timer.start(1.5)
	if(is_sandbox):
		initialize_familiars()
	establish_origin()

func show_pause_menu():
	var pause_menu= load("res://menu/pause_menu.tscn").instantiate()
	var camera : Camera2D = get_tree().get_first_node_in_group("camera")
	var pos : Vector2 = camera.get_screen_center_position()
	pause_menu.global_position = pos
	get_parent().add_child(pause_menu)

func establish_origin():
	origin = global_position

func set_shake_degree(degree : int ):
	shake_degree = degree

func set_familiars(set_player_familiars : Array[Familiar],
set_opponent_familiars : Array[Familiar]):
	player_familiars = set_player_familiars
	opponent_familiars = set_opponent_familiars
	initialize_familiars()

func set_is_escapable(escapable : bool):
	is_escapable = escapable

func battle_is_escapable() -> bool:
	return is_escapable

func get_adjacent_familiars(to_familiar : Familiar, left_only : bool = false) -> Array[Familiar]:
	var adjacent_familiars : Array[Familiar] = []
	if(to_familiar.is_hostile()):
		adjacent_familiars = get_adjacent(opponent_positions,to_familiar,left_only)
	else:
		adjacent_familiars = get_adjacent(player_positions,to_familiar,left_only)
	return adjacent_familiars

func get_adjacent(positions : Array[FamiliarSlot],
to_familiar : Familiar, left_only : bool = false) -> Array[Familiar]:
	var adjacent_familiars : Array[Familiar] = []
	var index = positions.find(to_familiar.get_parent())
	var left_index = index - 1
	var right_index = index + 1
	if(left_index >= 0):
		if(positions[left_index].get_child_count() > 0):
			adjacent_familiars.append(positions[left_index].get_child(0))
	if(right_index < positions.size() && not left_only):
		if(positions[right_index].get_child_count() > 0):
			adjacent_familiars.append(positions[right_index].get_child(0))
	return adjacent_familiars

func fade_in():
	var fade_node : FadeNode = load("res://utility/faders/fade_node.tscn").instantiate()
	var fade_to = Color(1,1,1,0)
	fade_node.set_target_modulate(fade_to,0.2,0.2)
	$fade_to_black.add_child(fade_node)

func fade_out():
	var fade_node : FadeNode = load("res://utility/faders/fade_node.tscn").instantiate()
	var fade_to = Color(1,1,1,1)
	fade_node.set_target_modulate(fade_to,0.2,0.2)
	$fade_to_black.add_child(fade_node)

func set_up_audio():
	music_player.bus = "music"
	var index : int = 0
	var num_sound_players = 8
	while(index < num_sound_players):
		var new_sound_player := AudioStreamPlayer.new()
		new_sound_player.bus = "effects"
		add_child(new_sound_player)
		audio_players.append(new_sound_player)
		index = index + 1

func play_music(sound : AudioStream):
	music_player.stream = sound
	music_player.play()

func play_sound(sound : AudioStream):
	for audio_player in audio_players:
		if (not audio_player.playing):
			audio_player.stream = sound
			audio_player.play()
			return

func hide_all_interface():
	action_menu.visible = false
	message.visible = false
	status.visible = false
	hp_gauge.visible = false
	capture_dialog.visible = false

func end_awaiting_input():
	awaiting_input = false

func start_awaiting_input():
	awaiting_input = true

func is_awaiting_input():
	return awaiting_input

func initialize_familiars():
	var open_positions : Array[int] = []
	var index = 0
	while(index < opponent_positions.size()):
		open_positions.append(index)
		index = index + 1
	for familiar in opponent_familiars:
		var pos = 0
		if(opponent_familiars.size() < 2):
			pos = open_positions[randi_range(1,2)]
		else:
			pos = open_positions[randi_range(0,open_positions.size()-1)]
		open_positions.erase(pos)
		familiar.reparent(opponent_positions[pos])
		familiar.position= Vector2(0,0)
		familiar.modulate.a = 0.98
		familiar.mark_hostile()
		familiar.set_current_energy(0)
		familiar.reset_energy()
		familiar.set_active()
	
	if(player_familiars.size() == 0):
		deploy_player()
	else:
		index = 0
		for familiar in player_familiars:
			familiar.reparent(player_positions[index])
			familiar.position= Vector2(0,0)
			familiar.set_current_energy(0)
			familiar.reset_energy()
			familiar.set_active()
			index = index + 1
	
	player_familiar_index = get_fastest_player_familiar_index()
	familiars_initialized = true

func play_messages(text_queue : Array[String]):
	message.queue_text(text_queue)
	awaiting_input = true

func start_wait_timer(time : float):
	wait_timer.start(time)

func is_waiting() -> bool:
	return wait_timer.is_stopped()

func shift_familiar(familiar : Familiar, direction : String):
	if(familiar != null):
		if(direction == "LEFT"):
			var parent_slot : FamiliarSlot = familiar.get_parent()
			var positions : Array[FamiliarSlot] = []
			if(familiar.is_hostile()):
				positions = opponent_positions
			else:
				positions = player_positions
			var slot_index : int = 0
			slot_index = positions.find(parent_slot)
			if(slot_index > 0 && 
			positions[slot_index-1].get_child_count() == 0):
				familiar.reparent(positions[slot_index-1])
				familiar.position = Vector2(0,0)
		if(direction == "RIGHT"):
			var parent_slot : FamiliarSlot = familiar.get_parent()
			var positions : Array[FamiliarSlot] = []
			if(familiar.is_hostile()):
				positions = opponent_positions
			else:
				positions = player_positions
			var slot_index : int = 0
			slot_index = positions.find(parent_slot)
			if(slot_index < positions.size()-1 && 
			positions[slot_index+1].get_child_count() == 0):
				familiar.reparent(positions[slot_index+1])
				familiar.position = Vector2(0,0)

func switch_familiar_to_player_familiars(familiar : Familiar):
	opponent_familiars.erase(familiar)
	player_familiars.append(familiar)
	for slot in player_positions:
		if(slot.get_child_count() == 0):
			familiar.reparent(slot)
			familiar.position = Vector2(0,0)
			familiar.arrange_buffs()
			break
	familiar.mark_friendly()
	
func add_familiar(familiar : Familiar, hostile : bool):
	var positions : Array[FamiliarSlot] = []
	var party_full : bool = false
	if(hostile):
		if(opponent_familiars.size() < 4):
			opponent_familiars.append(familiar)
			positions = opponent_positions
			familiar.mark_hostile()
		else:
			familiar.queue_free()
			party_full = true
	else:
		if(player_familiars.size() < 4):
			player_familiars.append(familiar)
			positions = player_positions
			familiar.mark_friendly()
		else:
			familiar.queue_free()
			party_full = true
	if not party_full:
		var open_positions : Array[FamiliarSlot] = []
		for slot in positions:
			if(slot.get_child_count() == 0):
				open_positions.append(slot)
		var chosen_slot : FamiliarSlot = open_positions[randi_range(0,open_positions.size()-1)]
		chosen_slot.add_child(familiar)
		familiar.position = Vector2(0,0)
		familiar.arrange_buffs()

func add_capture_action(familiar : Familiar):
	var new_combined_action_queue : Array[ActionQueueItem]
	for action_item : ActionQueueItem in combined_action_queue:
		if(action_item.get_actor() != familiar and
		not action_item.get_targets().has(familiar)):
			new_combined_action_queue.append(action_item)
	combined_action_queue.clear()
	combined_action_queue.append_array(new_combined_action_queue)
	var dummy_actor := Familiar.new()
	var capture_queue_item := ActionQueueItem.new(dummy_actor,action_capture,[familiar])
	combined_action_queue.push_front(capture_queue_item)
	capture_accepted = false

func set_capture_accepted():
	capture_accepted = true

func append_special_action_queue(action : ActionQueueItem):
	special_action_queue.append(action)

#region Process
func _physics_process(delta: float) -> void:
	if(familiars_initialized):
		process_battle()
		handle_camera_shake()
	if(Input.is_action_just_pressed("menu")):
		show_pause_menu()
		get_tree().paused = true

func shake_camera_ratio(ratio : float):
	if(ratio > 0.5):
		set_shake_degree(6)
		play_sound(load("res://audio/effects/shake_big.ogg"))
	elif(ratio > 0.25):
		set_shake_degree(3)
		play_sound(load("res://audio/effects/shake_small.ogg"))

func handle_camera_shake():
	var camera_shake_step = 0.08
	if(shake_timer.is_stopped()):
		if(shake_degree > 0):
			if(shake_right):
				global_position = origin + Vector2(shake_degree,0)
				shake_right = false
			else:
				global_position = origin + Vector2(-shake_degree,0)
				shake_right = true
			shake_degree = shake_degree - 1
			shake_timer.start(camera_shake_step)

func process_battle():
	clean_familiars()
	if(wait_timer.is_stopped()):
		match(current_phase):
			BattlePhase.START:
				start_process()
			BattlePhase.INPUT:
				input_process()
			BattlePhase.INPUT_CAPTURE:
				offer_capture_process()
			BattlePhase.INPUT_TARGET:
				target_process()
			BattlePhase.BATTLE:
				battle_process()
			BattlePhase.END:
				end_process()

#region Start Phase
var battle_started : bool = false
func start_process():
	if(not battle_started):
		battle_started = true
		var intro_text : String = ""
		if(opponent_familiars.size() == 1):
			intro_text = text.get_text("intro_single")
		elif(opponent_familiars.size() > 1):
			intro_text = text.get_text("intro_mult")
		play_messages([intro_text])
		var battle_visible_excluded_nodes : Array[Node] = get_tree().get_nodes_in_group("battle_visible_exclude")
		for node in battle_visible_excluded_nodes:
			node.visible = false
	if(not awaiting_input):
		current_phase = BattlePhase.INPUT
		finished_input_indexes.clear()
		wait_timer.start(3.0)
		fade_in()
#endregion
#region Input Phase
var player_familiar_index : int = 0
var finished_input_indexes : Array[int] = []
var status_shown : bool = false
func input_process():
	if(player_familiar_index < player_familiars.size()):
		var current_familiar = player_familiars[player_familiar_index]
		var num_actions : int = current_familiar.get_num_actions()
		if(current_familiar != null && not current_familiar.is_dead()):
			if(opponent_is_dead() and current_familiar.is_incorporeal()):
				next_player_familiar()
			else:
				if(not input_phase_entered):
					update_buffs()
					input_phase_entered = true
				elif(opponent_is_dead() and 
				familiar_actions_in_queue(current_familiar) == 0):
					input_new_action(current_familiar)
				elif(not opponent_is_dead() and 
				familiar_actions_in_queue(current_familiar) != num_actions):
					input_new_action(current_familiar)
				else:
					next_player_familiar()
		else:
			next_player_familiar()
	else:
		next_player_familiar()

func input_new_action(current_familiar : Familiar):
	if(not status_shown):
		show_status(current_familiar)
		status_shown = true
	elif(status_shown && not awaiting_input):
		show_action_menu(current_familiar)
		awaiting_input = true

func show_status(familiar : Familiar):
	status.global_position = familiar.global_position + Vector2(0,-64)
	status.set_name_label(familiar.get_familiar_name())
	var current_hp = familiar.get_current_hp()
	var max_hp = familiar.get_max_hp()
	var hp_fraction : float = float(current_hp) / float(max_hp)
	var next_exp = familiar.get_exp_to_next_int()
	var exp = familiar.get_exp()
	var exp_fraction : float = float(exp) / float(next_exp)
	var dont_animate : bool = true
	status.set_hp_gauge(hp_fraction,current_hp,max_hp,dont_animate)
	status.set_energy_gauge(familiar.get_current_energy())
	if(next_exp > 0):
		status.show_power_gauge()
		status.set_power_gauge(exp_fraction,dont_animate)
	else:
		status.hide_power_gauge()
	if(familiar.get_num_actions() > 1):
		var current_turns = familiar.get_actions_taken() + 1
		status.set_num_turns_label(current_turns,familiar.get_num_actions())
	status.set_active()
	awaiting_input = true

func get_action_by_name(name : String, actions : Array[BattleAction]):
	var ret_action : BattleAction = null
	for action : BattleAction in actions:
		if action.action_name == name:
			ret_action = action
		break
	return ret_action

func show_action_menu(familiar : Familiar):
	#post battle feed mode
	if(not familiar.is_in_group("player_familiar") and
	side_is_dead(opponent_familiars)):
		var set_actions : Array[BattleAction] = []
		if(not familiar.is_incorporeal()):
			set_actions.append_array([$ActionPass,$ActionFeed])
		else:
			set_actions.append_array([$ActionPass])
		if(familiar.get_action_by_name("DEVOUR") != null):
			set_actions.append(familiar.get_action_by_name("DEVOUR"))
			set_actions.erase($ActionFeed)
		if(familiar.get_action_by_name("HEAL") != null):
			set_actions.append(familiar.get_action_by_name("HEAL"))
		action_menu.set_actions(set_actions)
	else:
		action_menu.set_actions(familiar.get_actions())
	var height = -16 - action_menu.get_height()
	action_menu.global_position = familiar.global_position + Vector2(0,height)
	action_menu.set_energy_gauge(familiar.get_current_energy())
	if(familiar.get_num_actions() > 1):
		var current_turns = familiar.get_actions_taken() + 1
		action_menu.set_num_turns_label(current_turns,familiar.get_num_actions())
	action_menu.set_active()

func reset_show_status():
	status_shown = false
	#awaiting_input =false

func familiar_in_action_queue(familiar : Familiar) -> bool:
	for action_item : ActionQueueItem in player_action_queue:
		if(action_item.actor == familiar):
			return true
	return false

func familiar_actions_in_queue(familiar : Familiar) -> int:
	var num_actions : int = 0
	for action_item : ActionQueueItem in player_action_queue:
		if(action_item.actor == familiar):
			num_actions = num_actions + 1
	return num_actions
#endregion
#region Input Capture Phase
var begin_capture_offered : bool = false
var capture_offered : bool = false
var target_capture : Familiar
var capture_accepted : bool = false

func offer_capture_process():
	if(not begin_capture_offered):
		target_capture = can_offer_capture()
		var target_name : String = target_capture.get_familiar_name()
		var capture_available : String = text.get_text("capture_available")
		capture_available = capture_available.replace("[TARGET]",target_name)
		play_messages([capture_available])
		begin_capture_offered = true
	elif(begin_capture_offered
	and not capture_offered
	and not awaiting_input):
		capture_dialog.set_target(target_capture)
		capture_dialog.set_active()
		start_awaiting_input()
		capture_offered = true
	elif(begin_capture_offered
	and capture_offered
	and not awaiting_input):
		begin_capture_offered = false
		capture_offered = false
		current_phase = BattlePhase.BATTLE
#endregion
#region Input Target Phase
var targeted_familiars : Array[Familiar] = []
var targetable_familiars: Array[Familiar] = []
var targeting_action : BattleAction

func start_target_process(action : BattleAction):
	current_phase = BattlePhase.INPUT_TARGET
	targeting_action = action
	end_awaiting_input()
	get_targetable_familiars(targeting_action)
	if(targeting_action.get_target_type() != BattleAction.TargetType.NO_TARGET &&
	targetable_familiars.size() == 0):
		var no_targets : String = text.get_text("no_targets")
		play_messages([no_targets])
		reset_input_phase()

func reset_input_phase():
	hide_all_sel_arrows()
	current_phase = BattlePhase.INPUT
	finished_input_indexes.clear()

func get_targetable_familiars(action : BattleAction):
	targetable_familiars.clear()
	targeted_familiars.clear()
	var target_type : BattleAction.TargetType = action.get_target_type()
	var unsorted_targets : Array[Familiar]
	match target_type:
		BattleAction.TargetType.NO_TARGET:
			unsorted_targets.append(self) #theoretically argument shouldn't matter so long as it != null
		BattleAction.TargetType.SELF:
			unsorted_targets.append(player_familiars[player_familiar_index])
		BattleAction.TargetType.ANY_OPPONENT:
			for opponent in opponent_familiars:
				if(not opponent.is_dead()):
					unsorted_targets.append(opponent)
		BattleAction.TargetType.ALL_OPPONENTS:
			for opponent in opponent_familiars:
				if(not opponent.is_dead()):
					unsorted_targets.append(opponent)
		BattleAction.TargetType.ANY_ALLY:
			for familiar in player_familiars:
				if(not familiar.is_dead()):
					unsorted_targets.append(familiar)
		BattleAction.TargetType.TWO_ADJACENT_OPPONENT:
			for opponent in opponent_familiars:
				if(not opponent.is_dead()):
					unsorted_targets.append(opponent)
		BattleAction.TargetType.ANY_DEAD:
			for opponent in opponent_familiars:
				if(opponent.is_dead()):
					unsorted_targets.append(opponent)
			for familiar in player_familiars:
				if(familiar.is_dead()):
					unsorted_targets.append(familiar)
		BattleAction.TargetType.ANY_BUT_SELF:
			for opponent in opponent_familiars:
				unsorted_targets.append(opponent)
			for familiar in player_familiars:
				if(familiar != player_familiars[player_familiar_index]):
					unsorted_targets.append(familiar)
	if(unsorted_targets.size() > 1):
		var sorted_targets : Array[Familiar] = []
		while(unsorted_targets.size() > 0):
			var sort_target = unsorted_targets.pop_back()
			if(sorted_targets.size() == 0):
				sorted_targets.append(sort_target)
			else:
				var index = 0
				while(index < sorted_targets.size()):
					var sorted_x = sorted_targets[index].global_position.x
					if(sort_target.global_position.x <= sorted_x):
						break
					index = index + 1
				sorted_targets.insert(index,sort_target)
		targetable_familiars.append_array(sorted_targets)
	elif(unsorted_targets.size() == 1):
		targetable_familiars.append_array(unsorted_targets)

func handle_target_input():
	var target_type : BattleAction.TargetType = targeting_action.get_target_type()
	match target_type:
		BattleAction.TargetType.SELF:
			targeted_familiars.append(player_familiars[player_familiar_index])
			select_targets()
		BattleAction.TargetType.ANY_OPPONENT:
			handle_single_target_input()
		BattleAction.TargetType.ANY_ALLY:
			handle_single_target_input()
		BattleAction.TargetType.ANY_BUT_SELF:
			handle_single_target_input()
		BattleAction.TargetType.TWO_ADJACENT_OPPONENT:
			handle_two_adjacent_target_input()
		BattleAction.TargetType.ALL_OPPONENTS:
			handle_all_target_input()
		BattleAction.TargetType.NO_TARGET:
			select_targets()
	if(input_gate_timer.is_stopped()):
		if(Input.is_action_just_pressed("action_1")):
			select_targets()
		elif(Input.is_action_just_pressed("action_2")):
			reset_input_phase()
			play_sound(load("res://audio/effects/brush_snare.ogg"))

func select_targets():
	play_sound(load("res://audio/effects/bell_quicker.ogg"))
	reset_input_phase()
	reset_show_status()
	queue_player_action()
	input_gate_timer.start(0.5)

func handle_single_target_input():
	var current_target : Familiar
	if(targeted_familiars.size() == 0 &&
	targetable_familiars.size() > 0):
		current_target = targetable_familiars[0]
		var current_familiar = player_familiars[player_familiar_index]
		#prioritize self if action can be taken on self (defend, heal)
		if(targetable_familiars.has(current_familiar)):
			current_target = current_familiar
		#prioritize enemy if action can be taken 
		#on friendlies or enemies (feed, devour)
		for potential_target : Familiar in targetable_familiars:
			if(potential_target.is_hostile()):
				current_target = potential_target
				break
		targeted_familiars.append(current_target)
		update_sel_arrows()
	elif(targetable_familiars.size() > 0):
		current_target = targeted_familiars[0]
		update_sel_arrows()
	if(Input.is_action_just_pressed("left") ||
		Input.is_action_just_pressed("right")):
		play_sound(load("res://audio/effects/bell_first.ogg"))
		var index = targetable_familiars.find(current_target)
		if(Input.is_action_just_pressed("left")):
			index = index - 1
			if(index < 0):
				index = targetable_familiars.size() - 1
			current_target = targetable_familiars[index]
		elif(Input.is_action_just_pressed("right")):
			index = index + 1
			if(index >= targetable_familiars.size()):
				index = 0
			current_target = targetable_familiars[index]
		targeted_familiars.clear()
		targeted_familiars.append(current_target)
		update_sel_arrows()

#func handle_two_adjacent_target_input():
	#var current_target : Familiar
	#if(targeted_familiars.size() == 0 &&
	#targetable_familiars.size() > 0):
		#var target_index = 0
		#for familiar : Familiar in targetable_familiars:
			#var left_only = true
			#var adjacent = get_adjacent_familiars(familiar,left_only)
			#if(adjacent.size() > 0):
				#break
			#target_index = target_index + 1
		#current_target = targetable_familiars[target_index]
		#targeted_familiars.append(current_target)
		#var left_only = true
		#var left_familiar = get_adjacent_familiars(current_target,left_only)
		#targeted_familiars.append_array(left_familiar)
		#update_sel_arrows()
	#if(Input.is_action_just_pressed("left") ||
		#Input.is_action_just_pressed("right")):
		#play_sound(load("res://audio/effects/bell_first.ogg"))
		#current_target = targeted_familiars[0]
		#var index = targetable_familiars.find(current_target)
		#if(Input.is_action_just_pressed("left")):
			##this way we don't let the player select the leftmost familiar
			##by itself unless it has no neighbor to its right (defaults to target 2)
			#if(opponent_positions[1].get_child(0) == current_target and
			#opponent_positions[0].get_child_count() > 0 and 
			#targetable_familiars.has(opponent_positions[0].get_child(0))):
				#index = targetable_familiars.size() - 1
			#else:
				#index = index - 1
				#if(index < 0):
					#index = targetable_familiars.size() - 1
			#current_target = targetable_familiars[index]
		#elif(Input.is_action_just_pressed("right")):
			#index = index + 1
			#if(index >= targetable_familiars.size()):
				#index = 0
			#current_target = targetable_familiars[index]
		#targeted_familiars.clear()
		#targeted_familiars.append(current_target)
		#var left_only : bool = true
		#var left_familiar : Array[Familiar] = get_adjacent_familiars(current_target,left_only)
		#targeted_familiars.append_array(left_familiar)
		#update_sel_arrows()

var two_adjacent_index : int = 0
var max_two_adjacent_indexes : int = 3
var viable_two_adacent_indexes : Array[int] = []
func handle_two_adjacent_target_input():
	if(targeted_familiars.size() == 0 &&
	targetable_familiars.size() > 0):
		get_viable_two_adjacent_indexes()
		while(two_adjacent_index < max_two_adjacent_indexes):
			if(get_two_adjacent_index(two_adjacent_index).size() > 0 and 
			viable_two_adacent_indexes.has(two_adjacent_index)):
				break
			two_adjacent_index = two_adjacent_index + 1
		targeted_familiars.clear()
		targeted_familiars.append_array(get_two_adjacent_index(two_adjacent_index))
		update_sel_arrows()
	if(Input.is_action_just_pressed("left") ||
	Input.is_action_just_pressed("right")):
		play_sound(load("res://audio/effects/bell_first.ogg"))
		if(Input.is_action_just_pressed("left")):
			while(true):
				two_adjacent_index = two_adjacent_index - 1
				if(two_adjacent_index < 0):
					two_adjacent_index = max_two_adjacent_indexes - 1
				if(get_two_adjacent_index(two_adjacent_index).size() > 0 and 
				viable_two_adacent_indexes.has(two_adjacent_index)):
					break
		elif(Input.is_action_just_pressed("right")):
			while(true):
				two_adjacent_index = two_adjacent_index + 1
				if(two_adjacent_index >= max_two_adjacent_indexes):
					two_adjacent_index = 0
				if(get_two_adjacent_index(two_adjacent_index).size() > 0 and 
				viable_two_adacent_indexes.has(two_adjacent_index)):
					break
		targeted_familiars.clear()
		targeted_familiars.append_array(get_two_adjacent_index(two_adjacent_index))
		update_sel_arrows()


func get_two_adjacent_index(idx : int) -> Array[Familiar]:
	var idx_targets : Array[Familiar] = []
	match idx:
		0:
			if(opponent_positions[0].get_child_count() > 0):
				var pos_0_fam : Familiar = opponent_positions[0].get_child(0)
				idx_targets.append(pos_0_fam)
			if(opponent_positions[1].get_child_count() > 0):
				var pos_1_fam : Familiar = opponent_positions[1].get_child(0)
				idx_targets.append(pos_1_fam)
		1:
			if(opponent_positions[1].get_child_count() > 0):
				var pos_1_fam : Familiar = opponent_positions[1].get_child(0)
				idx_targets.append(pos_1_fam)
			if(opponent_positions[2].get_child_count() > 0):
				var pos_2_fam : Familiar = opponent_positions[2].get_child(0)
				idx_targets.append(pos_2_fam)
		2:
			if(opponent_positions[2].get_child_count() > 0):
				var pos_2_fam : Familiar = opponent_positions[2].get_child(0)
				idx_targets.append(pos_2_fam)
			if(opponent_positions[3].get_child_count() > 0):
				var pos_3_fam : Familiar = opponent_positions[3].get_child(0)
				idx_targets.append(pos_3_fam)
	return idx_targets

func get_viable_two_adjacent_indexes():
	var total_index_sizes : int = 0
	total_index_sizes = total_index_sizes + get_two_adjacent_index(0).size()
	total_index_sizes = total_index_sizes + get_two_adjacent_index(1).size()
	total_index_sizes = total_index_sizes + get_two_adjacent_index(2).size()
	var num_fams : int = targetable_familiars.size()
	if(num_fams == 4):
		viable_two_adacent_indexes = [0,1,2]
	elif(num_fams == 3):
		if(total_index_sizes == 4):
			viable_two_adacent_indexes = [0,2]
		else: #it's 5
			if(get_two_adjacent_index(0).size() == 2):
				viable_two_adacent_indexes = [0,1]
			else: # it's 1
				viable_two_adacent_indexes = [1,2]
	elif(num_fams == 2):
		if(total_index_sizes == 2):
			viable_two_adacent_indexes = [0,2]
		elif(total_index_sizes == 4):
			viable_two_adacent_indexes = [1]
		else: #it's 3
			if(get_two_adjacent_index(0).size() == 1):
				viable_two_adacent_indexes = [0,2]
			elif(get_two_adjacent_index(0).size() == 2):
				viable_two_adacent_indexes = [0]
			else: #it's 0
				viable_two_adacent_indexes = [2]
	else: # it's 1
		if(get_two_adjacent_index(0).size() == 1):
			viable_two_adacent_indexes = [0]
		else: 
			viable_two_adacent_indexes = [2]

func handle_all_target_input():
	if(targeted_familiars.size() == 0 &&
	targetable_familiars.size() > 0):
		targeted_familiars.append_array(targetable_familiars)
		update_sel_arrows()

func queue_player_action():
	var actor : Familiar = player_familiars[player_familiar_index]
	var action : BattleAction = targeting_action
	var targets : Array[Familiar] = targeted_familiars
	action.pay_energy_cost(actor)
	var new_action = ActionQueueItem.new(actor,action,targets)
	player_action_queue.append(new_action)
	next_player_familiar()#advance_player_familiar_index()
 
func get_fastest_player_familiar_index() -> int:
	var index = 0
	var max_speed = 0
	var chosen_index = 0
	while(index < player_familiars.size()):
		if(player_familiars[index].is_dead() and
		not finished_input_indexes.has(index)):
			finished_input_indexes.append(index)
		elif(not finished_input_indexes.has(index)):
			var check_speed : int = player_familiars[index].get_speed()
			if(check_speed > max_speed):
				max_speed = check_speed
				chosen_index = index
		index = index + 1
	return chosen_index

#gets the next fastest player familiar
func next_player_familiar():
	var current_familiar : Familiar = player_familiars[player_familiar_index]
	var actions_taken : int = current_familiar.get_actions_taken()
	var num_actions : int = current_familiar.get_num_actions()
	if(actions_taken < num_actions):
		current_familiar.action_taken()
	else:
		finished_input_indexes.append(player_familiar_index)
		current_familiar.reset_actions_taken()
		player_familiar_index = get_fastest_player_familiar_index()
		if(finished_input_indexes.size() == player_familiars.size()):
			if(can_offer_capture() != null):
				current_phase = BattlePhase.INPUT_CAPTURE
			else:
				current_phase = BattlePhase.BATTLE
			player_familiar_index = get_fastest_player_familiar_index()
			finished_input_indexes.clear()
		

func advance_player_familiar_index():
	var current_familiar : Familiar = player_familiars[player_familiar_index]
	var actions_taken : int = current_familiar.get_actions_taken()
	var num_actions : int = current_familiar.get_num_actions()
	if(actions_taken < num_actions):
		current_familiar.action_taken()
	else:
		current_familiar.reset_actions_taken()
		player_familiar_index = player_familiar_index + 1
		while(player_familiar_index < player_familiars.size() &&
		player_familiars[player_familiar_index].is_dead()): #skip dead ones
			player_familiar_index = player_familiar_index + 1
		if(player_familiar_index >= player_familiars.size()):
			if(can_offer_capture() != null):
				current_phase = BattlePhase.INPUT_CAPTURE
			else:
				current_phase = BattlePhase.BATTLE
			player_familiar_index = get_fastest_player_familiar_index()

func can_offer_capture() -> Familiar:
	var player : Player = get_tree().get_first_node_in_group("player")
	var pentacles = player.get_pentacle_charms()
	var null_familiar : Familiar = null
	if(pentacles > 0 && player_familiars.size() < 4):
		for familiar in opponent_familiars:
			var hp_fraction : int = familiar.get_capture_range()
			var current_hp = familiar.get_current_hp()
			if(current_hp <= hp_fraction and
			not familiar.is_dead() and
			not familiar.is_capture_offered()):
				return familiar
	return null_familiar

func target_process():
	handle_target_input()

func update_sel_arrows():
	hide_all_sel_arrows()
	for familiar in targeted_familiars:
		var slot : FamiliarSlot = familiar.get_parent()
		if(familiar.is_dead()):
			if(targeted_familiars.size() == 1):
				slot.show_select_arrow()
				var stat : String = familiar.get_stat_increase()
				var value : int = familiar.get_stat_increase_value()
				
				var acting_familiar : Familiar = player_familiars[player_familiar_index]
				var buff_amt : int = acting_familiar.get_consume_buff_amount(stat)
				var buff_str : String = ""
				if(buff_amt != 0):
					if(buff_amt > 0):
						buff_str = str(str(" (+",buff_amt),")")
					else:
						buff_str = str(str(" (",buff_amt),")")
				var label = str(str(str(stat," + "),value),buff_str)
				slot.show_upgrade_label(label)
		else:
			slot.show_select_arrow()
		if(not familiar.is_hostile() || familiar.showing_mini_status()):
			slot.show_mini_status(familiar)

func hide_all_sel_arrows():
	for slot : FamiliarSlot in opponent_positions:
		slot.hide_select_arrow()
	for slot : FamiliarSlot in player_positions:
		slot.hide_select_arrow()
#endregion
#region Battle Phase
var current_battle_action : BattleAction
var current_actor : Familiar
var current_targets: Array[Familiar]
var first_action : bool = true
var have_combined_queue : bool = false

func battle_process():
	if(count_living_on_side(player_familiars) > 1 && player_deployed):
		withdraw_player()
	elif(opponent_action_queue.size() == 0 && not opponent_is_dead()):
		get_opponent_actions()
	elif(not have_combined_queue):
		apply_all_status_effects()
		get_combined_action_queue()
		have_combined_queue = true
		first_action = true
	elif(first_action):
		get_next_action()
		first_action = false
	else:
		run_actions_process()

func apply_all_status_effects():
	for opponent : Familiar in opponent_familiars:
		opponent.run_status_effects()
	for familiar : Familiar in player_familiars:
		familiar.run_status_effects()

func deploy_player():
	if player_positions[1].get_child_count() > 0:
		player_positions[1].get_child(0).queue_free()
	var player_familiar = load("res://familiars/L0_girl.tscn").instantiate()
	player_familiars.append(player_familiar)
	player_positions[1].add_child(player_familiar)
	player_familiar_index = 1
	player_familiar.set_active()
	player_familiar.position = Vector2(0,0)
	player_deployed = true
	if(battle_started):
		play_messages([text.get_text("player_deploy")])
	clean_familiars()

func withdraw_player():
	player_deployed = false
	var player_fam : Familiar = player_positions[1].get_child(0)
	player_fam.clear_buffs()
	player_familiars.erase(player_positions[1].get_child(0))
	player_positions[1].get_child(0).queue_free()
	if(battle_started && current_phase != BattlePhase.END):
		play_messages([text.get_text("player_withdraw")])
	clean_familiars()

func end_battle():
	current_phase = BattlePhase.END

func run_away():
	end_battle()
	for familiar in opponent_familiars:
		Sigil.return_sigil(familiar.get_sigil())
	var fleeing : bool = true
	close_battle(fleeing)

func fader_is_fading() -> bool:
	var is_fading : bool = false
	if($fade_to_black.get_child_count() > 0):
		is_fading = true
	return is_fading

func player_is_dead() -> bool:
	return side_is_dead(player_familiars)

func opponent_is_dead() -> bool:
	return side_is_dead(opponent_familiars)

func count_living_on_side(side_familiars : Array[Familiar]) -> int:
	var count : int = 0
	for familiar in side_familiars:
		if(not familiar.is_dead()):
			count = count + 1
	return count

func side_is_dead(side_familiars : Array[Familiar]) -> bool:
	var is_dead = true
	if(side_familiars.size() == 0):
		is_dead = true
		return is_dead
	else:
		for familiar in side_familiars:
			if(not familiar.is_dead()):
				is_dead = false
				return is_dead
	return is_dead

func run_actions_process():
	if(!awaiting_input && 
	current_battle_action != null &&
	current_actor != null &&
	not current_actor.is_dead()):
		position_message()
		current_battle_action.action_process(current_actor,current_targets)
	elif(current_battle_action == null ||
	current_actor == null ||
	current_actor.is_dead()):
		get_next_action()

func center_message():
	message.global_position = global_position

func position_message():
	if(current_actor != null):
		var slot = current_actor.get_parent()
		var slot_index : int = 0
		if(current_actor.is_hostile()):
			slot_index = opponent_positions.find(slot)
		else:
			slot_index = player_positions.find(slot)
		var position_at_slot : int = 0
		match slot_index:
			0:
				position_at_slot = 3
			1:
				position_at_slot = 3
			2:
				position_at_slot = 0
			3:
				position_at_slot = 0
		var pos_slot : Node2D
		if(current_actor != null &&
		current_targets != null &&
		current_targets.size() > 0 &&
		current_targets[0] != null):
			if((current_actor.is_hostile() &&
			not current_targets[0].is_hostile()) ||
			(not current_actor.is_hostile() &&
			not current_targets[0].is_hostile())):
				pos_slot = opponent_positions[position_at_slot]
			elif((not current_actor.is_hostile() &&
			current_targets[0].is_hostile()) ||
			(current_actor.is_hostile() &&
			current_targets[0].is_hostile())):
				pos_slot = player_positions[position_at_slot]
			message.global_position = pos_slot.global_position

func reset_message_position():
	message.global_position = global_position

func any_familiars_null(familiars : Array[Familiar]) -> bool:
	for familiar in familiars:
		if familiar == null:
			return true
	return false

func any_familiars_dead(familiars : Array[Familiar]) -> bool:
	for familiar in familiars:
		if familiar.is_dead():
			return true
	return false

func get_next_action():
	update_buff_positions()
	if(combined_action_queue.size() > 0):
		var current_action : ActionQueueItem = combined_action_queue.pop_front()
		if(current_action != null):
			if(current_action.get_action() != null):
				#check if there is a forced action set to replace the next action
				#by this actor
				var actor = current_action.get_actor()
				if(actor != null):
					var forced_action : ActionQueueItem = check_forced_action_queue(actor)
					if(forced_action != null):
						#if so, set up that action instead
						current_action = forced_action
				current_battle_action = current_action.get_action()
				current_actor = current_action.get_actor()
				current_targets = current_action.get_targets()
				current_battle_action.clean_up() #make sure the action is reset and ready
				#get a new target for hostile demons if their intended
				#target has died
				check_and_replace_targets(current_action)
			else:
				#will get next action during run_actions_process()
				current_battle_action = null
			log_battle_state(current_action)
	elif(combined_action_queue.size() == 0):
		no_more_actions()

func no_more_actions():
	if(opponent_familiars.size() == 0 or player_is_dead()):
		if(player_is_dead() && not player_deployed):
			deploy_player()
		elif(opponent_familiars.size() == 0 || 
		(player_is_dead() && player_deployed)):
			end_battle()
	elif(opponent_is_dead() && player_deployed):
			end_battle()
	else:
		wait_timer.start(0.5)
		return_to_input_phase()

#double-checks that single targets of the current opponent are alive
#and replaces them if they are dead or null
func check_and_replace_targets(current_action : ActionQueueItem):
	if(current_actor != null):
		if((current_actor.is_hostile() &&
		not current_actor.is_dead() &&
		current_targets.size() == 1) &&
		(current_targets[0] == null ||
		current_targets[0].is_dead())):
			var potential_targets: Array[Familiar] = []
			var actor = current_action.get_actor()
			var valid_targets = get_opponent_targetable_familiars(actor,current_action.get_action())
			potential_targets.append_array(valid_targets)
			if(potential_targets.size() > 0):
				var new_target = potential_targets[randi_range(0,potential_targets.size()-1)]
				current_targets = [new_target]
			else:
				current_targets = []

func update_buffs():
	for familiar in player_familiars:
		familiar.update_buffs()
	for familiar in opponent_familiars:
		familiar.update_buffs()

func update_buff_positions():
	for familiar in player_familiars:
		familiar.arrange_buffs()
	for familiar in opponent_familiars:
		familiar.arrange_buffs()

func clean_familiars():
	var new_player_familiars : Array[Familiar] = []
	for familiar in player_familiars:
		if(familiar != null):
			new_player_familiars.append(familiar)
	var new_opponent_familiars : Array[Familiar] = []
	for familiar in opponent_familiars:
		if(familiar != null):
			new_opponent_familiars.append(familiar)
	player_familiars.clear()
	player_familiars.append_array(new_player_familiars)
	opponent_familiars.clear()
	opponent_familiars.append_array(new_opponent_familiars)

func return_to_input_phase():
	reset_show_status()
	reset_input_phase()
	increment_all_energies()
	player_action_queue.clear()
	opponent_action_queue.clear()
	player_familiar_index = get_fastest_player_familiar_index()
	input_phase_entered = false
	have_combined_queue = false

func increment_all_energies():
	increment_energies(player_familiars)
	increment_energies(opponent_familiars)

func increment_energies(familiars : Array[Familiar]):
	var max_energy : int = 4
	for familiar in familiars:
		if(familiar != null && not familiar.is_dead()):
			var energy = familiar.get_current_energy()
			if(familiar.energy_is_depleted()):
				familiar.reset_energy()
			elif(energy < max_energy):
				familiar.set_current_energy(energy + 1)

func check_forced_action_queue(actor : Familiar) -> ActionQueueItem:
	var index = 0
	var found_item : bool = false
	for action_item : ActionQueueItem in forced_action_queue:
		if(actor == action_item.get_actor()):
			found_item = true
			break
		index = index + 1
	var ret_action : ActionQueueItem = null
	if(found_item):
		ret_action = forced_action_queue.get(index)
		forced_action_queue.erase(ret_action)
	return ret_action

func queue_forced_action(actor : Familiar, action : BattleAction):
	var new_action_queue_item : ActionQueueItem = ActionQueueItem.new(actor,action,[])
	forced_action_queue.append(new_action_queue_item)

func get_combined_action_queue():
	combined_action_queue.clear()
	for opponent_action in opponent_action_queue:
		insert_into_combined_action_queue(opponent_action)
	for player_action in player_action_queue:
		insert_into_combined_action_queue(player_action)
	if(special_action_queue.size() > 0):
		while(special_action_queue.size() > 0):
			var special_action = special_action_queue.pop_front()
			combined_action_queue.append(special_action)
	if(capture_accepted):
		add_capture_action(target_capture)

func insert_into_combined_action_queue(insert_item : ActionQueueItem):
	var new_combined_action_queue : Array[ActionQueueItem] = []
	if(combined_action_queue.size() == 0):
		new_combined_action_queue.append(insert_item)
	else:
		var item_appended : bool = false
		#check if it is faster or as fast as anything else already in the queue
		for item : ActionQueueItem in combined_action_queue:
			if (item_appended || #if we've already inserted the item, just add the rest
			#otherwise, the given actor with higher speed acts first
			item.get_actor().get_speed() > insert_item.get_actor().get_speed()):
				new_combined_action_queue.append(item)
			#if speed of insert actor beats the speed of given actor, their action is inserted
			#before the action of given actor
			elif item.get_actor().get_speed() < insert_item.get_actor().get_speed():
				if(not new_combined_action_queue.has(insert_item)):
					new_combined_action_queue.append(insert_item)
					item_appended = true
				new_combined_action_queue.append(item)
			#if they have equal speed, choose randomly between them
			elif(item.get_actor().get_speed() == insert_item.get_actor().get_speed()):
				if(randi_range(0.0,1.0) < 0.5 ): #coin toss
					if(not new_combined_action_queue.has(insert_item)):
						new_combined_action_queue.append(insert_item)
						item_appended = true
				new_combined_action_queue.append(item)
		#if it wasn't faster than anything in the queue, add it last
		if(!item_appended && not new_combined_action_queue.has(insert_item)):
			new_combined_action_queue.append(insert_item)
	combined_action_queue.clear()
	combined_action_queue.append_array(new_combined_action_queue)

func append_to_combined_action_queue(append_item : ActionQueueItem):
	combined_action_queue.append(append_item)

func get_opponent_actions():
	for opponent : Familiar in opponent_familiars:
		if(opponent.is_dead()):
			continue
		else:
			while(opponent.get_actions_taken() < opponent.get_num_actions()):
				var opponent_actions : Array[BattleAction] = opponent.get_actions()
				var potential_actions : Array[BattleAction] = []
				#opponents should only choose actions where there are valid targets
				for action in opponent_actions:
					if((get_opponent_targetable_familiars(opponent, action).size() > 0 || 
					action.get_target_type() == BattleAction.TargetType.NO_TARGET) &&
					opponent.current_energy >= action.get_energy_cost()):
						potential_actions.append(action)
				var chosen_action : BattleAction
				var cadence_action : BattleAction = opponent.get_next_action()
				if(cadence_action in potential_actions):
					chosen_action = cadence_action
				else:
					chosen_action = get_randomized_action(potential_actions)
				var potential_targets : Array[Familiar]
				potential_targets = get_opponent_targetable_familiars(opponent,chosen_action)
				var chosen_targets : Array[Familiar] = get_targets(opponent, chosen_action, potential_targets)
				var opponent_action_item := ActionQueueItem.new(opponent, chosen_action, chosen_targets)
				opponent_action_queue.append(opponent_action_item)
				chosen_action.pay_energy_cost(opponent)
				opponent.action_taken()
			opponent.reset_actions_taken()

func get_randomized_action(potential_actions : Array[BattleAction]) -> BattleAction:
	var chosen_action : BattleAction
	var action_chosen : bool = false
	#try rolling for each action
	for action : BattleAction in potential_actions:
		var roll = randf_range(0.0,1.0)
		if roll < action.get_choice_weight():
			action_chosen = true
			chosen_action = action
	#if we didn't roll one, just take the highest
	if(not action_chosen):
		for action : BattleAction in potential_actions:
			if(chosen_action == null):
				chosen_action = action
			else:
				if action.get_choice_weight() > chosen_action.get_choice_weight():
					chosen_action = action
	return chosen_action

func get_targets(actor : Familiar, action : BattleAction,
potential_targets : Array[Familiar]) -> Array[Familiar]:
	var target_type : BattleAction.TargetType = action.get_target_type()
	var ret_array : Array[Familiar] = []
	match target_type:
		BattleAction.TargetType.ANY_OPPONENT:
			ret_array.append_array(opponent_select_single_target(action, potential_targets))
		BattleAction.TargetType.ANY_ALLY:
			ret_array.append_array(opponent_select_single_target(action, potential_targets))
		BattleAction.TargetType.TWO_ADJACENT_OPPONENT:
			ret_array.append_array(opponent_select_two_adjacent_targets(potential_targets))
		BattleAction.TargetType.ANY_BUT_SELF:
			ret_array.append_array(opponent_select_single_target(action, potential_targets))
		BattleAction.TargetType.SELF:
			ret_array.append_array([actor])
		BattleAction.TargetType.ALL_OPPONENTS:
			ret_array.append_array(potential_targets)
	return ret_array

func opponent_select_single_target(action : BattleAction, potential_targets : Array[Familiar]) -> Array[Familiar]:
	var p_targets_num = potential_targets.size() - 1
	var chosen_target : Familiar
	if(action.has_target_preference()):
		chosen_target = action.get_target_preference(potential_targets)[0]
	else:
		chosen_target = potential_targets[randi_range(0,p_targets_num)]
	var ret_array : Array[Familiar] = [chosen_target]
	return ret_array

func opponent_select_two_adjacent_targets(potential_targets : Array[Familiar]) -> Array[Familiar]:
	var index = 0
	#prefer to return two adjacent targets if possible
	var preferred_target_indexes : Array[int]
	for target in potential_targets:
		var left_adjacent : Array[Familiar] = []
		left_adjacent.append_array(get_adjacent_familiars(target,true))
		if(left_adjacent.size() > 0 && not left_adjacent[0].is_dead()):
			preferred_target_indexes.append(index)
		index = index + 1
	var target_index = 0
	if(preferred_target_indexes.size() > 0):
		target_index = preferred_target_indexes[randi_range(0,preferred_target_indexes.size()-1)]
	else:
		target_index = randi_range(0,potential_targets.size()-1)
	var ret_array : Array[Familiar] = []
	var root_target : Familiar = potential_targets[target_index]
	ret_array.append(root_target)
	ret_array.append_array(get_adjacent_familiars(root_target,true))
	return ret_array

func get_opponent_targetable_familiars(actor : Familiar, action : BattleAction) -> Array[Familiar]:
	var target_type : BattleAction.TargetType = action.get_target_type()
	var opponent_targetable_familiars : Array[Familiar] = []
	match target_type:
		BattleAction.TargetType.NO_TARGET:
			pass
		BattleAction.TargetType.SELF:
			opponent_targetable_familiars.append(actor)
		BattleAction.TargetType.ANY_OPPONENT:
			for opponent in player_familiars:
				if(not opponent.is_dead()):
					opponent_targetable_familiars.append(opponent)
		BattleAction.TargetType.ANY_ALLY:
			for familiar in opponent_familiars:
				if(not familiar.is_dead()):
					opponent_targetable_familiars.append(familiar)
		BattleAction.TargetType.TWO_ADJACENT_OPPONENT:
			for opponent in player_familiars:
				if(not opponent.is_dead()):
					opponent_targetable_familiars.append(opponent)
		BattleAction.TargetType.ANY_BUT_SELF:
			for opponent in player_familiars:
				opponent_targetable_familiars.append(opponent)
			for familiar in opponent_familiars:
				if(familiar != actor):
					opponent_targetable_familiars.append(familiar)
		BattleAction.TargetType.ALL_OPPONENTS:
			for opponent in player_familiars:
				if(not opponent.is_dead()):
					opponent_targetable_familiars.append(opponent)
				
	return opponent_targetable_familiars

#endregion
#region End Phase
var waiting_to_fade : bool = false
func end_process():
	if(not battle_closed):
		close_battle()
	elif(battle_closed and not awaiting_input):
		awaiting_input = true
		waiting_to_fade = true
		fade_out()
	elif(waiting_to_fade and not fader_is_fading()):
		var victory : bool = not player_is_dead()
		var battle_visible_excluded_nodes : Array[Node] = get_tree().get_nodes_in_group("battle_visible_exclude")
		for node in battle_visible_excluded_nodes:
			node.visible = true
		if(player_deployed):
			withdraw_player()
			update_buff_positions()
		if(victory):
			var player : Player = get_tree().get_first_node_in_group("player")
			player.end_battle(player_familiars)
		elif(not victory):
			var main_menu : PackedScene = load("res://menu/main_menu.tscn")
			get_tree().change_scene_to_packed(main_menu)

func close_battle(ran_away = false):
	message.global_position = global_position
	if(not ran_away):
		var victory : bool = not player_is_dead()
		if(victory):
			var victory_message : String = text.get_text("end_victory")
			play_messages([victory_message])
		else:
			var defeat_message : String = text.get_text("end_defeat")
			play_messages([defeat_message])
		battle_closed = true
	else:
		var run_message : String = text.get_text("run")
		play_messages([run_message])
		battle_closed = true
#endregion
#endregion

#region Logging
var num_actions : int = 0
func log_battle_state(action : ActionQueueItem):
	num_actions = num_actions + 1
	print("-------------")
	print("OPPONENTS:")
	log_positions(opponent_positions)
	print("PLAYER:")
	log_positions(player_positions)
	print("-------------")
	print("ACTION ",num_actions)
	log_action(action)
	if(current_actor != null):
		var current_actor_name = get_familiar_log_name(current_actor)
		var current_action_name = get_log_action_name(current_battle_action)
		var current_targets = get_log_targets(current_targets)
		print("current_actor_name: ",current_actor_name)
		print("current_action_name: ",current_action_name)
		print("current_targets: ",current_targets)
		print("-------------")
		log_combined_action_queue()

func log_combined_action_queue():
	for action : ActionQueueItem in combined_action_queue:
		log_action(action)

func log_action(action : ActionQueueItem):
	var actor_name : String = "NULL"
	if(action.get_actor() != null):
		actor_name = get_familiar_log_name(action.get_actor())
	var action_name : String = get_log_action_name(action.get_action())
	var log_line : String = str(str(str(actor_name,"|"),action_name),"->")
	var target_names = get_log_targets(action.get_targets())
	log_line = str(log_line,target_names)
	print(log_line)

func get_log_targets(targets : Array[Familiar]) -> String:
	var target_names : String = ""
	var index : int = 0
	for target : Familiar in targets:
		if(target != null):
			target_names = str(target_names,get_familiar_log_name(target))
			index = index + 1
			if(index != targets.size()):
				target_names = str(target_names," & ")
	return target_names

func get_log_action_name(action) -> String:
	var action_name : String = "NULL"
	if(action != null):
		action_name = action.get_action_name()
	return action_name

func get_familiar_log_name(familiar : Familiar) -> String:
	var badge : String = ""
	if(familiar.is_hostile()):
		badge = str("(O")
		var place : int = opponent_positions.find(familiar.get_parent())
		badge = str(badge,place+1)
		badge = str(badge,")")
	else:
		badge = str("(P")
		var place : int = player_positions.find(familiar.get_parent())
		badge = str(badge,place+1)
		badge = str(badge,")")
	var exclude_sigil : bool = true
	var log_name : String = str(badge,familiar.get_familiar_name(exclude_sigil))
	if(familiar.is_dead()):
		log_name = str(log_name,"(DEAD)")
	return log_name

func log_positions(positions : Array[FamiliarSlot]):
	var index = 1
	for position : FamiliarSlot in positions:
		var slot_string : String = ""
		var no_sigil = true
		if position.get_child_count() > 0:
			var familiar : Familiar = position.get_child(0)
			slot_string = str(index,": ")
			slot_string = str(slot_string, familiar.get_familiar_name(no_sigil))
			slot_string = str(slot_string, " ")
			slot_string = str(slot_string, familiar.get_current_hp())
			slot_string = str(slot_string, "/")
			slot_string = str(slot_string, familiar.get_max_hp())
			slot_string = str(slot_string, " ")
			slot_string = str(slot_string, familiar.get_current_energy())
		else:
			slot_string = str(index,": EMPTY")
		index = index + 1
		print(slot_string)
#endregion
