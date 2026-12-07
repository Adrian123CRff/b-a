extends Node
## Cuenta local del jugador: nombre, personaje principal, trofeos,
## monedas, gemas, nivel de cuenta, tutorial y recompensa diaria.
##
## Autoload. Vive aparte de GameState (progreso de cada clase) para que
## la cuenta y el progreso de combate puedan evolucionar por separado y,
## mas adelante, sincronizarse con un servidor. Se guarda en
## user://profile.json.
##
## Monedas y gemas todavia no se gastan en nada: la tienda llegara en
## otra fase. Se ganan para que la pantalla de inicio tenga sentido.

signal changed

const PATH: String = "user://profile.json"
const VERSION: int = 1
const NAME_MIN: int = 3
const NAME_MAX: int = 16
## XP de cuenta necesaria por nivel: nivel * XP_PER_LEVEL.
const XP_PER_LEVEL: int = 250
## Trofeos por partida PvP. Nunca se baja de 0.
const TROPHIES_WIN: int = 8
const TROPHIES_LOSS: int = -4
const COINS_WIN: int = 20
const COINS_LOSS: int = 5
const COINS_DUNGEON_CLEAR: int = 30
const TUTORIAL_COINS: int = 100
const TUTORIAL_GEMS: int = 5
## Recompensa diaria: monedas = DAILY_BASE + DAILY_STEP * (racha - 1), hasta 7 dias.
const DAILY_BASE: int = 25
const DAILY_STEP: int = 10
const DAILY_MAX_STREAK: int = 7
## Hitos del camino de trofeos (cada hito da monedas).
const TROPHY_MILESTONES: Array[int] = [10, 25, 50, 100, 200, 350, 500, 750, 1000, 1500]
const NAME_PREFIXES: Array[String] = ["Sombra", "Runa", "Nexo", "Hierro", "Cripta", "Brasa", "Velo", "Eco"]
const NAME_SUFFIXES: Array[String] = ["Veloz", "Oscura", "Feroz", "Errante", "Sabia", "Rota", "Viva", "Gris"]

## Falso en las pruebas: la cuenta vive solo en memoria.
var persist: bool = true

var player_name: String = ""
var main_class_id: StringName = &""
var tutorial_done: bool = false
var trophies: int = 0
var best_trophies: int = 0
var coins: int = 0
var gems: int = 0
var account_level: int = 1
var account_xp: int = 0
var matches_played: int = 0
var wins: int = 0
var created_at: String = ""
var _last_daily: String = ""
var _daily_streak: int = 0
var _claimed_milestones: int = 0


func _ready() -> void:
	load_profile()


# --- Cuenta ---------------------------------------------------------------------

func has_profile() -> bool:
	return not player_name.is_empty() and main_class_id != &""


## Devuelve un texto de error (ya traducido) o "" si el nombre vale.
static func validate_name(value: String) -> String:
	var clean := value.strip_edges()
	if clean.length() < NAME_MIN:
		return TranslationServer.translate("El nombre necesita al menos %d letras.") % NAME_MIN
	if clean.length() > NAME_MAX:
		return TranslationServer.translate("Máximo %d caracteres.") % NAME_MAX
	for c in clean:
		if not (c.is_valid_identifier() or c == " " or c.is_valid_int() or c in "áéíóúñÁÉÍÓÚÑü-."):
			return TranslationServer.translate("Usa solo letras, números, espacios, guion o punto.")
	return ""


static func random_name() -> String:
	return "%s%s%d" % [NAME_PREFIXES.pick_random(), NAME_SUFFIXES.pick_random(), randi_range(1, 99)]


func create(new_name: String, class_id: StringName) -> bool:
	if not validate_name(new_name).is_empty():
		return false
	player_name = new_name.strip_edges()
	main_class_id = class_id
	created_at = Time.get_datetime_string_from_system()
	_changed()
	return true


func rename(new_name: String) -> bool:
	if not validate_name(new_name).is_empty():
		return false
	player_name = new_name.strip_edges()
	_changed()
	return true


func set_main_class(class_id: StringName) -> void:
	if class_id == main_class_id:
		return
	main_class_id = class_id
	_changed()


func complete_tutorial() -> Dictionary:
	var first_time := not tutorial_done
	tutorial_done = true
	var reward := {"coins": 0, "gems": 0}
	if first_time:
		coins += TUTORIAL_COINS
		gems += TUTORIAL_GEMS
		reward = {"coins": TUTORIAL_COINS, "gems": TUTORIAL_GEMS}
	_changed()
	return reward


func skip_tutorial() -> void:
	tutorial_done = true
	_changed()


# --- Partidas -------------------------------------------------------------------

## Anota una partida y devuelve lo ganado: {"trophies", "coins", "account_xp", "account_levels"}.
func record_match(victory: bool, pvp: bool, xp: int) -> Dictionary:
	matches_played += 1
	if victory:
		wins += 1
	var trophy_delta := 0
	var coin_delta := 0
	if pvp:
		trophy_delta = TROPHIES_WIN if victory else TROPHIES_LOSS
		trophy_delta = maxi(trophy_delta, -trophies)
		coin_delta = COINS_WIN if victory else COINS_LOSS
	elif victory:
		coin_delta = COINS_DUNGEON_CLEAR
	trophies += trophy_delta
	best_trophies = maxi(best_trophies, trophies)
	coins += coin_delta
	var levels := add_account_xp(xp)
	_changed()
	return {"trophies": trophy_delta, "coins": coin_delta, "account_xp": xp, "account_levels": levels}


