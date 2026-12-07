extends CanvasLayer
## Fundido a negro entre escenas.
##
## Autoload. SceneRouter lo usa para que ningun cambio de pantalla sea un
## corte seco. Mientras dura el fundido bloquea los toques, asi un doble
## toque nervioso no dispara dos cambios de escena.

const FADE_OUT_SECONDS: float = 0.18
const FADE_IN_SECONDS: float = 0.25

var _curtain: ColorRect
var _busy: bool = false
## Cambio pedido durante otro fundido (p. ej. Main redirige en su _ready):
## se hace al terminar el actual en vez de perderse.
var _queued_path: String = ""


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_curtain = ColorRect.new()
	_curtain.color = Color(0.03, 0.03, 0.07, 1.0)
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.modulate.a = 0.0
	add_child(_curtain)


func is_busy() -> bool:
	return _busy


func change_scene(path: String) -> void:
	if _busy:
		_queued_path = path
		return
	_busy = true
	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	var fade_out := create_tween()
	fade_out.tween_property(_curtain, "modulate:a", 1.0, FADE_OUT_SECONDS)
	await fade_out.finished
	# Una partida puede acabar en pausa o a camara lenta: la siguiente
	# escena siempre empieza en condiciones normales.
	get_tree().paused = false
	Engine.time_scale = 1.0
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("ScreenTransition: no se pudo cambiar a %s (%s)." % [path, error_string(error)])
	await get_tree().process_frame
	var fade_in := create_tween()
	fade_in.tween_property(_curtain, "modulate:a", 0.0, FADE_IN_SECONDS)
	await fade_in.finished
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
	if not _queued_path.is_empty():
		var next := _queued_path
		_queued_path = ""
		change_scene(next)
