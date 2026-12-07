class_name SimpleBotController
extends Node
## IA minima para probar el combate 1v1.
##
## Usa exactamente la misma API que el jugador (MovementController y
## AbilityRunner), asi que el online no necesitara un camino aparte.
## Comportamiento: mantiene una distancia preferida, se mueve de lado para
## no ser un blanco quieto y lanza habilidades cuando estan listas, con un
## tiempo de reaccion para que se le pueda ganar. Las areas las lanza
## donde esta el jugador AHORA, asi que moverse a tiempo las esquiva.
##
## En una arena con obstaculos: si no hay camino recto hasta el rival,
## lo rodea siguiendo el camino A* de ArenaMap.find_path; si el siguiente
## paso choca, cambia de lado; y no gasta proyectiles contra un pilar.

## Del centro del circulo de colision a los pies (ver Combatant.tscn).
const BODY_COLLISION_OFFSET := Vector2(0, -18)
## Margen lateral al comprobar si cabe en linea recta (radio del cuerpo).
const BODY_CLEARANCE: float = 16.0
## Cuanto mira hacia delante antes de dar un paso.
const PROBE_DISTANCE: float = 30.0
## A esta distancia de un punto del camino se pasa al siguiente.
const WAYPOINT_REACHED: float = 14.0

@export var combatant: Combatant
@export var opponent: Combatant
## Mapa de la arena. Si se deja vacio, se busca en el grupo "arena_map";
## sin mapa el bot se mueve en campo abierto como antes.
@export var map: ArenaMap
@export var preferred_distance: float = 300.0
@export var distance_tolerance: float = 70.0
## Segundos entre decisiones. Mas alto = bot mas lento y facil.
@export var think_interval: float = 0.35
## Probabilidad de intentar una habilidad en cada decision.
@export_range(0.0, 1.0) var aggression: float = 0.45

var _think_timer: float = 0.0
var _strafe_timer: float = 0.0
var _strafe_sign: float = 1.0
var _direction: Vector2 = Vector2.ZERO
var _path: PackedVector2Array = PackedVector2Array()
var _path_index: int = 0


func _ready() -> void:
	if map == null:
		map = get_tree().get_first_node_in_group(&"arena_map") as ArenaMap


func _physics_process(delta: float) -> void:
	if not _can_act():
		if combatant != null and is_instance_valid(combatant):
			combatant.movement.command_move_direction(Vector2.ZERO)
		return
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_sign = -_strafe_sign
		_strafe_timer = randf_range(0.8, 1.8)
	_think_timer -= delta
	if _think_timer <= 0.0:
		_think_timer = think_interval
		_decide()
	elif not _path.is_empty():
		_direction = _steer_along_path()
	combatant.movement.command_move_direction(_direction)


func _can_act() -> bool:
	return combatant != null and is_instance_valid(combatant) and combatant.is_alive() \
			and opponent != null and is_instance_valid(opponent) and opponent.is_alive()


func _decide() -> void:
	var to_opponent := opponent.global_position - combatant.global_position
	var distance := to_opponent.length()
	var toward := to_opponent / distance if distance > 0.01 else Vector2.RIGHT
	if _needs_detour(distance):
		_direction = _follow_path()
	else:
		_path.clear()
		var radial := 0.0
		if distance > preferred_distance + distance_tolerance:
			radial = 1.0
		elif distance < preferred_distance - distance_tolerance:
			radial = -1.0
		var strafe := toward.orthogonal() * _strafe_sign * 0.7
		_direction = _avoid_obstacles(toward * radial, strafe)
	_try_abilities()


## Verdadero si hay que rodear: un obstaculo tapa al rival (no se le
## puede disparar), o hay que acercarse y el camino recto no se puede
## andar (p. ej. un abismo en medio; por encima si se puede disparar).
func _needs_detour(distance: float) -> bool:
	if map == null:
		return false
	if map.find_projectile_block(combatant.get_aim_point(), opponent.get_aim_point()) != Vector2.INF:
		return true
	return distance > preferred_distance + distance_tolerance \
			and not map.has_walkable_line(_body(combatant), _body(opponent), BODY_CLEARANCE)


