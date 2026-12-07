extends Node
## Captura las pantallas del flujo de primera vez en user://shots/ (para
## revisar el diseno sin movil). Necesita pantalla (xvfb-run en Linux):
## godot --rendering-driver opengl3 res://tests/ScreenshotTour.tscn

var _dir: String = ""


func _ready() -> void:
	get_tree().current_scene = null
	_dir = OS.get_environment("SHOTS_DIR") if OS.has_environment("SHOTS_DIR") else "user://shots"
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _run() -> void:
	GameState.persist = false
	GameState.reset_progress()
	PlayerProfile.persist = false
	PlayerProfile.reset()
	SceneRouter.goto(&"main")
	await _wait(1.4)
	await _shot("1_carga")
	await _wait(2.5)
	await _shot("2_perfil_nombre")
	var create := get_tree().current_scene
	(create.get(&"_name_edit") as LineEdit).text = "DarkG"
	create.call(&"_confirm_name")
	await _wait(1.2)
	await _shot("3_perfil_personaje")
	create.call(&"_confirm_hero")
	await _wait(1.6)
	await _shot("4_carga_tutorial")
	await _wait(5.5)
	await _shot("5_tutorial_mover")
	var director := get_tree().current_scene.get_node("TutorialDirector") as TutorialDirector
	director.force_advance()
	await _wait(1.0)
	await _shot("6_tutorial_atacar")
	for i in 4:
		director.force_advance()
		await _wait(0.3)
	await _wait(0.6)
	await _shot("7_tutorial_fin")
	(director.find_child("FinishButton", true, false) as Button).pressed.emit()
	await _wait(1.5)
	PlayerProfile.claim_daily()
	await _wait(0.5)
	await _shot("8_inicio")
	var options := get_tree().current_scene.get_node("%Options") as OptionsPanel
	for tab in 4:
		options.open_tab(tab)
		await _wait(0.4)
		await _shot("9_ajustes_%d" % tab)
	options.close()
	GameSettings.set_value(&"language", "en")
	SceneRouter.goto(&"lobby")
	await _wait(1.2)
	await _shot("10_inicio_ingles")
	GameSettings.set_value(&"language", "es")
	GameState.selected_class_id = &"shadowblade"
	SceneRouter.goto(&"main")
	await _wait(2.0)
	await _shot("11_carga_2")
	await _wait(2.0)
	await _shot("12_inicio_otro_personaje")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir.path_join(shot_name + ".png"))
