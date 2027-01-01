class_name GlobalSettings extends Node

static var screen_shake_active : bool = true

static func screen_shake_is_active() -> bool:
	return screen_shake_active

static func set_screen_shake_active(value : bool):
	screen_shake_active = value
