class_name Altar extends StaticBody2D

var action_menu : GenericActionMenu = null
var summary : FamiliarSummary = null
var save_load_menu : SaveLoadMenu = null

var audio_player := AudioStreamPlayer.new()

var sacrifice_mode : bool = false
var grimoire_mode : bool = false
var equip_item_mode : bool = false
var equip_equip_item_mode : bool = false #I know...
var destroy_item_mode : bool = false
var view_all_familiars_mode : bool = false
var store_familiars_mode : bool = false
var summmon_familiars_mode : bool = false
var main_mode : bool = true
var save_game_mode : bool = false
var equip_mode : bool = false
var unequip_mode : bool = false

var item_to_equip : EquipItem = null

var interact_timer := Timer.new()

@export var location_name : String = ""
@export var location_scene_path : String = ""
@export var suggested_level : int = 0
@export var suggested_hp : int = 0
@export var dangerous : bool = false

var warning_1_english : String = "[color=white]You are in a[/color] [color=red]dangerous place[/color]"
var warning_2_english : String = "[color=white]Hesitate before[/color] [color=yellow]overwriting progress[/color]"
var currently_warning : bool = false
var has_been_warned : bool = false

func _ready():
	audio_player.bus = "effects"
	add_child(audio_player)
	interact_timer.one_shot = true
	add_child(interact_timer)

func interact():
	if(interact_timer.is_stopped()):
		if(dangerous and not has_been_warned):
			warn_player()
			has_been_warned = true
			currently_warning = true
			#var player_ref : Player = get_tree().get_first_node_in_group("player")
			#if(player_ref.get_combined_levels() < suggested_level ||
			#player_ref.get_combined_current_hp() < suggested_hp):
				#warn_player()
				#currently_warning = true
		else:
			start_altar()

func start_altar():
	action_menu = load("res://interface/generic_action_menu.tscn").instantiate()
	add_child(action_menu)
	var camera : Camera2D = get_tree().get_first_node_in_group("camera")
	action_menu.global_position = camera.get_screen_center_position()
	set_basic_actions()
	main_mode = true
	action_menu.set_active()
	action_menu.set_parent_node(self)
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	player_ref.hide_location_text()
	player_ref.freeze_input()
	audio_player.stream = load("res://audio/effects/bell_full_low.ogg")
	audio_player.play()

func warn_player():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var text_1 := Text.new()
	text_1.set_text([warning_1_english])
	var text_2 := Text.new()
	text_2.set_text([warning_2_english])
	player_ref.play_texts([text_1,text_2],[true,true])

func set_basic_actions():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var actions : Array[String] = []
	if(player_ref.get_familiars_team().size() > 0):
		actions.append("FAMILIARS")
		if(player_ref.get_familiars_team().size() > 1):
			actions.append("SACRIFICE")
	if(player_ref.has_equip_items()):
		actions.append("ARTIFACTS")
	actions.append_array(["SAVE GAME","LEAVE"])
	action_menu.set_actions(actions)

func action_menu_exit():
	if(main_mode):
		exit_altar()

func exit_altar():
	action_menu.queue_free()
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	player_ref.unfreeze_input()
	audio_player.stream = load("res://audio/effects/brush_snare.ogg")
	audio_player.play()
	interact_timer.start(0.5)

func list_team():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var familiars : Array[Familiar] = player_ref.get_familiars_team()
	var names : Array[String] = []
	for familiar : Familiar in familiars:
		names.append(familiar.get_familiar_name())
	names.append("BACK")
	action_menu.set_actions(names)

func list_items():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var equip_items : Array[EquipItem] = player_ref.get_stored_equip_items()
	var names : Array[String] = []
	for item : EquipItem in equip_items:
		names.append(item.get_item_name_text())
	names.append("BACK")
	action_menu.set_actions(names)

func list_stored():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var familiars : Array[Familiar] = player_ref.get_stored_familiars()
	var names : Array[String] = []
	for familiar : Familiar in familiars:
		names.append(familiar.get_familiar_name())
	names.append("BACK")
	action_menu.set_actions(names)

func handle_grimoire():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var actions : Array[String] = ["VIEW ALL"]
	if(player_ref.get_familiars_team().size() < 4 && player_ref.get_stored_familiars().size() > 0):
		actions.append("ROUSE")
	elif(player_ref.get_familiars_team().size() == 4 && player_ref.get_stored_familiars().size() > 0):
		actions.append("ROUSE (FULL)")
	elif(player_ref.get_stored_familiars().size() == 0):
		actions.append("ROUSE (EMPTY)")
	if(player_ref.get_familiars_team().size() > 0 && player_ref.get_stored_familiars().size() < 6):
		actions.append("STORE")
	elif(player_ref.get_familiars_team().size() == 0 && player_ref.get_stored_familiars().size() < 6):
		actions.append("STORE (EMPTY)")
	elif(player_ref.get_stored_familiars().size() == 8):
		actions.append("STORE (FULL)")
	actions.append("BACK")
	action_menu.set_actions(actions)

