class_name StatusEffectComponent
extends Node
## Efectos activos; reaplicar el mismo id refresca su duracion.

var _effects: Dictionary[StringName, Dictionary] = {}


func apply(effect: StatusEffectData) -> void:
	if effect == null:
		return
	_effects[effect.id] = {"data": effect, "remaining": effect.duration, "tick": effect.tick_interval,
			"shield": effect.shield_amount}


func clear_all() -> void:
	_effects.clear()


func has_effect(effect_id: StringName) -> bool:
	return _effects.has(effect_id)


func get_active_count() -> int:
	return _effects.size()


## Datos de los efectos activos; lo usa la capa visual para dibujar sellos.
func get_active_effects() -> Array[StatusEffectData]:
	var result: Array[StatusEffectData] = []
	for state in _effects.values():
		result.append(state.data)
	return result


## Multiplicador del dano que inflige el portador (buffs y debuffs).
func get_damage_dealt_multiplier() -> float:
	var result := 1.0
	for state in _effects.values():
		result *= state.data.damage_dealt_multiplier
	return result


## Escudo total que queda entre todos los efectos activos.
func get_shield() -> int:
	var total := 0
	for state in _effects.values():
		total += int(state.shield)
	return total


## Consume escudos contra `amount` de dano y devuelve el dano que pasa.
## Un escudo agotado termina su efecto.
func absorb(amount: int) -> int:
	var left := amount
	for effect_id in _effects.keys():
		if left <= 0:
			break
		var state: Dictionary = _effects[effect_id]
		if int(state.shield) <= 0:
			continue
		var used := mini(int(state.shield), left)
		state.shield = int(state.shield) - used
		left -= used
		if int(state.shield) <= 0:
			_effects.erase(effect_id)
	return left


## Los multiplicadores de varios efectos se multiplican entre si, asi un
## escudo (0.5) y una marca (1.25) a la vez dan 0.625.
func get_damage_taken_multiplier() -> float:
	var result := 1.0
	for state in _effects.values():
		result *= state.data.damage_taken_multiplier
	return result


func get_move_speed_multiplier() -> float:
	var result := 1.0
	for state in _effects.values():
		result *= state.data.move_speed_multiplier
	return result


func _process(delta: float) -> void:
	for effect_id in _effects.keys():
		var state: Dictionary = _effects[effect_id]
		state.remaining -= delta
		state.tick -= delta
		if state.tick <= 0.0:
			_apply_tick(state.data.damage_per_tick)
			_apply_heal_tick(state.data.heal_per_tick)
			state.tick += maxf(state.data.tick_interval, 0.01)
		if state.remaining <= 0.0:
			_effects.erase(effect_id)


func _apply_tick(amount: int) -> void:
	if amount > 0 and get_parent() is Combatant:
		(get_parent() as Combatant).take_damage(amount)


func _apply_heal_tick(amount: int) -> void:
	if amount > 0 and get_parent() is Combatant:
		var owner_combatant := get_parent() as Combatant
		if owner_combatant.is_alive():
			owner_combatant.health.heal(amount)
