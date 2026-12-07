class_name MatchHud
extends CanvasLayer
## HUD de una partida: vida, marcador, cronometro, controles tactiles,
## cuenta atras, pausa y pantalla de resultados.
##
## No conoce las reglas del combate: ArenaController le pasa el jugador,
## le registra cada enemigo que aparece y le dice a quien mostrar en el
## panel derecho, que oleada va y el informe final. El HUD avisa con
## senales cuando el jugador pide revancha, cambiar de personaje o salir.
## Tambien pone el sonido de la partida (lanzamientos, golpes, musica).
##
## Procesa siempre (funciona con el arbol pausado), pero el joystick y la
## barra de habilidades son PAUSABLE: en pausa o en la cuenta atras no
## aceptan toques.

signal countdown_finished
signal rematch_requested
signal change_character_requested
signal quit_requested

enum State { IDLE, COUNTDOWN, PLAYING, PAUSED, FINISHED }

const PLAYER_BAR_COLOR: Color = Color(0.29, 0.87, 0.5)
const ENEMY_BAR_COLOR: Color = Color(0.95, 0.38, 0.42)
const TOAST_SECONDS: float = 1.2
const BANNER_SECONDS: float = 1.4
const HINT_SECONDS: float = 6.0
const COUNTDOWN_STEP_SECONDS: float = 0.7
const ENEMY_SFX_DB: float = -4.0
const HIT_VIBRATION_MS: int = 35
const VICTORY_COLOR: Color = Color(0.45, 0.95, 0.6)
const DEFEAT_COLOR: Color = Color(1.0, 0.45, 0.45)
const XP_COLOR: Color = Color(0.65, 0.55, 1.0)
const LOOT_COLOR: Color = Color(1.0, 0.82, 0.35)
const TROPHY_COLOR: Color = Color(1.0, 0.75, 0.25)

@onready var _safe_area: Control = %SafeArea
@onready var _player_panel: HealthPanel = %PlayerPanel
@onready var _enemy_panel: HealthPanel = %EnemyPanel
@onready var _score_row: Control = %ScoreRow
@onready var _score_label: Label = %ScoreLabel
@onready var _wave_label: Label = %WaveLabel
@onready var _banner_label: Label = %BannerLabel
@onready var _timer_label: Label = %TimerLabel
@onready var _pause_button: Button = %PauseButton
@onready var _hint_label: Label = %HintLabel
@onready var _toast_label: Label = %ToastLabel
@onready var _countdown_label: Label = %CountdownLabel
@onready var _pause_overlay: Control = %PauseOverlay
@onready var _resume_button: Button = %ResumeButton
@onready var _pause_options_button: Button = %PauseOptionsButton
@onready var _abandon_button: Button = %AbandonButton
@onready var _options: OptionsPanel = %Options
@onready var _results_overlay: Control = %ResultsOverlay
@onready var _results_panel: Control = %ResultsPanel
@onready var _result_title: Label = %ResultTitle
@onready var _result_subtitle: Label = %ResultSubtitle
@onready var _stats_grid: GridContainer = %StatsGrid
@onready var _rematch_button: Button = %RematchButton
@onready var _change_button: Button = %ChangeCharacterButton
@onready var _menu_button: Button = %MainMenuButton

var _state: State = State.IDLE
var _player: Combatant
var _elapsed: float = 0.0
var _damage_dealt: int = 0
var _damage_taken: int = 0
var _abilities_used: int = 0
var _kills: int = 0
var _toast_tween: Tween
var _banner_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for node: Node in [%Joystick, %AbilityBar]:
		node.process_mode = Node.PROCESS_MODE_PAUSABLE
	_pause_overlay.hide()
	_results_overlay.hide()
	_countdown_label.text = ""
	_toast_label.text = ""
	_banner_label.text = ""
	_wave_label.hide()
	_hint_label.visible = bool(GameSettings.get_value(&"show_control_hints"))
	_pause_button.pressed.connect(toggle_pause)
	_resume_button.pressed.connect(toggle_pause)
	_options.allow_account = false
	_pause_options_button.pressed.connect(_options.open)
	_abandon_button.pressed.connect(quit_requested.emit)
	_rematch_button.pressed.connect(rematch_requested.emit)
	_change_button.pressed.connect(change_character_requested.emit)
	_menu_button.pressed.connect(quit_requested.emit)
	_refresh_score()
	_apply_safe_area()
	_apply_handedness()
	GameSettings.changed.connect(func(key: StringName, _value: Variant) -> void:
		if key == &"left_handed":
			_apply_handedness())
	get_viewport().size_changed.connect(_apply_safe_area)
	if _hint_label.visible:
		var hint_tween := create_tween()
		hint_tween.tween_interval(HINT_SECONDS)
		hint_tween.tween_property(_hint_label, "modulate:a", 0.0, 0.6)


