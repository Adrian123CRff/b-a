class_name HealthPanel
extends Control
## Panel de vida del HUD: retrato, nombre, barra con rastro de dano y cifra.
##
## El rastro claro (ghost) se queda un instante donde estaba la vida y
## luego baja: deja leer cuanto dano entro en el ultimo golpe.
## mirrored = true lo dibuja hacia la izquierda (panel del rival).
## Lee la vida en cada frame del combatiente que sigue (track), asi puede
## cambiar de objetivo en mitad de una oleada sin reconectar senales.

@export var mirrored: bool = false
@export var fill_color: Color = Color(0.29, 0.87, 0.5)
## Bajo esta fraccion de vida la barra se vuelve roja y late (solo jugador).
@export var low_health_pulse: bool = false

const LOW_FRACTION: float = 0.3
const GHOST_HOLD_SECONDS: float = 0.4
const GHOST_SPEED: float = 0.8
const FLASH_SECONDS: float = 0.25

var _combatant: Combatant
var _caption: String = ""
var _name: String = ""
var _portrait_color: Color = Color.WHITE
var _current: int = 0
var _maximum: int = 1
var _fraction: float = 1.0
var _ghost: float = 1.0
var _ghost_hold: float = 0.0
var _hit_flash: float = 0.0
var _heal_flash: float = 0.0
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Sigue a un combatiente (null = sin objetivo: solo se ve el titulo).
## caption es una linea extra opcional sobre el nombre (p. ej. la oleada).
func track(combatant: Combatant, team_color: Color, caption: String = "") -> void:
	fill_color = team_color
	_caption = caption
	if combatant == _combatant:
		return
	_combatant = combatant
	if combatant == null:
		_name = ""
		return
	_name = combatant.display_name
	_portrait_color = combatant.body_color
	_current = combatant.health.current_health
	_maximum = maxi(combatant.health.max_health, 1)
	_fraction = float(_current) / _maximum
	_ghost = _fraction
	_ghost_hold = 0.0


