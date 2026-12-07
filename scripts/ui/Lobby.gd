extends Control
## Menu principal.
##
## Punto de partida de una sesion: muestra el marcador de la sesion, el
## resultado de la ultima partida y el personaje actual. Jugar lleva al
## selector de personaje y modo; Mi Personaje a talentos y equipo.

@onready var _title: Control = %Title
@onready var _menu: Control = %Menu
@onready var _record_label: Label = %RecordLabel
@onready var _result_label: Label = %ResultLabel
@onready var _class_label: Label = %ClassLabel
@onready var _play_button: Button = %PlayButton
@onready var _character_button: Button = %CharacterButton
@onready var _options_button: Button = %OptionsButton
@onready var _quit_button: Button = %QuitButton
@onready var _options: OptionsPanel = %Options


func _ready() -> void:
	SoundManager.play_music(&"menu")
	_play_button.pressed.connect(_on_play_pressed)
	_character_button.pressed.connect(func() -> void: SceneRouter.goto(&"character"))
	_options_button.pressed.connect(_options.open)
	_quit_button.pressed.connect(_on_quit_pressed)
	# En movil la app se cierra desde el sistema; un boton Salir confunde.
	_quit_button.visible = not OS.has_feature("mobile")
	_show_session()
	if not DisplayServer.is_touchscreen_available():
		_play_button.grab_focus()
	_play_intro()


## Boton "atras" de Android: cierra opciones o sale del juego.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _options.visible:
			_options.close()
		else:
			get_tree().quit()


func _show_session() -> void:
	_record_label.text = "%d V  ·  %d D" % [GameState.session_wins, GameState.session_losses]
	match GameState.consume_match_result():
		GameState.MatchResult.VICTORY:
			_result_label.text = "Última partida: VICTORIA"
			_result_label.add_theme_color_override("font_color", Color(0.45, 0.95, 0.6))
		GameState.MatchResult.DEFEAT:
			_result_label.text = "Última partida: DERROTA"
			_result_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.5))
		_:
			_result_label.text = "Aún no has jugado"
	var selected := GameState.get_class_data(GameState.selected_class_id)
	if selected != null:
		_class_label.text = "%s  ·  nivel %d" % [selected.display_name, GameState.get_level(selected.id)]


func _play_intro() -> void:
	_title.modulate.a = 0.0
	_menu.modulate.a = 0.0
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_title, "modulate:a", 1.0, 0.45)
	tween.tween_property(_menu, "modulate:a", 1.0, 0.3)


func _on_play_pressed() -> void:
	SceneRouter.goto(&"character_select")


func _on_quit_pressed() -> void:
	get_tree().quit()
