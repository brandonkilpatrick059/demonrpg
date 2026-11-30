class_name SaveLoadManager extends Node

var save_file : FileAccess

static var  extension : String = ".witch"
static var saves_location : String = "user://save_games"

var loading_file_path : String = ""

var num_save_slots : int = 4

var grimoire_path = "user://grimoire.save"

func _ready() -> void:
	var dir : DirAccess = DirAccess.open("user://")
	if(!dir.dir_exists(saves_location)):
		dir.make_dir(saves_location)

func settings_save_file_exists() -> bool:
	return FileAccess.file_exists("user://settings.save")

func grimoire_file_exists() -> bool:
	return FileAccess.file_exists(grimoire_path)

func game_save_file_exists(name : String) -> bool:
	return FileAccess.file_exists(name)

func setup_zone_manager_from_file(save_slot : int, zone_manager : ZoneManager):
	var file_path = str(str(saves_location,str("/save_",save_slot)),extension)
	if(game_save_file_exists(file_path)):
		save_file = FileAccess.open(file_path, FileAccess.READ)
		var location_line : String = save_file.get_line()
		var scene_path : String = save_file.get_line()
		var game_state : String = save_file.get_line()
		var player_line = save_file.get_line()
		var player_dictionary : Dictionary = JSON.parse_string(player_line)
		var game_state_dictionary : Dictionary = JSON.parse_string(game_state)
		var load_familiars : Array[Familiar] = []
		while(save_file.get_position() < save_file.get_length()):
			var line = save_file.get_line()
			var dictionary : Dictionary = JSON.parse_string(line)
			var packed_scene : PackedScene = load(dictionary.get("packedscene"))
			var familiar : Familiar = packed_scene.instantiate()
			familiar.load_from_dictionary(dictionary)
			load_familiars.append(familiar)
		zone_manager.load_game(scene_path,game_state_dictionary,player_dictionary,load_familiars)
		save_file.close()


func saves_exist() -> bool:
	var save_slot : int = 0
	while(save_slot < 4):
		var file_path = str(str(saves_location,str("/save_",save_slot)),extension)
		if(game_save_file_exists(file_path)):
			return true
		save_slot = save_slot + 1
	return false

func save_slot_file_exists(save_slot : int):
	var file_path = str(str(saves_location,str("/save_",save_slot)),extension)
	if(game_save_file_exists(file_path)):
		return true
	else:
		return false

func get_load_tab(save_slot : int, tab : SaveLoadTab):
	var file_path = str(str(saves_location,str("/save_",save_slot)),extension)
	if(game_save_file_exists(file_path)):
		save_file = FileAccess.open(file_path, FileAccess.READ)
		var location_line : String = save_file.get_line()
		var scene_path : String = save_file.get_line() #scenepath
		var game_state : String = save_file.get_line() #game state 
		var player_line = save_file.get_line()
		var player_dictionary : Dictionary = JSON.parse_string(player_line)
		var num_charms : int = int(player_dictionary.get("pentacle_charms"))
		var time_played : int = int(player_dictionary.get("play_time_secs"))
		var seconds_in_minute : int = 60
		var minutes_played : int = time_played/seconds_in_minute
		var hours_played : int = 0
		while(minutes_played >= seconds_in_minute):
			minutes_played = minutes_played - seconds_in_minute
			hours_played = hours_played + 1
		var time_line : String = str(str(hours_played,"hrs "),str(minutes_played,"min"))
		var name_line : String = ""
		while(save_file.get_position() < save_file.get_length()):
			var line = save_file.get_line()
			var dictionary : Dictionary = JSON.parse_string(line)
			var stored : bool = bool(dictionary.get("stored"))
			if(not stored):
				var fam_name : String = dictionary.get("name")
				var sigil : String = dictionary.get("sigil")
				sigil = str("[img]",sigil)
				sigil = str(sigil,"[/img]")
				fam_name = str(fam_name,sigil)
				name_line = str(name_line,str(fam_name," | "))
		tab.set_tab(location_line,time_line,name_line,num_charms)
		save_file.close()
	else:
		tab.set_empty()

func save(slot : int, location : String, load_scene_path : String): 
	var path = str(str(saves_location,str("/save_",slot)),extension)
	save_file= FileAccess.open(path, FileAccess.WRITE)
	save_game(location,load_scene_path)
	save_file.close()
	save_grimoire()

func save_game(location : String, load_scene_path : String):
	save_location(location,load_scene_path)
	save_game_state()
	save_player()
	save_familiars()

func save_location(location: String, load_scene_path : String):
	save_file.store_line(location)
	save_file.store_line(load_scene_path)

func save_total_time():
	pass #?
	var time_secs : float = 0.0 #TODO: retrieve
	save_file.store_line(str(time_secs))

func save_game_state():
	var state : GlobalGamestate = get_tree().get_first_node_in_group("gamestate")
	var save_dict = state.get_save_dictionary()
	save_file.store_line(JSON.stringify(save_dict))

func save_familiars():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var familiars : Array[Familiar] = player_ref.get_familiars_team()
	for familiar in familiars:
		var save_dict = familiar.get_save_dictionary()
		save_file.store_line(JSON.stringify(save_dict))
	for familiar in player_ref.get_stored_familiars():
		var save_dict = familiar.get_save_dictionary()
		save_file.store_line(JSON.stringify(save_dict)) 

func save_player():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var save_dict : Dictionary = player_ref.get_save_dictionary()
	save_file.store_line(JSON.stringify(save_dict))

func save_grimoire():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var known_roster : Array[String] = []
	if(grimoire_file_exists()):
		save_file = FileAccess.open(grimoire_path, FileAccess.READ)
		
		var known_roster_line = save_file.get_line()
		var known_roster_dictionary : Dictionary = JSON.parse_string(known_roster_line)
		var load_roster = known_roster_dictionary.get("known_roster")
		for load_name in load_roster:
			known_roster.append(str(load_name))
		save_file.close()
	for familiar : String in player_ref.get_discovered_familiars():
		if(not known_roster.has(familiar)):
			known_roster.append(familiar)
	save_file = FileAccess.open(grimoire_path, FileAccess.WRITE)
	var ret_dictionary : Dictionary = {
		"known_roster" : known_roster
 	}
	save_file.store_line(JSON.stringify(ret_dictionary))
	save_file.close()

func load_grimoire_dictionary() -> Dictionary:
	save_file = FileAccess.open(grimoire_path, FileAccess.READ)
	var known_roster_line = save_file.get_line()
	var known_roster_dictionary : Dictionary = JSON.parse_string(known_roster_line)
	save_file.close()
	return known_roster_dictionary
	
