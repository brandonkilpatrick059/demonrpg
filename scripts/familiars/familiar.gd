class_name Familiar extends Node2D

#STATS
var stats : Array[String] =[
	"max health",
	"attack",
	"defense",
	"speed",
	"magic",
	"num_actions"
]

@export var packedscene_path : String = ""
@export var familiar_name : String = ""
@export var max_hp : int = 1
@export var current_hp : int = 1
@export var attack : int = 1
@export var defense : int = 1
@export var speed : int = 1
@export var magic : int = 1
@export var num_actions : int = 1
var actions_taken = 0
@export var no_sigil : bool = false
@export var incorporeal : bool = false
@export var type : FamiliarType = null

var attack_buff : int = 0
var defense_buff : int = 0
var speed_buff : int = 0
var magic_buff : int = 0
var num_actions_buff : int = 0

var evolutions : Array[Evolution] = []

@export var evol_tree_path : String = ""

var max_energy = 4
var current_energy = 0
var energy_depleted : bool = false

@export var level : int = 1
@export var experience : int = 0
@export var capture_hp_percent : float = 0.5

var capture_offered : bool = false

var active : bool = false
var sigil : String = ""

var stored : bool = false

var snared : bool = false

var show_mini_status : bool = false

@export var equipped_item : EquipItem = null

var healing_buffs : Array[Node] = []
var energy_buffs : Array[Node] = []

#var exp_req_for_level_up : Array[int] = [
	#10, #Level 0 -> Level 1
	#20, #Level 1 -> Level 2
	#30, #Level 2 -> level 3
	#40, #Level 3 -> Level 4
#]

@export var exp_req_for_level_up : Array[int] = [
	30, #Level 0 -> Level 1
	500, #Level 1 -> Level 2
	3000, #Level 2 -> level 3
	6000, #Level 3 -> Level 4
]

var actions : Array[BattleAction] = []

@onready var sprite : AnimatedSprite2D = $AnimatedSprite2D

@onready var actions_parent : Node = $actions
@export var action_cadence_0 : Array[String]
@export var action_cadence_1 : Array[String]
@export var action_cadence_2 : Array[String]
var current_action_cadence : int = 0
var action_cadence_index : int = 0

var hostile : bool = false
@export var dead : bool = false

@export var battle_buffs : Array[BattleBuff] = []

var one_shot_animating : bool = false

var stat_increase_value : int = 0
var stat_increase : String = ""

func _ready() -> void:
	for action_node in actions_parent.get_children():
		actions.append(action_node)
	sprite.play("default")
	sprite.frame = randi_range(0,sprite.sprite_frames.get_frame_count("default")-1)
	if(sigil == "" && not has_no_sigil()):
		sigil = Sigil.get_unused_sigil()
	use_parent_material = true
	$AnimatedSprite2D.use_parent_material = true
	
	if($evolutions != null):
		for child in $evolutions.get_children():
			evolutions.append(child)

func has_no_sigil() -> bool:
	return no_sigil

func set_stored():
	stored = true
	
func set_roused():
	stored = false

func is_stored():
	return stored

func showing_mini_status() -> bool:
	return show_mini_status

func activate_mini_status():
	show_mini_status = true

func hide_mini_status():
	show_mini_status = false

func get_equipped_item() -> EquipItem:
	return equipped_item

func clear_equipped_item():
	equipped_item = null

func set_equipped_item(item : EquipItem):
	#item.reparent(self) TODO: this should be here or elsewhere?
	equipped_item = item

func is_ready_to_evolve() -> bool:
	if(experience >= exp_req_for_level_up[level] && 
	evolutions.size() > 0 &&
	not is_dead()):
		return true
	else:
		return false

func get_evolutions() -> Array[Evolution]:
	return evolutions

func gen_stat_increase():
	#max health is twice as likely as all others
	stat_increase_value = 1
	if(randf_range(0.0,1.0) < 0.5):
		stat_increase = stats[0]
		stat_increase_value = stat_increase_value + randi_range(0,1)
	else:
		#size-2 cause we're not including num actions
		var random_index = randi_range(0,stats.size()-2)
		stat_increase = stats[random_index]
	var roll = randi_range(0,100)
	var rolled_increase = 0
	if(roll > 75 && roll < 95):
		rolled_increase = 1
	elif(roll > 95):
		rolled_increase = 2
	stat_increase_value = stat_increase_value + rolled_increase

