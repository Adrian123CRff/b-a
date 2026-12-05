class_name VirtualJoystick
extends Control
## Joystick flotante para el pulgar izquierdo.
##
## Ocupa una zona invisible de la pantalla y aparece donde se apoya el
## dedo. Sigue un indice de toque concreto, asi que funciona a la vez que
## se pulsan botones de habilidad con el otro pulgar (multitouch).
## En PC tambien responde al raton real, util para probar sin movil.

const NO_TOUCH: int = -1
## Indice ficticio para el raton, que no tiene indice de toque.
const MOUSE_INDEX: int = -100

@export var radius: float = 90.0
## Fraccion del radio que se ignora para evitar derivas con el dedo quieto.
@export_range(0.0, 0.9) var dead_zone: float = 0.15
@export var base_color: Color = Color(1, 1, 1, 0.16)
@export var knob_color: Color = Color(1, 1, 1, 0.55)

var _touch_index: int = NO_TOUCH
var _center: Vector2 = Vector2.ZERO
var _knob: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_press(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_handle_drag(event.index, event.position)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_press(MOUSE_INDEX, event.position, event.pressed)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		_handle_drag(MOUSE_INDEX, event.position)


func _draw() -> void:
	if not is_active():
		# Fantasma en reposo: indica al jugador donde poner el pulgar.
		var rest := _rest_center()
		draw_circle(rest, radius, Color(base_color, base_color.a * 0.5))
		draw_circle(rest, radius * 0.42, Color(knob_color, knob_color.a * 0.35))
		return
	draw_circle(_center, radius, base_color)
	draw_arc(_center, radius, 0.0, TAU, 48, Color(knob_color, 0.35), 2.0, true)
	draw_circle(_center + _knob, radius * 0.42, knob_color)


func is_active() -> bool:
	return _touch_index != NO_TOUCH


## Direccion de -1 a 1, con zona muerta aplicada.
func get_output() -> Vector2:
	if not is_active():
		return Vector2.ZERO
	var value := _knob / radius
	if value.length() < dead_zone:
		return Vector2.ZERO
	return value.limit_length(1.0)


func _handle_press(index: int, screen_position: Vector2, pressed: bool) -> void:
	if pressed:
		if is_active() or not is_visible_in_tree():
			return
		if not get_global_rect().has_point(screen_position):
			return
		_touch_index = index
		_center = screen_position - global_position
		_knob = Vector2.ZERO
		get_viewport().set_input_as_handled()
		queue_redraw()
	elif index == _touch_index:
		_touch_index = NO_TOUCH
		_knob = Vector2.ZERO
		get_viewport().set_input_as_handled()
		queue_redraw()


func _handle_drag(index: int, screen_position: Vector2) -> void:
	if index != _touch_index:
		return
	_knob = (screen_position - global_position - _center).limit_length(radius)
	get_viewport().set_input_as_handled()
	queue_redraw()


func _rest_center() -> Vector2:
	return Vector2(radius + 48.0, size.y - radius - 48.0)
