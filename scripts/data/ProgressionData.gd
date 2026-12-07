class_name ProgressionData
extends Resource
## Curva de experiencia y recompensas de partida.
##
## Subir de nivel no aumenta estadisticas: desbloquea habilidades
## (AbilityData.unlock_level) y tiers de talentos (TalentData.required_level).

@export var max_level: int = 10
## Experiencia necesaria para pasar del nivel i+1 al i+2.
@export var xp_to_next: Array[int] = [100, 140, 180, 230, 280, 340, 400, 470, 550]
@export var pvp_win_xp: int = 60
@export var pvp_loss_xp: int = 20
@export var pve_clear_xp: int = 80
## Probabilidad de recibir una pieza PvP al ganar una partida PvP.
@export_range(0.0, 1.0) var pvp_win_loot_chance: float = 0.5


func get_xp_to_next(level: int) -> int:
	var index := level - 1
	if level >= max_level or index < 0 or index >= xp_to_next.size():
		return 0
	return xp_to_next[index]


## Suma experiencia y devuelve {"level", "xp", "levels_gained"}.
## Al nivel maximo la experiencia se queda en 0.
func add_xp(level: int, xp: int, gained: int) -> Dictionary:
	var new_level := level
	var new_xp := xp + maxi(gained, 0)
	while new_level < max_level and new_xp >= get_xp_to_next(new_level):
		new_xp -= get_xp_to_next(new_level)
		new_level += 1
	if new_level >= max_level:
		new_xp = 0
	return {"level": new_level, "xp": new_xp, "levels_gained": new_level - level}
