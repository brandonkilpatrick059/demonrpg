extends Area2D

var opened : bool = false

var wait_timer := Timer.new()

var ready_to_open : bool = false
var ready_to_fall : bool = false
var falling : bool = false

@export var fall_to_zone_path : String = ""
@export var fall_to_link_name : String = ""
func _ready() -> void:
	$player_fall.play("default")
	var gamestate : GlobalGamestate = get_tree().get_first_node_in_group("gamestate")
	set_physics_process(false)
	if(gamestate.get_state_map_value(name) == "OPENED"):
		opened = true
	if(opened):
		$StaticBody2D/CollisionShape2D.disabled = false
		$hole_sprite.play("open")
	else:
		$StaticBody2D/CollisionShape2D.disabled = true
		$hole_sprite.play("closed")
	wait_timer.one_shot = true
	add_child(wait_timer)


func _on_body_entered(body: Node2D) -> void:
	if(body.is_in_group("player")):
		if(not opened):
			ready_to_open = true
			set_physics_process(true)

func _physics_process(delta: float) -> void:
	var player_ref : Player = get_tree().get_first_node_in_group("player")
	if(ready_to_open and player_ref.grid_aligned() and not player_ref.input_is_frozen()):
		player_ref.set_body_invisible()
		$player_fall.play("wait")
		ready_to_open = false
		ready_to_fall = true
		player_ref.play_texts([$Text],[true])
		wait_timer.start(1.0)
	elif(ready_to_fall && not player_ref.input_is_frozen()):
		player_ref.freeze_input()
		player_ref.play_sound(load("res://audio/effects/fall.ogg"))
		ready_to_fall = false
		$player_fall.play("fall")
		$hole_sprite.play("open")
		falling = true
		var gamestate : GlobalGamestate = get_tree().get_first_node_in_group("gamestate")
		gamestate.set_state_map_value(name,"OPENED")
		wait_timer.start(1.0)
	elif(falling):
		if(wait_timer.is_stopped()):
			var zone_manager : ZoneManager = get_tree().get_first_node_in_group("zone_manager")
			zone_manager.switch_zones(fall_to_zone_path,fall_to_link_name)
			falling = false
			set_physics_process(false)
		
		
