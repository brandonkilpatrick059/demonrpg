class_name TradeWare extends Node

@export var trade_item : EquipItem = null
@export var trade_cost : TradeCost = null

func get_trade_item() -> EquipItem:
	return trade_item

func get_trade_cost() -> TradeCost:
	return trade_cost
