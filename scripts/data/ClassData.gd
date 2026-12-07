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

@export_group("Visual")
## Animaciones del personaje: idle, run, attack, hurt, death y las de
## lanzamiento que nombre cada AbilityData.cast_animation. Vacio = usa el
## placeholder de poligonos.
@export var sprite_frames: SpriteFrames
