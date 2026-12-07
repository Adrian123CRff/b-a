extends Node
## Estado global de la sesion de juego.
##
## Autoload. Guarda unicamente lo que debe sobrevivir a un cambio de escena:
## la clase elegida en el lobby y el resultado de la ultima partida.
## La logica de una partida en curso vive en la arena (ArenaController).

enum MatchResult { NONE, VICTORY, DEFEAT }

## Id de la clase seleccionada. Debe coincidir con el nombre del
## recurso correspondiente en res://data/classes/.
## Aun no se usa: la arena carga shadow_mage directamente hasta que
## exista el selector de clase (Fase 3).
var selected_class_id: StringName = &"shadow_mage"

## Id de la arena elegida. Debe coincidir con un recurso de
## res://data/arenas/ (ver ArenaMap.list_arena_ids()).
var selected_arena_id: StringName = &"foso_del_nexo"

## Resultado de la ultima partida. El lobby lo consume al volver de la arena.
var last_match_result: MatchResult = MatchResult.NONE


func report_match_result(result: MatchResult) -> void:
	last_match_result = result


## Devuelve el resultado pendiente y lo limpia, para que no se muestre dos veces.
func consume_match_result() -> MatchResult:
	var result := last_match_result
	last_match_result = MatchResult.NONE
	return result
