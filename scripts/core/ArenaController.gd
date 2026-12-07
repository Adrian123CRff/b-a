extends Node2D
## Controlador de la arena.
##
## Orquesta una partida segun GameState.selected_mode:
## - PVP_BOT: el jugador contra un bot de una clase al azar.
## - PVE_DUNGEON: el jugador contra las oleadas de una DungeonData.
## Conecta los combatientes con su retroalimentacion visual (barras,
## numeros de dano, avisos), vigila la victoria, reparte recompensas y
## muestra la pantalla de resultados antes de volver al lobby.

const COMBATANT_SCENE: PackedScene = preload("res://scenes/characters/Combatant.tscn")
const TOAST_SECONDS: float = 1.2
const BANNER_SECONDS: float = 1.4
const PLAYER_DAMAGE_COLOR: Color = Color(1.0, 0.45, 0.45)
const ENEMY_DAMAGE_COLOR: Color = Color(1.0, 0.9, 0.45)
const PVP_BOT_COLOR: Color = Color(0.898039, 0.352941, 0.380392)
const PVP_BOT_POSITION: Vector2 = Vector2(920, 280)
## Zona de aparicion de enemigos PvE (mitad derecha de la arena).
const SPAWN_AREA: Rect2 = Rect2(760, 140, 340, 440)

@onready var _player: Combatant = %Player
@onready var _enemies: Node2D = %Enemies
@onready var _effects_layer: Node2D = %Effects
@onready var _safe_area: Control = %SafeArea
@onready var _status_label: Label = %StatusLabel
@onready var _toast_label: Label = %ToastLabel
@onready var _back_button: Button = %BackButton
@onready var _player_name: Label = %PlayerName
@onready var _player_health: ProgressBar = %PlayerHealth
@onready var _enemy_name: Label = %EnemyName
@onready var _enemy_health: ProgressBar = %EnemyHealth
@onready var _touch_controls: Array[Control] = [%Joystick, %AbilityBar]

var _match_over: bool = false
var _leaving: bool = false
var _toast_tween: Tween
var _banner_tween: Tween
var _wave_index: int = -1
var _alive_enemies: int = 0
var _kill_xp: int = 0
var _pvp_opponent: Combatant


func _ready() -> void:
	_back_button.pressed.connect(_on_back_pressed)
	_status_label.text = ""
	_toast_label.text = ""

	_player.setup_class(GameState.build_player_class())
	_player_name.text = "%s  (nv. %d)" % [_player.class_data.display_name, GameState.get_level(GameState.selected_class_id)]
	_player.health.health_changed.connect(_on_player_health_changed)
	_on_player_health_changed(_player.health.current_health, _player.health.max_health)
	_player.died.connect(_on_player_died)
	_player.damaged.connect(_on_combatant_damaged.bind(_player))
	_player.abilities.ability_failed.connect(_on_player_ability_failed)

	if GameState.selected_mode == GameState.GameMode.PVE_DUNGEON:
		_start_dungeon()
	else:
		_start_pvp()

	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)


func _process(_delta: float) -> void:
	_refresh_enemy_bar()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()


# --- Modos ----------------------------------------------------------------------

func _start_pvp() -> void:
	var bot_class := GameState.build_bot_class()
	_pvp_opponent = _spawn_enemy(bot_class, PVP_BOT_POSITION, "Bot (%s)" % bot_class.display_name, false)
	_show_banner("Duelo: %s" % bot_class.display_name)


func _start_dungeon() -> void:
	_show_banner(GameState.DUNGEON.display_name)
	_next_wave()


func _next_wave() -> void:
	_wave_index += 1
	var waves := GameState.DUNGEON.waves
	if _wave_index >= waves.size():
		_finish_match(true)
		return
	var wave := waves[_wave_index]
	# Temporizador con senal y no await: si se sale de la arena durante la
	# pausa, la conexion muere con el nodo y no queda una espera colgada.
	get_tree().create_timer(wave.delay).timeout.connect(_spawn_wave.bind(wave))


func _spawn_wave(wave: WaveData) -> void:
	if _match_over:
		return
	var waves := GameState.DUNGEON.waves
	_show_banner("Oleada %d / %d" % [_wave_index + 1, waves.size()])
	var count := wave.enemies.size()
	for i in count:
		var data := wave.enemies[i]
		var spawn := Vector2(
			SPAWN_AREA.position.x + randf() * SPAWN_AREA.size.x,
			SPAWN_AREA.position.y + SPAWN_AREA.size.y * (i + 0.5) / count
		)
		_spawn_enemy(data, spawn, data.display_name, true)


