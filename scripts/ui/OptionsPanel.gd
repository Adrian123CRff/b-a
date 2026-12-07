class_name OptionsPanel
extends Control
## Ajustes del juego, en pestañas: Audio, Gráficos, Controles y Juego.
##
## Se usa desde la pantalla de inicio y desde la pausa (procesa siempre,
## asi funciona con el arbol pausado). Lee y escribe en GameSettings; los
## cambios se aplican y guardan al momento. La pestaña Juego incluye la
## cuenta (nombre, repetir tutorial, borrar progreso) salvo en partida.

signal closed
## El jugador pidio repetir el tutorial (solo fuera de partida).
signal tutorial_requested

const PREVIEW_INTERVAL_SECONDS: float = 0.15
const TAB_HEIGHT: float = 360.0

## Falso dentro de una partida: oculta las opciones de cuenta.
var allow_account: bool = true

@onready var _rows: VBoxContainer = %Rows
@onready var _close_button: Button = %CloseButton
@onready var _panel: Control = %Panel

var _last_preview: float = 0.0
var _tabs: TabContainer
var _delete_armed: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_panel.custom_minimum_size.x = 780
	_close_button.pressed.connect(close)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
	_build()
	show()
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2(0.92, 0.92)
	_panel.modulate.a = 0.0
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_panel, "scale", Vector2.ONE, 0.2)
	tween.tween_property(_panel, "modulate:a", 1.0, 0.15)
	if not DisplayServer.is_touchscreen_available():
		_close_button.grab_focus()


func close() -> void:
	if not visible:
		return
	hide()
	closed.emit()


## Abre directamente una pestaña (0 Audio, 1 Graficos, 2 Controles, 3 Juego).
func open_tab(index: int) -> void:
	open()
	_tabs.current_tab = clampi(index, 0, _tabs.get_tab_count() - 1)


# --- Construccion ---------------------------------------------------------------

func _build() -> void:
	var previous_tab := _tabs.current_tab if _tabs != null else 0
	UiKit.clear(_rows)
	_delete_armed = false
	_tabs = TabContainer.new()
	_tabs.custom_minimum_size = Vector2(0, TAB_HEIGHT)
	_tabs.add_theme_font_size_override("font_size", 22)
	_rows.add_child(_tabs)

	var audio := _add_tab(tr("Audio"))
	_add_slider(audio, &"master_volume", "Volumen general", 0.0, 1.0, true)
	_add_slider(audio, &"music_volume", "Música", 0.0, 1.0, true)
	_add_slider(audio, &"sfx_volume", "Efectos e interfaz", 0.0, 1.0, true)

	var graphics := _add_tab(tr("Gráficos"))
	_add_choice(graphics, &"graphics_quality", "Calidad", [
		[GameSettings.Quality.LOW, "Baja"], [GameSettings.Quality.MEDIUM, "Media"], [GameSettings.Quality.HIGH, "Alta"]])
	_add_note(graphics, "Baja: menos partículas y luces. Recomendada en móviles antiguos o para ahorrar batería.")
	var fps_options: Array = []
	for fps in GameSettings.FPS_OPTIONS:
		fps_options.append([fps, str(fps)])
	_add_choice(graphics, &"max_fps", "Límite de FPS", fps_options)
	_add_toggle(graphics, &"show_fps", "Mostrar contador de FPS")
	_add_toggle(graphics, &"screen_shake", "Temblor de pantalla")
	_add_toggle(graphics, &"damage_numbers", "Números de daño")

	var controls := _add_tab(tr("Controles"))
	_add_choice(controls, &"joystick_mode", "Joystick", [
		[GameSettings.JoystickMode.FLOATING, "Flotante"], [GameSettings.JoystickMode.FIXED, "Fijo"]])
	_add_note(controls, "Flotante: aparece donde apoyas el pulgar. Fijo: siempre en la misma esquina.")
	_add_slider(controls, &"controls_scale", "Tamaño de controles", 0.8, 1.3, true)
	_add_slider(controls, &"controls_opacity", "Opacidad de controles", 0.4, 1.0, true)
	_add_toggle(controls, &"left_handed", "Modo zurdo (joystick a la derecha)")
	if OS.has_feature("mobile"):
		_add_toggle(controls, &"vibration", "Vibración al recibir daño")

	var game := _add_tab(tr("Juego"))
	var languages: Array = []
	for code: String in GameSettings.LANGUAGES:
		languages.append([code, GameSettings.LANGUAGES[code]])
	_add_choice(game, &"language", "Idioma", languages)
	_add_toggle(game, &"show_control_hints", "Mostrar ayuda de controles")
	var reset := Button.new()
	reset.text = tr("Restablecer ajustes")
	reset.custom_minimum_size = Vector2(0, 56)
	reset.pressed.connect(func() -> void:
		GameSettings.reset_to_defaults()
		_build.call_deferred())
	game.add_child(reset)
	if allow_account:
		_add_account_section(game)
	_tabs.current_tab = clampi(previous_tab, 0, _tabs.get_tab_count() - 1)


