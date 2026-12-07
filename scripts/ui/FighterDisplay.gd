class_name FighterDisplay
extends Control
## Personaje en exhibicion: sprite animado grande sobre un circulo runico
## (y, si se pide, un pedestal de piedra con haz de luz).
##
## Lo usan la pantalla de inicio (personaje destacado), la creacion de
## perfil y la pantalla de carga (dos luchadores enfrentados). Solo
## necesita un SpriteFrames: cualquier clase o enemigo con arte sirve.
## Tocarlo hace que el personaje haga una accion (ataque o hechizo).

signal tapped


@export var frames: SpriteFrames:
	set(value):
		frames = value
		_refresh()
@export var pixel_scale: float = 5.0
@export var flip: bool = false:
	set(value):
		flip = value
		if _sprite != null:
			_sprite.flip_h = value
@export var rune_color: Color = Color(0.72, 0.45, 1.0)
@export var show_pedestal: bool = false
## Cada cuantos segundos hace una accion sola (0 = nunca).
@export var idle_action_interval: float = 0.0
## Distancia de los pies al borde inferior del control.
@export var feet_margin: float = 40.0

var _sprite: AnimatedSprite2D
var _time: float = 0.0
var _next_action: float = 0.0
var _action_cursor: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_sprite = AnimatedSprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	_sprite.animation_finished.connect(_on_animation_finished)
	resized.connect(_place_sprite)
	_next_action = idle_action_interval * randf_range(0.5, 1.0)
	_refresh()


func _process(delta: float) -> void:
	_time += delta
	if idle_action_interval > 0.0 and is_visible_in_tree():
		_next_action -= delta
		if _next_action <= 0.0:
			_next_action = idle_action_interval
			play_action()
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var press: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed)
	if press:
		play_action()
		tapped.emit()
		accept_event()


## Ataque o hechizo: va rotando entre las animaciones que tenga.
func play_action() -> void:
	if frames == null or _sprite == null:
		return
	# Acciones: "attack" y cualquier "cast_*" que tenga el personaje.
	var available: Array[StringName] = []
	for anim in frames.get_animation_names():
		if anim == "attack" or anim.begins_with("cast_"):
			available.append(StringName(anim))
	if available.is_empty():
		return
	var anim := available[_action_cursor % available.size()]
	_action_cursor += 1
	_sprite.play(anim)


func feet_position() -> Vector2:
	return Vector2(size.x * 0.5, size.y - feet_margin)


func _refresh() -> void:
	if _sprite == null:
		return
	_sprite.sprite_frames = frames
	_sprite.flip_h = flip
	_sprite.scale = Vector2.ONE * pixel_scale
	if frames != null and frames.has_animation(&"idle"):
		_sprite.play(&"idle")
	_place_sprite()


func _place_sprite() -> void:
	if _sprite == null:
		return
	var frame_height := CharacterVisual.frames_height(frames)
	# El arte 64x80 del GDD es mas alto: se baja la escala para que ocupe
	# lo mismo que el antiguo (64x48) en la pantalla.
	var display_scale := pixel_scale
	if frame_height > CharacterVisual.TALL_FRAME_MIN:
		display_scale = maxf(1.0, roundf(pixel_scale * 0.8))
	_sprite.scale = Vector2.ONE * display_scale
	_sprite.position = feet_position() - Vector2(0, (CharacterVisual.feet_row(frame_height) - frame_height * 0.5) * display_scale)


func _on_animation_finished() -> void:
	if frames != null and frames.has_animation(&"idle"):
		_sprite.play(&"idle")


func _draw() -> void:
	var feet := feet_position()
	var radius := 20.0 * pixel_scale
	if show_pedestal:
		_draw_pedestal(feet, radius)
	_draw_rune_circle(feet, radius * (1.55 if show_pedestal else 1.0))


func _draw_rune_circle(center: Vector2, radius: float) -> void:
	var squash := Vector2(1.0, 0.34)
	var pulse := 0.75 + 0.25 * sin(_time * 2.2)
	draw_set_transform(center, 0.0, squash)
	draw_circle(Vector2.ZERO, radius * 1.05, Color(rune_color, 0.12 * pulse))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, Color(rune_color, 0.85 * pulse), 4.0, true)
	draw_arc(Vector2.ZERO, radius * 0.78, 0.0, TAU, 64, Color(rune_color, 0.55 * pulse), 2.0, true)
	# Glifos: marcas que giran entre los dos anillos.
	var glyphs := 12
	for i in glyphs:
		var angle := _time * 0.35 + TAU * i / glyphs
		var dir := Vector2(cos(angle), sin(angle))
		var a := dir * radius * 0.82
		var b := dir * radius * 0.96
		var side := Vector2(-dir.y, dir.x) * radius * 0.035
		draw_line(a, b, Color(rune_color.lightened(0.3), 0.9 * pulse), 3.0, true)
		draw_line(b - side, b + side, Color(rune_color.lightened(0.3), 0.7 * pulse), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_pedestal(feet: Vector2, radius: float) -> void:
	# Haz de luz desde arriba.
	var beam_top := feet.y - radius * 4.2
	var beam := PackedVector2Array([
		Vector2(feet.x - radius * 0.45, beam_top), Vector2(feet.x + radius * 0.45, beam_top),
		Vector2(feet.x + radius * 1.1, feet.y), Vector2(feet.x - radius * 1.1, feet.y)])
	var glow := Color(rune_color, 0.0)
	draw_polygon(beam, PackedColorArray([glow, glow, Color(rune_color, 0.22), Color(rune_color, 0.22)]))
	# Dos escalones de piedra (elipses) bajo los pies.
	var stone := Color(0.24, 0.23, 0.32)
	for step: Array in [[1.35, 34.0, 0.8], [1.05, 18.0, 1.0]]:
		var w: float = radius * step[0]
		var h: float = step[1]
		var top := feet.y + 6.0 - (h if step[2] == 1.0 else 0.0)
		draw_set_transform(Vector2(feet.x, top + h), 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, w, stone.darkened(0.45))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(Rect2(feet.x - w, top, w * 2.0, h), stone.darkened(0.25 * step[2]))
		draw_set_transform(Vector2(feet.x, top), 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, w, stone.lightened(0.08 * step[2]))
		draw_arc(Vector2.ZERO, w, 0.0, TAU, 48, Color(rune_color, 0.35), 2.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Gema frontal.
	var gem_center := Vector2(feet.x, feet.y + 30.0)
	var gem := PackedVector2Array([gem_center + Vector2(0, -12), gem_center + Vector2(9, 0),
			gem_center + Vector2(0, 12), gem_center + Vector2(-9, 0)])
	draw_colored_polygon(gem, rune_color.lightened(0.15 + 0.15 * sin(_time * 3.0)))
