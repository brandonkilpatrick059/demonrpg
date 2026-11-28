class_name GrimoireInterface extends Node2D

var initialized : bool = false

func _physics_process(delta: float) -> void:
	if(not initialized):
		$FamiliarSummary.enable_grimoire_mode()
		$FamiliarSummary.set_familiars($FamiliarRoster.get_known_roster())
		initialized = true