func _process(delta: float) -> void:
	if _state == State.PLAYING:
		_elapsed += delta
		_timer_label.text = _format_time(_elapsed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and not _options.visible:
		if _state == State.PLAYING or _state == State.PAUSED:
			toggle_pause()
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if _options.visible:
				_options.close()
			elif _state == State.PLAYING or _state == State.PAUSED:
				toggle_pause()
		# Llamada entrante, cambio de app...: la partida no sigue sola.
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			if _state == State.PLAYING:
				toggle_pause()


# ---------------------------------------------------------------- API

## Conecta el HUD al jugador local.
func bind_player(player: Combatant) -> void:
	_player = player
	_player_panel.track(player, PLAYER_BAR_COLOR)
	player.damaged.connect(_on_player_damaged)
	player.died.connect(_on_combatant_died)
	player.abilities.ability_used.connect(_on_player_ability_used)
	player.abilities.ability_failed.connect(_on_player_ability_failed)
	player.cooldowns.cooldown_finished.connect(func(_id: StringName) -> void:
		if _state == State.PLAYING:
			SoundManager.play_sfx(&"ability_ready", 0.0, -8.0))


## Registra un enemigo recien aparecido (sonido y estadisticas).
func register_enemy(enemy: Combatant) -> void:
	enemy.damaged.connect(_on_enemy_damaged)
	enemy.died.connect(_on_enemy_died)
	enemy.abilities.ability_used.connect(func(ability: AbilityData) -> void:
		SoundManager.play_ability_cast(ability, ENEMY_SFX_DB))


## Enemigo que muestra el panel derecho (null = ninguno) y una linea
## opcional encima (p. ej. "Oleada 2/3 · Enemigos: 3").
func set_enemy_focus(enemy: Combatant, caption: String = "") -> void:
	_enemy_panel.track(enemy, ENEMY_BAR_COLOR, caption)


## Modo mazmorra: el marcador muestra la oleada en vez del duelo.
func show_wave(current: int, total: int) -> void:
	_score_row.hide()
	_wave_label.show()
	_wave_label.text = "OLEADA %d / %d" % [current, total]


## Aviso grande y breve en el centro (inicio de duelo, oleadas...).
func show_banner(text: String) -> void:
	if _state == State.FINISHED:
		return
	_banner_label.text = text
	_banner_label.modulate.a = 1.0
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_interval(BANNER_SECONDS)
	_banner_tween.tween_property(_banner_label, "modulate:a", 0.0, 0.4)


## Congela la arena y cuenta 3, 2, 1. Al terminar emite countdown_finished.
func start_countdown() -> void:
	_state = State.COUNTDOWN
	get_tree().paused = true
	SoundManager.stop_music(0.4)
	var tween := create_tween()
	for step in ["3", "2", "1"]:
		tween.tween_callback(_show_countdown_step.bind(step, &"countdown"))
		tween.tween_interval(COUNTDOWN_STEP_SECONDS)
	tween.tween_callback(_show_countdown_step.bind("¡A LUCHAR!", &"fight"))
	tween.tween_callback(_begin_play)
	tween.tween_interval(0.6)
	tween.tween_property(_countdown_label, "modulate:a", 0.0, 0.3)


func toggle_pause() -> void:
	match _state:
		State.PLAYING:
			_state = State.PAUSED
			get_tree().paused = true
			_pause_overlay.show()
			SoundManager.set_music_ducked(true)
			SoundManager.play_ui(&"ui_pause")
			if not DisplayServer.is_touchscreen_available():
				_resume_button.grab_focus()
		State.PAUSED:
			_options.close()
			_state = State.PLAYING
			_pause_overlay.hide()
			get_tree().paused = false
			SoundManager.set_music_ducked(false)


## Pantalla final. report es el de GameState.grant_match_rewards:
## {"victory", "xp", "level", "levels_gained", "loot"}. El marcador de la
## sesion ya debe estar actualizado antes de llamarla.
func show_results(report: Dictionary, subtitle: String = "") -> void:
	var victory: bool = report.get("victory", false)
	_state = State.FINISHED
	Engine.time_scale = 1.0
	get_tree().paused = true
	_pause_overlay.hide()
	_options.close()
	_banner_label.text = ""
	_refresh_score()
	SoundManager.stop_music(0.3)
	SoundManager.play_sfx(&"victory" if victory else &"defeat", 0.0)

	_result_title.text = "VICTORIA" if victory else "DERROTA"
	_result_title.add_theme_color_override("font_color", VICTORY_COLOR if victory else DEFEAT_COLOR)
	_result_subtitle.text = subtitle
	_result_subtitle.visible = not subtitle.is_empty()
	_fill_stats(report)

	_results_overlay.show()
	_results_overlay.modulate.a = 0.0
	_results_panel.pivot_offset = _results_panel.size * 0.5
	_results_panel.scale = Vector2(0.85, 0.85)
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_results_overlay, "modulate:a", 1.0, 0.25)
	tween.tween_property(_results_panel, "scale", Vector2.ONE, 0.35)
	if not DisplayServer.is_touchscreen_available():
		_rematch_button.grab_focus()


