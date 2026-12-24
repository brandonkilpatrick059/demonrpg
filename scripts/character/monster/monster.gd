class_name Monster extends Area2D

@export var encounter : PackedScene
@export var multi_encounter : Array[PackedScene] = []
@export var wander_wait_min : float = 2.0
@export var wander_wait_max : float = 8.0
@export var sprite_frames : SpriteFrames = null

var facing_direction : String = "right"

var moving : bool = false
var charging : bool = false

var grid_velocity : Vector2 = Vector2(0,0)
var move_speed : float = 1.0
var charge_speed : float = 4.0

var up_colliding_bodies : Array[Node] = []
var down_colliding_bodies : Array[Node] = []
var left_colliding_bodies : Array[Node] = []
var right_colliding_bodies : Array[Node] = []

var active : bool = true
var current_frame : int = 0

@onready var colliders : Array[Area2D] = [
	$move_collider_left,
	$move_collider_down,
	$move_collider_right,
	$move_collider_up]

func _ready() -> void:
	if(sprite_frames != null):
		$AnimatedSprite2D.sprite_frames = sprite_frames
	$AnimatedSprite2D.play("down")
	$Timer.start(randf_range(1.0,2.0))

func handle_animation():
	$AnimatedSprite2D.play(facing_direction)

func charge(velocity : Vector2):
	grid_velocity = velocity
	charging = true
	moving = false
	fade_in()
	make_noise()

func check_charge_player():
	var player : Player = get_tree().get_first_node_in_group("player")
	if(player.is_active()):
		if (global_position.distance_to(player.global_position) < 264 &&
		global_position.distance_to(player.global_position) > 64):
			if(grid_aligned() && 
			global_position.x == player.global_position.x):
				if(player.global_position.y > global_position.y):
					facing_direction = "down"
					if(not colliders_detect_solid()):
						charge(Vector2(0,charge_speed))
				else:
					facing_direction = "up"
					if(not colliders_detect_solid()):
						charge(Vector2(0,-charge_speed))
			elif(grid_aligned() &&
			global_position.y == player.global_position.y):
				if(player.global_position.x > global_position.x):
					facing_direction = "right"
					if(not colliders_detect_solid()):
						charge(Vector2(charge_speed,0))
				else:
					facing_direction = "left"
					if(not colliders_detect_solid()):
						charge(Vector2(-charge_speed,0))

func make_noise():
	var noise : int = randi_range(1,13)
	var path = str(str("res://audio/effects/monster_noise_",noise),".ogg")
	$AudioStreamPlayer2D.stream = load(path)
	$AudioStreamPlayer2D.play()

func fade_out():
	var fade_node : FadeNode = load("res://utility/faders/fade_node.tscn").instantiate()
	var fade_out = Color(1,1,1,0)
	fade_node.set_target_modulate(fade_out,0.2,0.05)
	add_child(fade_node)

func fade_in():
	var fade_node : FadeNode = load("res://utility/faders/fade_node.tscn").instantiate()
	var fade_out = Color(1,1,1,1)
	fade_node.set_target_modulate(fade_out,0.2,0.05)
	add_child(fade_node)

func handle_movement():
	global_position = global_position + grid_velocity
	if(charging):
		if(grid_aligned() and colliders_detect_solid()):
			charging = false
			grid_velocity = Vector2(0,0)
			global_position = global_position.snapped(Vector2(24,24))
	elif($Timer.is_stopped() and not charging and not moving):
		get_free_facing_direction()
		moving = true
		var player : Player = get_tree().get_first_node_in_group("player")
		if(global_position.distance_to(player.global_position) > 48):
			fade_in()
		charging = false
		match facing_direction:
			"up":
				grid_velocity = Vector2(0,-move_speed)
			"down":
				grid_velocity = Vector2(0,move_speed)
			"left":
				grid_velocity = Vector2(-move_speed,0)
			"right":
				grid_velocity = Vector2(move_speed,0)
		global_position = global_position + grid_velocity
		$Timer.start(randf_range(3.0,8.0))
	if(grid_aligned()):
		if(not charging):
			if(moving):
				grid_velocity = Vector2(0,0)
				moving = false
				fade_out()
			check_charge_player()
	var player : Player = get_tree().get_first_node_in_group("player")
	if(not charging && global_position.distance_to(player.global_position) < 48):
		fade_out()

func grid_aligned() -> bool:
	return fmod(global_position.x,24) == 0 && fmod(global_position.y,24) == 0

func get_free_facing_direction():
	var free_colliders : Array[Area2D] = []
	if(up_colliding_bodies.size() == 0):
		free_colliders.append(($move_collider_up))
	if(down_colliding_bodies.size() == 0):
		free_colliders.append(($move_collider_down))
	if(left_colliding_bodies.size() == 0):
		free_colliders.append(($move_collider_left))
	if(right_colliding_bodies.size() == 0):
		free_colliders.append(($move_collider_right))
	if(free_colliders.size() > 0):
		var collider = free_colliders[randi_range(0,free_colliders.size()-1)]
		if(collider == $move_collider_down):
			facing_direction = "down"
		elif(collider == $move_collider_up):
			facing_direction = "up"
		elif(collider == $move_collider_right):
			facing_direction = "right"
		elif(collider == $move_collider_left):
			facing_direction = "left"
	else:
		moving = false
		fade_out()
		grid_velocity = Vector2(0,0)

func colliders_detect_solid() -> bool:
	match facing_direction:
		"up":
			if(up_colliding_bodies.size() > 0):
				return true
		"down":
			if(down_colliding_bodies.size() > 0):
				return true
		"left":
			if(left_colliding_bodies.size() > 0):
				return true
		"right":
			if(right_colliding_bodies.size() > 0):
				return true
	return false

func _physics_process(delta: float) -> void:
	if(active):
		#handle_animation()
		handle_movement()
	elif($Timer.is_stopped()):
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if(active && body.is_in_group("player") && charging):
		var player : Player = body
		if(player.is_active() and not player.fader_is_fading() and not player.input_is_frozen()):
			var new_encounter : Encounter
			if(multi_encounter.size() == 0):
				new_encounter = encounter.instantiate()
			else:
				var random_index : int = randi_range(0,multi_encounter.size()-1)
				var encounter_scene : PackedScene = multi_encounter[random_index]
				new_encounter = encounter_scene.instantiate()
			player.start_encounter(new_encounter)
			$Timer.start(3.0)
			fade_in()
			active = false
		else:
			charging = false

func _on_move_collider_left_body_entered(body: Node2D) -> void:
	left_colliding_bodies.append(body)


func _on_move_collider_left_body_exited(body: Node2D) -> void:
	left_colliding_bodies.erase(body)


func _on_move_collider_up_body_entered(body: Node2D) -> void:
	up_colliding_bodies.append(body)


func _on_move_collider_up_body_exited(body: Node2D) -> void:
	up_colliding_bodies.erase(body)


func _on_move_collider_down_body_entered(body: Node2D) -> void:
	down_colliding_bodies.append(body)


func _on_move_collider_down_body_exited(body: Node2D) -> void:
	down_colliding_bodies.erase(body)


func _on_move_collider_right_body_entered(body: Node2D) -> void:
	right_colliding_bodies.append(body)


func _on_move_collider_right_body_exited(body: Node2D) -> void:
	right_colliding_bodies.erase(body)