func get_exp_value() -> int:
	var total = max_hp
	total = total + current_hp
	total = total + attack
	total = total + defense
	total = total + speed
	total = total + magic
	total = total + experience
	return total

func get_tier() -> int:
	return level

func get_level() -> int:
	var total = max_hp
	total = total + attack
	total = total + defense
	total = total + speed
	total = total + magic
	total = total / 10
	total = total + (num_actions-1)
	return total

func get_familiar_type() -> FamiliarType:
	return type

func target_apply_type_item_buffs(pkg : BattlePkg) -> BattlePkg:
	if(type != null):
		var buffs : Array[PostBattleBuff] = []
		buffs.append_array(type.get_post_battle_buffs())
		if(equipped_item != null):
			buffs.append_array(equipped_item.get_post_battle_buffs())
		var self_index = pkg.get_targets().find(self)
		var final_damage = pkg.get_final_damages()[self_index]
		var new_final_damage = final_damage
		for buff : PostBattleBuff in buffs:
			#physical damage
			if(pkg.get_damage_type() == BattleAction.DamageType.PHYSICAL):
				var dmg_scale : float = buff.get_phys_dmg_scale_add()
				var amt = int(ceili(final_damage * dmg_scale))
				var dmg_flat : int = buff.get_phys_dmg_flat_add()
				new_final_damage = new_final_damage + amt + dmg_flat
			#magic damage
			elif(pkg.get_damage_type() == BattleAction.DamageType.MAGIC):
				var dmg_scale : float = buff.get_magic_dmg_scale_add()
				var amt = int(ceili(final_damage * dmg_scale))
				var dmg_flat : int = buff.get_magic_dmg_flat_add()
				new_final_damage = new_final_damage + amt + dmg_flat
		pkg.set_final_damage_index(self_index,new_final_damage)
	return pkg

func actor_apply_type_item_buffs(pkg : BattlePkg) -> BattlePkg:
	if(type != null):
		var buffs : Array[PostBattleBuff] = []
		buffs.append_array(type.get_post_battle_buffs())
		if(equipped_item != null):
			var item_buffs : Array[PostBattleBuff] = equipped_item.get_post_battle_buffs()
			buffs.append_array(item_buffs)
		var new_final_damages : Array[int] = []
		var index : int = 0
		for damage in pkg.final_damages:
			var final_buff = 0
			for buff : PostBattleBuff in buffs:
				#physical damage
				if(pkg.get_damage_type() == BattleAction.DamageType.PHYSICAL):
					var dmg_scale : float = buff.get_phys_dmg_scale_add()
					var amt = int(ceili(damage * dmg_scale))
					final_buff = final_buff + amt
					#type-specifc buffs
					if(buff.get_type_dealt_phys_dmg_scale_add() > 0.0):
						var target_type : FamiliarType = pkg.get_targets()[index].get_familiar_type()
						var type_name : String = target_type.get_type_name_text()
						var self_index = pkg.get_targets().find(self)
						var final_damage = pkg.get_final_damages()[self_index]
						if(type_name.contains(buff.get_add_dealt_phys_dmg_to_type())):
							dmg_scale  = buff.get_type_dealt_phys_dmg_scale_add()
							amt = int(ceili(damage * dmg_scale))
							final_buff = final_buff + amt
				#magic damage
				elif(pkg.get_damage_type() == BattleAction.DamageType.MAGIC):
					var dmg_scale : float = buff.get_magic_dmg_scale_add()
					var amt = int(ceili(damage * dmg_scale))
					final_buff = final_buff + amt
					#type-specifc buffs
					if(buff.get_type_dealt_magic_dmg_scale_add() > 0.0):
						var target_type : FamiliarType = pkg.get_targets()[index].get_familiar_type()
						var type_name : String = target_type.get_type_name_text()
						var self_index = pkg.get_targets().find(self)
						var final_damage = pkg.get_final_damages()[self_index]
						if(type_name.contains(buff.get_add_dealt_magic_dmg_to_type())):
							dmg_scale  = buff.get_type_dealt_magic_dmg_scale_add()
							amt = int(ceili(damage * dmg_scale))
							final_buff = final_buff + amt
			var new_final_damage = damage + final_buff
			new_final_damages.append(new_final_damage)
			index = index + 1
		#add status effects
		for buff : PostBattleBuff in buffs:
			if(pkg.get_damage_type() == BattleAction.DamageType.PHYSICAL):
				if(buff.add_buff_phys_dmg() != ""):
					var path = buff.add_buff_phys_dmg()
					for target : Familiar in pkg.get_targets():
						if(target != null):
							#add status buff
							var add_buff = load(path).instantiate()
							add_buff.set_source_and_target(pkg.actor,target)
							var dmg_scale = buff.get_buff_phys_dmg_scale() 
							if(dmg_scale > 0.0):
								var target_index = pkg.get_targets().find(target)
								var dmg = dmg_scale*new_final_damages[target_index]
								add_buff.set_damage(dmg)
							target.add_battle_buff(add_buff)
			elif(pkg.get_damage_type() == BattleAction.DamageType.MAGIC):
				if(buff.add_buff_magic_dmg() != ""):
					var path = buff.add_buff_magic_dmg()
					for target : Familiar in pkg.get_targets():
						if(target != null):
							#add status buff
							var add_buff = load(path).instantiate()
							add_buff.set_source_and_target(pkg.actor,target)
							var dmg_scale = buff.get_buff_phys_dmg_scale() 
							if(dmg_scale > 0.0):
								var target_index = pkg.get_targets().find(target)
								var dmg = dmg_scale*new_final_damages[target_index]
								add_buff.set_damage(dmg)
							target.add_battle_buff(add_buff)
		pkg.set_final_damages(new_final_damages)
	return pkg

