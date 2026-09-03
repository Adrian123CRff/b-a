extends Node2D
## Controlador de la arena de prueba.
##
## Orquesta una partida: prepara el escenario, vigila la condicion de
## victoria y devuelve el resultado al GameState antes de volver al lobby.
## En esta fase solo gestiona la salida; el combate llega en la Fase 1.

@onready var _back_button: Button = %BackButton


func _ready() -> void:
	_back_button.pressed.connect(_on_back_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()


func _on_back_pressed() -> void:
	SceneRouter.goto(&"lobby")
