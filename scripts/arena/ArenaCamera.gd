class_name ArenaCamera
extends Camera2D
## Camara de la arena: sigue al jugador sin salirse del mapa.
##
## - Sigue a `target` con suavizado independiente de los FPS.
## - Se inclina un poco hacia `focus` (el rival) para que quede a la
##   vista, sin dejar al jugador fuera de un margen seguro.
## - Mira un poco hacia donde se mueve el jugador (look-ahead).
## - Nunca muestra mas alla de los bordes del ArenaMap; si el mapa es mas
##   pequeno que la pantalla en un eje, lo centra en ese eje.
## - shake(): temblor de pantalla para impactos fuertes.

@export var target: Node2D
## Segundo punto de interes (normalmente el enemigo). Opcional.
@export var focus: Node2D
@export var map: ArenaMap
## Cuanto se acerca al rival: 0 = solo jugador, 0.5 = punto medio.
@export_range(0.0, 0.5) var focus_weight: float = 0.22
## Distancia maxima que la camara se aparta del jugador por el rival.
@export var max_focus_offset: float = 220.0
@export var look_ahead: float = 70.0
## Mas alto = sigue mas pegado.
@export var follow_speed: float = 6.0
## El cuerpo del personaje esta por encima de sus pies (origen del nodo).
@export var target_offset: Vector2 = Vector2(0, -32)

var _bounds: Rect2
var _has_bounds: bool = false
var _velocity_hint: Vector2 = Vector2.ZERO
var _shake_strength: float = 0.0
var _shake_time: float = 0.0
var _shake_duration: float = 0.0


func _ready() -> void:
	position_smoothing_enabled = false
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	make_current()
	refresh_bounds()
	snap_to_target()


func _physics_process(delta: float) -> void:
	if is_instance_valid(target):
		var desired := _clamp_to_bounds(_desired_position())
		var weight := 1.0 - exp(-follow_speed * delta)
		global_position = global_position.lerp(desired, weight)
	_update_shake(delta)


## Vuelve a leer los limites del mapa (por ejemplo, tras cambiar de arena).
func refresh_bounds() -> void:
	_has_bounds = map != null and map.layout != null
	if _has_bounds:
		_bounds = map.get_world_rect()


## Coloca la camara en su sitio sin animacion (inicio de partida, respawn).
func snap_to_target() -> void:
	if is_instance_valid(target):
		global_position = _clamp_to_bounds(_desired_position())
	reset_physics_interpolation()


## Temblor de pantalla. Si ya hay uno mas fuerte activo, se respeta.
func shake(strength: float = 8.0, duration: float = 0.25) -> void:
	if not bool(GameSettings.get_value(&"screen_shake")):
		return
	var remaining := _shake_strength * maxf(_shake_time, 0.0) / maxf(_shake_duration, 0.001)
	if strength < remaining:
		return
	_shake_strength = strength
	_shake_duration = duration
	_shake_time = duration


func _desired_position() -> Vector2:
	var anchor := target.global_position + target_offset
	if target is CharacterBody2D:
		# Velocidad normalizada respecto a una carrera tipica (~260 px/s).
		var moving := ((target as CharacterBody2D).velocity / 260.0).limit_length(1.0)
		_velocity_hint = _velocity_hint.lerp(moving, 0.1)
		anchor += _velocity_hint * look_ahead
	if is_instance_valid(focus) and focus_weight > 0.0:
		var lean := (focus.global_position - target.global_position) * focus_weight
		anchor += lean.limit_length(max_focus_offset)
	return anchor


func _clamp_to_bounds(point: Vector2) -> Vector2:
	if not _has_bounds:
		return point
	var half_view := get_viewport_rect().size / zoom * 0.5
	var result := point
	for axis in 2:
		var low := _bounds.position[axis] + half_view[axis]
		var high := _bounds.end[axis] - half_view[axis]
		result[axis] = _bounds.get_center()[axis] if low > high else clampf(point[axis], low, high)
	return result


func _update_shake(delta: float) -> void:
	if _shake_time <= 0.0:
		offset = Vector2.ZERO
		return
	_shake_time -= delta
	var t := maxf(_shake_time, 0.0) / _shake_duration
	var amount := _shake_strength * t * t
	offset = Vector2(randf_range(-amount, amount), randf_range(-amount, amount))
	if _shake_time <= 0.0:
		_shake_strength = 0.0
