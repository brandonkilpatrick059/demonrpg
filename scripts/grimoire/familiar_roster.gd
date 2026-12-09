class_name FamiliarRoster extends Node2D

var name_roster : Array[String] = []
var full_roster : Array[Familiar] = []

var known_roster : Array[String] = []

@export var debug_mode : bool = false

func _ready() -> void:
	for child : Familiar in $roster.get_children():
		var exclude_sigil : bool = true
		var child_name : String = child.get_familiar_name(exclude_sigil)
		name_roster.append(child_name)
		child.set_inactive()
		full_roster.append(child)
	load_known_roster()

func get_familiar_by_index(index : int) -> Familiar:
	return get_children()[index]

func get_familiar_by_name(familiar_name : String) -> Familiar:
	for familiar : Familiar in full_roster:
		var exclude_sigil : bool = true
		if(familiar.get_familiar_name(exclude_sigil) == familiar_name):
			return familiar
	return null

func get_known_familiar_by_name(familiar_name : String) -> Familiar:
	if(known_roster.has(familiar_name) || get_debug_mode()):
		return get_familiar_by_name(familiar_name)
	else:
		return $unknown

func get_known_roster() -> Array[Familiar]:
	var roster : Array[Familiar] = []
	for familiar : Familiar in full_roster:
		var exclude_sigil : bool = true
		if(known_roster.has(familiar.get_familiar_name(exclude_sigil)) || get_debug_mode()):
			roster.append(familiar)
		else:
			roster.append($unknown)
			
	return roster

func get_debug_mode() -> bool:
	return debug_mode

func load_known_roster():
	var known_roster_dictionary = $save_load_manager.load_grimoire_dictionary()
	load_from_dictionary(known_roster_dictionary)

func load_from_dictionary(dictionary : Dictionary):
	var load_roster = dictionary.get("known_roster")
	for load_name in load_roster:
		known_roster.append(str(load_name))
	#known_roster = dictionary.get("known_roster")

func get_full_roster() -> Array[Familiar]:
	return full_roster
