extends Node
## Prueba de humo del flujo de primera vez, sin pantalla:
## arranque -> carga -> crear perfil -> tutorial guiado -> inicio ->
## JUGAR -> carga -> arena. Tambien prueba ajustes, cuenta y recompensas.
## Ejecutar: godot --headless res://tests/FirstRunSmokeTest.tscn

var _failures: int = 0


func _ready() -> void:
	get_tree().current_scene = null
	_run.call_deferred()


func _run() -> void:
	GameState.persist = false
	GameState.reset_progress()
	PlayerProfile.persist = false
	PlayerProfile.reset()

	# --- Cuenta ---
	_check(not PlayerProfile.validate_name("ab").is_empty(), "rechaza nombres cortos")
	_check(PlayerProfile.validate_name("Darkg 7").is_empty(), "acepta un nombre valido")
	_check(PlayerProfile.validate_name(PlayerProfile.random_name()).is_empty(), "el nombre al azar es valido")
	_check(PlayerProfile.can_claim_daily() and PlayerProfile.claim_daily() > 0, "reclama la recompensa diaria")
	_check(not PlayerProfile.can_claim_daily() and PlayerProfile.claim_daily() == 0, "no se reclama dos veces el mismo dia")
	var gained := PlayerProfile.record_match(true, true, 300)
	_check(gained["trophies"] == PlayerProfile.TROPHIES_WIN and PlayerProfile.account_level == 2, "victoria PvP da trofeos y XP de cuenta")
	PlayerProfile.record_match(false, true, 0)
	PlayerProfile.record_match(false, true, 0)
	_check(PlayerProfile.trophies == 0, "los trofeos no bajan de cero")
	PlayerProfile.reset()

	# --- Ajustes ---
	GameSettings.set_value(&"max_fps", 30)
	_check(Engine.max_fps == 30, "aplica el limite de FPS")
	GameSettings.set_value(&"language", "en")
	_check(tr("JUGAR") == "PLAY", "traduce al ingles")
	GameSettings.set_value(&"language", "es")
	_check(tr("JUGAR") == "JUGAR", "vuelve al espanol")
	GameSettings.reset_to_defaults()

	# --- Arranque sin cuenta ---
	SceneRouter.goto(&"main")
	await _wait(1.0)
	_check(_scene_name() == "LoadingScreen", "arranca en la pantalla de carga")
	await _wait(2.6)
	_check(_scene_name() == "ProfileCreate", "sin cuenta, pide crear perfil")
	var create := get_tree().current_scene
	create.call(&"_confirm_name")
	_check(create.get(&"_step") == 0, "no avanza sin nombre")
	(create.get(&"_name_edit") as LineEdit).text = "Probador"
	create.call(&"_confirm_name")
	_check(create.get(&"_step") == 1, "con nombre pasa a elegir personaje")
	create.call(&"_confirm_hero")
	_check(PlayerProfile.has_profile() and PlayerProfile.player_name == "Probador", "crea la cuenta")
	await _wait(0.6)
	_check(_scene_name() == "LoadingScreen", "va a la carga del tutorial")
	await _wait(3.0)
	_check(_scene_name() == "ArenaTest", "entra al tutorial")
	await _wait(3.5)
	var director := get_tree().current_scene.get_node_or_null("TutorialDirector") as TutorialDirector
	_check(director != null, "el tutorial esta activo")
	if director != null:
		_check(director.current_step() == TutorialDirector.Step.MOVE, "empieza por moverse")
		director.force_advance()
		_check(get_tree().current_scene.get_node("%Enemies").get_child_count() == 1, "aparece el muneco")
		director.force_advance()
		director.force_advance()
		await _wait(0.2)
		director.force_advance()
		await _wait(0.2)
		_check(director.current_step() == TutorialDirector.Step.FIGHT, "llega al duelo final")
		var player := get_tree().current_scene.get_node("%Player") as Combatant
		player.take_damage(int(player.health.max_health * 0.9))
		_check(player.is_alive(), "en el tutorial no se puede morir")
		var rival: Combatant = null
		for enemy in get_tree().current_scene.get_node("%Enemies").get_children():
			if enemy is Combatant and (enemy as Combatant).is_alive() and not enemy.is_queued_for_deletion():
				rival = enemy
		_check(rival != null, "aparece el rival de practica")
		if rival != null:
			rival.take_damage(9999)
		await _wait(0.5)
		_check(director.current_step() == TutorialDirector.Step.DONE, "termina al vencer")
		_check(PlayerProfile.tutorial_done and PlayerProfile.coins >= PlayerProfile.TUTORIAL_COINS, "marca el tutorial y da la recompensa")
		var finish := director.find_child("FinishButton", true, false) as Button
		finish.pressed.emit()
	await _wait(1.0)
	_check(_scene_name() == "Lobby", "termina en la pantalla de inicio")
	_check(GameState.selected_mode == GameState.GameMode.PVP_BOT, "el modo vuelve a duelo")

	# --- Inicio -> JUGAR ---
	var play: Button = get_tree().current_scene.get_node("%PlayButton")
	play.pressed.emit()
	await _wait(0.6)
	_check(_scene_name() == "LoadingScreen", "JUGAR pasa por la carga")
	await _wait(3.0)
	_check(_scene_name() == "ArenaTest", "y entra al duelo")
	var hud: MatchHud = get_tree().current_scene.get_node("%HUD")
	await _wait(3.0)
	var enemies := get_tree().current_scene.get_node("%Enemies").get_children()
	if not enemies.is_empty():
		(enemies[0] as Combatant).take_damage(9999)
	await _wait(2.0)
	_check(PlayerProfile.trophies == PlayerProfile.TROPHIES_WIN, "la victoria suma trofeos a la cuenta")
	hud.quit_requested.emit()
	await _wait(1.0)

	# --- Con cuenta, el arranque va al inicio ---
	SceneRouter.goto(&"main")
	await _wait(3.6)
	_check(_scene_name() == "Lobby", "con cuenta, arranca en el inicio")
	var options := get_tree().current_scene.get_node("%Options") as OptionsPanel
	options.open()
	_check(options.find_children("*", "TabContainer", true, false).size() == 1, "ajustes en pestanas")
	options.close()

	print("FirstRunSmokeTest: %s" % ("OK" if _failures == 0 else "%d FALLOS" % _failures))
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
