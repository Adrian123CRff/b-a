class_name Combatant
extends CharacterBody2D
## Participante de una partida: jugador, bot o enemigo PvE.
##
## No contiene logica de vida ni de movimiento; los delega en sus
## componentes hijos. Su trabajo es unir esas piezas, exponer una API
## comun al resto del juego y resolver la muerte.

signal died(combatant: Combatant)

enum Team { PLAYER, ENEMY }

@export var team: Team = Team.PLAYER
@export var display_name: String = "Combatiente"
@export var body_color: Color = Color(0.36, 0.58, 0.96)

@onready var health: HealthComponent = $HealthComponent
@onready var movement: TapMovementController = $TapMovementController
@onready var _body_shape: Polygon2D = %Body
@onready var _facing_indicator: Polygon2D = %FacingIndicator
@onready var _health_bar: ProgressBar = %HealthBar

## Direccion a la que mira. Se conserva al detenerse para que el
## personaje no vuelva a una orientacion neutra al soltar la orden.
var _facing: Vector2 = Vector2.DOWN


func _ready() -> void:
	_body_shape.color = body_color
	_facing_indicator.color = body_color.lightened(0.35)
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	_on_health_changed(health.current_health, health.max_health)


func _process(_delta: float) -> void:
	if velocity.length_squared() > 1.0:
		_facing = velocity.normalized()
	_facing_indicator.position = Vector2(0, -30) + _facing * 30.0
	_facing_indicator.rotation = _facing.angle() + PI * 0.5


func is_alive() -> bool:
	return health.is_alive()


func take_damage(amount: int) -> void:
	health.take_damage(amount)


func _on_health_changed(current: int, maximum: int) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current


func _on_died() -> void:
	movement.stop()
	set_physics_process(false)
	_facing_indicator.hide()
	modulate = Color(0.4, 0.4, 0.45, 0.55)
	died.emit(self)
