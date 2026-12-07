class_name ClassCard
extends Button
## Tarjeta de una clase en el selector de personaje.
##
## Es un Button en modo interruptor: el tema da los estados normal,
## pulsado (seleccionada) y foco. El retrato es provisional (silueta del
## color de la clase) hasta que existan los sprites del personaje.

const CARD_SIZE: Vector2 = Vector2(220, 300)
const MAX_DIFFICULTY: int = 3

var class_data: ClassData
## Nivel del jugador con esta clase (0 = no se muestra).
var level: int = 0

var _time: float = 0.0


func _ready() -> void:
	toggle_mode = true
	custom_minimum_size = CARD_SIZE
	focus_mode = Control.FOCUS_ALL
	set_meta(&"sfx", &"ui_select")
	toggled.connect(func(_on: bool) -> void: queue_redraw())


func _process(delta: float) -> void:
	if button_pressed:
		_time += delta
		queue_redraw()


func _draw() -> void:
	if class_data == null:
		return
	var font := get_theme_default_font()
	var color := class_data.body_color
	var center := Vector2(size.x * 0.5, 118.0)
	var bob := sin(_time * 3.0) * 4.0 if button_pressed else 0.0

	# Halo y pedestal
	draw_circle(center, 78.0, Color(color, 0.16 if button_pressed else 0.08))
	draw_set_transform(Vector2(center.x, center.y + 62.0), 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2.ZERO, 54.0, Color(0, 0, 0, 0.35))
	draw_arc(Vector2.ZERO, 54.0, 0.0, TAU, 40, Color(color, 0.8), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Silueta provisional: cabeza, capa y ojos.
	var body_top := center + Vector2(0, -14 + bob)
	var cloak := PackedVector2Array([
		body_top + Vector2(-20, 0), body_top + Vector2(20, 0),
		body_top + Vector2(36, 76), body_top + Vector2(-36, 76)])
	draw_colored_polygon(cloak, color.darkened(0.25))
	draw_circle(body_top + Vector2(0, -16), 22.0, color)
	draw_circle(body_top + Vector2(-7, -16), 3.5, Color.WHITE)
	draw_circle(body_top + Vector2(7, -16), 3.5, Color.WHITE)

	if level > 0:
		var badge := Vector2(size.x - 34.0, 30.0)
		draw_circle(badge, 20.0, Color(0.05, 0.05, 0.1, 0.85))
		draw_arc(badge, 20.0, 0.0, TAU, 24, Color(1.0, 0.8, 0.3), 2.0, true)
		draw_string(font, Vector2(badge.x - 20.0, badge.y + 7.0), str(level), HORIZONTAL_ALIGNMENT_CENTER, 40.0, 20, Color(1.0, 0.85, 0.4))
		draw_string(font, Vector2(badge.x - 30.0, badge.y + 36.0), "nivel", HORIZONTAL_ALIGNMENT_CENTER, 60.0, 12, Color(1, 1, 1, 0.6))

	# Textos
	draw_string(font, Vector2(0, 228), class_data.display_name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, Color.WHITE)
	draw_string(font, Vector2(0, 254), class_data.role, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(0.75, 0.78, 0.9))

	# Dificultad en puntos
	var pip_y := 278.0
	var spacing := 18.0
	var start_x := size.x * 0.5 - spacing * (MAX_DIFFICULTY - 1) * 0.5
	for k in MAX_DIFFICULTY:
		var filled := k < class_data.difficulty
		var pip := Vector2(start_x + k * spacing, pip_y)
		if filled:
			draw_circle(pip, 6.0, Color(1.0, 0.8, 0.3))
		else:
			draw_arc(pip, 5.5, 0.0, TAU, 16, Color(1, 1, 1, 0.35), 2.0, true)
