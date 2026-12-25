extends BattleAction

var announced_magic : bool = false
var cast_magic : bool = false

var announcment_english : String = "[TEAM][ACTOR] ensnares [TEAM2][TARGET]"

var battle_sys_ref : BattleSystemManager

func get_announcement(actor : Familiar, target : Familiar) -> String:
	var announcement : String = announcment_english
	var ret_string = announcement.replace("[ACTOR]",actor.get_familiar_name())
	ret_string = ret_string.replace("[TARGET]",target.get_familiar_name())
	var team : String = ""
	var team2 : String = ""
	if (actor.is_hostile()):
		team = hostile_english
		team2 = friendly_english
	else:
		team = friendly_english
		team2 = hostile_english
	ret_string = ret_string.replace("[TEAM]",team)
	if(not target.is_in_group("player_familiar")):
		ret_string = ret_string.replace("[TEAM2]",team2)
	else:
		ret_string = ret_string.replace("[TEAM2]","")
	return ret_string

func _ready() -> void:
	action_name = "SNARE"
	target_type = TargetType.ANY_BUT_SELF
	energy_cost = 3

func clean_up():
	cast_magic = false
	announced_magic = false

func get_summary(actor : Familiar)-> String:
	var summary : String = ""
	summary = str(summary,str(summary,get_action_name()))
	summary = str(summary,"-[color=yellow]PREVENTS TARGET FROM[/color][color=darkred] DYING[/color][color=white] FOR ")
	summary = str(summary,get_base())
	summary = str(summary,str("[color=white] TURNS [/color]"))
	return summary

func get_base() -> int:
	return 2

func visual_effects(actor : Familiar, target : Familiar):
	actor.play_one_shot_animation("magic")
	var glow_red_node = load("res://utility/faders/attack_glow_red.tscn").instantiate()
	target.add_child(glow_red_node)
	if(actor.is_hostile()):
		var emerge_node = load("res://utility/faders/fade_in_and_back.tscn").instantiate()
		actor.add_child(emerge_node)

func action_process(actor : Familiar, targets : Array[Familiar]):
	battle_sys_ref = get_tree().get_first_node_in_group("battle_system")
	if(not announced_magic):
		if(targets.size() > 0 and targets[0] != null):
				var announcement : String = get_announcement(actor,targets[0])
				battle_sys_ref.play_messages([announcement])
				announced_magic = true
		else:
			exit_action()
	elif(not cast_magic):
		if(targets.size() > 0 and targets[0] != null):
			var target : Familiar = targets[0]
			var snare_buff = load("res://battle/actions/buffs/snare_buff.tscn").instantiate()
			target.add_battle_buff(snare_buff)
			snare_buff.set_lifetime(3)
			snare_buff.set_target(target)
			visual_effects(actor,target)
			var battle_sys_ref : BattleSystemManager
			battle_sys_ref = get_tree().get_first_node_in_group("battle_system")
			battle_sys_ref.play_sound(load("res://audio/effects/evil_eye.ogg"))
			cast_magic = true
		else:
			exit_action()
	else:
		var full_action_exectued : bool = true
		exit_action(full_action_exectued)

func exit_action(full_action_executed : bool = false):
	if full_action_executed:
		battle_sys_ref.start_wait_timer(0.5)
	battle_sys_ref.get_next_action()
	clean_up()