func is_finished() -> bool:
	return _state == State.FINISHED


# ---------------------------------------------------------------- internos

func _show_countdown_step(text: String, sfx: StringName) -> void:
	_countdown_label.text = text
	_countdown_label.modulate.a = 1.0
	_countdown_label.pivot_offset = _countdown_label.size * 0.5
	_countdown_label.scale = Vector2(1.6, 1.6)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT) \
			.tween_property(_countdown_label, "scale", Vector2.ONE, 0.3)
	SoundManager.play_sfx(sfx, 0.0)


func _begin_play() -> void:
	_state = State.PLAYING
	get_tree().paused = false
	SoundManager.play_music(&"battle", 0.5)
	countdown_finished.emit()


func _on_player_damaged(amount: int) -> void:
	_damage_taken += amount
	SoundManager.play_sfx(&"hit_player", 0.08)
	if OS.has_feature("mobile") and bool(GameSettings.get_value(&"vibration")):
		Input.vibrate_handheld(HIT_VIBRATION_MS)


func _on_enemy_damaged(amount: int) -> void:
	_damage_dealt += amount
	SoundManager.play_sfx(&"hit", 0.1)


func _on_enemy_died(_enemy: Combatant) -> void:
	_kills += 1
	SoundManager.play_sfx(&"death", 0.05, -3.0)


func _on_combatant_died(_combatant: Combatant) -> void:
	SoundManager.play_sfx(&"death", 0.0)


func _on_player_ability_used(ability: AbilityData) -> void:
	_abilities_used += 1
	SoundManager.play_ability_cast(ability)


func _on_player_ability_failed(ability: AbilityData, reason: String) -> void:
	if _state != State.PLAYING:
		return
	SoundManager.play_ui(&"ui_error")
	_toast_label.text = "%s: %s" % [ability.display_name, reason]
	_toast_label.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(TOAST_SECONDS * 0.6)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, TOAST_SECONDS * 0.4)


func _fill_stats(report: Dictionary) -> void:
	for child in _stats_grid.get_children():
		child.queue_free()
	var rows: Array[Array] = [
		["Duración", _format_time(_elapsed), Color.WHITE],
		["Daño infligido", str(_damage_dealt), Color.WHITE],
		["Daño recibido", str(_damage_taken), Color.WHITE],
		["Habilidades usadas", str(_abilities_used), Color.WHITE],
		["Enemigos derrotados", str(_kills), Color.WHITE],
		["Experiencia", "+%d XP" % int(report.get("xp", 0)), XP_COLOR],
	]
	if int(report.get("levels_gained", 0)) > 0:
		rows.append(["¡Subes de nivel!", "Nivel %d" % int(report.get("level", 1)), XP_COLOR])
	var trophies := int(report.get("trophies", 0))
	if trophies != 0:
		rows.append(["Trofeos", "%+d" % trophies, TROPHY_COLOR if trophies > 0 else DEFEAT_COLOR])
	if int(report.get("coins", 0)) > 0:
		rows.append(["Monedas", "+%d" % int(report["coins"]), LOOT_COLOR])
	var loot := report.get("loot") as GearData
	if loot != null:
		rows.append(["Botín", loot.display_name, LOOT_COLOR])
	for row in rows:
		var name_label := Label.new()
		name_label.text = tr(row[0])
		name_label.theme_type_variation = &"MutedLabel"
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_stats_grid.add_child(name_label)
		var value_label := Label.new()
		value_label.text = row[1]
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value_label.add_theme_color_override("font_color", row[2])
		_stats_grid.add_child(value_label)


func _refresh_score() -> void:
	_score_label.text = "%d  -  %d" % [GameState.session_wins, GameState.session_losses]


func _format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%d:%02d" % [floori(total / 60.0), total % 60]


## Modo zurdo: la zona del joystick pasa a la mitad derecha (la barra de
## habilidades se coloca sola en espejo, ver AbilityBar).
func _apply_handedness() -> void:
	var joystick: Control = %Joystick
	if bool(GameSettings.get_value(&"left_handed")):
		joystick.anchor_left = 0.55
		joystick.anchor_right = 1.0
	else:
		joystick.anchor_left = 0.0
		joystick.anchor_right = 0.45
	joystick.offset_left = 0.0
	joystick.offset_right = 0.0
	joystick.queue_redraw()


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
