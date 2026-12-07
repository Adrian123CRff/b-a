extends Node
## Estado global de la sesion y del perfil del jugador.
##
## Autoload. Guarda lo que debe sobrevivir a un cambio de escena y entre
## sesiones: clase y modo elegidos, nivel/experiencia y talentos de cada
## clase, inventario y gear equipado. Se guarda en user:// como JSON.
## La logica de una partida en curso vive en la arena (ArenaController).

signal profile_changed

enum MatchResult { NONE, VICTORY, DEFEAT }
## TUTORIAL: entrenamiento guiado (ver TutorialDirector); no da recompensas de partida.
enum GameMode { PVP_BOT, PVE_DUNGEON, TUTORIAL }

const SAVE_PATH: String = "user://nexus_arena_save.json"
const SAVE_VERSION: int = 1
const CLASS_PATHS: Dictionary[StringName, String] = {
	&"shadow_mage": "res://data/classes/shadow_mage.tres",
	&"ironveil": "res://data/classes/ironveil.tres",
	&"dawnkeeper": "res://data/classes/dawnkeeper.tres",
	&"shadowblade": "res://data/classes/shadowblade.tres",
	&"veilbinder": "res://data/classes/veilbinder.tres",
	&"rogue_human": "res://data/classes/rogue_human.tres",
	&"rogue_undead": "res://data/classes/rogue_undead.tres",
	&"hunter_human": "res://data/classes/hunter_human.tres",
	&"hunter_undead": "res://data/classes/hunter_undead.tres",
	&"rogue_elf": "res://data/classes/rogue_elf.tres",
	&"rogue_orc": "res://data/classes/rogue_orc.tres",
	&"hunter_elf": "res://data/classes/hunter_elf.tres",
	&"hunter_orc": "res://data/classes/hunter_orc.tres",
}
const PROGRESSION: ProgressionData = preload("res://data/progression/progression.tres")
const PVP_RULES: PvpRulesData = preload("res://data/rules/pvp_rules.tres")
const GEAR_CATALOG: GearCatalogData = preload("res://data/gear/gear_catalog.tres")
const DUNGEON: DungeonData = preload("res://data/dungeons/forgotten_crypt.tres")
## Gear inicial: una pieza de cada modo para que Mi Personaje no este vacio.
const STARTER_GEAR: Array[StringName] = [&"pve_iron_blade", &"pvp_gladius"]

## Falso en las pruebas: el perfil vive solo en memoria.
var persist: bool = true
var selected_class_id: StringName = &"shadow_mage"
## Un valor de GameMode. Se guarda como int para asignarlo desde la UI sin casts.
var selected_mode: int = GameMode.PVP_BOT

## Id de la arena elegida. Debe coincidir con un recurso de
## res://data/arenas/ (ver ArenaMap.list_arena_ids()).
var selected_arena_id: StringName = &"foso_del_nexo"

## Resultado de la ultima partida. El lobby lo consume al volver de la arena.
var last_match_result: MatchResult = MatchResult.NONE
## Recompensas de la ultima partida (ver grant_match_rewards).
var last_report: Dictionary = {}
## Marcador de la sesion contra el bot (no se guarda: se reinicia al abrir).
var session_wins: int = 0
var session_losses: int = 0

var _class_cache: Dictionary[StringName, ClassData] = {}
## class_id (String) -> {"level", "xp", "talents": {tier(String): id}, "equipped": {"pvp"/"pve": {slot(String): id}}}
var _classes: Dictionary = {}
var _inventory: Array[StringName] = []


func _ready() -> void:
	load_game()


# --- Clases y progreso -----------------------------------------------------

func get_class_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for class_id: StringName in CLASS_PATHS:
		ids.append(class_id)
	return ids


func select_class(class_id: StringName) -> void:
	if CLASS_PATHS.has(class_id) and class_id != selected_class_id:
		selected_class_id = class_id
		_changed()


func get_class_data(class_id: StringName) -> ClassData:
	if not _class_cache.has(class_id):
		if not CLASS_PATHS.has(class_id):
			push_error("GameState: clase desconocida '%s'." % class_id)
			return null
		_class_cache[class_id] = load(CLASS_PATHS[class_id]) as ClassData
	return _class_cache[class_id]


func get_level(class_id: StringName) -> int:
	return int(_progress(class_id)["level"])


func get_xp(class_id: StringName) -> int:
	return int(_progress(class_id)["xp"])


func get_xp_to_next(class_id: StringName) -> int:
	return PROGRESSION.get_xp_to_next(get_level(class_id))


