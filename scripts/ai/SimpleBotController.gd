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

@export var combatant: Combatant
@export var opponent: Combatant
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
	combatant.movement.command_move_direction(_direction)


func _can_act() -> bool:
	return combatant != null and is_instance_valid(combatant) and combatant.is_alive() \
			and opponent != null and is_instance_valid(opponent) and opponent.is_alive()


func _decide() -> void:
	var to_opponent := opponent.global_position - combatant.global_position
	var distance := to_opponent.length()
	var toward := to_opponent / distance if distance > 0.01 else Vector2.RIGHT
	var radial := 0.0
	if distance > preferred_distance + distance_tolerance:
		radial = 1.0
	elif distance < preferred_distance - distance_tolerance:
		radial = -1.0
	var strafe := toward.orthogonal() * _strafe_sign * 0.7
	_direction = (toward * radial + strafe).limit_length(1.0)
	_try_abilities()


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
			return combatant.abilities.use_ability(index)


## Copia los parametros de IA de la clase del combatiente.
func configure_from_class(data: ClassData) -> void:
	if data == null:
		return
	preferred_distance = data.ai_preferred_distance
	distance_tolerance = clampf(data.ai_preferred_distance * 0.25, 15.0, 70.0)
	aggression = data.ai_aggression
