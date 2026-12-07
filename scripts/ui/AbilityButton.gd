class_name AbilityButton
extends Control
## Boton circular de habilidad para el pulgar derecho.
##
## - Toque corto: lanzamiento con apuntado automatico.
## - Mantener y arrastrar: apuntado manual; se lanza al soltar.
## - Tras apuntar, volver al centro del boton y soltar cancela.
## Sigue su propio indice de toque, asi que funciona a la vez que el
## joystick. No lanza nada por si mismo: solo emite intenciones.

signal quick_cast(index: int)
signal aim_changed(index: int, aim: Vector2)
signal aim_released(index: int, aim: Vector2)
signal aim_cancelled(index: int)

const NO_TOUCH: int = -1
const MOUSE_INDEX: int = -100
## Arrastre en pixeles a partir del cual el toque pasa a ser apuntado.
const AIM_THRESHOLD: float = 26.0
## Arrastre que corresponde al alcance maximo de la habilidad.
const AIM_MAX_DRAG: float = 140.0
const FAIL_FLASH_SECONDS: float = 0.35
## Destello al terminar el cooldown: avisa sin mirar el numero.
const READY_PULSE_SECONDS: float = 0.45

var index: int = 0
var ability: AbilityData
var cooldowns: CooldownComponent

var _touch_index: int = NO_TOUCH
var _press_position: Vector2 = Vector2.ZERO
var _drag: Vector2 = Vector2.ZERO
var _aiming: bool = false
var _fail_flash: float = 0.0
var _ready_pulse: float = 0.0
var _was_ready: bool = true


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_fail_flash = maxf(_fail_flash - delta, 0.0)
	_ready_pulse = maxf(_ready_pulse - delta, 0.0)
	if ability != null and cooldowns != null:
		var now_ready := cooldowns.is_ready(ability.id)
		if now_ready and not _was_ready:
			_ready_pulse = READY_PULSE_SECONDS
		_was_ready = now_ready
	queue_redraw()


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
	if ability == null:
		return
	var center := size * 0.5
	var radius := _radius()
	# Al pulsar, el boton se hunde un poco: respuesta inmediata al dedo.
	if _touch_index != NO_TOUCH:
		radius *= 0.94
	var remaining := cooldowns.get_remaining(ability.id) if cooldowns != null else 0.0
	var is_ready := remaining <= 0.0
	var color := Color(ability.vfx_color, 1.0)

	draw_circle(center, radius, Color(0.06, 0.06, 0.1, 0.8))
	draw_circle(center, radius - 5.0, Color(color, 0.85 if is_ready else 0.28))
	if not is_ready:
		var fraction := cooldowns.get_fraction(ability.id, ability.cooldown)
		draw_arc(center, radius - 2.0, -PI * 0.5, -PI * 0.5 + TAU * fraction, 48, Color(1, 1, 1, 0.85), 4.0, true)

	var ring_color := Color(1, 1, 1, 0.35)
	if _fail_flash > 0.0:
		ring_color = Color(1.0, 0.3, 0.3, 1.0)
	elif _touch_index != NO_TOUCH:
		ring_color = Color(1, 1, 1, 0.95)
	draw_arc(center, radius, 0.0, TAU, 48, ring_color, 3.0, true)
	if _ready_pulse > 0.0:
		var t := 1.0 - _ready_pulse / READY_PULSE_SECONDS
		draw_arc(center, radius + 4.0 + t * 14.0, 0.0, TAU, 48, Color(color.lightened(0.5), 1.0 - t), 4.0, true)

	var font := get_theme_default_font()
	var main_text := ability.hotkey_label if is_ready else "%.1f" % remaining
	var main_size := int(radius * 0.6)
	draw_string(font, Vector2(0.0, center.y + main_size * 0.35), main_text,
			HORIZONTAL_ALIGNMENT_CENTER, size.x, main_size, Color.WHITE)
	draw_string(font, Vector2(-20.0, size.y + 16.0), ability.display_name,
			HORIZONTAL_ALIGNMENT_CENTER, size.x + 40.0, 13, Color(1, 1, 1, 0.75))


func flash_failure() -> void:
	_fail_flash = FAIL_FLASH_SECONDS


func _radius() -> float:
	return minf(size.x, size.y) * 0.5


func _handle_press(touch_index: int, screen_position: Vector2, pressed: bool) -> void:
	if pressed:
		if _touch_index != NO_TOUCH or ability == null or not is_visible_in_tree():
			return
		var center := global_position + size * 0.5
		# Un 15% de margen extra: los dedos son menos precisos que el raton.
		if screen_position.distance_to(center) > _radius() * 1.15:
			return
		_touch_index = touch_index
		_press_position = screen_position
		_drag = Vector2.ZERO
		_aiming = false
		get_viewport().set_input_as_handled()
	elif touch_index == _touch_index:
		_touch_index = NO_TOUCH
		if not _aiming:
			quick_cast.emit(index)
		elif _drag.length() < AIM_THRESHOLD:
			aim_cancelled.emit(index)
		else:
			aim_released.emit(index, _aim_vector())
		_aiming = false
		_drag = Vector2.ZERO
		get_viewport().set_input_as_handled()


func _handle_drag(touch_index: int, screen_position: Vector2) -> void:
	if touch_index != _touch_index:
		return
	_drag = screen_position - _press_position
	if _drag.length() >= AIM_THRESHOLD:
		_aiming = true
		aim_changed.emit(index, _aim_vector())
	elif _aiming:
		aim_cancelled.emit(index)
	get_viewport().set_input_as_handled()


func _aim_vector() -> Vector2:
	return (_drag / AIM_MAX_DRAG).limit_length(1.0)
