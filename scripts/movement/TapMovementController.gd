class_name TapMovementController
extends Node
## Movimiento por orden de destino (tap/click).
##
## Recibe ordenes, no entrada cruda. El jugador y el bot usan exactamente
## la misma API, y cuando llegue el online solo habra que sincronizar
## la orden `command_move_to`, no el movimiento cuadro a cuadro.

signal destination_set(world_position: Vector2)
signal destination_reached

@export var speed: float = 260.0
## Distancia a la que se considera alcanzado el destino. Evita el temblor
## del personaje oscilando alrededor del punto exacto.
@export var arrival_radius: float = 8.0
## Cuanto tarda en alcanzar la velocidad objetivo. Valores altos = arcade.
@export var acceleration: float = 2400.0

var _body: CharacterBody2D
var _destination: Vector2
var _has_destination: bool = false


func _ready() -> void:
	_body = get_parent() as CharacterBody2D
	if _body == null:
		push_error("TapMovementController debe ser hijo de un CharacterBody2D.")
		set_physics_process(false)


func command_move_to(world_position: Vector2) -> void:
	_destination = world_position
	_has_destination = true
	destination_set.emit(world_position)


func stop() -> void:
	_has_destination = false
	if _body != null:
		_body.velocity = Vector2.ZERO


func has_destination() -> bool:
	return _has_destination


func _physics_process(delta: float) -> void:
	var desired_velocity := Vector2.ZERO

	if _has_destination:
		var to_destination := _destination - _body.global_position
		if to_destination.length() <= arrival_radius:
			_has_destination = false
			destination_reached.emit()
		else:
			var speed_multiplier := 1.0
			if _body is Combatant:
				speed_multiplier = (_body as Combatant).effects.get_move_speed_multiplier()
			desired_velocity = to_destination.normalized() * speed * speed_multiplier

	_body.velocity = _body.velocity.move_toward(desired_velocity, acceleration * delta)
	_body.move_and_slide()