func get_actions_taken() -> int:
	return actions_taken

func action_taken():
	actions_taken = actions_taken + 1

func reset_actions_taken():
	actions_taken = 0

func append_to_healing_buffs(node : Node):
	healing_buffs.append(node)

func erase_from_healing_buffs(node : Node):
	healing_buffs.erase(node)

func append_to_energy_buffs(node : Node):
	energy_buffs.append(node)

func erase_from_energy_buffs(node : Node):
	energy_buffs.erase(node)

func heal(amount : int, no_heal_effects : bool = false) -> int:
	var new_amount = 0
	if(not dead):
		var healing_buff = apply_type_healing_buffs(amount)
		new_amount = amount + healing_buff
		for buff in healing_buffs:
			new_amount = buff.apply_buff_healing(new_amount,self)
		var new_hp = current_hp + new_amount
		if(new_hp >= get_max_hp()):
			new_hp = get_max_hp()
		if(not no_heal_effects):
			heal_status_effects()
		set_current_hp(new_hp)
	return new_amount

func apply_type_healing_buffs(amount : int) -> int:
	var buff_amount : int = 0
	var buffs : Array[PostHealBuff] = []
	buffs.append_array(type.get_post_heal_buffs())
	if(equipped_item != null):
		var item_buffs : Array[PostHealBuff] = equipped_item.get_post_heal_buffs()
		buffs.append_array(item_buffs)
	for buff : PostHealBuff in buffs:
		var amt_scale : float = buff.get_heal_scale_add()
		var amt = int (amount * amt_scale)
		buff_amount = buff_amount + amt
	return buff_amount

func get_next_action() -> BattleAction:
	var current_cadence : Array[String] = get_action_cadence(current_action_cadence)
	var ret_action : BattleAction
	if(action_cadence_0.size() == 0 && 
	action_cadence_1.size() == 0 && 
	action_cadence_2.size() == 0):
		#should not happen!
		#returns empty action
		return ret_action 
	elif(action_cadence_index < current_cadence.size()):
		var action_name = current_cadence[action_cadence_index]
		ret_action = get_action_by_name(action_name)
		action_cadence_index = action_cadence_index + 1
	else:
		action_cadence_index = 0
		randomize_action_cadence()
		current_cadence = get_action_cadence(current_action_cadence)
		var action_name = current_cadence[action_cadence_index]
		ret_action = get_action_by_name(action_name)
		action_cadence_index = action_cadence_index + 1
	return ret_action

