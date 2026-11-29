class_name FamiliarRoster extends Node2D

var name_roster : Array[String] = []
var full_roster : Array[Familiar] = []

var known_roster : Array[String] = ["Vessel","Gark","Garn","Byle","Shax","Braim","Martyr"]

func _ready() -> void:
	for child : Familiar in get_children():
		if(child != $unknown):
			var exclude_sigil : bool = true
			var child_name : String = child.get_familiar_name(exclude_sigil)
			name_roster.append(child_name)
			child.set_inactive()
			full_roster.append(child)

func get_familiar_by_index(index : int) -> Familiar:
	return get_children()[index]

func get_familiar_by_name(familiar_name : String) -> Familiar:
	for familiar : Familiar in full_roster:
		var exclude_sigil : bool = true
		if(familiar.get_familiar_name(exclude_sigil) == familiar_name):
			return familiar
	return null

func get_known_familiar_by_name(familiar_name : String) -> Familiar:
	if(known_roster.has(familiar_name)):
		return get_familiar_by_name(familiar_name)
	else:
		return $unknown

func get_known_roster() -> Array[Familiar]:
	var roster : Array[Familiar] = []
	for familiar : Familiar in full_roster:
		var exclude_sigil : bool = true
		if(known_roster.has(familiar.get_familiar_name(exclude_sigil))):
			roster.append(familiar)
		else:
			roster.append($unknown)
			
	return roster

func get_full_roster() -> Array[Familiar]:
	return full_roster
