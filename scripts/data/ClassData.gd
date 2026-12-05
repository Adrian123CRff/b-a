class_name ClassData
extends Resource
## Datos de una clase jugable.

@export var id: StringName
@export var display_name: String
@export var role: String
@export var difficulty: int = 1
@export var max_health: int = 100
@export var move_speed: float = 260.0
@export var body_color: Color = Color(0.36, 0.58, 0.96)
@export var base_abilities: Array[AbilityData] = []
