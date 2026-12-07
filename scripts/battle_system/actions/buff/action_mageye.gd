extends BattleAction

var announced_magic : bool = false
var cast_magic : bool = false

var announcment_english : String = "[TEAM][ACTOR] prepares [TEAM][TARGET]"
var announcment_english_reflexive : String = "[TEAM][ACTOR] prepares itself"

var battle_sys_ref : BattleSystemManager

func get_announcement(actor : Familiar, target : Familiar) -> String:
	var announcement : String = announcment_english
	if(actor == target):
		announcement = announcment_english_reflexive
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
	action_name = "MAGEYE"
	target_type = TargetType.ANY_ALLY

func clean_up():
	cast_magic = false
	announced_magic = false

func get_summary(actor : Familiar)-> String:
	var summary : String = ""
	summary = str(summary,str(summary,get_action_name()))
	summary = str(summary,"-[color=yellow]x2[/color][color=blue] HEALING [/color][color=white] AND [color=blue]LIGHT[/color] FOR ")
	var base : int = get_base()
	var max : int = get_divided_magic(actor)
	summary = str(summary,get_min_max_string(base,base + get_divided_magic(actor)))
	summary = str(summary,str("[color=white] TURNS [/color]"))
	return summary

func get_base() -> int:
	return 2

func visual_effects(actor : Familiar, target : Familiar):
	actor.play_one_shot_animation("magic")
	var glow_blue_node = load("res://utility/faders/heal_glow_blue.tscn").instantiate()
	target.add_child(glow_blue_node)

func get_divided_magic(actor : Familiar) -> int:
	return actor.get_magic() / 5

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
			var mageye_buff = load("res://battle/actions/buffs/mageye_buff.tscn").instantiate()
			var divided_magic = get_divided_magic(actor)
			var extra_turns : int = randi_range(0,divided_magic)
			var lifetime : int = get_base() + extra_turns
			mageye_buff.set_lifetime(lifetime)
			target.add_battle_buff(mageye_buff)
			target.append_to_healing_buffs(mageye_buff)
			target.append_to_energy_buffs(mageye_buff)
			visual_effects(actor,target)
			var battle_sys_ref : BattleSystemManager
			battle_sys_ref = get_tree().get_first_node_in_group("battle_system")
			battle_sys_ref.play_sound(load("res://audio/effects/mageye.ogg"))
			cast_magic = true
		else:
			exit_action()
	else:
		var full_action_exectued : bool = true
		exit_action(full_action_exectued)

func get_target_preference(targets : Array[Familiar]) -> Array[Familiar]:
	var chosen_target = targets[randi_range(0,targets.size()-1)]
	for target in targets:
		if((target.get_current_hp()/target.get_max_hp()) < (chosen_target.get_current_hp()/chosen_target.get_max_hp())):
			chosen_target = target
	return [chosen_target]

func exit_action(full_action_executed : bool = false):
	if full_action_executed:
		battle_sys_ref.start_wait_timer(0.5)
	battle_sys_ref.get_next_action()
	clean_up()