func get_capture_hp_percent():
	match level:
		-1: return capture_hp_percent
		0: return 0.5
		1: return 0.35
		2: return 0.20
		3: return 0.10

func get_capture_range() -> int:
	return max_hp * get_capture_hp_percent()

func randomize_action_cadence():
	var num_cadences = 0
	#always at least one cadence
	if(action_cadence_1.size() > 0):
		num_cadences = num_cadences + 1
	if(action_cadence_2.size() > 0):
		num_cadences = num_cadences + 1
	action_cadence_index = randi_range(0,num_cadences)

func get_action_by_name(name : String) -> BattleAction:
	for action : BattleAction in actions:
		if(action.get_action_name() == name):
			return action
	return null

func get_action_cadence(index : int) -> Array[String]:
	match index:
		0:
			return action_cadence_0
		1:
			return action_cadence_1
		2:
			return action_cadence_2
		_:
			return action_cadence_0

func is_capture_offered() -> bool:
	return capture_offered

func set_capture_offered():
	capture_offered = true

func get_stat_increase() -> String:
	return stat_increase

func get_stat_increase_value() -> int:
	return stat_increase_value

func get_consume_buff_amount(stat : String) -> int:
	var final_value : int = 0
	var feed_buffs : Array[PostFeedBuff] = []
	feed_buffs.append_array(type.get_post_feed_buffs())
	if(equipped_item != null):
		feed_buffs.append_array(equipped_item.get_post_feed_buffs())
	for buff in feed_buffs:
		var buff_to_increase : String = buff.get_buff_consumed_stat_name()
		if(buff_to_increase == stat):
			var buff_amount : int = buff.get_buff_consumed_stat_by()
			final_value = final_value + buff_amount
	return final_value

func consume_familiar(familiar : Familiar, exp_multiplier : float = 1.0):
	var increase_stat : String = familiar.get_stat_increase()
	var value : int = familiar.get_stat_increase_value()
	var buff_amount : int = get_consume_buff_amount(increase_stat)
	var feed_buffs : Array[PostFeedBuff] = type.get_post_feed_buffs()
	for buff in feed_buffs:
		var energy_recovery : int = buff.get_energy_back_amt()
		add_energy(energy_recovery)
	var final_value : int = value + buff_amount
	match(increase_stat):
		"max health":
			max_hp = max_hp + final_value
		"attack":
			attack = attack + final_value
		"defense":
			defense = defense + final_value
		"speed":
			speed = speed + final_value
		"magic":
			magic = magic + final_value
		"num_actions":
			num_actions = num_actions + final_value
	experience = experience + (familiar.get_exp_value() * exp_multiplier)
	
	#return item to player if they have one
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	if(not is_hostile() and 
	not familiar.is_hostile() and 
	familiar.get_equipped_item() != null and 
	player_ref.get_stored_equip_items().size() < player_ref.get_max_stored_equip_items()):
		familiar.get_equipped_item().reparent(player_ref)
		player_ref.add_stored_equip_item(familiar.get_equipped_item())
		familiar.clear_equipped_item()

func add_experience(add_exp : int):
	experience = experience + add_exp

func get_sigil() -> String:
	return sigil

func set_sigil(in_sigil : String):
	sigil = in_sigil

func get_max_hp() -> int:
	return max_hp

func is_hostile():
	return hostile

func add_battle_buff(new_buff : BattleBuff):
	if(not is_dead()):
		clean_buffs_list()
		var stacked : bool = false
		var replace_buffs : Array[BattleBuff] = []
		for buff in battle_buffs:
			if buff != null:
				if buff.get_type() == new_buff.get_type():
					buff.stack(new_buff)
					stacked = true
					new_buff.queue_free()
		if(not stacked && battle_buffs.size() < 4):
			var battle_sys_ref = get_tree().get_first_node_in_group("battle_system")
			battle_sys_ref.add_child(new_buff)
			battle_buffs.append(new_buff)
		arrange_buffs()

