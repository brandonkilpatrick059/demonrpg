extends Node

func run_script():
	var trade_interface : ArtifactTrade = load("res://interface/artifact_trade/artifact_trade.tscn").instantiate()
	var dealer : NPCArtifactDealer = get_tree().get_first_node_in_group("artifact_dealer")
	var trade_wares : Array[TradeWare] = dealer.get_trade_wares()
	trade_interface.set_trade_wares(trade_wares)
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	player_ref.set_inactive()
	player_ref.add_child(trade_interface)
	var camera_ref : Camera2D = get_tree().get_first_node_in_group("camera")
	trade_interface.global_position = camera_ref.get_screen_center_position()
