extends Control
## Lobby minimo.
##
## Punto de partida de una sesion: muestra el resultado de la partida
## anterior y permite entrar a la arena 1v1 contra el bot.

@onready var _result_label: Label = %ResultLabel
@onready var _play_button: Button = %PlayButton
@onready var _quit_button: Button = %QuitButton


func _ready() -> void:
	_play_button.pressed.connect(_on_play_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_play_button.grab_focus()
	# En movil la app se cierra desde el sistema; un boton Salir confunde.
	_quit_button.visible = not OS.has_feature("mobile")
	_show_last_result()


func _show_last_result() -> void:
	match GameState.consume_match_result():
		GameState.MatchResult.VICTORY:
			_result_label.text = "Ultima partida: VICTORIA"
		GameState.MatchResult.DEFEAT:
			_result_label.text = "Ultima partida: DERROTA"
		_:
			_result_label.text = ""


func _on_play_pressed() -> void:
	SceneRouter.goto(&"arena_test")


func _on_quit_pressed() -> void:
	get_tree().quit()
