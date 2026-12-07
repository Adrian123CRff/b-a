class_name OptionsPanel
extends Control
## Ventana de opciones: volumenes y preferencias tactiles.
##
## Se usa desde el menu principal y desde la pausa (procesa siempre,
## asi funciona con el arbol pausado). Lee y escribe en GameSettings;
## los cambios se aplican y guardan al momento.

signal closed

const VOLUME_ROWS: Array[Array] = [
	[&"master_volume", "Volumen general"],
	[&"music_volume", "Música"],
	[&"sfx_volume", "Efectos"],
]
const TOGGLE_ROWS: Array[Array] = [
	[&"vibration", "Vibración al recibir daño"],
	[&"show_control_hints", "Mostrar ayuda de controles"],
]
## Solo tiene sentido en moviles.
const MOBILE_ONLY: Array[StringName] = [&"vibration"]
const PREVIEW_INTERVAL_SECONDS: float = 0.15

@onready var _rows: VBoxContainer = %Rows
@onready var _close_button: Button = %CloseButton
@onready var _panel: Control = %Panel

var _last_preview: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	_close_button.pressed.connect(close)
	for row in VOLUME_ROWS:
		_add_volume_row(row[0], row[1])
	for row in TOGGLE_ROWS:
		if row[0] in MOBILE_ONLY and not OS.has_feature("mobile"):
			continue
		_add_toggle_row(row[0], row[1])


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open() -> void:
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


func _add_volume_row(key: StringName, text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(190, 0)
	row.add_child(label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = float(GameSettings.get_value(key))
	# Alto generoso: el dedo necesita mas area que el raton.
	slider.custom_minimum_size = Vector2(260, 48)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)

	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(64, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.theme_type_variation = &"MutedLabel"
	value_label.text = _percent(slider.value)
	row.add_child(value_label)

	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = _percent(value)
		GameSettings.set_value(key, value)
		_preview(key))
	_rows.add_child(row)


func _add_toggle_row(key: StringName, text: String) -> void:
	var toggle := CheckButton.new()
	toggle.text = text
	toggle.button_pressed = bool(GameSettings.get_value(key))
	toggle.custom_minimum_size = Vector2(0, 52)
	toggle.toggled.connect(func(on: bool) -> void:
		GameSettings.set_value(key, on)
		if key == &"vibration" and on:
			Input.vibrate_handheld(60))
	_rows.add_child(toggle)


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
