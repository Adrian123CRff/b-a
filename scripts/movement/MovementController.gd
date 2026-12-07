class_name MovementController
extends Node
## Movimiento de un combatiente a partir de ordenes.
##
## Recibe ordenes, no entrada cruda. El jugador y el bot usan exactamente
## la misma API, y cuando llegue el online solo habra que sincronizar
## ordenes, no el movimiento cuadro a cuadro. Dos tipos de orden:
## - command_move_direction: direccion analogica (joystick o WASD).
## - command_move_to: ir a un punto (util para IA o un futuro tap-to-move).
## Una direccion distinta de cero siempre gana sobre un destino pendiente.

signal destination_set(world_position: Vector2)
signal destination_reached
## Fin de una carga. reached = llego junto al objetivo.
signal dash_finished(reached: bool)

## Una carga que no llega en este tiempo se cancela (por ejemplo, un muro).
const DASH_TIMEOUT_SECONDS: float = 0.7

@export var speed: float = 260.0
## Distancia a la que se considera alcanzado el destino. Evita el temblor
## del personaje oscilando alrededor del punto exacto.
@export var arrival_radius: float = 8.0
## Cuanto tarda en alcanzar la velocidad objetivo. Valores altos = arcade.
@export var acceleration: float = 2400.0

var _body: CharacterBody2D
var _destination: Vector2
var _has_destination: bool = false
var _direction: Vector2 = Vector2.ZERO
var _dash_target: Node2D
var _dash_speed: float = 0.0
var _dash_stop_distance: float = 0.0
var _dash_time_left: float = 0.0


func _ready() -> void:
	_body = get_parent() as CharacterBody2D
	if _body == null:
		push_error("MovementController debe ser hijo de un CharacterBody2D.")
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	if is_dashing():
		_process_dash(delta)
		return
	var desired_velocity := Vector2.ZERO
	var max_speed := speed * _speed_multiplier()

	if _direction != Vector2.ZERO:
		desired_velocity = _direction * max_speed
	elif _has_destination:
		var to_destination := _destination - _body.global_position
		if to_destination.length() <= arrival_radius:
			_has_destination = false
			destination_reached.emit()
		else:
			desired_velocity = to_destination.normalized() * max_speed

	_body.velocity = _body.velocity.move_toward(desired_velocity, acceleration * delta)
	_body.move_and_slide()


func command_move_to(world_position: Vector2) -> void:
	if not _can_move():
		return
	_destination = world_position
	_has_destination = true
	_direction = Vector2.ZERO
	destination_set.emit(world_position)


## Direccion de -1 a 1 en cada eje. Su longitud escala la velocidad, asi un
## joystick a medio recorrido camina mas despacio.
func command_move_direction(direction: Vector2) -> void:
	if not _can_move():
		_direction = Vector2.ZERO
		return
	_direction = direction.limit_length(1.0)
	if _direction != Vector2.ZERO:
		_has_destination = false


## Carga a gran velocidad hasta quedar a stop_distance del objetivo.
## Mientras dura, ignora el resto de ordenes de movimiento.
func dash_to(target: Node2D, dash_speed: float, stop_distance: float) -> void:
	if not _can_move() or target == null:
		dash_finished.emit(false)
		return
	_dash_target = target
	_dash_speed = dash_speed
	_dash_stop_distance = stop_distance
	_dash_time_left = DASH_TIMEOUT_SECONDS
	_has_destination = false


func is_dashing() -> bool:
	return _dash_target != null


func stop() -> void:
	if is_dashing():
		_end_dash(false)
	_has_destination = false
	_direction = Vector2.ZERO
	if _body != null:
		_body.velocity = Vector2.ZERO


func has_destination() -> bool:
	return _has_destination


func _process_dash(delta: float) -> void:
	_dash_time_left -= delta
	if not is_instance_valid(_dash_target) or _dash_time_left <= 0.0:
		_end_dash(false)
		return
	var to_target := _dash_target.global_position - _body.global_position
	if to_target.length() <= _dash_stop_distance:
		_end_dash(true)
		return
	_body.velocity = to_target.normalized() * _dash_speed
	_body.move_and_slide()


func _end_dash(reached: bool) -> void:
	_dash_target = null
	_body.velocity = Vector2.ZERO
	dash_finished.emit(reached)


func _can_move() -> bool:
	return not (_body is Combatant) or (_body as Combatant).is_alive()


func _speed_multiplier() -> float:
	if _body is Combatant:
		return (_body as Combatant).effects.get_move_speed_multiplier()
	return 1.0
