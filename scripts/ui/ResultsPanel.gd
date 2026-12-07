class_name ResultsPanel
extends Control
## Pantalla de resultados al terminar una partida: victoria o derrota,
## experiencia, subida de nivel y botin. Se construye por codigo.

signal continue_pressed

var _title: Label
var _details: Label
var _button: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 56)
	box.add_child(_title)

	_details = Label.new()
	_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_details.add_theme_font_size_override("font_size", 22)
	box.add_child(_details)

	_button = Button.new()
	_button.text = "Continuar"
	_button.custom_minimum_size = Vector2(0, 64)
	_button.pressed.connect(continue_pressed.emit)
	box.add_child(_button)


func show_report(report: Dictionary) -> void:
	var victory: bool = report.get("victory", false)
	_title.text = "VICTORIA" if victory else "DERROTA"
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35) if victory else Color(1.0, 0.45, 0.45))
	var lines: Array[String] = ["+%d de experiencia" % int(report.get("xp", 0))]
	if int(report.get("levels_gained", 0)) > 0:
		lines.append("Subiste a nivel %d" % int(report.get("level", 1)))
	var loot: GearData = report.get("loot") as GearData
	if loot != null:
		lines.append("Botin: %s (%s)" % [loot.display_name, loot.get_summary()])
	_details.text = "\n".join(lines)
	_button.grab_focus()
