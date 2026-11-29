#@tool
class_name EvolTreeNode extends Node2D

@export var up_arrow : bool = false
@export var up_left_arrow : bool = false
@export var up_right_arrow : bool = false
@export var down_arrow : bool = false
@export var down_left_arrow : bool = false
@export var down_right_arrow : bool = false

#@export var sprite_frames : SpriteFrames = null

@export var path_names : Array[String] = []

var arrows : Array[TreeNodeArrow] = []

var centered : bool = false

var familiar_name : String = ""

func _ready() -> void:
	$arrow_up.visible = up_arrow
	$arrow_up_left.visible = up_left_arrow
	$arrow_up_right.visible = up_right_arrow
	
	$arrow_down.visible = down_arrow
	$arrow_down_left.visible = down_left_arrow
	$arrow_down_right.visible = down_right_arrow

	if(up_arrow):
		arrows.append($arrow_up)
	if(up_right_arrow):
		arrows.append($arrow_up_right)
	if(down_right_arrow):
		arrows.append($arrow_down_right)
	if(down_arrow):
		arrows.append($arrow_down)
	if(down_left_arrow):
		arrows.append($arrow_down_left)
	if(up_left_arrow):
		arrows.append($arrow_up_left)
	
	var roster : FamiliarRoster = get_tree().get_first_node_in_group("familiar_roster")
	var familiar : Familiar = roster.get_known_familiar_by_name(name)
	$AnimatedSprite2D.sprite_frames = familiar.get_sprite_frames()
	$AnimatedSprite2D.play("default")
	var no_sigil : bool = true
	familiar_name = familiar.get_familiar_name(no_sigil)
	$name_plate/Label.text = familiar_name
	$AnimatedSprite2D.modulate = Color(0.5,0.5,0.5)
	
	var index : int = 0
	for path : String in path_names:
		arrows[index].set_label(path)
		index = index + 1

func _physics_process(delta: float) -> void:
	if(Input.is_action_just_pressed("action_1")):
		if(centered):
			var tree_viewer : EvolTreeViewer = get_tree().get_first_node_in_group("evol_tree_viewer")
			if(familiar_name != "???"):
				tree_viewer.select_node(familiar_name)
			else:
				$AudioStreamPlayer.stream = load("res://audio/effects/click.ogg")
				$AudioStreamPlayer.play()

func _on_body_entered(body: Node2D) -> void:
	$name_plate.visible = true
	$AnimatedSprite2D.modulate = Color(1,1,1)
	$AudioStreamPlayer.stream = load("res://audio/effects/text_type.ogg")
	$AudioStreamPlayer.play()
	centered = true


func _on_body_exited(body: Node2D) -> void:
	$name_plate.visible = false
	$AnimatedSprite2D.modulate = Color(0.5,0.5,0.5)
	centered = false
