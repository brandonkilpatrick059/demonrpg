extends Node2D

@onready var new_game : Label = $VBoxContainer/new_game
@onready var load_game : Label = $VBoxContainer/load_game
@onready var audio : Label = $VBoxContainer/audio
@onready var video : Label = $VBoxContainer/video
@onready var controls : Label = $VBoxContainer/controls
@onready var exit : Label = $VBoxContainer/exit
@onready var grimoire : Label = $VBoxContainer/grimoire
@export var web_build : bool = false
@export var loading_screen : Node = null

var selected_index : int = 0

var menu_buttons : Array[String] = []
var menu_labels : Array[Label] = []

var transition_to_scene : String = ""

var active : bool = false

var grimoire_loading : bool = false
var grimoire_timer := Timer.new()

func _ready() -> void:
	grimoire_timer.one_shot = true
	add_child(grimoire_timer)
	var saves_exist : bool = false
	Sigil.reset() #reset the sigil manager
	saves_exist = $save_load_manager.saves_exist()
	if(saves_exist):
		menu_buttons = ["NEW","LOAD","GRIMOIRE","AUDIO","VIDEO","CONTROLS"]
		menu_labels = [new_game,load_game,grimoire,audio,video,controls]
	else:
		menu_buttons = ["NEW","AUDIO","VIDEO","CONTROLS"]
		menu_labels = [new_game,audio,video,controls]
		load_game.visible = false
		grimoire.visible = false
	if(not web_build):
		menu_buttons.append("EXIT")
		menu_labels.append(exit)
		exit.visible = true
	else:
		exit.visible = false

func set_active():
	active = true
	modulate.a = 1.0

func set_inactive():
	active = false
	modulate.a = 0.0

func handle_control():
	if(active):
		if(Input.is_action_just_pressed("down")):
			if selected_index < menu_buttons.size() - 1:
				selected_index = selected_index + 1
				$AudioStreamPlayer.stream = load("res://audio/effects/click.ogg")
				$AudioStreamPlayer.play()
		elif(Input.is_action_just_pressed("up")):
			if selected_index > 0:
				selected_index = selected_index - 1
				$AudioStreamPlayer.stream = load("res://audio/effects/click.ogg")
				$AudioStreamPlayer.play()
		elif(Input.is_action_just_pressed("action_1")):
			var selection : String = menu_buttons[selected_index]
			match selection:
				"NEW":
					transition_to_scene = "res://locations/zone_manager_intro.tscn"
					$AudioStreamPlayer.stream = load("res://audio/effects/bell_full_low.ogg")
					$AudioStreamPlayer.play()
					get_tree().get_first_node_in_group("music_player").stop()
					set_inactive()
					fade_out()
				"LOAD":
					transition_to_scene = "res://locations/zone_manager_load.tscn"
					$AudioStreamPlayer.stream = load("res://audio/effects/bell_full_low.ogg")
					$AudioStreamPlayer.play()
					get_tree().get_first_node_in_group("music_player").stop()
					set_inactive()
					fade_out()
				"GRIMOIRE":
					var camera : Camera2D = get_tree().get_first_node_in_group("camera")
					loading_screen.global_position = camera.get_screen_center_position()
					loading_screen.visible = true
					grimoire_loading = true
					grimoire_timer.start(0.2)
					set_inactive()
				"AUDIO":
					var audio_menu = load("res://menu/audio_menu.tscn").instantiate()
					var camera : Camera2D = get_tree().get_first_node_in_group("camera")
					audio_menu.global_position = camera.get_screen_center_position()
					get_parent().add_child(audio_menu)
					audio_menu.set_parent_menu(self)
					$AudioStreamPlayer.stream = load("res://audio/effects/bell_quicker.ogg")
					$AudioStreamPlayer.play()
					set_inactive()
				"VIDEO":
					var audio_menu = load("res://menu/video_menu.tscn").instantiate()
					var camera : Camera2D = get_tree().get_first_node_in_group("camera")
					audio_menu.global_position = camera.get_screen_center_position()
					get_parent().add_child(audio_menu)
					audio_menu.set_parent_menu(self)
					$AudioStreamPlayer.stream = load("res://audio/effects/bell_quicker.ogg")
					$AudioStreamPlayer.play()
					set_inactive()
				"CONTROLS":
					var controls_menu = load("res://menu/controls_menu.tscn").instantiate()
					var camera : Camera2D = get_tree().get_first_node_in_group("camera")
					controls_menu.global_position = camera.get_screen_center_position()
					get_parent().add_child(controls_menu)
					controls_menu.set_parent_menu(self)
					$AudioStreamPlayer.stream = load("res://audio/effects/bell_quicker.ogg")
					$AudioStreamPlayer.play()
					set_inactive()
				"EXIT":
					get_tree().quit() 

func grimoire_callback():
	set_active()
	loading_screen.visible = false
	$AudioStreamPlayer.stream = load("res://audio/effects/brush_snare.ogg")
	$AudioStreamPlayer.play()
	

func fade_out():
	var fade_node : FadeNode = load("res://utility/faders/fade_node.tscn").instantiate()
	var fade_out = Color(1,1,1,1)
	var fade_black = get_tree().get_first_node_in_group("fade_black")
	fade_node.set_target_modulate(fade_out,0.1,0.2)
	fade_black.add_child(fade_node)

func play_sound(stream : AudioStream):
	$AudioStreamPlayer.stream = stream
	$AudioStreamPlayer.play()

func _physics_process(delta: float) -> void:
	var camera : Camera2D = get_tree().get_first_node_in_group("camera")
	global_position = camera.get_screen_center_position()
	if(grimoire_timer.is_stopped() and grimoire_loading):
		var grimoire_menu : GrimoireInterface = load("res://grimoire/grimoire_interface.tscn").instantiate()
		grimoire_menu.set_callback(self)
		get_parent().add_child(grimoire_menu)
		grimoire_menu.global_position = camera.get_screen_center_position()
		grimoire_loading = false
	if(active):
		var index = 0
		for label in menu_labels:
			if(index == selected_index):
				label.modulate = Color(1.0,0,0.75,1.0)
			else:
				label.modulate = Color(1,1,1,1)
			index = index + 1
		handle_control()
	elif(transition_to_scene != ""):
		var fade_black = get_tree().get_first_node_in_group("fade_black")
		if(fade_black.modulate.a == 1.0):
			get_tree().change_scene_to_packed(load(transition_to_scene))
	elif(modulate.a == 1.0):
		active = true
	
