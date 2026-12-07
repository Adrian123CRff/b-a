extends Node
## Enrutador de escenas.
##
## Autoload. Centraliza los cambios de escena para que ninguna escena
## necesite conocer la ruta de otra. Anadir una pantalla nueva al juego
## es anadir una ruta a ROUTES y nada mas.

const ROUTES: Dictionary[StringName, String] = {
	&"main": "res://scenes/main/Main.tscn",
	&"lobby": "res://scenes/lobby/Lobby.tscn",
	&"character_select": "res://scenes/ui/CharacterSelect.tscn",
	&"character": "res://scenes/lobby/Character.tscn",
	&"arena": "res://scenes/arena/ArenaTest.tscn",
}


## El cambio se difiere para que goto() sea seguro tambien desde _ready(),
## cuando el arbol todavia esta ocupado anadiendo la escena actual.
## Pasa por ScreenTransition (fundido a negro) salvo que instant sea true.
func goto(route: StringName, instant: bool = false) -> void:
	if not ROUTES.has(route):
		push_error("SceneRouter: ruta desconocida '%s'." % route)
		return
	var path: String = ROUTES[route]
	if not ResourceLoader.exists(path):
		push_error("SceneRouter: la escena de la ruta '%s' no existe en %s." % [route, path])
		return
	if instant:
		get_tree().change_scene_to_file.call_deferred(path)
	else:
		ScreenTransition.change_scene.call_deferred(path)