## Direccion hacia el siguiente punto del camino A* hasta el rival. El
## camino se recalcula en cada decision: el rival se mueve y la rejilla es
## pequena.
func _follow_path() -> Vector2:
	_path = map.find_path(_body(combatant), _body(opponent))
	_path_index = 0
	if _path.is_empty():
		return Vector2.ZERO
	return _steer_along_path()


## Entre decisiones: avanza por el camino guardado y apunta al siguiente
## punto, para no pasarse de una esquina mientras piensa.
func _steer_along_path() -> Vector2:
	var here := _body(combatant)
	while _path_index < _path.size() and here.distance_to(_path[_path_index]) <= WAYPOINT_REACHED:
		_path_index += 1
	# Atajo: si ya se ve un punto mas adelante, se va directo a el.
	while _path_index + 1 < _path.size() \
			and map.has_walkable_line(here, _path[_path_index + 1], BODY_CLEARANCE):
		_path_index += 1
	if _path_index >= _path.size():
		_path.clear()
		return (_body(opponent) - here).normalized()
	return (_path[_path_index] - here).normalized()


## Combina acercarse/alejarse y moverse de lado sin meterse en un muro o
## un abismo: si el paso choca, prueba el otro lado y luego cada
## componente por separado.
func _avoid_obstacles(radial: Vector2, strafe: Vector2) -> Vector2:
	var preferred := (radial + strafe).limit_length(1.0)
	if map == null:
		return preferred
	var candidates: Array[Vector2] = [preferred, (radial - strafe).limit_length(1.0), radial, strafe, -strafe]
	for index in candidates.size():
		var candidate: Vector2 = candidates[index]
		if candidate.length_squared() < 0.01:
			continue
		if _is_step_clear(candidate):
			if index == 1 or index == 4:
				# Se queda en el lado que funciona hasta el siguiente cambio.
				_strafe_sign = -_strafe_sign
			return candidate
	return Vector2.ZERO


func _is_step_clear(direction: Vector2) -> bool:
	var here := _body(combatant)
	return map.has_walkable_line(here, here + direction.normalized() * PROBE_DISTANCE, BODY_CLEARANCE * 0.75)


func _body(who: Combatant) -> Vector2:
	return who.global_position + BODY_COLLISION_OFFSET


func _try_abilities() -> void:
	if randf() > aggression:
		return
	var abilities := combatant.abilities.get_abilities()
	var order: Array = range(abilities.size())
	order.shuffle()
	for index: int in order:
		var ability: AbilityData = abilities[index]
		if not combatant.cooldowns.is_ready(ability.id):
			continue
		if _try_ability(index, ability):
			return


func _try_ability(index: int, ability: AbilityData) -> bool:
	var distance := combatant.global_position.distance_to(opponent.global_position)
	match ability.targeting:
		AbilityData.Targeting.GROUND:
			if distance > ability.cast_range:
				return false
			return combatant.abilities.use_ability_at(index, opponent.global_position)
		AbilityData.Targeting.SELF:
			if ability.area_radius > 0.0:
				# Area propia: solo si el rival esta dentro.
				if distance > ability.area_radius * 0.9:
					return false
			elif combatant.health.current_health > combatant.health.max_health * 0.6:
				# Defensiva o de huida: la guarda para cuando va perdiendo.
				return false
			return combatant.abilities.use_ability(index)
		_:
			if distance > ability.cast_range:
				return false
			# Proyectiles y cargas: solo con el camino despejado.
			if not combatant.abilities.has_clear_line_to(index, opponent):
				return false
			return combatant.abilities.use_ability(index)


## Copia los parametros de IA de la clase del combatiente.
func configure_from_class(data: ClassData) -> void:
	if data == null:
		return
	preferred_distance = data.ai_preferred_distance
	distance_tolerance = clampf(data.ai_preferred_distance * 0.25, 15.0, 70.0)
	aggression = data.ai_aggression
