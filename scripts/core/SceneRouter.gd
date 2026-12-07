extends Node
## Enrutador de escenas.
##
## Autoload. Centraliza los cambios de escena para que ninguna escena
## necesite conocer la ruta de otra. Anadir una pantalla nueva al juego
## es anadir una ruta a ROUTES y nada mas.
##
## goto_loading() pasa por la pantalla de carga (LoadingScreen), que carga
## la escena destino en segundo plano mientras muestra una arena con dos
## luchadores. Entrar a una partida siempre pasa por ahi.

const ROUTES: Dictionary[StringName, String] = {
	&"main": "res://scenes/main/Main.tscn",
	&"loading": "res://scenes/ui/LoadingScreen.tscn",
	&"profile_create": "res://scenes/ui/ProfileCreate.tscn",
	&"lobby": "res://scenes/lobby/Lobby.tscn",
	&"character_select": "res://scenes/ui/CharacterSelect.tscn",
	&"character": "res://scenes/lobby/Character.tscn",
	&"arena": "res://scenes/arena/ArenaTest.tscn",
}
## Rutas que, pedidas con goto(), pasan solas por la pantalla de carga.
const LOADING_ROUTES: Array[StringName] = [&"arena"]

## Destino pendiente de la pantalla de carga.
var pending_route: StringName = &""
## Texto de la barra ("Cargando arena...").
var pending_caption: String = ""
## Recursos extra que la pantalla de carga precarga (arranque del juego).
var pending_preload: PackedStringArray = PackedStringArray()


## El cambio se difiere para que goto() sea seguro tambien desde _ready(),
## cuando el arbol todavia esta ocupado anadiendo la escena actual.
## Pasa por ScreenTransition (fundido a negro) salvo que instant sea true.
func goto(route: StringName, instant: bool = false) -> void:
	if route in LOADING_ROUTES:
		goto_loading(route)
		return
	_change(route, instant)


## Va a `route` a traves de la pantalla de carga.
func goto_loading(route: StringName, caption: String = "", extra_preload: PackedStringArray = PackedStringArray()) -> void:
	if not ROUTES.has(route):
		push_error("SceneRouter: ruta desconocida '%s'." % route)
		return
	pending_route = route
	pending_caption = caption if not caption.is_empty() else tr("Cargando arena...")
	pending_preload = extra_preload
	_change(&"loading", false)


func get_path_of(route: StringName) -> String:
	return ROUTES.get(route, "")


## Lo llama la pantalla de carga cuando termina: cambia sin pasar otra vez por ella.
func finish_loading() -> void:
	var route := pending_route
	pending_route = &""
	_change(route, false)


func _change(route: StringName, instant: bool) -> void:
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
