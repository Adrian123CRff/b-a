class_name LoadoutBuilder
extends RefCounted
## Construye la ClassData efectiva de un personaje para una partida.
##
## Parte de la ClassData base y devuelve una copia con: solo las
## habilidades desbloqueadas por nivel, los talentos elegidos aplicados y
## el gear del modo de juego aplicado (con topes en PvP). Los recursos
## originales nunca se modifican, asi que editar un .tres sigue siendo la
## unica forma de balancear.


static func build(base: ClassData, level: int, talents: Array[TalentData],
		gear: Array[GearData], pvp_rules: PvpRulesData = null) -> ClassData:
	var totals := gear_totals(gear, pvp_rules)
	var bonus_health: int = totals["bonus_max_health"]
	var speed_multiplier: float = totals["move_speed_multiplier"]
	for talent in talents:
		if talent != null and talent.target_ability_id == &"":
			bonus_health += talent.bonus_max_health
			speed_multiplier *= talent.move_speed_multiplier

	var result: ClassData = base.duplicate()
	result.max_health = base.max_health + bonus_health
	result.move_speed = base.move_speed * speed_multiplier

	var abilities: Array[AbilityData] = []
	for ability in base.base_abilities:
		if ability == null or ability.unlock_level > level:
			continue
		var copy: AbilityData = ability.duplicate()
		var damage_multiplier: float = totals["damage_multiplier"]
		var cooldown_multiplier: float = totals["cooldown_multiplier"]
		for talent in talents:
			if talent == null or talent.target_ability_id != ability.id:
				continue
			damage_multiplier *= talent.damage_multiplier
			cooldown_multiplier *= talent.cooldown_multiplier
			copy.cast_range += talent.range_bonus
			copy.area_radius += talent.area_radius_bonus
		copy.damage = roundi(ability.damage * damage_multiplier)
		copy.heal = roundi(ability.heal * damage_multiplier)
		copy.cooldown = ability.cooldown * cooldown_multiplier
		abilities.append(copy)
	result.base_abilities = abilities
	return result


## Suma las bonificaciones del gear. Con reglas PvP, las recorta a sus topes.
static func gear_totals(gear: Array[GearData], pvp_rules: PvpRulesData = null) -> Dictionary:
	var bonus_health := 0
	var damage_multiplier := 1.0
	var cooldown_multiplier := 1.0
	var speed_multiplier := 1.0
	for piece in gear:
		if piece == null:
			continue
		bonus_health += piece.bonus_max_health
		damage_multiplier *= piece.damage_multiplier
		cooldown_multiplier *= piece.cooldown_multiplier
		speed_multiplier *= piece.move_speed_multiplier
	if pvp_rules != null:
		bonus_health = mini(bonus_health, pvp_rules.max_bonus_health)
		damage_multiplier = minf(damage_multiplier, pvp_rules.max_damage_multiplier)
		cooldown_multiplier = maxf(cooldown_multiplier, pvp_rules.min_cooldown_multiplier)
		speed_multiplier = minf(speed_multiplier, pvp_rules.max_move_speed_multiplier)
	return {
		"bonus_max_health": bonus_health,
		"damage_multiplier": damage_multiplier,
		"cooldown_multiplier": cooldown_multiplier,
		"move_speed_multiplier": speed_multiplier,
	}
