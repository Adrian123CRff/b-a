extends Node
## Punto de entrada del juego.
##
## Arranca el flujo Main -> Lobby. Se mantiene deliberadamente vacio:
## cualquier inicializacion global pertenece a un autoload, no aqui.

func _ready() -> void:
	SceneRouter.goto(&"lobby")
