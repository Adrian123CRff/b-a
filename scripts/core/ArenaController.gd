extends Node2D
## Controlador de la arena.
##
## Orquesta una partida segun GameState.selected_mode:
## - PVP_BOT: el jugador contra un bot de una clase al azar.
## - PVE_DUNGEON: el jugador contra las oleadas de una DungeonData.
## Conecta los combatientes con los numeros de dano y con el HUD
## (MatchHud), vigila la victoria y reparte recompensas. Toda la interfaz
## (vida, pausa, avisos, resultados, sonido) vive en MatchHud: aqui solo
## hay reglas de partida.

const COMBATANT_SCENE: PackedScene = preload("res://scenes/characters/Combatant.tscn")
## Camara lenta breve al decidirse la partida, antes de los resultados.
const FINISH_SLOWMO_SCALE: float = 0.35
const RESULT_DELAY_SECONDS: float = 1.1
const PLAYER_DAMAGE_COLOR: Color = Color(1.0, 0.45, 0.45)
const ENEMY_DAMAGE_COLOR: Color = Color(1.0, 0.9, 0.45)
const PVP_BOT_COLOR: Color = Color(0.898039, 0.352941, 0.380392)
const PVP_BOT_POSITION: Vector2 = Vector2(920, 280)
## Zona de aparicion de enemigos PvE (mitad derecha de la arena).
const SPAWN_AREA: Rect2 = Rect2(760, 140, 340, 440)

@onready var _player: Combatant = %Player
@onready var _enemies: Node2D = %Enemies
@onready var _effects_layer: Node2D = %Effects
@onready var _hud: MatchHud = %HUD

var _match_over: bool = false
var _leaving: bool = false
var _wave_index: int = -1
var _alive_enemies: int = 0
var _kill_xp: int = 0
var _pvp_opponent: Combatant


func _ready() -> void:
	_player.setup_class(GameState.build_player_class())
	_player.display_name = "%s  ·  nv. %d" % [_player.class_data.display_name, GameState.get_level(GameState.selected_class_id)]
	_player.died.connect(_on_player_died)
	_player.damaged.connect(_on_combatant_damaged.bind(_player))
	_hud.bind_player(_player)
	_hud.rematch_requested.connect(_leave.bind(&"arena"))
	_hud.change_character_requested.connect(_leave.bind(&"character_select"))
	_hud.quit_requested.connect(_leave.bind(&"lobby"))

	# La cuenta atras pausa el arbol: las oleadas y el bot esperan a que acabe.
	_hud.start_countdown()
	if GameState.selected_mode == GameState.GameMode.PVE_DUNGEON:
		_hud.countdown_finished.connect(_start_dungeon, CONNECT_ONE_SHOT)
	else:
		_start_pvp()
	_refresh_enemy_bar()


func _process(_delta: float) -> void:
	_refresh_enemy_bar()


# --- Modos ----------------------------------------------------------------------

func _start_pvp() -> void:
	var bot_class := GameState.build_bot_class()
	_pvp_opponent = _spawn_enemy(bot_class, PVP_BOT_POSITION, "Bot (%s)" % bot_class.display_name, false)
	_hud.countdown_finished.connect(_hud.show_banner.bind("Duelo: %s" % bot_class.display_name), CONNECT_ONE_SHOT)


func _start_dungeon() -> void:
	_hud.show_banner(GameState.DUNGEON.display_name)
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
	_hud.show_banner("Oleada %d / %d" % [_wave_index + 1, waves.size()])
	_hud.show_wave(_wave_index + 1, waves.size())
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
	_hud.register_enemy(enemy)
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


# --- HUD ------------------------------------------------------------------------

## La barra derecha muestra al objetivo del jugador; sin objetivo, al rival
## PvP o el estado de la oleada.
func _refresh_enemy_bar() -> void:
	var shown: Combatant = null
	if is_instance_valid(_player.current_target) and _player.current_target.is_alive():
		shown = _player.current_target
	elif is_instance_valid(_pvp_opponent):
		shown = _pvp_opponent
	var caption := ""
	if GameState.selected_mode == GameState.GameMode.PVE_DUNGEON and _wave_index >= 0:
		caption = "Enemigos en pie: %d" % maxi(_alive_enemies, 0)
	_hud.set_enemy_focus(shown, caption)


# --- Fin de partida -------------------------------------------------------------

func _finish_match(victory: bool) -> void:
	if _match_over:
		return
	_match_over = true
	var report := GameState.grant_match_rewards(victory, _kill_xp)
	var subtitle := _results_subtitle(victory)
	# Un instante a camara lenta para que el golpe final se vea.
	Engine.time_scale = FINISH_SLOWMO_SCALE
	get_tree().create_timer(RESULT_DELAY_SECONDS, true, false, true).timeout.connect(
		_hud.show_results.bind(report, subtitle))


func _results_subtitle(victory: bool) -> String:
	if GameState.selected_mode == GameState.GameMode.PVE_DUNGEON:
		return "%s superada" % GameState.DUNGEON.display_name if victory \
				else "Caíste en la oleada %d" % (_wave_index + 1)
	var rival := _pvp_opponent.display_name if is_instance_valid(_pvp_opponent) else "el bot"
	return "Has vencido a %s" % rival if victory else "%s se lleva el duelo" % rival


func _leave(route: StringName) -> void:
	if _leaving:
		return
	_leaving = true
	SceneRouter.goto(route)
