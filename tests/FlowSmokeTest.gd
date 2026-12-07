extends Node
## Prueba de humo del flujo de pantallas: lobby, Mi Personaje, duelo y
## mazmorra. No comprueba reglas (eso es CombatSmokeTest): solo que cada
## pantalla carga y corre unos segundos sin errores de script.
##
##     godot --headless res://tests/FlowSmokeTest.tscn
##
## Los errores de script salen por la consola; revisarla tras ejecutar.

const SECONDS_PER_SCREEN: float = 6.0


func _ready() -> void:
	GameState.persist = false
	GameState.reset_progress()
	PlayerProfile.persist = false
	for route in [&"lobby", &"character"]:
		await _visit(route, 1.0)
	GameState.selected_mode = GameState.GameMode.PVP_BOT
	await _visit(&"arena", SECONDS_PER_SCREEN)
	GameState.selected_class_id = &"ironveil"
	GameState.selected_mode = GameState.GameMode.PVE_DUNGEON
	await _visit(&"arena", SECONDS_PER_SCREEN)
	print("Flujo recorrido sin bloqueos.")
	get_tree().quit(0)


## Instancia la pantalla como hija en vez de cambiar de escena: un cambio
## de escena liberaria esta prueba a mitad de camino.
func _visit(route: StringName, seconds: float) -> void:
	print("Visitando %s (%.0f s)" % [route, seconds])
	var screen: Node = load(SceneRouter.ROUTES[route]).instantiate()
	add_child(screen)
	await get_tree().create_timer(seconds).timeout
	var player := screen.get_node_or_null("%Player") as Combatant
	if player != null:
		var enemies := get_tree().get_nodes_in_group("combatants").size() - 1
		print("  jugador %d/%d de vida, %d enemigos en escena" % [
			player.health.current_health, player.health.max_health, enemies])
	screen.queue_free()
	await get_tree().process_frame
