class_name ClassData
extends Resource
## Datos de una clase jugable o de un tipo de enemigo PvE.

@export var id: StringName
@export var display_name: String
@export var role: String
@export_multiline var description: String
@export var difficulty: int = 1
@export var max_health: int = 100
@export var move_speed: float = 260.0
@export var body_color: Color = Color(0.36, 0.58, 0.96)
@export var base_abilities: Array[AbilityData] = []
## Talentos de la clase. Cada nivel de talento (tier) ofrece dos opciones.
@export var talents: Array[TalentData] = []

@export_group("Raza y arquetipo")
## Raza del personaje (human, undead...). La misma clase cambia de kit
## segun la raza: un Picaro No-muerto no usa las habilidades de uno Humano.
## Ver docs/RAZAS_Y_CLASES.md. Vacio = clase sin variante de raza.
@export var race: StringName
@export var race_name: String
## Clase base comun a todas sus razas (rogue, hunter...).
@export var archetype: StringName
@export var archetype_name: String

@export_group("IA")
## Distancia que intenta mantener el bot con esta clase.
@export var ai_preferred_distance: float = 300.0
## Probabilidad de intentar una habilidad en cada decision del bot.
@export_range(0.0, 1.0) var ai_aggression: float = 0.45
## Experiencia que da derrotar a este combatiente en PvE.
@export var xp_reward: int = 0

@export_group("Visual")
## Animaciones del personaje: idle, run, attack, hurt, death y las de
## lanzamiento que nombre cada AbilityData.cast_animation. Vacio = usa el
## placeholder de poligonos.
@export var sprite_frames: SpriteFrames