func handle_equip_items():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var actions : Array[String] = []
	if(player_ref.has_stored_equip_items() ):
		actions.append("EQUIP")
	if(player_ref.has_equipped_items() && player_ref.get_stored_equip_items().size() < player_ref.get_max_stored_equip_items()):
		actions.append("UNEQUIP")
	elif(player_ref.has_equipped_items() && player_ref.get_stored_equip_items().size() >= player_ref.get_max_stored_equip_items()):
		actions.append("UNEQUIP (FULL)")
	if(player_ref.has_stored_equip_items()):
		actions.append("DESTROY")
	actions.append("BACK")
	action_menu.set_actions(actions)

func handle_summon():
	list_stored()

func show_summary(familiars : Array[Familiar]):
	summary = load("res://interface/familiar_summary.tscn").instantiate()
	get_parent().add_child(summary)
	summary.set_familiars(familiars)
	var camera : Camera2D = get_tree().get_first_node_in_group("camera")
	var pos : Vector2 = camera.get_screen_center_position()
	summary.global_position = pos

func show_summary_unequip(familiars : Array[Familiar]):
	summary = load("res://interface/familiar_summary.tscn").instantiate()
	get_parent().add_child(summary)
	summary.set_familiars(familiars)
	summary.set_select_mode(self)
	var camera : Camera2D = get_tree().get_first_node_in_group("camera")
	var pos : Vector2 = camera.get_screen_center_position()
	summary.global_position = pos

func show_summary_equip(familiars : Array[Familiar], equip_item : EquipItem):
	summary = load("res://interface/familiar_summary.tscn").instantiate()
	get_parent().add_child(summary)
	summary.set_familiars(familiars)
	summary.set_equip_item_mode(item_to_equip,self)
	var camera : Camera2D = get_tree().get_first_node_in_group("camera")
	var pos : Vector2 = camera.get_screen_center_position()
	summary.global_position = pos

func handle_view_all():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var all_familiars : Array[Familiar] = []
	all_familiars.append_array(player_ref.get_familiars_team())
	all_familiars.append_array(player_ref.get_stored_familiars())
	show_summary(all_familiars)
	action_menu.set_inactive()

func handle_unequip():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var all_familiars : Array[Familiar] = []
	all_familiars.append_array(player_ref.get_familiars_team())
	all_familiars.append_array(player_ref.get_stored_familiars())
	var familiars_with_item : Array[Familiar] = []
	for familiar : Familiar in all_familiars:
		if(familiar.get_equipped_item() != null):
			familiars_with_item.append(familiar)
	equip_mode = false
	unequip_mode = true
	show_summary_unequip(familiars_with_item)
	action_menu.set_inactive()

func handle_equip(equip_item : EquipItem):
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var all_familiars : Array[Familiar] = []
	all_familiars.append_array(player_ref.get_familiars_team())
	all_familiars.append_array(player_ref.get_stored_familiars())
	equip_mode = true
	unequip_mode = false
	show_summary_equip(all_familiars,equip_item)
	action_menu.set_inactive()

func summary_select_callback(familiar : Familiar):
	action_menu.set_active()
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	if(unequip_mode):
		var item : EquipItem = familiar.get_equipped_item()
		familiar.clear_equipped_item()
		player_ref.add_stored_equip_item(item)
		item.reparent(player_ref)
	elif(equip_mode):
		var item_temp : EquipItem = null
		if(familiar.get_equipped_item() != null):
			item_temp = familiar.get_equipped_item()
			item_temp.reparent(player_ref)
		familiar.set_equipped_item(item_to_equip)
		item_to_equip.reparent(familiar)
		player_ref.remove_stored_equip_item(item_to_equip)
		if(item_temp != null):
			player_ref.add_stored_equip_item(item_temp)
		
	handle_equip_items()
	unequip_mode = false
	equip_equip_item_mode = false
	equip_mode = false
	equip_item_mode = true
	action_menu.set_active()

func summary_exit_callback():
	action_menu.set_active()
	if(unequip_mode):
		pass
	elif(equip_mode):
		pass
	unequip_mode = false
	equip_mode = false

func handle_store():
	list_team()

