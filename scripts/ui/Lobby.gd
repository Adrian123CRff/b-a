extends Control
## Lobby: elegir clase, ver su progreso y entrar a un modo de juego.
##
## Se construye por codigo (ver UiKit). Muestra el resultado de la
## partida anterior y guarda la clase elegida en el perfil.

var _class_buttons: Dictionary[StringName, Button] = {}
var _info_box: VBoxContainer
var _result_label: Label


func _ready() -> void:
	UiKit.background(self)
	var margin := UiKit.screen_margin(self)
	var root := UiKit.vbox(18)
	margin.add_child(root)

	var header := UiKit.hbox()
	root.add_child(header)
	var title := UiKit.label("NEXUS ARENA", 44, UiKit.ACCENT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_result_label = UiKit.label("", 20)
	_result_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_result_label)

	var columns := UiKit.hbox(18)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(columns)

	# Columna 1: clases.
	var classes_panel := UiKit.panel(260)
	columns.add_child(classes_panel)
	var classes_box := UiKit.vbox()
	classes_panel.add_child(classes_box)
	classes_box.add_child(UiKit.label("Clase", 22, UiKit.MUTED))
	for class_id in GameState.get_class_ids():
		var button := UiKit.button("")
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(0, 76)
		button.pressed.connect(_on_class_pressed.bind(class_id))
		classes_box.add_child(button)
		_class_buttons[class_id] = button

	# Columna 2: informacion de la clase elegida.
	var info_panel := UiKit.panel()
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(info_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	info_panel.add_child(scroll)
	_info_box = UiKit.vbox(8)
	_info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_info_box)

	# Columna 3: modos de juego.
	var modes_panel := UiKit.panel(300)
	columns.add_child(modes_panel)
	var modes_box := UiKit.vbox()
	modes_panel.add_child(modes_box)
	modes_box.add_child(UiKit.label("Jugar", 22, UiKit.MUTED))
	var pvp_button := UiKit.button("Duelo 1v1 (PvP)")
	pvp_button.pressed.connect(_on_play_pressed.bind(GameState.GameMode.PVP_BOT))
	modes_box.add_child(pvp_button)
	var pve_button := UiKit.button("Mazmorra: %s (PvE)" % GameState.DUNGEON.display_name, 18)
	pve_button.pressed.connect(_on_play_pressed.bind(GameState.GameMode.PVE_DUNGEON))
	modes_box.add_child(pve_button)
	var character_button := UiKit.button("Mi Personaje")
	character_button.pressed.connect(func() -> void: SceneRouter.goto(&"character"))
	modes_box.add_child(character_button)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	modes_box.add_child(spacer)
	var quit_button := UiKit.button("Salir")
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	# En movil la app se cierra desde el sistema; un boton Salir confunde.
	quit_button.visible = not OS.has_feature("mobile")
	modes_box.add_child(quit_button)

	_show_last_result()
	_refresh()
	pvp_button.grab_focus()


func _on_class_pressed(class_id: StringName) -> void:
	GameState.select_class(class_id)
	_refresh()


func _on_play_pressed(mode: int) -> void:
	GameState.selected_mode = mode
	SceneRouter.goto(&"arena")


func _show_last_result() -> void:
	match GameState.consume_match_result():
		GameState.MatchResult.VICTORY:
			_result_label.text = "Ultima partida: VICTORIA"
		GameState.MatchResult.DEFEAT:
			_result_label.text = "Ultima partida: DERROTA"
		_:
			_result_label.text = ""


func _refresh() -> void:
	for class_id in _class_buttons:
		var data := GameState.get_class_data(class_id)
		var button := _class_buttons[class_id]
		button.text = "%s\nNivel %d" % [data.display_name, GameState.get_level(class_id)]
		button.button_pressed = class_id == GameState.selected_class_id

	UiKit.clear(_info_box)
	var class_id := GameState.selected_class_id
	var data := GameState.get_class_data(class_id)
	var level := GameState.get_level(class_id)
	_info_box.add_child(UiKit.label(data.display_name, 30, UiKit.ACCENT))
	_info_box.add_child(UiKit.label("%s  ·  Dificultad %d/3" % [data.role, data.difficulty], 18, UiKit.MUTED))
	_info_box.add_child(UiKit.label(data.description, 17))

	var xp_needed := GameState.get_xp_to_next(class_id)
	var xp_text := "Nivel %d  ·  nivel maximo" % level if xp_needed == 0 \
			else "Nivel %d  ·  %d / %d XP" % [level, GameState.get_xp(class_id), xp_needed]
	_info_box.add_child(UiKit.label(xp_text, 20))
	if xp_needed > 0:
		var bar := ProgressBar.new()
		bar.max_value = xp_needed
		bar.value = GameState.get_xp(class_id)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 14)
		_info_box.add_child(bar)

	_info_box.add_child(UiKit.label("Habilidades", 20, UiKit.MUTED))
	for ability in data.base_abilities:
		var locked := ability.unlock_level > level
		var line := "[%s] %s - %s" % [ability.hotkey_label, ability.display_name, ability.description]
		if locked:
			line = "[%s] %s - se desbloquea en nivel %d" % [ability.hotkey_label, ability.display_name, ability.unlock_level]
		_info_box.add_child(UiKit.label(line, 16, UiKit.MUTED if locked else Color.WHITE))
