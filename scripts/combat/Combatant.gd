class_name Combatant
extends CharacterBody2D
## Participante de una partida: jugador, bot o enemigo PvE.
##
## No contiene logica de vida ni de movimiento; los delega en sus
## componentes hijos. Su trabajo es unir esas piezas, exponer una API
## comun al resto del juego y resolver la muerte.

signal died(combatant: Combatant)
signal target_changed(target: Combatant)
## Dano final recibido, ya multiplicado por los efectos de estado.
signal damaged(amount: int)

enum Team { PLAYER, ENEMY }

## Centro del cuerpo respecto a los pies (origen del nodo). Se usa como
## punto de impacto de proyectiles y de numeros de dano.
const BODY_CENTER_OFFSET: Vector2 = Vector2(0, -32)
const HIT_FLASH_SECONDS: float = 0.15
const ALLY_BAR_COLOR: Color = Color(0.35, 0.85, 0.45)
const ENEMY_BAR_COLOR: Color = Color(0.92, 0.35, 0.38)

@export var team: Team = Team.PLAYER
## Vacio = usa el nombre de la clase.
@export var display_name: String = ""
@export var body_color: Color = Color(0.36, 0.58, 0.96)
@export var class_data: ClassData
## Falso = conserva body_color aunque la clase defina otro color, para
## distinguir a dos combatientes de la misma clase (jugador vs bot).
@export var use_class_color: bool = true

var current_target: Combatant
## Del origen (pies) al centro del cuerpo. CharacterVisual lo sube con
## el arte 64x80 del GDD, que es mas alto.
var aim_offset: Vector2 = BODY_CENTER_OFFSET

## Direccion a la que mira. Se conserva al detenerse para que el
## personaje no vuelva a una orientacion neutra al soltar la orden.
var _facing: Vector2 = Vector2.DOWN
var _marked: bool = false
var _flash_tween: Tween

@onready var health: HealthComponent = $HealthComponent
@onready var movement: MovementController = $MovementController
@onready var cooldowns: CooldownComponent = $CooldownComponent
@onready var effects: StatusEffectComponent = $StatusEffectComponent
@onready var abilities: AbilityRunner = $AbilityRunner
@onready var _body_shape: Polygon2D = %Body
@onready var _facing_indicator: Polygon2D = %FacingIndicator
@onready var _health_bar: ProgressBar = %HealthBar


func _ready() -> void:
	add_to_group("combatants")
	if team == Team.PLAYER:
		add_to_group("player")
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	if class_data != null:
		setup_class(class_data)
	else:
		_apply_visuals()
		_on_health_changed(health.current_health, health.max_health)


## Aplica una clase (o un loadout construido con LoadoutBuilder).
## Se puede llamar despues de _ready: la arena lo usa para el jugador.
## Rellena la vida y reinicia cooldowns.
func setup_class(data: ClassData) -> void:
	class_data = data
	if display_name.is_empty():
		display_name = data.display_name
	if use_class_color:
		body_color = data.body_color
	movement.speed = data.move_speed
	health.setup(data.max_health)
	cooldowns.reset()
	abilities.set_abilities(data.base_abilities)
	_apply_visuals()


func _process(_delta: float) -> void:
	if velocity.length_squared() > 1.0:
		_facing = velocity.normalized()
	_facing_indicator.position = Vector2(0, -30) + _facing * 30.0
	_facing_indicator.rotation = _facing.angle() + PI * 0.5


func _draw() -> void:
	if not _marked:
		return
	# Anillo eliptico bajo los pies: marca el objetivo actual del jugador.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.3, 0.95), 4.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func is_alive() -> bool:
	return health.is_alive()


func is_enemy(other: Combatant) -> bool:
	return other != null and is_instance_valid(other) and other != self and other.team != team


func get_aim_point() -> Vector2:
	return global_position + aim_offset


func set_target(target: Combatant) -> void:
	var new_target: Combatant = target if is_enemy(target) and target.is_alive() else null
	if new_target == current_target:
		return
	if team == Team.PLAYER and is_instance_valid(current_target):
		current_target.set_marked(false)
	current_target = new_target
	if team == Team.PLAYER and current_target != null:
		current_target.set_marked(true)
	target_changed.emit(current_target)


## Muestra u oculta el anillo de objetivo. Solo lo usa el jugador local.
func set_marked(value: bool) -> void:
	_marked = value and is_alive()
	queue_redraw()


func face_towards(world_point: Vector2) -> void:
	var direction := world_point - global_position
	if direction.length_squared() > 1.0:
		_facing = direction.normalized()


## Dano de una habilidad de este combatiente tras sus buffs/debuffs.
func outgoing_damage(base: int) -> int:
	if base <= 0:
		return 0
	return maxi(1, roundi(base * effects.get_damage_dealt_multiplier()))


func take_damage(amount: int) -> void:
	if amount <= 0 or not is_alive():
		return
	var final_amount := roundi(amount * effects.get_damage_taken_multiplier())
	final_amount = effects.absorb(final_amount)
	if final_amount <= 0:
		# Todo lo paro un escudo: destello sin perder vida ni numero de dano.
		_play_hit_flash()
		return
	health.take_damage(final_amount)
	damaged.emit(final_amount)
	_play_hit_flash()


func _apply_visuals() -> void:
	if display_name.is_empty():
		display_name = "Combatiente"
	_body_shape.color = body_color
	_facing_indicator.color = body_color.lightened(0.35)
	var fill := StyleBoxFlat.new()
	fill.bg_color = ALLY_BAR_COLOR if team == Team.PLAYER else ENEMY_BAR_COLOR
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0, 0, 0, 0.55)
	_health_bar.add_theme_stylebox_override("fill", fill)
	_health_bar.add_theme_stylebox_override("background", background)


func _play_hit_flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_body_shape.color = Color.WHITE
	_flash_tween = create_tween()
	_flash_tween.tween_property(_body_shape, "color", body_color, HIT_FLASH_SECONDS)


func _on_health_changed(current: int, maximum: int) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current


func _on_died() -> void:
	movement.stop()
	effects.clear_all()
	set_marked(false)
	# Los caidos no bloquean el paso. Diferido: puede ocurrir en plena fisica.
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)
	_facing_indicator.hide()
	modulate = Color(0.4, 0.4, 0.45, 0.55)
	died.emit(self)
