extends BattleBuff

var damage_reduction : int = 0
var deflect : bool = false

func set_damage_reduction(reduction : int):
	var max_reduction : int = 999
	if(reduction > max_reduction):
		damage_reduction = max_reduction
	else:
		damage_reduction = reduction
	if(damage_reduction == 0):
		$intact.visible = false
		$broken.visible = true
	else:
		$intact.visible = true
		$broken.visible = false
	$Label.text = str(damage_reduction)

func set_deflect():
	deflect = true
	$intact.visible = true
	$Label.visible = false

func is_deflect() -> bool:
	return deflect

func _ready():
	modulate = Color(1,1,1,0)
	var fade_node : FadeNode = load("res://utility/faders/fade_node.tscn").instantiate()
	fade_node.set_target_modulate(Color(1,1,1,1),0.2,0.2)
	add_child(fade_node)
	var battle_sys_ref : BattleSystemManager = get_tree().get_first_node_in_group("battle_system")
	battle_sys_ref.play_sound(load("res://audio/effects/bell_last.ogg"))
	inactive_after_rounds = 2

func get_type():
	return "defend"

func get_damage_reduction():
	return damage_reduction

func stack(stack_buff : BattleBuff):
	if(stack_buff.is_deflect()):
		set_deflect()
		inactive_after_rounds = 2
	else:
		var stack_reduction = stack_buff.get_damage_reduction()
		var new_damage_reduction = damage_reduction + stack_reduction
		set_damage_reduction(new_damage_reduction)
	var battle_sys_ref : BattleSystemManager = get_tree().get_first_node_in_group("battle_system")
	battle_sys_ref.play_sound(load("res://audio/effects/bell_last.ogg"))

func apply_to_pkg(buff_holder : Familiar, pkg : BattlePkg) -> BattlePkg:
	if(buff_holder in pkg.targets && 
	pkg.get_damage_type() == BattleAction.DamageType.PHYSICAL):
		var index = pkg.targets.find(buff_holder)
		var new_final_damage = pkg.get_final_damages()[index]
		if(not deflect):
			var damage_diff : int = 0
			if(new_final_damage < damage_reduction):
				damage_diff = damage_reduction - new_final_damage
			new_final_damage = new_final_damage - damage_reduction
			set_damage_reduction(damage_diff)
			if(new_final_damage < 0):
				new_final_damage = 0
		else:
			new_final_damage = 0
		var new_final_damages : Array[int] = []
		new_final_damages.append_array(pkg.get_final_damages())	
		new_final_damages.set(index,new_final_damage)
		pkg.set_final_damages(new_final_damages)
	return pkg

func _physics_process(delta: float) -> void:
	if(not active):
		queue_free()
	else:
		check_round_lifetime()