func _spawn_enemy(data: ClassData, spawn_position: Vector2, enemy_name: String, use_class_color: bool) -> Combatant:
	var enemy: Combatant = COMBATANT_SCENE.instantiate()
	enemy.team = Combatant.Team.ENEMY
	enemy.display_name = enemy_name
	enemy.body_color = PVP_BOT_COLOR
	enemy.use_class_color = use_class_color
	enemy.class_data = data
	enemy.position = spawn_position
	_enemies.add_child(enemy)

	var brain := SimpleBotController.new()
	brain.combatant = enemy
	brain.opponent = _player
	brain.configure_from_class(data)
	enemy.add_child(brain)

	enemy.died.connect(_on_enemy_died)
	enemy.damaged.connect(_on_combatant_damaged.bind(enemy))
	_alive_enemies += 1
	return enemy


# --- Eventos de combate ---------------------------------------------------------

func _on_enemy_died(enemy: Combatant) -> void:
	_alive_enemies -= 1
	if enemy.class_data != null:
		_kill_xp += enemy.class_data.xp_reward
	# Los caidos PvE se desvanecen para no llenar la arena.
	if GameState.selected_mode == GameState.GameMode.PVE_DUNGEON:
		var tween := enemy.create_tween()
		tween.tween_interval(0.8)
		tween.tween_property(enemy, "modulate:a", 0.0, 0.6)
		tween.tween_callback(enemy.queue_free)
	if _match_over:
		return
	if GameState.selected_mode == GameState.GameMode.PVP_BOT:
		_finish_match(true)
	elif _alive_enemies <= 0:
		_next_wave()


func _on_player_died(_combatant: Combatant) -> void:
	_finish_match(false)


func _on_combatant_damaged(amount: int, combatant: Combatant) -> void:
	var color := PLAYER_DAMAGE_COLOR if combatant == _player else ENEMY_DAMAGE_COLOR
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


# --- HUD ------------------------------------------------------------------------

func _on_player_health_changed(current: int, maximum: int) -> void:
	_player_health.max_value = maximum
	_player_health.value = current


## La barra derecha muestra al objetivo del jugador; sin objetivo, al rival
## PvP o el estado de la oleada.
func _refresh_enemy_bar() -> void:
	var shown: Combatant = null
	if is_instance_valid(_player.current_target) and _player.current_target.is_alive():
		shown = _player.current_target
	elif is_instance_valid(_pvp_opponent):
		shown = _pvp_opponent
	var prefix := ""
	if GameState.selected_mode == GameState.GameMode.PVE_DUNGEON and _wave_index >= 0:
		prefix = "Oleada %d/%d · Enemigos: %d" % [
			mini(_wave_index + 1, GameState.DUNGEON.waves.size()), GameState.DUNGEON.waves.size(), maxi(_alive_enemies, 0)]
	if shown == null:
		_enemy_name.text = prefix
		_enemy_health.visible = false
		return
	_enemy_health.visible = true
	_enemy_health.max_value = shown.health.max_health
	_enemy_health.value = shown.health.current_health
	_enemy_name.text = shown.display_name if prefix.is_empty() else "%s\n%s" % [prefix, shown.display_name]


func _show_banner(text: String) -> void:
	if _match_over:
		return
	_status_label.text = text
	_status_label.modulate.a = 1.0
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_interval(BANNER_SECONDS)
	_banner_tween.tween_property(_status_label, "modulate:a", 0.0, 0.4)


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


# --- Fin de partida -------------------------------------------------------------

func _finish_match(victory: bool) -> void:
	if _match_over:
		return
	_match_over = true
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_status_label.text = ""
	# Fuera los controles tactiles: capturan toques antes que la UI.
	for control in _touch_controls:
		control.hide()
	var report := GameState.grant_match_rewards(victory, _kill_xp)
	var panel := ResultsPanel.new()
	_safe_area.add_child(panel)
	panel.show_report(report)
	panel.continue_pressed.connect(_on_back_pressed)


func _on_back_pressed() -> void:
	if _leaving:
		return
	_leaving = true
	SceneRouter.goto(&"lobby")
