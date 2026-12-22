extends Node

@export var stream_player : AudioStreamPlayer = null
@export var start : bool = true
@export var stop : bool = false

func run_script():
	if(start):
		stream_player.play()
	elif(stop):
		stream_player.stop()