func add_account_xp(amount: int) -> int:
	var levels := 0
	account_xp += maxi(amount, 0)
	while account_xp >= get_account_xp_to_next():
		account_xp -= get_account_xp_to_next()
		account_level += 1
		levels += 1
	return levels


func get_account_xp_to_next() -> int:
	return account_level * XP_PER_LEVEL


# --- Camino de trofeos ----------------------------------------------------------

## Siguiente hito sin reclamar, o -1 si ya estan todos.
func next_milestone() -> int:
	if _claimed_milestones >= TROPHY_MILESTONES.size():
		return -1
	return TROPHY_MILESTONES[_claimed_milestones]


func claimed_milestones() -> int:
	return _claimed_milestones


func can_claim_milestone() -> bool:
	var target := next_milestone()
	return target > 0 and best_trophies >= target


## Reclama el siguiente hito. Devuelve las monedas ganadas (0 si no tocaba).
func claim_milestone() -> int:
	if not can_claim_milestone():
		return 0
	var reward := 50 + 25 * _claimed_milestones
	_claimed_milestones += 1
	coins += reward
	_changed()
	return reward


# --- Recompensa diaria ----------------------------------------------------------

func can_claim_daily() -> bool:
	return _last_daily != _today()


## Dia de la racha que se reclamaria hoy (1..7).
func daily_day() -> int:
	if not can_claim_daily():
		return _daily_streak
	return 1 if _last_daily != _yesterday() else mini(_daily_streak + 1, DAILY_MAX_STREAK)


func daily_reward() -> int:
	return DAILY_BASE + DAILY_STEP * (daily_day() - 1)


## Reclama la recompensa de hoy. Devuelve las monedas (0 si ya se reclamo).
func claim_daily() -> int:
	if not can_claim_daily():
		return 0
	var reward := daily_reward()
	_daily_streak = daily_day()
	_last_daily = _today()
	coins += reward
	_changed()
	return reward


# --- Guardado -------------------------------------------------------------------

func load_profile() -> void:
	reset()
	if not persist or not FileAccess.file_exists(PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		push_warning("PlayerProfile: perfil ilegible, se crea uno nuevo.")
		return
	var data: Dictionary = parsed
	player_name = str(data.get("name", ""))
	main_class_id = StringName(str(data.get("main_class", "")))
	tutorial_done = bool(data.get("tutorial_done", false))
	trophies = int(data.get("trophies", 0))
	best_trophies = int(data.get("best_trophies", trophies))
	coins = int(data.get("coins", 0))
	gems = int(data.get("gems", 0))
	account_level = maxi(int(data.get("account_level", 1)), 1)
	account_xp = int(data.get("account_xp", 0))
	matches_played = int(data.get("matches_played", 0))
	wins = int(data.get("wins", 0))
	created_at = str(data.get("created_at", ""))
	_last_daily = str(data.get("last_daily", ""))
	_daily_streak = int(data.get("daily_streak", 0))
	_claimed_milestones = int(data.get("claimed_milestones", 0))


func save_profile() -> void:
	if not persist:
		return
	var data := {
		"version": VERSION,
		"name": player_name,
		"main_class": String(main_class_id),
		"tutorial_done": tutorial_done,
		"trophies": trophies,
		"best_trophies": best_trophies,
		"coins": coins,
		"gems": gems,
		"account_level": account_level,
		"account_xp": account_xp,
		"matches_played": matches_played,
		"wins": wins,
		"created_at": created_at,
		"last_daily": _last_daily,
		"daily_streak": _daily_streak,
		"claimed_milestones": _claimed_milestones,
	}
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		push_warning("PlayerProfile: no se pudo guardar en %s." % PATH)
		return
	file.store_string(JSON.stringify(data, "\t"))


## Cuenta vacia en memoria. Con persist, la borra tambien del disco.
func reset() -> void:
	player_name = ""
	main_class_id = &""
	tutorial_done = false
	trophies = 0
	best_trophies = 0
	coins = 0
	gems = 0
	account_level = 1
	account_xp = 0
	matches_played = 0
	wins = 0
	created_at = ""
	_last_daily = ""
	_daily_streak = 0
	_claimed_milestones = 0


## Borra la cuenta y el progreso (opcion de Ajustes).
func delete_everything() -> void:
	reset()
	if persist:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	GameState.reset_progress()
	GameState.save_game()
	changed.emit()


func _changed() -> void:
	save_profile()
	changed.emit()


func _today() -> String:
	return Time.get_date_string_from_system()


func _yesterday() -> String:
	# Se resta un dia a la fecha local de hoy (sin mezclar con UTC).
	var today := Time.get_unix_time_from_datetime_string(_today())
	return Time.get_date_string_from_unix_time(today - 86400)
