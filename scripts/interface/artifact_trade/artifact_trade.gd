class_name  ArtifactTrade extends Node2D

@export var wares : Array[TradeWare] = []


var ware_index : int = 0

func _ready() -> void:
	update_readouts()

func update_readouts():
	var current_ware : TradeWare = wares[ware_index]
	var current_item : EquipItem = current_ware.get_trade_item()
	var current_cost : TradeCost = current_ware.get_trade_cost()
	$EquipItemSummary.set_equip_item(current_item)
	var cost_string : String = current_cost.get_description_string()
	$cost_label.parse_bbcode(cost_string)
	get_cost_compliance()

func handle_input():
	if(Input.is_action_just_pressed("left")):
		ware_index = ware_index - 1
		if(ware_index < 0):
			ware_index = wares.size() - 1
		update_readouts()
		$AudioStreamPlayer.stream = load("res://audio/effects/click.ogg")
		$AudioStreamPlayer.play()
	if(Input.is_action_just_pressed("right")):
		ware_index = ware_index + 1
		if(ware_index >= wares.size()):
			ware_index = 0
		update_readouts()
		$AudioStreamPlayer.stream = load("res://audio/effects/click.ogg")
		$AudioStreamPlayer.play()
	if(Input.is_action_just_pressed("action_1")):
		pass
	if(Input.is_action_just_pressed("action_2")):
		var player_ref : Player = get_tree().get_first_node_in_group("player")
		player_ref.set_active()
		player_ref.play_sound(load("res://audio/effects/brush_snare.ogg"))
		queue_free()

func _physics_process(delta: float) -> void:
	handle_input()

func get_compliant_familiars() -> Array[Familiar]:
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var current_ware : TradeWare = wares[ware_index]
	var current_cost : TradeCost = current_ware.get_trade_cost()
	var compliant_familiars : Array[Familiar] = []
	for familiar : Familiar in player_ref.get_familiars_team():
		if(current_cost.familiar_meets_cost(familiar)):
			compliant_familiars.append(familiar)
	return compliant_familiars

func get_cost_compliance():
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	var text : String = ""
	if(player_ref.get_stored_equip_items().size() >= player_ref.get_max_stored_equip_items()):
		text = $artifacts_full.get_text("english")
	else:
		var compliant_familiars : Array[Familiar] = get_compliant_familiars()
		if(compliant_familiars.size() > 0):
			text = $select_to_trade.get_text("english")
		else:
			text = $no_compliant_familiars.get_text("english")
	$compliance_label.parse_bbcode(text)

func set_trade_wares(new_wares : Array[TradeWare]):
	wares = new_wares
