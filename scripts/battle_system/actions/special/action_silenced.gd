extends BattleAction

var announced_magic : bool = false
var cast_magic : bool = false

var announcment_english : String = "[TEAM][ACTOR] is silenced."

var battle_sys_ref : BattleSystemManager

func get_announcement(actor : Familiar, target : Familiar) -> String:
	var announcement : String = announcment_english
	var ret_string = announcement.replace("[ACTOR]",actor.get_familiar_name())
	ret_string = ret_string.replace("[TARGET]",target.get_familiar_name())
	var team : String = ""
	if (actor.is_hostile()):
		team = hostile_english
	else:
		team = friendly_english
	if(not actor.is_in_group("player_familiar")):
		ret_string = ret_string.replace("[TEAM]",team)
	else:
		ret_string = ret_string.replace("[TEAM]","")
	return ret_string

func _ready() -> void:
	action_name = "SILENCED"
	target_type = TargetType.NO_TARGET

func clean_up():
	cast_magic = false
	announced_magic = false

func visual_effects(actor : Familiar, target : Familiar):
	var glow_red_node = load("res://utility/faders/attack_glow_red.tscn").instantiate()
	target.add_child(glow_red_node)
	if(actor.is_hostile()):
		var emerge_node = load("res://utility/faders/fade_in_and_back.tscn").instantiate()
		actor.add_child(emerge_node)

func action_process(actor : Familiar, targets : Array[Familiar]):
	battle_sys_ref = get_tree().get_first_node_in_group("battle_system")
	if(not announced_magic):
		var announcement : String = get_announcement(actor,targets[0])
		battle_sys_ref.play_messages([announcement])
	else:
		var full_action_executed : bool = true
		exit_action(full_action_executed)

func exit_action(full_action_executed : bool = false):
	if full_action_executed:
		battle_sys_ref.start_wait_timer(0.5)
	battle_sys_ref.get_next_action()
	clean_up()