func add_xp(class_id: StringName, amount: int) -> Dictionary:
	var progress := _progress(class_id)
	var result := PROGRESSION.add_xp(int(progress["level"]), int(progress["xp"]), amount)
	progress["level"] = result["level"]
	progress["xp"] = result["xp"]
	return result


# --- Talentos ----------------------------------------------------------------

func get_talent_choice(class_id: StringName, tier: int) -> StringName:
	var talents: Dictionary = _progress(class_id)["talents"]
	return StringName(talents.get(str(tier), ""))


## Elige un talento de su tier (sustituye al anterior). Devuelve falso si
## el nivel no alcanza o el talento no es de esa clase.
func set_talent_choice(class_id: StringName, talent: TalentData) -> bool:
	var data := get_class_data(class_id)
	if data == null or talent == null or not data.talents.has(talent):
		return false
	if get_level(class_id) < talent.required_level:
		return false
	var talents: Dictionary = _progress(class_id)["talents"]
	talents[str(talent.tier)] = String(talent.id)
	_changed()
	return true


func get_selected_talents(class_id: StringName) -> Array[TalentData]:
	var result: Array[TalentData] = []
	var data := get_class_data(class_id)
	if data == null:
		return result
	var level := get_level(class_id)
	for talent in data.talents:
		if talent == null or level < talent.required_level:
			continue
		if get_talent_choice(class_id, talent.tier) == talent.id:
			result.append(talent)
	return result


# --- Gear --------------------------------------------------------------------

func find_gear(gear_id: StringName) -> GearData:
	for item in GEAR_CATALOG.items:
		if item != null and item.id == gear_id:
			return item
	return null


func get_inventory(mode: GearData.Mode) -> Array[GearData]:
	var result: Array[GearData] = []
	for gear_id in _inventory:
		var item := find_gear(gear_id)
		if item != null and item.mode == mode:
			result.append(item)
	return result


func owns_gear(gear_id: StringName) -> bool:
	return _inventory.has(gear_id)


func add_gear(item: GearData) -> bool:
	if item == null or owns_gear(item.id):
		return false
	_inventory.append(item.id)
	_changed()
	return true


func get_equipped(class_id: StringName, mode: GearData.Mode) -> Array[GearData]:
	var result: Array[GearData] = []
	var slots: Dictionary = _equipped_slots(class_id, mode)
	for slot_key in slots:
		var item := find_gear(StringName(slots[slot_key]))
		if item != null and owns_gear(item.id):
			result.append(item)
	return result


func get_equipped_in_slot(class_id: StringName, mode: GearData.Mode, slot: GearData.Slot) -> GearData:
	var slots: Dictionary = _equipped_slots(class_id, mode)
	return find_gear(StringName(slots.get(str(slot), "")))


func equip(class_id: StringName, item: GearData) -> void:
	if item == null or not owns_gear(item.id):
		return
	var slots := _equipped_slots(class_id, item.mode)
	slots[str(item.slot)] = String(item.id)
	_changed()


func unequip(class_id: StringName, mode: GearData.Mode, slot: GearData.Slot) -> void:
	var slots := _equipped_slots(class_id, mode)
	slots.erase(str(slot))
	_changed()


# --- Partidas ----------------------------------------------------------------

## Clase efectiva del jugador para el modo elegido: nivel, talentos y gear
## del modo (con los topes PvP si toca).
func build_player_class() -> ClassData:
	var base := get_class_data(selected_class_id)
	var gear_mode := GearData.Mode.PVP if selected_mode == GameMode.PVP_BOT else GearData.Mode.PVE
	var rules: PvpRulesData = PVP_RULES if gear_mode == GearData.Mode.PVP else null
	return LoadoutBuilder.build(base, get_level(selected_class_id), get_selected_talents(selected_class_id),
			get_equipped(selected_class_id, gear_mode), rules)


## Bot PvP: una clase al azar al mismo nivel que el jugador, sin gear ni talentos.
func build_bot_class() -> ClassData:
	var ids := get_class_ids()
	var base := get_class_data(ids[randi() % ids.size()])
	var empty_talents: Array[TalentData] = []
	var empty_gear: Array[GearData] = []
	return LoadoutBuilder.build(base, get_level(selected_class_id), empty_talents, empty_gear)


func report_match_result(result: MatchResult) -> void:
	last_match_result = result
	match result:
		MatchResult.VICTORY:
			session_wins += 1
		MatchResult.DEFEAT:
			session_losses += 1


## Devuelve el resultado pendiente y lo limpia, para que no se muestre dos veces.
func consume_match_result() -> MatchResult:
	var result := last_match_result
	last_match_result = MatchResult.NONE
	return result


