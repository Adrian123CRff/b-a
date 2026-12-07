class_name GearData
extends Resource
## Pieza de equipo. El gear PvP y el PvE son conjuntos separados: en una
## partida PvP solo cuenta el gear PvP (y con topes, ver PvpRulesData), y
## en PvE solo el gear PvE.

enum Slot { WEAPON, ARMOR, TRINKET }
enum Mode { PVP, PVE }
enum Rarity { COMMON, RARE, EPIC }

const SLOT_NAMES: Array[String] = ["Arma", "Armadura", "Abalorio"]
const RARITY_COLORS: Array[Color] = [Color(0.85, 0.85, 0.85), Color(0.4, 0.65, 1.0), Color(0.75, 0.45, 1.0)]

@export var id: StringName
@export var display_name: String
@export var slot: Slot = Slot.WEAPON
@export var mode: Mode = Mode.PVE
@export var rarity: Rarity = Rarity.COMMON
@export var bonus_max_health: int = 0
@export var damage_multiplier: float = 1.0
@export var cooldown_multiplier: float = 1.0
@export var move_speed_multiplier: float = 1.0


func get_summary() -> String:
	var parts: Array[String] = []
	if bonus_max_health != 0:
		parts.append("%+d vida" % bonus_max_health)
	if not is_equal_approx(damage_multiplier, 1.0):
		parts.append("%+d%% dano" % roundi((damage_multiplier - 1.0) * 100.0))
	if not is_equal_approx(cooldown_multiplier, 1.0):
		parts.append("%+d%% cooldown" % roundi((cooldown_multiplier - 1.0) * 100.0))
	if not is_equal_approx(move_speed_multiplier, 1.0):
		parts.append("%+d%% velocidad" % roundi((move_speed_multiplier - 1.0) * 100.0))
	return ", ".join(parts)
