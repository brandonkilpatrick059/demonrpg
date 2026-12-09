class_name WanderingMonster extends Area2D

@export var encounter : PackedScene
@export var wander_wait_min : float = 2.0
@export var wander_wait_max : float = 8.0
@export var sprite_frames : SpriteFrames = null

@export var facing_direction : String = "right"

var moving : bool = false

var grid_velocity : Vector2 = Vector2(0,0)
var move_speed : float = 0.5

var active : bool = true
var current_frame : int = 0

var ready_change_direction : bool = false
var available_directions : Array[String] = []

func _ready() -> void:
	if(sprite_frames != null):
		$AnimatedSprite2D.sprite_frames = sprite_frames
	$AnimatedSprite2D.play(facing_direction)
	$Timer.start(randf_range(1.0,2.0))
	init_movement()

func handle_animation():
	$AnimatedSprite2D.play(facing_direction)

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
	if(grid_aligned() and ready_change_direction):
		change_direction()

func set_change_direction(new_available_directions : Array[String]):
	available_directions.clear()
	available_directions.append_array(new_available_directions)
	ready_change_direction = true

func change_direction():
	var dir = facing_direction
	if(available_directions.size() > 0):
		dir = available_directions[randi_range(0,available_directions.size()-1)]
	facing_direction = dir
	match facing_direction:
		"up":
			grid_velocity = Vector2(0,-move_speed)
		"down":
			grid_velocity = Vector2(0,move_speed)
		"left":
			grid_velocity = Vector2(-move_speed,0)
		"right":
			grid_velocity = Vector2(move_speed,0)
	ready_change_direction = false

func init_movement():
	match facing_direction:
		"up":
			grid_velocity = Vector2(0,-move_speed)
		"down":
			grid_velocity = Vector2(0,move_speed)
		"left":
			grid_velocity = Vector2(-move_speed,0)
		"right":
			grid_velocity = Vector2(move_speed,0)

func grid_aligned() -> bool:
	return fmod(global_position.x,24) == 0 && fmod(global_position.y,24) == 0

func _physics_process(delta: float) -> void:
	if(active):
		handle_animation()
		handle_movement()
	elif($Timer.is_stopped()):
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if(active && body.is_in_group("player")):
		var player : Player = body
		if(player.is_active() and not player.fader_is_fading() and not player.input_is_frozen()):
			var new_encounter : Encounter = encounter.instantiate()
			player.start_encounter(new_encounter)
			$Timer.start(3.0)
			active = false
