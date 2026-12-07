class_name UiKit
extends RefCounted
## Atajos para construir UI por codigo con un estilo comun.
##
## Las pantallas de menu se construyen por codigo para poder cambiarlas
## rapido sin pelear con el editor. Botones y paneles toman su estilo del
## tema global (art/ui/nexus_theme.tres); aqui solo hay atajos.

const BACKGROUND: Color = Color(0.07, 0.07, 0.1)
const PANEL: Color = Color(0.12, 0.12, 0.17)
const ACCENT: Color = Color(0.78, 0.68, 1.0)
const MUTED: Color = Color(1, 1, 1, 0.6)
## Alto minimo de cualquier boton: comodo para un dedo.
const BUTTON_HEIGHT: float = 60.0


## Fondo animado comun a todos los menus (ver MenuBackdrop).
static func background(parent: Control) -> void:
	var backdrop := MenuBackdrop.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(backdrop)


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
	# El estilo sale del tema global (art/ui/nexus_theme.tres).
	result.theme_type_variation = &"CardPanel"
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


## Marca con borde de acento el boton elegido de una fila de opciones.
static func style_choice_row(row: Container) -> void:
	for child in row.get_children():
		if child is Button and (child as Button).toggle_mode:
			var pressed := StyleBoxFlat.new()
			pressed.bg_color = Color(0.3, 0.2, 0.55)
			pressed.border_color = Color(0.85, 0.75, 1.0)
			pressed.set_border_width_all(3)
			pressed.set_corner_radius_all(10)
			(child as Button).add_theme_stylebox_override("pressed", pressed)
			(child as Button).add_theme_stylebox_override("hover_pressed", pressed)


## Caja de estilo "cartoon": relleno, borde oscuro grueso y sombra abajo,
## como los botones grandes de los brawlers moviles.
static func chunky_style(fill: Color, radius: int = 14, border: int = 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = fill.darkened(0.6)
	style.set_border_width_all(border)
	style.border_width_bottom = border + 4
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 4
	style.shadow_offset = Vector2(0, 3)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 10
	return style


## Boton grande de color con texto en negrita y contorno.
static func chunky_button(text: String, fill: Color, font_size: int = 26, text_color: Color = Color.WHITE) -> Button:
	var result := Button.new()
	result.text = text
	var normal := chunky_style(fill)
	var hover := chunky_style(fill.lightened(0.12))
	var pressed := chunky_style(fill.darkened(0.12))
	pressed.border_width_bottom = 4
	pressed.content_margin_top = 12
	result.add_theme_stylebox_override("normal", normal)
	result.add_theme_stylebox_override("hover", hover)
	result.add_theme_stylebox_override("pressed", pressed)
	result.add_theme_stylebox_override("hover_pressed", pressed)
	result.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	result.add_theme_font_size_override("font_size", font_size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		result.add_theme_color_override(state, text_color)
	result.add_theme_color_override("font_outline_color", fill.darkened(0.7))
	result.add_theme_constant_override("outline_size", 6 if text_color == Color.WHITE else 0)
	return result


## Logo de Nexus Arena: dos lineas con contorno grueso, dorado y violeta.
static func logo(font_size: int = 64) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -int(font_size * 0.32))
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for line: Array in [["NEXUS", Color(1.0, 0.82, 0.32), Color(0.32, 0.16, 0.05)],
			["ARENA", Color(0.78, 0.55, 1.0), Color(0.16, 0.06, 0.3)]]:
		var label := Label.new()
		label.text = line[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", font_size)
		label.add_theme_color_override("font_color", line[1])
		label.add_theme_color_override("font_outline_color", line[2])
		label.add_theme_constant_override("outline_size", maxi(int(font_size * 0.22), 6))
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		label.add_theme_constant_override("shadow_offset_y", int(font_size * 0.08))
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(label)
	return box


## Primer frame de una animacion de SpriteFrames (retratos, avatares).
static func portrait(frames: SpriteFrames, animation: StringName = &"idle") -> Texture2D:
	if frames == null:
		return null
	if not frames.has_animation(animation):
		var names := frames.get_animation_names()
		if names.is_empty():
			return null
		animation = StringName(names[0])
	if frames.get_frame_count(animation) == 0:
		return null
	return frames.get_frame_texture(animation, 0)
