class_name CooldownComponent
extends Node
## Temporizadores de cooldown indexados por id de habilidad.

signal cooldown_started(ability_id: StringName, duration: float)
signal cooldown_finished(ability_id: StringName)

var _remaining: Dictionary[StringName, float] = {}


func _process(delta: float) -> void:
	for ability_id in _remaining.keys():
		_remaining[ability_id] = maxf(_remaining[ability_id] - delta, 0.0)
		if _remaining[ability_id] <= 0.0:
			_remaining.erase(ability_id)
			cooldown_finished.emit(ability_id)


func start(ability_id: StringName, duration: float) -> void:
	if duration <= 0.0:
		return
	_remaining[ability_id] = duration
	cooldown_started.emit(ability_id, duration)


func reset() -> void:
	_remaining.clear()


func is_ready(ability_id: StringName) -> bool:
	return get_remaining(ability_id) <= 0.0


func get_remaining(ability_id: StringName) -> float:
	return _remaining.get(ability_id, 0.0)


func get_fraction(ability_id: StringName, duration: float) -> float:
	if duration <= 0.0:
		return 0.0
	return get_remaining(ability_id) / duration
