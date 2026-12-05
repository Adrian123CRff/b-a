class_name InputRouter
extends Node
## Traduce la entrada del jugador en ordenes para su combatiente.
##
## Vive en la arena, no dentro del personaje, para que el mismo
## Combatant.tscn sirva igual para el jugador y para un bot. Es la unica
## capa que conoce el mouse o el touch.

@export var combatant: Combatant
@export var arena: Node2D
var _aiming_ability: int = -1


func _unhandled_input(event: InputEvent) -> void:
	if combatant == null or not combatant.is_alive():
		return
	if event.is_action_pressed(&"ability_1"):
		combatant.abilities.use_ability(0)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ability_2"):
		combatant.abilities.request_ground_aim(1)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ability_3"):
		combatant.abilities.use_ability(2)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and _aiming_ability >= 0:
		_aiming_ability = -1
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"move_command"):
		var point := combatant.get_global_mouse_position()
		if _aiming_ability >= 0:
			combatant.abilities.use_ability(_aiming_ability, point)
			_aiming_ability = -1
		else:
			var target := _find_enemy(point)
			if target != null:
				combatant.set_target(target)
			else:
				combatant.movement.command_move_to(point)
		get_viewport().set_input_as_handled()


func _ready() -> void:
	combatant.abilities.ground_aim_requested.connect(_on_ground_aim_requested)
	combatant.abilities.ability_failed.connect(_on_ability_failed)


func _on_ground_aim_requested(index: int) -> void:
	_aiming_ability = index
	if arena != null and arena.has_method("set_aiming"):
		arena.call("set_aiming", true)


func _on_ability_failed(_ability: AbilityData, _reason: String) -> void:
	pass


func _find_enemy(point: Vector2) -> Combatant:
	for node in get_tree().get_nodes_in_group("combatants"):
		if node is Combatant and combatant.is_enemy(node) and node.is_alive() and node.global_position.distance_to(point) <= 40.0:
			return node
	return null
