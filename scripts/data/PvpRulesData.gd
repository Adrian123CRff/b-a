class_name PvpRulesData
extends Resource
## Topes de las bonificaciones de gear en PvP.
##
## El gear PvP mejora al personaje, pero solo hasta estos limites: asi un
## jugador con mas horas no gana solo por tener mejor equipo.

@export var max_bonus_health: int = 30
@export var max_damage_multiplier: float = 1.10
@export var min_cooldown_multiplier: float = 0.92
@export var max_move_speed_multiplier: float = 1.06
