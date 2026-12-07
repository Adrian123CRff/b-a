extends Node
## Preferencias del jugador que sobreviven entre sesiones.
##
## Autoload. Guarda volumenes y opciones en user://settings.cfg. Quien
## necesite reaccionar a un cambio (p. ej. SoundManager) escucha changed.

signal changed(key: StringName, value: Variant)

const PATH: String = "user://settings.cfg"
const SECTION: String = "settings"
const DEFAULTS: Dictionary[StringName, Variant] = {
	&"master_volume": 1.0,
	&"music_volume": 0.7,
	&"sfx_volume": 1.0,
	&"vibration": true,
	&"show_control_hints": true,
}

var _values: Dictionary[StringName, Variant] = {}
var _save_pending: bool = false


func _ready() -> void:
	_values = DEFAULTS.duplicate()
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		for key: StringName in DEFAULTS:
			var stored: Variant = config.get_value(SECTION, String(key), DEFAULTS[key])
			if typeof(stored) == typeof(DEFAULTS[key]):
				_values[key] = stored


func get_value(key: StringName) -> Variant:
	return _values.get(key, DEFAULTS.get(key))


func set_value(key: StringName, value: Variant) -> void:
	if not DEFAULTS.has(key):
		push_error("GameSettings: opcion desconocida '%s'." % key)
		return
	if _values.get(key) == value:
		return
	_values[key] = value
	changed.emit(key, value)
	# Un slider emite decenas de cambios por segundo: se guarda una vez por frame.
	if not _save_pending:
		_save_pending = true
		_save.call_deferred()


func _save() -> void:
	_save_pending = false
	var config := ConfigFile.new()
	for key: StringName in _values:
		config.set_value(SECTION, String(key), _values[key])
	var error := config.save(PATH)
	if error != OK:
		push_warning("GameSettings: no se pudo guardar (%s)." % error_string(error))
