extends BattleBuff

func _ready():
	modulate = Color(1,1,1,0)
	var fade_node : FadeNode = load("res://utility/faders/fade_node.tscn").instantiate()
	fade_node.set_target_modulate(Color(1,1,1,1),0.2,0.2)
	add_child(fade_node)

func set_lifetime(rounds : int):
	inactive_after_rounds = rounds

func get_type():
	return "mageye"

func stack(stack_buff : BattleBuff):
	return

func apply_buff_healing(amount : int, host : Familiar) -> int:
	var new_amount : int = amount * 2
	var battle_sys_ref = get_tree().get_first_node_in_group("battle_system")
	battle_sys_ref.play_sound(load("res://audio/effects/mageye_2.ogg"))
	host.erase_from_healing_buffs(self)
	host.erase_from_energy_buffs(self)
	active = false
	return new_amount

func apply_buff_energy(amount : int, host : Familiar) -> int:
	var new_amount : int = amount * 2
	var battle_sys_ref = get_tree().get_first_node_in_group("battle_system")
	battle_sys_ref.play_sound(load("res://audio/effects/mageye_3.ogg"))
	host.erase_from_energy_buffs(self)
	host.erase_from_healing_buffs(self)
	active = false
	return new_amount

func _physics_process(delta: float) -> void:
	if(not active):
		queue_free()
	else:
		check_round_lifetime()
