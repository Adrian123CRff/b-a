class_name AbilityData
extends Resource
## Datos balanceables de una habilidad.

enum Targeting { SELF, TARGET, GROUND }

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var hotkey_label: String = "Q"
@export var targeting: Targeting = Targeting.TARGET
@export var cast_range: float = 420.0
@export var cooldown: float = 1.0
@export var resource_cost: float = 0.0
@export var damage: int = 0
@export var heal: int = 0
@export var area_radius: float = 0.0
@export var impact_delay: float = 0.0
@export var projectile_speed: float = 0.0
@export var status_effect: StatusEffectData
@export var unlock_level: int = 1
@export var vfx_color: Color = Color(0.55, 0.3, 0.9)

@export_group("Visual")
## Animacion del lanzador al usarla. Si la clase no la tiene, usa "attack".
@export var cast_animation: StringName = &"attack"
## Sprite del proyectil (animacion "default", mirando a +X).
@export var projectile_frames: SpriteFrames
## Efecto de un solo uso al impactar o detonar.
@export var impact_frames: SpriteFrames
## Circulo animado bajo el telegrafo de las habilidades GROUND.
@export var telegraph_frames: SpriteFrames
