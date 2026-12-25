class_name GrimoireInterface extends Node2D

var initialized : bool = false

var callback_node : Node = null

@export var debug_mode : bool = false

func set_callback(node : Node):
	callback_node = node

func summary_callback():
	callback_node.grimoire_callback()
	#there shouldn't be any familiars with sigils in this list but JUST IN CASE
	for familiar : Familiar in $FamiliarRoster.get_known_roster():
		Sigil.return_sigil(familiar.get_sigil())
	queue_free()

func _ready() -> void:
	visible = false
	if(debug_mode):
		position = position + Vector2(168,96)

func _physics_process(delta: float) -> void:
	if(not initialized):
		$FamiliarSummary.enable_grimoire_mode()
		$FamiliarSummary.set_familiars($FamiliarRoster.get_known_roster())
		$FamiliarSummary.set_grimoire_mode_callback_node(callback_node)
		initialized = true
	else:
		visible = true