## Reparte experiencia y botin de la partida, guarda y devuelve un resumen:
## {"victory", "xp", "level", "levels_gained", "loot": GearData o null}.
func grant_match_rewards(victory: bool, kill_xp: int = 0) -> Dictionary:
	var xp := kill_xp
	var loot: GearData = null
	if selected_mode == GameMode.PVP_BOT:
		xp += PROGRESSION.pvp_win_xp if victory else PROGRESSION.pvp_loss_xp
		if victory and randf() < PROGRESSION.pvp_win_loot_chance:
			loot = _roll_loot(_gear_of_mode(GearData.Mode.PVP))
	elif victory:
		xp += PROGRESSION.pve_clear_xp
		loot = _roll_loot(DUNGEON.loot_table)
	var progress := add_xp(selected_class_id, xp)
	if loot != null:
		add_gear(loot)
	last_report = {
		"victory": victory,
		"xp": xp,
		"level": progress["level"],
		"levels_gained": progress["levels_gained"],
		"loot": loot,
	}
	# Cuenta del jugador: trofeos, monedas y nivel de cuenta.
	last_report.merge(PlayerProfile.record_match(victory, selected_mode == GameMode.PVP_BOT, xp))
	report_match_result(MatchResult.VICTORY if victory else MatchResult.DEFEAT)
	_changed()
	return last_report


# --- Guardado ------------------------------------------------------------------

func save_game() -> void:
	if not persist:
		return
	var data := {
		"version": SAVE_VERSION,
		"selected_class": String(selected_class_id),
		"classes": _classes,
		"inventory": _inventory.map(func(gear_id: StringName) -> String: return String(gear_id)),
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("GameState: no se pudo guardar en %s." % SAVE_PATH)
		return
	file.store_string(JSON.stringify(data, "\t"))


func load_game() -> void:
	reset_progress()
	if not persist or not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not parsed is Dictionary:
		push_warning("GameState: partida guardada ilegible, se empieza de cero.")
		return
	var data: Dictionary = parsed
	var saved_class := StringName(str(data.get("selected_class", "shadow_mage")))
	if CLASS_PATHS.has(saved_class):
		selected_class_id = saved_class
	if data.get("classes") is Dictionary:
		_classes = data["classes"]
	if data.get("inventory") is Array:
		_inventory.clear()
		for gear_id: Variant in data["inventory"]:
			if find_gear(StringName(str(gear_id))) != null:
				_inventory.append(StringName(str(gear_id)))


## Perfil nuevo en memoria (no borra el archivo hasta el siguiente guardado).
func reset_progress() -> void:
	_classes = {}
	_inventory.clear()
	for gear_id in STARTER_GEAR:
		_inventory.append(gear_id)
	selected_class_id = &"shadow_mage"
	last_report = {}
	last_match_result = MatchResult.NONE


# --- Privado -------------------------------------------------------------------

func _progress(class_id: StringName) -> Dictionary:
	var key := String(class_id)
	if not _classes.has(key) or not _classes[key] is Dictionary:
		_classes[key] = {}
	var progress: Dictionary = _classes[key]
	if not progress.has("level"):
		progress["level"] = 1
	if not progress.has("xp"):
		progress["xp"] = 0
	if not progress.get("talents") is Dictionary:
		progress["talents"] = {}
	if not progress.get("equipped") is Dictionary:
		# Clase nueva: viene con el gear inicial puesto.
		var equipped := {"pvp": {}, "pve": {}}
		for gear_id in STARTER_GEAR:
			var item := find_gear(gear_id)
			if item != null:
				var mode_key := "pvp" if item.mode == GearData.Mode.PVP else "pve"
				equipped[mode_key][str(item.slot)] = String(item.id)
		progress["equipped"] = equipped
	return progress


func _equipped_slots(class_id: StringName, mode: GearData.Mode) -> Dictionary:
	var equipped: Dictionary = _progress(class_id)["equipped"]
	var key := "pvp" if mode == GearData.Mode.PVP else "pve"
	if not equipped.get(key) is Dictionary:
		equipped[key] = {}
	return equipped[key]


func _gear_of_mode(mode: GearData.Mode) -> Array[GearData]:
	var result: Array[GearData] = []
	for item in GEAR_CATALOG.items:
		if item != null and item.mode == mode:
			result.append(item)
	return result


## Prefiere piezas que el jugador aun no tiene; si ya las tiene todas, nada.
func _roll_loot(table: Array[GearData]) -> GearData:
	var candidates: Array[GearData] = []
	for item in table:
		if item != null and not owns_gear(item.id):
			candidates.append(item)
	if candidates.is_empty():
		return null
	return candidates[randi() % candidates.size()]


func _changed() -> void:
	save_game()
	profile_changed.emit()
