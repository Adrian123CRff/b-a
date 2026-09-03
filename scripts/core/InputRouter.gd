class_name InputRouter
extends Node
## Traduce la entrada del jugador en ordenes para su combatiente.
##
## Vive en la arena, no dentro del personaje, para que el mismo
## Combatant.tscn sirva igual para el jugador y para un bot. Es la unica
## capa que conoce el mouse o el touch.

@export var combatant: Combatant


func _unhandled_input(event: InputEvent) -> void:
	if combatant == null or not combatant.is_alive():
		return

	if event.is_action_pressed(&"move_command"):
		combatant.movement.command_move_to(combatant.get_global_mouse_position())
		get_viewport().set_input_as_handled()
