class_name StatusEffectComponent
extends Node
## Efectos activos; reaplicar el mismo id refresca su duracion.

var _effects: Dictionary[StringName, Dictionary] = {}


func apply(effect: StatusEffectData) -> void:
	if effect == null:
		return
	_effects[effect.id] = {"data": effect, "remaining": effect.duration, "tick": effect.tick_interval}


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
			state.tick += maxf(state.data.tick_interval, 0.01)
		if state.remaining <= 0.0:
			_effects.erase(effect_id)


func _apply_tick(amount: int) -> void:
	if amount > 0 and get_parent() is Combatant:
		(get_parent() as Combatant).take_damage(amount)
