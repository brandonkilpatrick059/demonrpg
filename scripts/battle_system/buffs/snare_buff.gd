extends BattleBuff

var target : Familiar = null

func _ready():
	modulate = Color(1,1,1,0)
	var fade_node : FadeNode = load("res://utility/faders/fade_node.tscn").instantiate()
	fade_node.set_target_modulate(Color(1,1,1,1),0.2,0.2)
	add_child(fade_node)

func set_lifetime(rounds : int):
	inactive_after_rounds = rounds

func set_target(set_target : Familiar):
	target = set_target
	target.set_snared()

func get_type():
	return "snare"

func stack(stack_buff : BattleBuff):
	return

func apply_to_pkg(buff_holder : Familiar, pkg : BattlePkg) -> BattlePkg:
	return pkg

func _physics_process(delta: float) -> void:
	if(not active):
		target.set_not_snared()
		queue_free()
	else:
		check_round_lifetime()
