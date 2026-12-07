extends Node
## Prueba de humo del flujo de interfaz, sin pantalla:
## menu -> selector -> arena (cuenta atras, pausa, resultados) -> menu.
## Ejecutar: godot --headless res://tests/UiFlowSmokeTest.tscn
## Imprime PASS/FAIL por paso y sale con codigo 0 si todo pasa.

var _failures: int = 0


func _ready() -> void:
	# La prueba sobrevive a los cambios de escena: deja de ser la escena actual.
	get_tree().current_scene = null
	_run.call_deferred()


func _run() -> void:
	_check(AudioServer.get_bus_index(&"Music") >= 0, "bus Music existe")
	_check(AudioServer.get_bus_index(&"SFX") >= 0, "bus SFX existe")
	_check(SoundManager.has_sfx(&"ui_click"), "sfx ui_click cargable")
	_check(SoundManager.has_sfx(&"cast_shadow_dart"), "sfx de habilidad cargable")
	GameState.persist = false
	GameState.reset_progress()
	PlayerProfile.persist = false
	PlayerProfile.reset()
	_check(not GameState.get_class_ids().is_empty(), "hay clases jugables")

	SceneRouter.goto(&"lobby")
	await _wait(1.0)
	_check(_scene_name() == "Lobby", "abre el menu principal")

	SceneRouter.goto(&"character_select")
	await _wait(1.0)
	_check(_scene_name() == "CharacterSelect", "abre el selector")
	var cards := get_tree().current_scene.find_children("*", "ClassCard", true, false)
	_check(cards.size() > 0, "el selector muestra tarjetas (%d)" % cards.size())
	var play: Button = get_tree().current_scene.get_node("%PlayButton")
	play.pressed.emit()
	await _wait(0.6)
	_check(_scene_name() == "LoadingScreen", "pasa por la pantalla de carga")
	await _wait(2.6)
	_check(_scene_name() == "ArenaTest", "entra a la arena")
	_check(get_tree().paused, "la cuenta atras congela la arena")
	await _wait(3.5)
	_check(not get_tree().paused, "tras la cuenta atras se juega")

	var hud: MatchHud = get_tree().current_scene.get_node("%HUD")
	hud.toggle_pause()
	_check(get_tree().paused and hud.get_node("%PauseOverlay").visible, "pausa visible")
	hud.toggle_pause()
	_check(not get_tree().paused, "reanuda")

	var enemies := get_tree().current_scene.get_node("%Enemies").get_children()
	_check(enemies.size() == 1, "aparece el bot del duelo")
	(enemies[0] as Combatant).take_damage(9999)
	await _wait(2.0)
	_check(hud.is_finished() and hud.get_node("%ResultsOverlay").visible, "muestra resultados")
	_check(hud.get_node("%StatsGrid").get_child_count() >= 12, "resultados con estadisticas y XP")
	_check(GameState.session_wins == 1, "suma la victoria al marcador")
	_check(Engine.time_scale == 1.0, "restaura la velocidad del juego")

	hud.quit_requested.emit()
	await _wait(1.0)
	_check(_scene_name() == "Lobby" and not get_tree().paused, "vuelve al menu sin pausa")

	# Mazmorra: la primera oleada aparece tras la cuenta atras.
	GameState.selected_mode = GameState.GameMode.PVE_DUNGEON
	SceneRouter.goto(&"arena")
	await _wait(3.2)
	_check(get_tree().current_scene.get_node("%Enemies").get_child_count() == 0, "sin enemigos durante la cuenta atras")
	await _wait(6.0)
	_check(get_tree().current_scene.get_node("%Enemies").get_child_count() > 0, "aparece la primera oleada")
	hud = get_tree().current_scene.get_node("%HUD")
	_check(hud.get_node("%WaveLabel").visible, "el marcador muestra la oleada")
	hud.quit_requested.emit()
	await _wait(1.0)

	SceneRouter.goto(&"character")
	await _wait(1.0)
	_check(_scene_name() == "Character", "abre Mi Personaje")

	print("UiFlowSmokeTest: %s" % ("OK" if _failures == 0 else "%d FALLOS" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _scene_name() -> String:
	var scene := get_tree().current_scene
	return scene.name if scene != null else ""


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
	print("%s  %s" % ["PASS" if condition else "FAIL", label])
