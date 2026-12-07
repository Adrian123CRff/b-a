class_name AbilityRunner
extends Node
## Valida y resuelve las habilidades configuradas en AbilityData.
##
## Es el unico lugar que sabe como se resuelve una habilidad. El jugador
## (InputRouter) y el bot usan exactamente la misma API:
## - use_ability(index): apuntado automatico al enemigo mas cercano en rango.
## - use_ability_at(index, point): apuntado manual hacia un punto del mundo.
## Si la habilidad falla, emite ability_failed con el motivo y NO consume
## el cooldown.

signal ability_used(ability: AbilityData)
signal ability_failed(ability: AbilityData, reason: String)
## La lista de habilidades cambio (al aplicar otra clase o un loadout).
signal abilities_changed

## Distancia a la que se detiene una carga antes del objetivo.
const DASH_STOP_DISTANCE: float = 52.0

## Angulo maximo entre la direccion apuntada a mano y un enemigo para que
## una habilidad TARGET lo elija. Es la ayuda de apuntado tactil.
const MANUAL_AIM_ASSIST_DEGREES: float = 35.0

var _abilities: Array[AbilityData] = []
var _owner: Combatant


func _ready() -> void:
	_owner = get_parent() as Combatant


func set_abilities(values: Array[AbilityData]) -> void:
	_abilities = values.duplicate()
	abilities_changed.emit()


func get_abilities() -> Array[AbilityData]:
	return _abilities


func get_ability(index: int) -> AbilityData:
	if index < 0 or index >= _abilities.size():
		return null
	return _abilities[index]


func use_ability(index: int) -> bool:
	return _try_cast(index, false, Vector2.ZERO)


func use_ability_at(index: int, world_point: Vector2) -> bool:
	return _try_cast(index, true, world_point)


func _try_cast(index: int, manual: bool, world_point: Vector2) -> bool:
	var ability := get_ability(index)
	if ability == null:
		return false
	if not _owner.is_alive():
		return _fail(ability, "combatiente muerto")
	if not _owner.cooldowns.is_ready(ability.id):
		return _fail(ability, "en cooldown")
	if _owner.movement.is_dashing():
		return _fail(ability, "en plena carga")

	match ability.targeting:
		AbilityData.Targeting.TARGET:
			var target := _pick_target(ability, manual, world_point)
			if target == null:
				return _fail(ability, "sin objetivo en rango")
			_owner.set_target(target)
			_owner.face_towards(target.global_position)
			_commit(ability)
			if ability.dash_to_target:
				_owner.movement.dash_finished.connect(
						_on_dash_finished.bind(ability, target), CONNECT_ONE_SHOT)
				_owner.movement.dash_to(target, ability.dash_speed, DASH_STOP_DISTANCE)
			elif ability.projectile_speed > 0.0:
				_spawn_projectile(ability, target)
			else:
				_apply_to_enemy(ability, target)
		AbilityData.Targeting.GROUND:
			var ground_point := Vector2.ZERO
			if manual:
				ground_point = _clamp_to_range(world_point, ability.cast_range)
			else:
				var target := _nearest_enemy(ability.cast_range + ability.area_radius)
				if target == null:
					return _fail(ability, "sin objetivo en rango")
				ground_point = _clamp_to_range(target.global_position, ability.cast_range)
			_owner.face_towards(ground_point)
			_commit(ability)
			_spawn_ground_aoe(ability, ground_point)
		AbilityData.Targeting.SELF:
			_commit(ability)
			if ability.area_radius > 0.0:
				# Area centrada en el lanzador: el efecto va a los enemigos.
				_spawn_ground_aoe(ability, _owner.global_position)
			else:
				if ability.status_effect != null:
					_owner.effects.apply(ability.status_effect)
			if ability.heal > 0:
				_owner.health.heal(ability.heal)
	return true


func _commit(ability: AbilityData) -> void:
	_owner.cooldowns.start(ability.id, ability.cooldown)
	ability_used.emit(ability)


func _fail(ability: AbilityData, reason: String) -> bool:
	ability_failed.emit(ability, reason)
	return false


func _on_dash_finished(reached: bool, ability: AbilityData, target: Combatant) -> void:
	if not reached or not is_instance_valid(target) or not target.is_alive() or not _owner.is_alive():
		return
	_apply_to_enemy(ability, target)


func _pick_target(ability: AbilityData, manual: bool, world_point: Vector2) -> Combatant:
	var origin := _owner.global_position
	if manual:
		var aim_direction := world_point - origin
		if aim_direction.length_squared() < 1.0:
			return null
		var best: Combatant = null
		var best_angle := deg_to_rad(MANUAL_AIM_ASSIST_DEGREES)
		for enemy in _living_enemies():
			var to_enemy := enemy.global_position - origin
			if to_enemy.length() > ability.cast_range:
				continue
			var angle := absf(aim_direction.angle_to(to_enemy))
			if angle <= best_angle:
				best = enemy
				best_angle = angle
		return best
	# Automatico: conserva el objetivo actual si sigue en rango, para que
	# el jugador no cambie de objetivo sin querer en peleas de varios.
	var current := _owner.current_target
	if current != null and is_instance_valid(current) and current.is_alive() \
			and origin.distance_to(current.global_position) <= ability.cast_range:
		return current
	return _nearest_enemy(ability.cast_range)


func _nearest_enemy(max_distance: float) -> Combatant:
	var origin := _owner.global_position
	var best: Combatant = null
	var best_distance := max_distance
	for enemy in _living_enemies():
		var distance := origin.distance_to(enemy.global_position)
		if distance <= best_distance:
			best = enemy
			best_distance = distance
	return best


func _living_enemies() -> Array[Combatant]:
	var result: Array[Combatant] = []
	for node in get_tree().get_nodes_in_group("combatants"):
		var combatant := node as Combatant
		if combatant != null and _owner.is_enemy(combatant) and combatant.is_alive():
			result.append(combatant)
	return result


func _clamp_to_range(world_point: Vector2, max_distance: float) -> Vector2:
	var origin := _owner.global_position
	return origin + (world_point - origin).limit_length(max_distance)


func _apply_to_enemy(ability: AbilityData, target: Combatant) -> void:
	if ability.status_effect != null:
		target.effects.apply(ability.status_effect)
	if ability.damage > 0:
		target.take_damage(ability.damage)


func _spawn_projectile(ability: AbilityData, target: Combatant) -> void:
	var projectile := AbilityProjectile.new()
	projectile.source = _owner
	projectile.target = target
	projectile.ability = ability
	_owner.get_parent().add_child(projectile)
	projectile.global_position = _owner.get_aim_point()


func _spawn_ground_aoe(ability: AbilityData, ground_point: Vector2) -> void:
	var aoe := GroundAoe.new()
	aoe.source = _owner
	aoe.ability = ability
	_owner.get_parent().add_child(aoe)
	aoe.global_position = ground_point
