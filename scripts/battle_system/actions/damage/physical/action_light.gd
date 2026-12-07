extends BattleAction

var announced_heal : bool = false
var made_heal : bool = false

var battle_sys_ref : BattleSystemManager

var announcment_english : String = "[TEAM][ACTOR] illuminates [TEAM][TARGET]"
var announcment_english_reflexive : String = "[TEAM][ACTOR] illuminates itself"

var energy_add : int = 2

func get_announcement(actor : Familiar, target : Familiar) -> String:
	var announcement = announcment_english
	if(actor == target):
		announcement = announcment_english_reflexive
	var ret_string = announcement.replace("[ACTOR]",actor.get_familiar_name())
	ret_string = ret_string.replace("[TARGET]",target.get_familiar_name())
	var team : String = ""
	if (actor.is_hostile()):
		team = hostile_english
	else:
		team = friendly_english
	ret_string = ret_string.replace("[TEAM]",team)
	return ret_string

func _ready() -> void:
	action_name = "LIGHT"
	target_type = TargetType.ANY_ALLY
	damage_type = DamageType.NONE
	target_preference = true
	energy_cost = 0

func get_summary(actor : Familiar)-> String:
	var summary : String = ""
	summary = str(summary,str(summary,get_action_name()))
	summary = str(summary,"-[color=white]RESTORES[/color] [color=yellow]2[/color] [color=lightblue]ENERGY[/color][color=white]")
	return summary

func clean_up():
	announced_heal = false
	made_heal = false

func visual_effects(pkg : BattlePkg):
	var final_damage : int = pkg.get_final_damages()[0]
	var actor : Familiar = pkg.get_actor()
	var target : Familiar = pkg.get_targets()[0]
	if(target != null):
		actor.play_one_shot_animation("magic")
		var glow_blue_node = load("res://utility/faders/heal_glow_blue.tscn").instantiate()
		target.add_child(glow_blue_node)
		if(actor.is_hostile()):
			var emerge_node = load("res://utility/faders/fade_in_and_back.tscn").instantiate()
			actor.add_child(emerge_node)
		var energy_particle
		if(final_energy_amount == energy_add):
			energy_particle = load("res://battle/effects/2_energy_particle.tscn").instantiate()
		elif(final_energy_amount == energy_add*2):
			energy_particle = load("res://battle/effects/4_energy_particle.tscn").instantiate()
		battle_sys_ref.add_child(energy_particle)
		energy_particle.global_position = target.global_position
		battle_sys_ref.play_sound(load("res://audio/effects/mageye.ogg"))

func get_battle_pkg(actor : Familiar, targets: Array[Familiar]) -> BattlePkg:
	var target : Familiar = targets[0]
	var pkg := BattlePkg.new()
	pkg.set_actor(actor)
	pkg.set_targets(targets)
	return pkg

var final_energy_amount : int = 0

#func apply_pkg_to_target(pkg : BattlePkg):
	#var final_healing : int = pkg.get_final_damages()[0]
	#var actor : Familiar = pkg.get_actor()
	#var target : Familiar = pkg.get_targets()[0]
	#if(target != null):
		#final_heal_amount = target.heal(final_healing)

func get_target_preference(targets : Array[Familiar]) -> Array[Familiar]:
	var chosen_target = targets[randi_range(0,targets.size()-1)]
	for target in targets:
		if((target.get_current_hp()/target.get_max_hp()) < (chosen_target.get_current_hp()/chosen_target.get_max_hp())):
			chosen_target = target
	return [chosen_target]

func exit_action():
	battle_sys_ref.start_wait_timer(0.5)
	battle_sys_ref.get_next_action()
	clean_up()

func action_process(actor : Familiar, targets : Array[Familiar]):
	battle_sys_ref = get_tree().get_first_node_in_group("battle_system")
	if(!announced_heal):
		if(targets.size() > 0 and targets[0] != null):
				var announcement : String = get_announcement(actor,targets[0])
				battle_sys_ref.play_messages([announcement])
				announced_heal = true
		else:
			exit_action()
	elif(!made_heal):
		battle_sys_ref.start_wait_timer(0.5)
		var pkg : BattlePkg = get_battle_pkg(actor, targets)
		final_energy_amount = targets[0].add_energy(energy_add)
		#pkg = apply_buffs_to_pkg(pkg)
		#apply_pkg_to_target(pkg)
		visual_effects(pkg)
		made_heal = true
	else:
		exit_action()