func _process(delta: float) -> void:
	_time += delta
	if is_instance_valid(_combatant):
		_name = _combatant.display_name
		_portrait_color = _combatant.body_color
		if _combatant.health.current_health != _current or _combatant.health.max_health != _maximum:
			_on_health_changed(_combatant.health.current_health, _combatant.health.max_health)
	elif _combatant != null:
		_combatant = null
		_name = ""
	_hit_flash = maxf(_hit_flash - delta, 0.0)
	_heal_flash = maxf(_heal_flash - delta, 0.0)
	if _ghost_hold > 0.0:
		_ghost_hold -= delta
	elif _ghost > _fraction:
		_ghost = maxf(_ghost - GHOST_SPEED * delta, _fraction)
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var h := size.y
	var panel := get_theme_stylebox(&"panel", &"HudPanel")
	if panel != null:
		draw_style_box(panel, Rect2(Vector2.ZERO, size))
	var caption_align := HORIZONTAL_ALIGNMENT_LEFT if not mirrored else HORIZONTAL_ALIGNMENT_RIGHT
	if not _caption.is_empty():
		draw_string_outline(font, Vector2(14.0, size.y + 22.0), _caption, caption_align, size.x - 28.0, 16, 5, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(14.0, size.y + 22.0), _caption, caption_align, size.x - 28.0, 16, Color(1.0, 0.85, 0.5))
	if _combatant == null:
		var idle := "Sin objetivo"
		draw_string(font, Vector2(0, h * 0.5 + 7.0), idle, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(1, 1, 1, 0.45))
		return

	# Retrato: circulo del color del personaje con su inicial.
	var portrait_radius := h * 0.36
	var portrait_center := Vector2(h * 0.5, h * 0.5)
	if mirrored:
		portrait_center.x = size.x - h * 0.5
	var ring := Color(1, 0.35, 0.35) if _hit_flash > 0.0 else Color(1, 1, 1, 0.85)
	draw_circle(portrait_center, portrait_radius + 3.0, ring)
	draw_circle(portrait_center, portrait_radius, _portrait_color.darkened(0.15))
	var initial := _name.substr(0, 1).to_upper()
	var initial_size := int(portrait_radius * 1.1)
	draw_string(font, portrait_center + Vector2(-portrait_radius, initial_size * 0.36), initial,
			HORIZONTAL_ALIGNMENT_CENTER, portrait_radius * 2.0, initial_size, Color.WHITE)

	# Zona de texto y barra.
	var left := h + 4.0 if not mirrored else 14.0
	var right := size.x - 14.0 if not mirrored else size.x - h - 4.0
	var width := right - left
	var name_size := 18
	var name_align := HORIZONTAL_ALIGNMENT_LEFT if not mirrored else HORIZONTAL_ALIGNMENT_RIGHT
	var text_y := h * 0.42
	draw_string_outline(font, Vector2(left, text_y), _name, name_align, width, name_size, 4, Color(0, 0, 0, 0.7))
	draw_string(font, Vector2(left, text_y), _name, name_align, width, name_size, Color.WHITE)
	var bar := Rect2(left, h * 0.52, width, h * 0.3)
	draw_rect(bar, Color(0.02, 0.02, 0.06, 0.9))
	var fill := _bar_color()
	_draw_fill(bar, _ghost, Color(1.0, 0.92, 0.75, 0.85))
	_draw_fill(bar, _fraction, fill)
	# Brillo superior para dar volumen a la barra.
	_draw_fill(Rect2(bar.position, Vector2(bar.size.x, bar.size.y * 0.35)), _fraction, Color(1, 1, 1, 0.18))
	if _heal_flash > 0.0:
		draw_rect(bar, Color(0.5, 1.0, 0.6, _heal_flash / FLASH_SECONDS * 0.5))
	# Marcas cada 25% de vida, para leer de un vistazo.
	for k in range(1, 4):
		var x := bar.position.x + bar.size.x * k / 4.0
		draw_line(Vector2(x, bar.position.y), Vector2(x, bar.end.y), Color(0, 0, 0, 0.45), 2.0)
	draw_rect(bar, Color(1, 1, 1, 0.25), false, 1.5)
	# Cifra dentro de la barra, legible sobre cualquier color.
	var hp_text := "%d / %d" % [_current, _maximum]
	var hp_pos := Vector2(bar.position.x, bar.position.y + bar.size.y * 0.5 + 5.5)
	draw_string_outline(font, hp_pos, hp_text, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 15, 4, Color(0, 0, 0, 0.85))
	draw_string(font, hp_pos, hp_text, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 15, Color.WHITE)


func _draw_fill(bar: Rect2, fraction: float, color: Color) -> void:
	var fill_width := bar.size.x * clampf(fraction, 0.0, 1.0)
	if fill_width <= 0.0:
		return
	var x := bar.position.x if not mirrored else bar.end.x - fill_width
	draw_rect(Rect2(x, bar.position.y, fill_width, bar.size.y), color)


func _bar_color() -> Color:
	if _fraction > LOW_FRACTION:
		return fill_color
	var low := Color(0.95, 0.3, 0.3)
	if low_health_pulse:
		var pulse := 0.5 + 0.5 * sin(_time * 9.0)
		return low.lerp(Color(1.0, 0.7, 0.7), pulse * 0.6)
	return low


func _on_health_changed(current: int, maximum: int) -> void:
	var previous := _current
	_current = current
	_maximum = maxi(maximum, 1)
	_fraction = float(current) / _maximum
	if current < previous:
		_hit_flash = FLASH_SECONDS
		_ghost_hold = GHOST_HOLD_SECONDS
	elif current > previous:
		_heal_flash = FLASH_SECONDS
		_ghost = _fraction
	if _ghost < _fraction:
		_ghost = _fraction
