extends Node
## Estado global de la sesion de juego.
##
## Autoload. Guarda unicamente lo que debe sobrevivir a un cambio de escena:
## la clase elegida, el resultado de la ultima partida y el marcador de la
## sesion. La logica de una partida en curso vive en la arena (ArenaController).

enum MatchResult { NONE, VICTORY, DEFEAT }

const CLASSES_DIR: String = "res://data/classes/"

## Id (ClassData.id) de la clase elegida en el selector de personaje.
var selected_class_id: StringName = &"shadow_mage"

## Resultado de la ultima partida. El lobby lo consume al volver de la arena.
var last_match_result: MatchResult = MatchResult.NONE

## Marcador de la sesion (se reinicia al cerrar el juego).
var session_wins: int = 0
var session_losses: int = 0


func report_match_result(result: MatchResult) -> void:
	last_match_result = result
	match result:
		MatchResult.VICTORY:
			session_wins += 1
		MatchResult.DEFEAT:
			session_losses += 1


## Devuelve el resultado pendiente y lo limpia, para que no se muestre dos veces.
func consume_match_result() -> MatchResult:
	var result := last_match_result
	last_match_result = MatchResult.NONE
	return result


## Todas las clases jugables de res://data/classes/, ordenadas por dificultad.
## Anadir una clase al selector es solo crear su .tres en esa carpeta.
func get_available_classes() -> Array[ClassData]:
	var classes: Array[ClassData] = []
	for file in ResourceLoader.list_directory(CLASSES_DIR):
		if not (file.ends_with(".tres") or file.ends_with(".res")):
			continue
		var data := load(CLASSES_DIR + file) as ClassData
		if data != null:
			classes.append(data)
	classes.sort_custom(func(a: ClassData, b: ClassData) -> bool:
		if a.difficulty == b.difficulty:
			return a.display_name < b.display_name
		return a.difficulty < b.difficulty)
	return classes


## ClassData de la clase elegida (busca por id), o null si no existe.
func get_selected_class() -> ClassData:
	for data in get_available_classes():
		if data.id == selected_class_id:
			return data
	return null