func take_action(action : String):
	if(store_familiars_mode):
		if(action == "BACK"):
			store_familiars_mode = false
			grimoire_mode = true
			handle_grimoire()
			audio_player.stream = load("res://audio/effects/brush_snare.ogg")
			audio_player.play()
		else:
			var player_ref : Player = get_tree().get_first_node_in_group("player")
			var familiars : Array[Familiar] = player_ref.get_familiars_team()
			var selected_familiar : Familiar
			for familiar : Familiar in familiars:
				var familiar_name = familiar.get_familiar_name()
				if(action == familiar_name):
					selected_familiar = familiar
			familiars.erase(selected_familiar)
			player_ref.get_stored_familiars().append(selected_familiar)
			store_familiars_mode = false
			grimoire_mode = true
			audio_player.stream = load("res://audio/effects/evil_eye.ogg")
			audio_player.play()
			handle_grimoire()
	elif(summmon_familiars_mode):
		if(action == "BACK"):
			summmon_familiars_mode = false
			grimoire_mode = true
			handle_grimoire()
			audio_player.stream = load("res://audio/effects/brush_snare.ogg")
			audio_player.play()
		else:
			var player_ref : Player = get_tree().get_first_node_in_group("player")
			var familiars : Array[Familiar] = player_ref.get_stored_familiars()
			var selected_familiar : Familiar
			for familiar : Familiar in familiars:
				var familiar_name = familiar.get_familiar_name()
				if(action == familiar_name):
					selected_familiar = familiar
			familiars.erase(selected_familiar)
			player_ref.get_familiars_team().append(selected_familiar)
			summmon_familiars_mode = false
			grimoire_mode = true
			handle_grimoire()
			audio_player.stream = load("res://audio/effects/capture.ogg")
			audio_player.play()
	elif(grimoire_mode):
		match action:
			"VIEW ALL":
				grimoire_mode = false
				view_all_familiars_mode = true
				handle_view_all()
			"ROUSE":
				grimoire_mode = false
				summmon_familiars_mode = true
				handle_summon()
				audio_player.stream = load("res://audio/effects/bell_quicker.ogg")
				audio_player.play()
			"STORE":
				grimoire_mode = false
				store_familiars_mode = true
				handle_store()
				audio_player.stream = load("res://audio/effects/bell_quicker.ogg")
				audio_player.play()
			"BACK":
				set_basic_actions()
				main_mode = true
				grimoire_mode = false
				audio_player.stream = load("res://audio/effects/brush_snare.ogg")
				audio_player.play()
	elif(equip_item_mode):
		match action:
			"EQUIP":
				equip_item_mode = false
				equip_equip_item_mode = true
				list_items()
				audio_player.stream = load("res://audio/effects/bell_quicker.ogg")
				audio_player.play()
			"UNEQUIP":
				handle_unequip()
				audio_player.stream = load("res://audio/effects/bell_quicker.ogg")
				audio_player.play()
			"DESTROY":
				list_items()
				equip_item_mode = false
				destroy_item_mode = true
				audio_player.stream = load("res://audio/effects/bell_quicker.ogg")
				audio_player.play()
			"BACK":
				set_basic_actions()
				equip_item_mode = false
				main_mode = true
				audio_player.stream = load("res://audio/effects/brush_snare.ogg")
				audio_player.play()
	elif(sacrifice_mode):
		if(action == "BACK"):
			set_basic_actions()
			main_mode = true
			sacrifice_mode = false
			audio_player.stream = load("res://audio/effects/brush_snare.ogg")
			audio_player.play()
		else:
			var player_ref : Player = get_tree().get_first_node_in_group("player")
			var familiars : Array[Familiar] = player_ref.get_familiars_team()
			var sacrificial_familiar : Familiar
			for familiar : Familiar in familiars:
				var familiar_name = familiar.get_familiar_name()
				if(action == familiar_name):
					sacrificial_familiar = familiar
			var encounter : Encounter = load("res://battle/encounters/empty_encounter.tscn").instantiate()
			sacrificial_familiar.reparent(encounter)
			encounter.add_opponent(sacrificial_familiar)
			familiars.erase(sacrificial_familiar)
			exit_altar()
			main_mode = true
			sacrifice_mode = false
			player_ref.start_encounter(encounter)
			audio_player.stream = load("res://audio/effects/bell_quicker.ogg")
			audio_player.play()
	elif(equip_equip_item_mode):
		if(action == "BACK"):
			set_basic_actions()
			main_mode = true
			equip_equip_item_mode = false
			audio_player.stream = load("res://audio/effects/brush_snare.ogg")
			audio_player.play()
		else:
			var player_ref : Player = get_tree().get_first_node_in_group("player")
			var items : Array[EquipItem] = player_ref.get_stored_equip_items()
			for item : EquipItem in items:
				var item_name = item.get_item_name_text()
				if(action == item_name):
					item_to_equip = item
			handle_equip(item_to_equip)
			audio_player.stream = load("res://audio/effects/bell_quicker.ogg")
			audio_player.play()
	elif(destroy_item_mode):
		if(action == "BACK"):
			equip_item_mode = true
			destroy_item_mode = false
			handle_equip_items()
			audio_player.stream = load("res://audio/effects/brush_snare.ogg")
			audio_player.play()
		else:
			var player_ref : Player = get_tree().get_first_node_in_group("player")
			var items : Array[EquipItem] = player_ref.get_stored_equip_items()
			var item_to_destroy : EquipItem = null
			for item : EquipItem in items:
				var item_name = item.get_item_name_text()
				if(action == item_name):
					item_to_destroy = item
			player_ref.remove_stored_equip_item(item_to_destroy)
			item_to_destroy.queue_free()
			audio_player.stream = load("res://audio/effects/evil_eye.ogg")
			audio_player.play()
			main_mode = true
			destroy_item_mode = false
			set_basic_actions()
	elif(main_mode):
		match action:
			"LEAVE":
				exit_altar()
			"FAMILIARS":
				main_mode = false
				grimoire_mode = true
				handle_grimoire()
				audio_player.stream = load("res://audio/effects/bell_quicker.ogg")
				audio_player.play()
			"ARTIFACTS":
				main_mode = false
				equip_item_mode = true
				handle_equip_items()
				audio_player.stream = load("res://audio/effects/bell_quicker.ogg")
				audio_player.play()
			"SACRIFICE":
				main_mode = false
				sacrifice_mode = true
				list_team()
				audio_player.stream = load("res://audio/effects/bell_quicker.ogg")
				audio_player.play()
			"SAVE GAME":
				main_mode = false
				save_game_mode = true
				save_load_menu = load("res://menu/save_load_menu.tscn").instantiate()
				get_parent().add_child(save_load_menu)
				var camera : Camera2D = get_tree().get_first_node_in_group("camera")
				save_load_menu.global_position = camera.get_screen_center_position()
				audio_player.stream = load("res://audio/effects/bell_quicker.ogg")
				audio_player.play()
				action_menu.set_inactive()
				save_load_menu.set_mode_save()
				save_load_menu.set_location(self)

