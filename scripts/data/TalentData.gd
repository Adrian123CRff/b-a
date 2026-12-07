class_name TalentData
extends Resource
## Un talento: modifica una habilidad concreta o al personaje entero.
##
## Los talentos no suben estadisticas "por nivel": cambian como juega la
## clase. Cada tier se desbloquea en required_level y ofrece dos opciones
## excluyentes; el jugador elige una.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export_range(1, 3) var tier: int = 1
@export var required_level: int = 2

@export_group("Habilidad")
## Id de la habilidad afectada. Vacio = el talento afecta al personaje.
@export var target_ability_id: StringName
@export var damage_multiplier: float = 1.0
@export var cooldown_multiplier: float = 1.0
@export var range_bonus: float = 0.0
@export var area_radius_bonus: float = 0.0

@export_group("Personaje")
@export var bonus_max_health: int = 0
@export var move_speed_multiplier: float = 1.0
