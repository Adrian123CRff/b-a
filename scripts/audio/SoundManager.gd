extends Node
## Gestor de sonido: efectos, musica y volumenes por bus.
##
## Autoload. Ninguna escena crea AudioStreamPlayers para sonidos sueltos:
## llaman a SoundManager.play_sfx(&"id") y este busca
## res://audio/sfx/<id>.wav. Asi, anadir un sonido es soltar un archivo.
##
## Convenciones:
## - cast_<ability_id>.wav: sonido propio de una habilidad. Si no existe,
##   se usa cast_target / cast_ground / cast_self segun su apuntado.
## - Todo BaseButton suena al pulsarse (ui_click). Para otro sonido,
##   ponle el metadato sfx (p. ej. &"ui_back"); para silencio, &"".
##
## Buses (default_bus_layout.tres): Master -> Music, SFX, UI.

const SFX_DIR: String = "res://audio/sfx/"
const SFX_EXTENSION: String = ".wav"
const MUSIC: Dictionary[StringName, String] = {
	&"menu": "res://audio/music/menu_theme.ogg",
	&"battle": "res://audio/music/battle_theme.ogg",
}
const BUS_MASTER: StringName = &"Master"
const BUS_MUSIC: StringName = &"Music"
const BUS_SFX: StringName = &"SFX"
const BUS_UI: StringName = &"UI"
const SFX_VOICES: int = 12
const UI_VOICES: int = 4
## Un mismo sonido no se repite antes de este intervalo (evita saturar).
const MIN_REPEAT_SECONDS: float = 0.035
const MUSIC_FADE_SECONDS: float = 0.8
const MUSIC_DUCK_DB: float = -10.0
const SILENT_DB: float = -60.0

var _cache: Dictionary[StringName, AudioStream] = {}
var _missing: Dictionary[StringName, bool] = {}
var _last_played: Dictionary[StringName, float] = {}
var _sfx_voices: Array[AudioStreamPlayer] = []
var _ui_voices: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0
var _next_ui: int = 0
var _music_players: Array[AudioStreamPlayer] = []
var _active_music: int = 0
var _music_id: StringName = &""
var _music_tween: Tween
var _ducked: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in SFX_VOICES:
		_sfx_voices.append(_make_player(BUS_SFX))
	for i in UI_VOICES:
		_ui_voices.append(_make_player(BUS_UI))
	for i in 2:
		_music_players.append(_make_player(BUS_MUSIC))
	_apply_all_volumes()
	GameSettings.changed.connect(_on_setting_changed)
	get_tree().node_added.connect(_on_node_added)


# ---------------------------------------------------------------- efectos

## Reproduce res://audio/sfx/<id>.wav. pitch_jitter varia el tono al azar
## para que los sonidos repetidos (golpes, disparos) no suenen identicos.
func play_sfx(id: StringName, pitch_jitter: float = 0.06, volume_db: float = 0.0) -> void:
	_play_on(_sfx_voices, true, id, pitch_jitter, volume_db)


## Igual que play_sfx pero por el bus UI y sin variar el tono.
func play_ui(id: StringName) -> void:
	_play_on(_ui_voices, false, id, 0.0, 0.0)


func has_sfx(id: StringName) -> bool:
	return _get_stream(id) != null


## Sonido de lanzamiento de una habilidad (ver convenciones arriba).
func play_ability_cast(ability: AbilityData, volume_db: float = 0.0) -> void:
	if ability == null:
		return
	var specific := StringName("cast_%s" % ability.id)
	if has_sfx(specific):
		play_sfx(specific, 0.05, volume_db)
		return
	match ability.targeting:
		AbilityData.Targeting.GROUND:
			play_sfx(&"cast_ground", 0.05, volume_db)
		AbilityData.Targeting.SELF:
			play_sfx(&"cast_self", 0.05, volume_db)
		_:
			play_sfx(&"cast_target", 0.08, volume_db)


# ---------------------------------------------------------------- musica

