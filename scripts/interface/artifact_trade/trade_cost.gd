class_name TradeCost extends Node

@export var familiar_min_level : int = 0
@export var familiar_req_type : String = ""
@export var description : Text = null

func familiar_meets_cost(familiar : Familiar):
	var level = familiar.get_level()
	var type = familiar.get_familiar_type().get_type_name_text()
	var meets_cost = true
	if(familiar_min_level > level):
		meets_cost = false
	if(familiar_req_type != "" and not type.contains(familiar_req_type)):
		meets_cost = false
	return meets_cost

func get_description_string() -> String:
	var descrption_string : String = description.get_text("english")
	descrption_string = descrption_string.replace("[LEVEL]", str(familiar_min_level))
	var type : String = "FAMILIAR"
	if(familiar_req_type != ""):
		type = familiar_req_type
	descrption_string = descrption_string.replace("[TYPE]", type)
	return descrption_string
	
