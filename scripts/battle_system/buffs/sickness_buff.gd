extends BattleBuff

var damage_reduction : int = 0

func _ready():
	modulate = Color(1,1,1,0)
	var fade_node : FadeNode = load("res://utility/faders/fade_node.tscn").instantiate()
	fade_node.set_target_modulate(Color(1,1,1,1),0.2,0.2)
	add_child(fade_node)
	inactive_after_rounds = 3
	status_effect = true
	cured_by_heal = true

#func set_lifetime(rounds : int):
	#inactive_after_rounds = rounds

func get_type():
	return "sickness"

func set_damage_reduction(amt : int):
	damage_reduction = amt

func stack(stack_buff : BattleBuff):
	return

func apply_to_pkg(buff_holder : Familiar, pkg : BattlePkg) -> BattlePkg:
	if(buff_holder == pkg.actor &&
	pkg.get_damage_type() == BattleAction.DamageType.PHYSICAL):
		var buff_holder_index = pkg.get_targets().find(buff_holder)
		var new_final_damage = pkg.get_final_damages()[buff_holder_index]
		new_final_damage = new_final_damage - damage_reduction
		var new_final_damages : Array[int] = []
		new_final_damages.append_array(pkg.get_final_damages())
		new_final_damages.set(buff_holder_index,new_final_damage)
		pkg.set_final_damages(new_final_damages)
	return pkg

func _physics_process(delta: float) -> void:
	if(not active):
		queue_free()
	else:
		check_round_lifetime()
