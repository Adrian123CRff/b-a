class_name HealthComponent
extends Node
## Vida de un combatiente.
##
## Componente independiente para que cualquier entidad danable (jugador,
## bot, enemigo PvE, objeto destruible) reutilice la misma logica sin
## heredar de una clase base comun.

signal health_changed(current: int, maximum: int)
signal died

@export var max_health: int = 100

var current_health: int


func _ready() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)


func is_alive() -> bool:
	return current_health > 0


func take_damage(amount: int) -> void:
	if amount <= 0 or not is_alive():
		return
	current_health = maxi(current_health - amount, 0)
	health_changed.emit(current_health, max_health)
	if current_health == 0:
		died.emit()


func heal(amount: int) -> void:
	if amount <= 0 or not is_alive():
		return
	current_health = mini(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)
