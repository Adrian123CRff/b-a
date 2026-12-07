extends Node2D
## Controlador de la arena de prueba.
##
## Orquesta una partida: conecta los combatientes con su retroalimentacion
## visual (barras de vida, numeros de dano, avisos), vigila la condicion
## de victoria y reporta el resultado al GameState antes de devolver al
## jugador al lobby.

## Espera antes de volver al lobby, para que el jugador lea el resultado.
const RESULT_DELAY_SECONDS: float = 2.0
const TOAST_SECONDS: float = 1.2
const PLAYER_DAMAGE_COLOR: Color = Color(1.0, 0.45, 0.45)
const ENEMY_DAMAGE_COLOR: Color = Color(1.0, 0.9, 0.45)

@onready var _map: ArenaMap = %Map
@onready var _camera: ArenaCamera = %Camera
@onready var _player: Combatant = %Player
@onready var _enemy: Combatant = %Bot
@onready var _effects_layer: Node2D = %Effects
@onready var _safe_area: Control = %SafeArea
@onready var _status_label: Label = %StatusLabel
@onready var _toast_label: Label = %ToastLabel
@onready var _back_button: Button = %BackButton
@onready var _player_name: Label = %PlayerName
@onready var _player_health: ProgressBar = %PlayerHealth
@onready var _enemy_name: Label = %EnemyName
@onready var _enemy_health: ProgressBar = %EnemyHealth

var _match_over: bool = false
var _leaving: bool = false
var _toast_tween: Tween


func _ready() -> void:
	_back_button.pressed.connect(_on_back_pressed)
	_status_label.text = ""
	_toast_label.text = ""
	_place_at_spawns()

	_bind_health_bar(_player, _player_name, _player_health)
	_bind_health_bar(_enemy, _enemy_name, _enemy_health)
	for combatant: Combatant in [_player, _enemy]:
		combatant.died.connect(_on_combatant_died)
		combatant.damaged.connect(_on_combatant_damaged.bind(combatant))
	_player.abilities.ability_failed.connect(_on_player_ability_failed)

	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()


## Coloca a cada combatiente en el punto de aparicion de su equipo segun
## el mapa cargado y encuadra la camara sin animacion.
func _place_at_spawns() -> void:
	var spawn_index := {}
	for combatant: Combatant in [_player, _enemy]:
		var index: int = spawn_index.get(combatant.team, 0)
		combatant.global_position = _map.get_spawn_position(combatant.team, index)
		combatant.face_towards(_map.get_world_rect().get_center())
		spawn_index[combatant.team] = index + 1
	_camera.refresh_bounds()
	_camera.snap_to_target()


func _bind_health_bar(combatant: Combatant, name_label: Label, bar: ProgressBar) -> void:
	name_label.text = combatant.display_name
	var update := func(current: int, maximum: int) -> void:
		bar.max_value = maximum
		bar.value = current
	combatant.health.health_changed.connect(update)
	update.call(combatant.health.current_health, combatant.health.max_health)


## En movil, aparta la HUD del notch y de las esquinas redondeadas.
## En escritorio la zona segura describe el monitor, no la ventana, asi
## que se ignora.
func _apply_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var window_size := Vector2(DisplayServer.window_get_size())
	if safe.size == Vector2.ZERO or window_size == Vector2.ZERO:
		return
	var to_viewport := get_viewport().get_visible_rect().size / window_size
	_safe_area.offset_left = safe.position.x * to_viewport.x
	_safe_area.offset_top = safe.position.y * to_viewport.y
	_safe_area.offset_right = -(window_size.x - safe.end.x) * to_viewport.x
	_safe_area.offset_bottom = -(window_size.y - safe.end.y) * to_viewport.y


func _on_combatant_damaged(amount: int, combatant: Combatant) -> void:
	var color := PLAYER_DAMAGE_COLOR if combatant == _player else ENEMY_DAMAGE_COLOR
	if combatant == _player:
		_camera.shake(clampf(amount * 0.35, 3.0, 10.0), 0.2)
	var jitter := Vector2(randf_range(-14.0, 14.0), 0.0)
	DamageNumber.spawn(_effects_layer, combatant.get_aim_point() + Vector2(0, -56) + jitter, amount, color)


func _on_player_ability_failed(ability: AbilityData, reason: String) -> void:
	if _match_over:
		return
	_toast_label.text = "%s: %s" % [ability.display_name, reason]
	_toast_label.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(TOAST_SECONDS * 0.6)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, TOAST_SECONDS * 0.4)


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
