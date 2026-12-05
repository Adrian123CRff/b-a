class_name AbilityRunner
extends Node
## Valida y resuelve habilidades configuradas en AbilityData.

signal ability_used(ability: AbilityData)
signal ability_failed(ability: AbilityData, reason: String)
signal ground_aim_requested(index: int)

var _abilities: Array[AbilityData] = []
var _owner: Combatant


func _ready() -> void:
	_owner = get_parent() as Combatant


func set_abilities(values: Array[AbilityData]) -> void:
	_abilities = values.duplicate()


func get_abilities() -> Array[AbilityData]:
	return _abilities


func use_ability(index: int, ground_point: Vector2 = Vector2.ZERO) -> bool:
	if index < 0 or index >= _abilities.size():
		return false
	var ability := _abilities[index]
	var reason := ""
	if not _owner.is_alive():
		reason = "combatiente muerto"
	elif not _owner.cooldowns.is_ready(ability.id):
		reason = "en cooldown"
	elif ability.targeting == AbilityData.Targeting.TARGET:
		var target := _owner.current_target
		if not _owner.is_enemy(target) or not target.is_alive():
			reason = "sin objetivo valido"
		elif _owner.global_position.distance_to(target.global_position) > ability.cast_range:
			reason = "fuera de rango"
	elif ability.targeting == AbilityData.Targeting.GROUND:
		if ground_point == Vector2.ZERO:
			request_ground_aim(index)
			return false
		if _owner.global_position.distance_to(ground_point) > ability.cast_range:
			reason = "fuera de rango"
	if not reason.is_empty():
		ability_failed.emit(ability, reason)
		return false

	_owner.cooldowns.start(ability.id, ability.cooldown)
	if ability.projectile_speed > 0.0 and ability.targeting == AbilityData.Targeting.TARGET:
		_spawn_projectile(ability, _owner.current_target)
	else:
		_resolve(ability, ground_point)
	ability_used.emit(ability)
	return true


func request_ground_aim(index: int) -> void:
	if index >= 0 and index < _abilities.size() and _abilities[index].targeting == AbilityData.Targeting.GROUND:
		ground_aim_requested.emit(index)


func _spawn_projectile(ability: AbilityData, target: Combatant) -> void:
	var projectile := AbilityProjectile.new()
	projectile.source = _owner
	projectile.target = target
	projectile.ability = ability
	get_tree().current_scene.add_child(projectile)
	projectile.global_position = _owner.global_position + Vector2(0, -28)


func _resolve(ability: AbilityData, ground_point: Vector2) -> void:
	if ability.targeting == AbilityData.Targeting.TARGET:
		var target := _owner.current_target
		if ability.status_effect != null:
			target.effects.apply(ability.status_effect)
		if ability.damage > 0:
			target.take_damage(ability.damage)
	elif ability.targeting == AbilityData.Targeting.GROUND:
		var telegraph := GroundTelegraph.new()
		telegraph.radius = ability.area_radius
		telegraph.color = ability.vfx_color
		get_tree().current_scene.add_child(telegraph)
		telegraph.global_position = ground_point
		await get_tree().create_timer(ability.impact_delay).timeout
		for node in get_tree().get_nodes_in_group("combatants"):
			if node is Combatant and _owner.is_enemy(node) and node.is_alive() and node.global_position.distance_to(ground_point) <= ability.area_radius:
				if ability.status_effect != null:
					node.effects.apply(ability.status_effect)
				if ability.damage > 0:
					node.take_damage(ability.damage)
		if is_instance_valid(telegraph):
			telegraph.queue_free()