func arrange_buffs():
	clean_buffs_list()
	var buff_y = -32
	if(not is_hostile()):
		buff_y = 32
	match battle_buffs.size():
		1:
			battle_buffs[0].global_position = global_position + Vector2(0,buff_y)
		2:
			battle_buffs[0].global_position = global_position + Vector2(-8,buff_y)
			battle_buffs[1].global_position = global_position + Vector2(8,buff_y)
		3:
			battle_buffs[0].global_position = global_position + Vector2(-16,buff_y)
			battle_buffs[1].global_position = global_position + Vector2(0,buff_y)
			battle_buffs[2].global_position = global_position + Vector2(16,buff_y)
		4:
			battle_buffs[0].global_position = global_position + Vector2(-24,buff_y)
			battle_buffs[1].global_position = global_position + Vector2(-8,buff_y)
			battle_buffs[2].global_position = global_position + Vector2(8,buff_y)
			battle_buffs[3].global_position = global_position + Vector2(24,buff_y)

func has_battle_buff(type_name : String):
	for buff : BattleBuff in battle_buffs:
		if(buff.get_type() == type_name):
			return true
	return false

func get_max_energy() -> int:
	return max_energy

func get_current_energy() -> int:
	return current_energy

func energy_is_depleted() -> bool:
	return energy_depleted

func set_current_energy(num : int):
	current_energy = num
	if (num == 0):
		energy_depleted = true

func use_energy(num : int):
	current_energy = current_energy - num
	energy_depleted = true

func reset_energy():
	energy_depleted = false

func get_battle_buffs() -> Array[BattleBuff]:
	return battle_buffs

func mark_hostile():
	hostile = true

func mark_friendly():
	hostile = false

func set_max_hp(num : int):
	max_hp = num

func get_current_hp() -> int:
	return current_hp

func set_current_hp(num : int):
	if(num <= 0 and snared):
		num = 1
	current_hp = num

func is_dead():
	if(current_hp == 0):
		dead = true
	return dead

func set_not_dead():
	dead = false

func kill(return_sigil : bool = true):
	play_one_shot_animation("die")
	gen_stat_increase()
	clear_buffs()
	if(return_sigil):
		Sigil.return_sigil(sigil)
	dead = true
	#every killshot shakes the camera
	var battle_sys_ref : BattleSystemManager = get_tree().get_first_node_in_group("battle_system")
	if(battle_sys_ref != null):
		battle_sys_ref.shake_camera_ratio(0.6)

func clean_energy_buffs():
	while(energy_buffs.has(null)):
		energy_buffs.erase(null)

func add_energy(energy : int) -> int:
	clean_energy_buffs() #remove nulls
	var add_amount = energy
	for buff in energy_buffs: #buffs that increase energy recovery like mageye
		if(buff != null):
			add_amount = buff.apply_buff_energy(add_amount,self)
	current_energy = current_energy + add_amount
	if(current_energy > max_energy):
		current_energy = max_energy
	return add_amount

func get_exp() -> int:
	return experience

func get_exp_to_next_int() -> int:
	if(get_evolutions().size() > 0):
		return exp_req_for_level_up[level]
	else:
		return -1

func get_exp_to_next() -> String:
	if(get_evolutions().size() > 0):
		return str(exp_req_for_level_up[level])
	else:
		return "N/A"

func clear_buffs():
	for buff in battle_buffs:
		if(buff != null):
			buff.queue_free()
	battle_buffs.clear()

func get_attack_buff() -> int:
	return attack_buff

func get_defense_buff() -> int:
	return defense_buff

func get_magic_buff() -> int:
	return magic_buff

func get_speed_buff() -> int:
	return speed_buff

func get_num_actions_buff() -> int:
	return num_actions_buff

func set_attack_buff(amt : int):
	return attack_buff

func set_defense_buff(amt : int):
	return defense_buff

func set_magic_buff(amt : int):
	return magic_buff

func set_speed_buff(amt : int):
	return speed_buff

func set_num_actions_buff(amt : int):
	return num_actions_buff

func get_attack() -> int:
	return attack + get_attack_buff()

func set_attack(num : int):
	attack = num

func get_defense() -> int:
	return defense + get_defense_buff()

func set_defense(num : int):
	defense = num

func set_familiar_name (in_name : String):
	familiar_name = in_name

func set_health_percentage(percent : float):
	current_hp = max_hp * percent

func get_familiar_name(exclude_sigil : bool = false) -> String:
	var ret_name = familiar_name
	if(not no_sigil && not exclude_sigil):
		var img_bbcode = "[img]{path}[/img]"
		img_bbcode = img_bbcode.replace("{path}",sigil)
		ret_name = str(ret_name,img_bbcode)
	return ret_name