func handle_save_game():
	action_menu.set_active()
	save_game_mode = false
	main_mode = true
	audio_player.stream = load("res://audio/effects/bell_full_low.ogg")
	audio_player.play()

func get_location_name() -> String:
	return location_name

func get_scene_path() -> String:
	return location_scene_path

func play_sound(stream : AudioStream):
	audio_player.stream = stream
	audio_player.play()

func _physics_process(delta: float) -> void:
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	if(currently_warning and not player_ref.input_is_frozen()):
		start_altar()
		currently_warning = false
	if(view_all_familiars_mode and (Input.is_action_just_pressed("action_2") || 
	Input.is_action_just_pressed("select"))):
		view_all_familiars_mode = false
		grimoire_mode = true
		handle_grimoire()
		action_menu.set_active()
		audio_player.stream = load("res://audio/effects/brush_snare.ogg")
		audio_player.play()
	elif(grimoire_mode and Input.is_action_just_pressed("action_2")):
		set_basic_actions()
		main_mode = true
		grimoire_mode = false
		audio_player.stream = load("res://audio/effects/brush_snare.ogg")
		audio_player.play()
	elif(sacrifice_mode and Input.is_action_just_pressed("action_2")):
		set_basic_actions()
		main_mode = true
		sacrifice_mode = false
		audio_player.stream = load("res://audio/effects/brush_snare.ogg")
		audio_player.play()
	elif(store_familiars_mode and Input.is_action_just_pressed("action_2")):
		handle_grimoire()
		grimoire_mode = true
		store_familiars_mode = false
		audio_player.stream = load("res://audio/effects/brush_snare.ogg")
		audio_player.play()
	elif(summmon_familiars_mode and Input.is_action_just_pressed("action_2")):
		handle_grimoire()
		grimoire_mode = true
		summmon_familiars_mode = false
		audio_player.stream = load("res://audio/effects/brush_snare.ogg")
		audio_player.play()
	elif(equip_item_mode and Input.is_action_just_pressed("action_2")):
		set_basic_actions()
		main_mode = true
		equip_item_mode = false
		audio_player.stream = load("res://audio/effects/brush_snare.ogg")
		audio_player.play()
	elif(equip_equip_item_mode and Input.is_action_just_pressed("action_2")):
		handle_equip_items()
		equip_equip_item_mode = false
		equip_item_mode = true
		audio_player.stream = load("res://audio/effects/brush_snare.ogg")
		audio_player.play()
	elif(main_mode and Input.is_action_just_pressed("action_2")):
		if(action_menu != null):
			exit_altar()
	elif(save_game_mode and Input.is_action_just_pressed("action_2")):
		set_basic_actions()
		main_mode = true
		save_game_mode = false
		audio_player.stream = load("res://audio/effects/brush_snare.ogg")
		audio_player.play()
		action_menu.set_active()