func _add_tab(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tabs.add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 14)
	scroll.add_child(margin)
	var box := UiKit.vbox(12)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(box)
	return box


func _add_slider(parent: Control, key: StringName, text: String, min_value: float, max_value: float, percent: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var label := Label.new()
	label.text = tr(text)
	label.custom_minimum_size = Vector2(250, 0)
	row.add_child(label)

	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = 0.05
	slider.value = float(GameSettings.get_value(key))
	# Alto generoso: el dedo necesita mas area que el raton.
	slider.custom_minimum_size = Vector2(240, 48)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)

	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(70, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.theme_type_variation = &"MutedLabel"
	value_label.text = _percent(slider.value) if percent else str(slider.value)
	row.add_child(value_label)

	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = _percent(value) if percent else str(value)
		GameSettings.set_value(key, value)
		_preview(key))
	parent.add_child(row)


func _add_toggle(parent: Control, key: StringName, text: String) -> void:
	var toggle := CheckButton.new()
	toggle.text = tr(text)
	toggle.button_pressed = bool(GameSettings.get_value(key))
	toggle.custom_minimum_size = Vector2(0, 52)
	toggle.toggled.connect(func(on: bool) -> void:
		GameSettings.set_value(key, on)
		if key == &"vibration" and on:
			Input.vibrate_handheld(60))
	parent.add_child(toggle)


## Fila de botones excluyentes. options: [[valor, texto], ...].
func _add_choice(parent: Control, key: StringName, text: String, options: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label := Label.new()
	label.text = tr(text)
	label.custom_minimum_size = Vector2(250, 0)
	row.add_child(label)
	var group := ButtonGroup.new()
	var current: Variant = GameSettings.get_value(key)
	for option: Array in options:
		var button := Button.new()
		button.text = tr(option[1])
		button.toggle_mode = true
		button.button_group = group
		button.custom_minimum_size = Vector2(96, 52)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.button_pressed = option[0] == current
		var value: Variant = option[0]
		button.pressed.connect(func() -> void:
			GameSettings.set_value(key, value)
			# El idioma cambia los textos de este mismo panel.
			if key == &"language":
				_build.call_deferred())
		row.add_child(button)
	UiKit.style_choice_row(row)
	parent.add_child(row)


func _add_note(parent: Control, text: String) -> void:
	var note := Label.new()
	note.text = tr(text)
	note.theme_type_variation = &"MutedLabel"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(note)


func _add_account_section(parent: Control) -> void:
	var header := Label.new()
	header.text = tr("Cuenta")
	header.theme_type_variation = &"HeaderLabel"
	header.add_theme_font_size_override("font_size", 26)
	parent.add_child(header)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	var name_edit := LineEdit.new()
	name_edit.text = PlayerProfile.player_name
	name_edit.max_length = PlayerProfile.NAME_MAX
	name_edit.custom_minimum_size = Vector2(0, 52)
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(name_edit)
	var rename := Button.new()
	rename.text = tr("Cambiar nombre")
	rename.custom_minimum_size = Vector2(200, 52)
	name_row.add_child(rename)
	parent.add_child(name_row)
	var feedback := Label.new()
	feedback.theme_type_variation = &"MutedLabel"
	parent.add_child(feedback)
	rename.pressed.connect(func() -> void:
		var error := PlayerProfile.validate_name(name_edit.text)
		if error.is_empty():
			PlayerProfile.rename(name_edit.text)
			feedback.text = tr("Nombre guardado.")
		else:
			feedback.text = tr(error)
			SoundManager.play_ui(&"ui_error"))

	var tutorial := Button.new()
	tutorial.text = tr("Repetir tutorial")
	tutorial.custom_minimum_size = Vector2(0, 56)
	tutorial.pressed.connect(func() -> void:
		close()
		tutorial_requested.emit())
	parent.add_child(tutorial)

	var delete := Button.new()
	delete.text = tr("Borrar cuenta y progreso")
	delete.custom_minimum_size = Vector2(0, 56)
	delete.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55))
	delete.set_meta(&"sfx", &"ui_back")
	delete.pressed.connect(func() -> void:
		# Dos toques: el primero arma, el segundo borra.
		if not _delete_armed:
			_delete_armed = true
			delete.text = tr("¿Seguro? Toca otra vez para borrar todo")
			return
		PlayerProfile.delete_everything()
		close()
		SceneRouter.goto(&"main"))
	parent.add_child(delete)


## Al mover el volumen de efectos se oye un ejemplo, sin saturar.
func _preview(key: StringName) -> void:
	if key != &"sfx_volume" and key != &"master_volume":
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_preview < PREVIEW_INTERVAL_SECONDS:
		return
	_last_preview = now
	SoundManager.play_sfx(&"hit", 0.0)


func _percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)