func get_speed() -> int:
	return speed + get_speed_buff()

func set_speed(num : int):
	speed = num

func get_magic() -> int:
	return magic + get_magic_buff()

func set_magic(num : int):
	magic = num

func get_actions():
	return actions

func is_incorporeal() -> bool:
	return incorporeal

func clean_buffs_list():
	var new_buffs_list : Array[BattleBuff] = []
	for buff in battle_buffs:
		if(buff != null):
			new_buffs_list.append(buff)
	battle_buffs.clear()
	battle_buffs.append_array(new_buffs_list)

func update_buffs():
	for buff : BattleBuff in battle_buffs:
		if(buff != null):
			buff.add_round_active()
	#run_status_effects()
	clean_buffs_list()
	arrange_buffs()

func heal_status_effects():
	var new_buffs : Array[BattleBuff] = []
	for buff : BattleBuff in battle_buffs:
		if(not buff.is_status_effect() or 
		(buff.is_status_effect() and not buff.is_cured_by_heal())):
			new_buffs.append(buff)
		else:
			buff.queue_free()
	battle_buffs.clear()
	battle_buffs.append_array(new_buffs)
	arrange_buffs()

func run_status_effects():
	for buff : BattleBuff in battle_buffs:
		if(buff != null &&
		buff.is_status_effect()):
			buff.apply_status_effect()

func play_one_shot_animation(name : String):
	sprite.play(name)
	one_shot_animating = true

func get_num_actions() -> int:
	return num_actions + get_num_actions_buff()

func set_num_actions(num : int):
	num_actions = num

func set_active():
	active = true
	visible = true

func set_inactive():
	active = false
	visible = false

func set_snared():
	snared = true

func set_not_snared():
	snared = false

func get_is_snared() -> bool:
	return snared

func play_animation(anim_name : String):
	sprite.play(anim_name)

func get_save_dictionary() -> Dictionary:
	var equipped_item_path : String = ""
	if(equipped_item != null):
		equipped_item_path = equipped_item.get_path_to_self()
	var ret_dictionary : Dictionary = {
		"packedscene" : packedscene_path,
		"name" : familiar_name,
		"sigil" : sigil,
		"max_hp" : max_hp,
		"current_hp" : current_hp,
		"attack" : attack,
		"defense" : defense,
		"speed" : speed,
		"magic" : magic,
		"num_actions" : num_actions,	
		"level" : level,
		"experience" : experience,
		"stored" : stored,
		"equipped_item_path": equipped_item_path
	}
	return ret_dictionary

func load_from_dictionary(dictionary : Dictionary):
	familiar_name = dictionary.get("name")
	sigil = dictionary.get("sigil")
	Sigil.checkout_sigil(sigil)
	max_hp = int(dictionary.get("max_hp"))
	current_hp = int(dictionary.get("current_hp"))
	if(current_hp == 0):
		dead = true
		gen_stat_increase()
	attack = int(dictionary.get("attack"))
	defense = int(dictionary.get("defense"))
	speed = int(dictionary.get("speed"))
	num_actions = int(dictionary.get("num_actions"))
	magic = int(dictionary.get("magic"))
	level = int(dictionary.get("level"))
	experience = int(dictionary.get("experience"))
	stored = bool(dictionary.get("stored"))
	var item_path = dictionary.get("equipped_item_path")
	if(item_path != null && item_path != ""):
		var loaded_item : EquipItem = load(item_path).instantiate()
		add_child(loaded_item)
		set_equipped_item(loaded_item)

func get_sprite_frames() -> SpriteFrames:
	return $AnimatedSprite2D.sprite_frames

func get_evol_tree_path() -> String:
	return evol_tree_path

func _physics_process(delta: float) -> void:
	if(active):
		if(one_shot_animating &&
		sprite.frame == sprite.sprite_frames.get_frame_count(sprite.animation)-1):
			if(is_dead()):
				sprite.play("dead")
				if(incorporeal):
					queue_free()
			else:
				sprite.play("default")
			one_shot_animating = false
	elif(not active):
		if(is_dead()):
			sprite.play("dead")
		
