extends Node2D
## Controlador de la arena de prueba.
##
## Orquesta una partida: aplica la clase elegida al jugador, conecta los
## combatientes con su retroalimentacion visual (numeros de dano) y con
## el HUD, vigila la condicion de victoria y reporta el resultado al
## GameState. La interfaz (vida, pausa, resultados, sonido) vive en
## MatchHud; aqui solo hay reglas de partida.

## Camara lenta breve al morir alguien, antes de los resultados.
const FINISH_SLOWMO_SCALE: float = 0.35
const RESULT_DELAY_SECONDS: float = 1.1
const PLAYER_DAMAGE_COLOR: Color = Color(1.0, 0.45, 0.45)
const ENEMY_DAMAGE_COLOR: Color = Color(1.0, 0.9, 0.45)

@onready var _player: Combatant = %Player
@onready var _enemy: Combatant = %Bot
@onready var _effects_layer: Node2D = %Effects
@onready var _hud: MatchHud = %HUD

var _match_over: bool = false
var _leaving: bool = false


## Antes de que los hijos ejecuten _ready: asi el jugador nace ya con la
## clase elegida en el selector de personaje.
func _enter_tree() -> void:
	var selected := GameState.get_selected_class()
	var player := get_node_or_null(^"Player") as Combatant
	if selected != null and player != null:
		player.class_data = selected


func _ready() -> void:
	_hud.bind_match(_player, _enemy)
	_hud.rematch_requested.connect(_leave.bind(&"arena_test"))
	_hud.change_character_requested.connect(_leave.bind(&"character_select"))
	_hud.quit_requested.connect(_leave.bind(&"lobby"))
	for combatant: Combatant in [_player, _enemy]:
		combatant.died.connect(_on_combatant_died)
		combatant.damaged.connect(_on_combatant_damaged.bind(combatant))
	_hud.start_countdown()


func _on_combatant_damaged(amount: int, combatant: Combatant) -> void:
	var color := PLAYER_DAMAGE_COLOR if combatant == _player else ENEMY_DAMAGE_COLOR
	var jitter := Vector2(randf_range(-14.0, 14.0), 0.0)
	DamageNumber.spawn(_effects_layer, combatant.get_aim_point() + Vector2(0, -56) + jitter, amount, color)


func _on_combatant_died(combatant: Combatant) -> void:
	if _match_over:
		return
	_match_over = true

	var victory := combatant.team == Combatant.Team.ENEMY
	GameState.report_match_result(
		GameState.MatchResult.VICTORY if victory else GameState.MatchResult.DEFEAT
	)
	Engine.time_scale = FINISH_SLOWMO_SCALE
	get_tree().create_timer(RESULT_DELAY_SECONDS, true, false, true).timeout.connect(
		_hud.show_results.bind(victory))


func _leave(route: StringName) -> void:
	if _leaving:
		return
	_leaving = true
	SceneRouter.goto(route)
