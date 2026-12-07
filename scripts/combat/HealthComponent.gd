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


## Fija la vida maxima y rellena la vida actual.
## Lo usa Combatant al aplicar su ClassData: en Godot los hijos ejecutan
## _ready antes que el padre, asi que cambiar solo max_health despues
## dejaria current_health con el valor por defecto.
func setup(new_max_health: int) -> void:
	max_health = maxi(new_max_health, 1)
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
