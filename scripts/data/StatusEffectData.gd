class_name StatusEffectData
extends Resource
## Datos balanceables de un efecto de estado.

@export var id: StringName
@export var display_name: String
@export var duration: float = 1.0
@export var damage_per_tick: int = 0
@export var tick_interval: float = 1.0
@export var damage_taken_multiplier: float = 1.0
@export var move_speed_multiplier: float = 1.0
## Curacion por tick al portador (curacion en el tiempo).
@export var heal_per_tick: int = 0
## Escudo: absorbe este dano antes de tocar la vida. Se rompe al agotarse
## (y el efecto termina) o al acabar la duracion.
@export var shield_amount: int = 0
## Multiplica el dano que INFLIGE el portador (1.2 = +20%; 0.8 = debilitado).
@export var damage_dealt_multiplier: float = 1.0
@export var vfx_color: Color = Color(0.55, 0.3, 0.9)
## Sello animado a los pies del afectado mientras dure (animacion "default").
@export var overlay_frames: SpriteFrames
## Verdadero = el sello va centrado en el cuerpo y por encima del sprite
## (auras, escudos); falso = a los pies y por debajo (marcas de suelo).
@export var overlay_on_body: bool = false
