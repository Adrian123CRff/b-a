class_name UiKit
extends RefCounted
## Atajos para construir UI por codigo con un estilo comun.
##
## Las pantallas de menu se construyen por codigo para poder cambiarlas
## rapido sin pelear con el editor; cuando el arte final llegue, se puede
## pasar a escenas con un Theme sin tocar la logica.

const BACKGROUND: Color = Color(0.07, 0.07, 0.1)
const PANEL: Color = Color(0.12, 0.12, 0.17)
const ACCENT: Color = Color(1.0, 0.85, 0.35)
const MUTED: Color = Color(1, 1, 1, 0.6)
## Alto minimo de cualquier boton: comodo para un dedo.
const BUTTON_HEIGHT: float = 60.0


static func background(parent: Control) -> void:
	var rect := ColorRect.new()
	rect.color = BACKGROUND
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)


static func label(text: String, font_size: int = 18, color: Color = Color.WHITE) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return result


static func button(text: String, font_size: int = 20) -> Button:
	var result := Button.new()
	result.text = text
	result.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
	result.add_theme_font_size_override("font_size", font_size)
	# Estado "pulsado" visible: los botones de eleccion (clase, talento,
	# pestana) se distinguen por un borde dorado, no solo por oscurecerse.
	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color(0.24, 0.21, 0.1)
	pressed.border_color = ACCENT
	pressed.set_border_width_all(2)
	pressed.set_corner_radius_all(4)
	result.add_theme_stylebox_override("pressed", pressed)
	result.add_theme_color_override("font_pressed_color", ACCENT)
	return result


static func panel(min_width: float = 0.0) -> PanelContainer:
	var result := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.set_corner_radius_all(10)
	style.set_content_margin_all(18)
	result.add_theme_stylebox_override("panel", style)
	result.custom_minimum_size = Vector2(min_width, 0)
	return result


static func vbox(separation: int = 12) -> VBoxContainer:
	var result := VBoxContainer.new()
	result.add_theme_constant_override("separation", separation)
	return result


static func hbox(separation: int = 12) -> HBoxContainer:
	var result := HBoxContainer.new()
	result.add_theme_constant_override("separation", separation)
	return result


## Margen exterior de pantalla completa.
static func screen_margin(parent: Control, margin: int = 24) -> MarginContainer:
	var result := MarginContainer.new()
	result.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		result.add_theme_constant_override(side, margin)
	parent.add_child(result)
	return result


static func clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
