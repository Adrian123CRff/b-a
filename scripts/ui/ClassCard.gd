class_name ClassCard
extends Button
## Tarjeta de una clase en el selector de personaje.
##
## Es un Button en modo interruptor: el tema da los estados normal,
## pulsado (seleccionada) y foco. El retrato es el sprite animado de la
## clase (ClassData.sprite_frames); sin sprites, una silueta de su color.

const CARD_SIZE: Vector2 = Vector2(220, 300)
const MAX_DIFFICULTY: int = 3

var class_data: ClassData
## Nivel del jugador con esta clase (0 = no se muestra).
var level: int = 0

var _time: float = 0.0
var _sprite: AnimatedSprite2D


func _ready() -> void:
	toggle_mode = true
	custom_minimum_size = CARD_SIZE
	focus_mode = Control.FOCUS_ALL
	set_meta(&"sfx", &"ui_select")
	toggled.connect(_on_toggled)
	_setup_sprite.call_deferred()


## Escala del retrato y fila de los pies en el frame (ver CharacterVisual).
const PORTRAIT_SCALE: float = 3.0


func _setup_sprite() -> void:
	if class_data == null or class_data.sprite_frames == null:
		return
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = class_data.sprite_frames
	var frame_height := CharacterVisual.frames_height(class_data.sprite_frames)
	# El arte 64x80 del GDD es mas alto: a 3x se saldria de la tarjeta.
	var portrait_scale := PORTRAIT_SCALE if frame_height <= CharacterVisual.TALL_FRAME_MIN else PORTRAIT_SCALE - 1.0
	_sprite.scale = Vector2.ONE * portrait_scale
	var feet := Vector2(CARD_SIZE.x * 0.5, 118.0 + 62.0)
	_sprite.position = feet - Vector2(0, (CharacterVisual.feet_row(frame_height) - frame_height * 0.5) * portrait_scale)
	add_child(_sprite)
	_sprite.play(&"idle")
	queue_redraw()


func _on_toggled(on: bool) -> void:
	# Al elegirla, el personaje hace su ataque y vuelve a reposo.
	if _sprite != null and on and _sprite.sprite_frames.has_animation(&"attack"):
		_sprite.play(&"attack")
		_sprite.animation_finished.connect(func() -> void: _sprite.play(&"idle"), CONNECT_ONE_SHOT)
	queue_redraw()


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

	if _sprite != null:
		_draw_labels(font)
		return
	# Silueta provisional: cabeza, capa y ojos.
	var body_top := center + Vector2(0, -14 + bob)
	var cloak := PackedVector2Array([
		body_top + Vector2(-20, 0), body_top + Vector2(20, 0),
		body_top + Vector2(36, 76), body_top + Vector2(-36, 76)])
	draw_colored_polygon(cloak, color.darkened(0.25))
	draw_circle(body_top + Vector2(0, -16), 22.0, color)
	draw_circle(body_top + Vector2(-7, -16), 3.5, Color.WHITE)
	draw_circle(body_top + Vector2(7, -16), 3.5, Color.WHITE)

	_draw_labels(font)


func _draw_labels(font: Font) -> void:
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