## Cambia de pista con fundido cruzado. Si ya suena esa pista, no hace nada.
func play_music(id: StringName, fade_seconds: float = MUSIC_FADE_SECONDS) -> void:
	if id == _music_id:
		return
	if not MUSIC.has(id):
		push_error("SoundManager: pista desconocida '%s'." % id)
		return
	var stream := load(MUSIC[id]) as AudioStream
	if stream == null:
		return
	_enable_loop(stream)
	_music_id = id
	var old := _music_players[_active_music]
	_active_music = 1 - _active_music
	var new := _music_players[_active_music]
	new.stream = stream
	new.volume_db = SILENT_DB
	new.play()
	_restart_music_tween()
	_music_tween.tween_property(new, "volume_db", _music_target_db(), fade_seconds)
	_music_tween.tween_property(old, "volume_db", SILENT_DB, fade_seconds)
	_music_tween.chain().tween_callback(old.stop)


func stop_music(fade_seconds: float = MUSIC_FADE_SECONDS) -> void:
	_music_id = &""
	var current := _music_players[_active_music]
	_restart_music_tween()
	_music_tween.tween_property(current, "volume_db", SILENT_DB, fade_seconds)
	_music_tween.chain().tween_callback(current.stop)


## Baja la musica (pausa, menus superpuestos) sin detenerla.
func set_music_ducked(ducked: bool) -> void:
	if ducked == _ducked:
		return
	_ducked = ducked
	if _music_id.is_empty():
		return
	_restart_music_tween()
	_music_tween.tween_property(_music_players[_active_music], "volume_db", _music_target_db(), 0.25)


# ---------------------------------------------------------------- volumen

## Volumen lineal 0..1 de un bus (Master, Music, SFX/UI).
func set_bus_volume(bus: StringName, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_mute(index, linear <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.001)) + _bus_base_db(bus))


func _apply_all_volumes() -> void:
	set_bus_volume(BUS_MASTER, GameSettings.get_value(&"master_volume"))
	set_bus_volume(BUS_MUSIC, GameSettings.get_value(&"music_volume"))
	set_bus_volume(BUS_SFX, GameSettings.get_value(&"sfx_volume"))
	set_bus_volume(BUS_UI, GameSettings.get_value(&"sfx_volume"))


## Ganancia de mezcla de cada bus, para que el slider al 100% suene equilibrado.
func _bus_base_db(bus: StringName) -> float:
	match bus:
		BUS_MUSIC:
			return -4.0
		BUS_UI:
			return -3.0
	return 0.0


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if String(key).ends_with("_volume"):
		_apply_all_volumes()


# ---------------------------------------------------------------- internos

func _make_player(bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus
	add_child(player)
	return player


func _play_on(voices: Array[AudioStreamPlayer], is_sfx: bool, id: StringName, pitch_jitter: float, volume_db: float) -> void:
	if id.is_empty():
		return
	var stream := _get_stream(id)
	if stream == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_played.get(id, -1.0) < MIN_REPEAT_SECONDS:
		return
	_last_played[id] = now
	var index := _next_sfx if is_sfx else _next_ui
	var player := voices[index]
	if is_sfx:
		_next_sfx = (_next_sfx + 1) % voices.size()
	else:
		_next_ui = (_next_ui + 1) % voices.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()


func _get_stream(id: StringName) -> AudioStream:
	if _cache.has(id):
		return _cache[id]
	if _missing.has(id):
		return null
	var path := SFX_DIR + String(id) + SFX_EXTENSION
	if not ResourceLoader.exists(path):
		_missing[id] = true
		return null
	var stream := load(path) as AudioStream
	_cache[id] = stream
	return stream


func _enable_loop(stream: AudioStream) -> void:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD


func _music_target_db() -> float:
	return MUSIC_DUCK_DB if _ducked else 0.0


func _restart_music_tween() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)


## Da sonido a todos los botones del juego sin que cada escena lo cablee.
func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.has_meta(&"_sfx_hooked"):
		var button := node as BaseButton
		button.set_meta(&"_sfx_hooked", true)
		button.pressed.connect(_on_button_pressed.bind(button))


func _on_button_pressed(button: BaseButton) -> void:
	play_ui(button.get_meta(&"sfx", &"ui_click"))
