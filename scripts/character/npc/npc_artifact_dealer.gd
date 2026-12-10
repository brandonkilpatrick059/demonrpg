class_name NPCArtifactDealer extends StaticBody2D

@export var trade_wares : Array[TradeWare] = []
var awaiting_start_trade : bool = false
var awaiting_awaiting_start_trade 

func _ready() -> void:
	set_physics_process(false)

func get_trade_wares() -> Array[TradeWare]:
	return trade_wares

func interact():
	$greeting_sound.run_script()
	$play_texts.run_script()
	awaiting_start_trade = true
	set_physics_process(true)

func _physics_process(delta: float) -> void:
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	if not player_ref.input_is_frozen() and awaiting_start_trade:
		awaiting_start_trade = false
		$start_artifact_trade.run_script()
		set_physics_process(false)
