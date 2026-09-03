extends Node2D
## Controlador de la arena de prueba.
##
## Orquesta una partida: conecta los combatientes con su retroalimentacion
## visual, vigila la condicion de victoria y reporta el resultado al
## GameState antes de devolver al jugador al lobby.

## Espera antes de volver al lobby, para que el jugador lea el resultado.
const RESULT_DELAY_SECONDS: float = 1.6

@onready var _player: Combatant = %Player
@onready var _enemy: Combatant = %Dummy
@onready var _move_marker: Node2D = %MoveMarker
@onready var _status_label: Label = %StatusLabel
@onready var _back_button: Button = %BackButton

var _match_over: bool = false
var _leaving: bool = false


func _ready() -> void:
	_back_button.pressed.connect(_on_back_pressed)
	_player.movement.destination_set.connect(_move_marker.show_at)
	_player.died.connect(_on_combatant_died)
	_enemy.died.connect(_on_combatant_died)
	_status_label.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()
		return

	# TEMPORAL: todavia no existe el sistema de habilidades, asi que F1
	# aplica dano al muneco para poder probar vida, muerte y fin de partida.
	# Se elimina en cuanto la primera habilidad este implementada.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		_enemy.take_damage(25)
		get_viewport().set_input_as_handled()


func _on_combatant_died(combatant: Combatant) -> void:
	if _match_over:
		return
	_match_over = true

	var victory := combatant.team == Combatant.Team.ENEMY
	_status_label.text = "VICTORIA" if victory else "DERROTA"
	GameState.report_match_result(
		GameState.MatchResult.VICTORY if victory else GameState.MatchResult.DEFEAT
	)

	get_tree().create_timer(RESULT_DELAY_SECONDS).timeout.connect(_on_back_pressed)


func _on_back_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	SceneRouter.goto(&"lobby")
