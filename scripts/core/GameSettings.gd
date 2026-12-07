extends Node
## Preferencias del jugador que sobreviven entre sesiones.
##
## Autoload. Guarda en user://settings.cfg audio, graficos, controles
## tactiles, idioma y ayudas. Quien necesite reaccionar a un cambio (p. ej.
## SoundManager, el joystick) escucha changed o lee get_value().
##
## Aplica por si mismo lo que es global: limite de FPS, contador de FPS,
## idioma y calidad grafica. La calidad se aplica a cada nodo que entra
## al arbol (particulas y luces), asi ninguna escena tiene que conocerla.

signal changed(key: StringName, value: Variant)

enum Quality { LOW, MEDIUM, HIGH }
enum JoystickMode { FLOATING, FIXED }

const PATH: String = "user://settings.cfg"
const SECTION: String = "settings"
const FPS_OPTIONS: Array[int] = [30, 60, 90, 120]
const LANGUAGES: Dictionary[String, String] = {"es": "Español", "en": "English"}
## Particulas que se dibujan segun la calidad (0..1).
const PARTICLE_RATIO: Array[float] = [0.3, 0.65, 1.0]
const DEFAULTS: Dictionary[StringName, Variant] = {
	# Audio
	&"master_volume": 1.0,
	&"music_volume": 0.7,
	&"sfx_volume": 1.0,
	# Graficos y rendimiento
	&"graphics_quality": Quality.HIGH,
	&"max_fps": 60,
	&"show_fps": false,
	&"screen_shake": true,
	&"damage_numbers": true,
	# Controles tactiles
	&"joystick_mode": JoystickMode.FLOATING,
	&"controls_scale": 1.0,
	&"controls_opacity": 0.85,
	&"left_handed": false,
	&"vibration": true,
	# Juego
	&"show_control_hints": true,
	&"language": "es",
}

var _values: Dictionary[StringName, Variant] = {}
var _save_pending: bool = false
var _fps_layer: CanvasLayer
var _fps_label: Label


func _ready() -> void:
	_values = DEFAULTS.duplicate()
	# Primer arranque en movil: calidad media, que aguanta gama baja.
	if OS.has_feature("mobile"):
		_values[&"graphics_quality"] = Quality.MEDIUM
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		for key: StringName in DEFAULTS:
			var stored: Variant = config.get_value(SECTION, String(key), _values[key])
			if typeof(stored) == typeof(DEFAULTS[key]):
				_values[key] = stored
	Localization.install()
	get_tree().node_added.connect(_on_node_added)
	_apply_all()


func _process(_delta: float) -> void:
	if _fps_label != null and _fps_layer.visible:
		_fps_label.text = "%d FPS" % Engine.get_frames_per_second()


func get_value(key: StringName) -> Variant:
	return _values.get(key, DEFAULTS.get(key))


func set_value(key: StringName, value: Variant) -> void:
	if not DEFAULTS.has(key):
		push_error("GameSettings: opcion desconocida '%s'." % key)
		return
	if _values.get(key) == value:
		return
	_values[key] = value
	_apply(key)
	changed.emit(key, value)
	# Un slider emite decenas de cambios por segundo: se guarda una vez por frame.
	if not _save_pending:
		_save_pending = true
		_save.call_deferred()


## Vuelve a los valores de fabrica (sin tocar perfil ni progreso).
func reset_to_defaults() -> void:
	for key: StringName in DEFAULTS:
		set_value(key, DEFAULTS[key])


func quality() -> int:
	return int(get_value(&"graphics_quality"))


func _apply_all() -> void:
	for key: StringName in DEFAULTS:
		_apply(key)


func _apply(key: StringName) -> void:
	match key:
		&"max_fps":
			Engine.max_fps = int(get_value(key))
		&"show_fps":
			_set_fps_visible(bool(get_value(key)))
		&"language":
			TranslationServer.set_locale(String(get_value(key)))
		&"graphics_quality":
			for node in get_tree().root.find_children("*", "Node", true, false):
				_apply_quality(node)


func _on_node_added(node: Node) -> void:
	if node is GPUParticles2D or node is CPUParticles2D or node is PointLight2D:
		_apply_quality(node)


func _apply_quality(node: Node) -> void:
	var level := quality()
	if node is GPUParticles2D:
		(node as GPUParticles2D).amount_ratio = PARTICLE_RATIO[level]
	elif node is CPUParticles2D:
		# CPUParticles2D no tiene amount_ratio: se escala amount desde el original.
		var particles := node as CPUParticles2D
		if not particles.has_meta(&"base_amount"):
			particles.set_meta(&"base_amount", particles.amount)
		var target := maxi(1, roundi(int(particles.get_meta(&"base_amount")) * PARTICLE_RATIO[level]))
		if particles.amount != target:
			particles.amount = target
	elif node is PointLight2D:
		var light := node as PointLight2D
		# Las luces cuestan mucho en GL Compatibility: en baja no hay sombras
		# y solo quedan la mitad (las de indice par).
		light.shadow_enabled = light.shadow_enabled and level == Quality.HIGH
		if level == Quality.LOW:
			light.visible = light.get_index() % 2 == 0
		else:
			light.visible = true


func _set_fps_visible(on: bool) -> void:
	if on and _fps_layer == null:
		_fps_layer = CanvasLayer.new()
		_fps_layer.layer = 120
		_fps_label = Label.new()
		_fps_label.position = Vector2(12, 4)
		_fps_label.add_theme_font_size_override("font_size", 16)
		_fps_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
		_fps_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_fps_label.add_theme_constant_override("outline_size", 4)
		_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fps_layer.add_child(_fps_label)
		add_child(_fps_layer)
	if _fps_layer != null:
		_fps_layer.visible = on


func _save() -> void:
	_save_pending = false
	var config := ConfigFile.new()
	for key: StringName in _values:
		config.set_value(SECTION, String(key), _values[key])
	var error := config.save(PATH)
	if error != OK:
		push_warning("GameSettings: no se pudo guardar (%s)." % error_string(error))
