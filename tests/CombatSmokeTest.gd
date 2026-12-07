extends Node
## Prueba de humo del nucleo de combate.
##
## Se ejecuta sin abrir el editor:
##     godot --headless res://tests/CombatSmokeTest.tscn
## Termina con codigo 1 si alguna comprobacion falla, para poder
## engancharla a un hook de commit o a integracion continua mas adelante.

const COMBATANT_SCENE: PackedScene = preload("res://scenes/characters/Combatant.tscn")
const SHADOW_MAGE: ClassData = preload("res://data/classes/shadow_mage.tres")
const DECAY: StatusEffectData = preload("res://data/effects/decay.tres")
const BASTION_EFFECT: StatusEffectData = preload("res://data/effects/bastion.tres")
const IRONVEIL: ClassData = preload("res://data/classes/ironveil.tres")
const DAWNKEEPER: ClassData = preload("res://data/classes/dawnkeeper.tres")
const SHADOWBLADE: ClassData = preload("res://data/classes/shadowblade.tres")
const VEILBINDER: ClassData = preload("res://data/classes/veilbinder.tres")
const PROGRESSION: ProgressionData = preload("res://data/progression/progression.tres")
const PVP_RULES: PvpRulesData = preload("res://data/rules/pvp_rules.tres")
const CHAMPION_CROWN: GearData = preload("res://data/gear/pvp_champion_crown.tres")
const GLADIUS: GearData = preload("res://data/gear/pvp_gladius.tres")
## Indices de las habilidades del Shadow Mage en su ClassData.
const DART: int = 0
const NOVA: int = 1
const MARK: int = 2
## Cuadros de fisica maximos antes de dar por fallido un desplazamiento.
const MOVEMENT_TIMEOUT_FRAMES: int = 300

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	await _test_health_basics()
	await _test_death()
	await _test_movement()
	await _test_class_health()
	await _test_target_abilities()
	await _test_ground_ability()
	await _test_status_effects()
	await _test_dash_and_self_area()
	await _test_gdd_classes()
	_test_loadout_builder()
	_test_progression()
	_test_rewards()

	print("")
	print("Comprobaciones: %d    Fallos: %d" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _test_health_basics() -> void:
	print("Vida:")
	var unit: Combatant = await _spawn()

	_check(unit.health.current_health == unit.health.max_health, "empieza con la vida maxima")

	unit.take_damage(30)
	_check(unit.health.current_health == 70, "el dano resta vida")

	unit.health.heal(10)
	_check(unit.health.current_health == 80, "la curacion suma vida")

	unit.health.heal(9999)
	_check(unit.health.current_health == 100, "la curacion no supera el maximo")

	unit.take_damage(-5)
	_check(unit.health.current_health == 100, "el dano negativo se ignora")

	unit.queue_free()


func _test_death() -> void:
	print("Muerte:")
	var unit: Combatant = await _spawn()
	var state := {"died": false}
	unit.died.connect(func(_combatant: Combatant) -> void: state["died"] = true)

	unit.take_damage(9999)
	_check(unit.health.current_health == 0, "la vida no baja de cero")
	_check(state["died"], "emite la senal died al llegar a cero")
	_check(not unit.is_alive(), "deja de considerarse vivo")

	unit.take_damage(10)
	_check(unit.health.current_health == 0, "un combatiente muerto ya no recibe dano")

	unit.queue_free()


func _test_movement() -> void:
	print("Movimiento tap/click:")
	var unit: Combatant = await _spawn()
	unit.global_position = Vector2.ZERO

	var destination := Vector2(320, 0)
	var state := {"reached": false}
	unit.movement.destination_reached.connect(func() -> void: state["reached"] = true)

	_check(not unit.movement.has_destination(), "arranca sin destino")
	unit.movement.command_move_to(destination)
	_check(unit.movement.has_destination(), "acepta la orden de movimiento")

	for _i in MOVEMENT_TIMEOUT_FRAMES:
		await get_tree().physics_frame
		if state["reached"]:
			break

	_check(state["reached"], "alcanza el destino ordenado")
	_check(
		unit.global_position.distance_to(destination) <= unit.movement.arrival_radius,
		"se detiene dentro del radio de llegada"
	)
	_check(not unit.movement.has_destination(), "olvida el destino al llegar")

	unit.queue_free()


func _test_class_health() -> void:
	print("Datos de clase:")
	var data: ClassData = SHADOW_MAGE.duplicate()
	data.max_health = 140
	var unit: Combatant = await _spawn(Combatant.Team.PLAYER, data)
	_check(unit.health.max_health == 140, "aplica la vida maxima de la clase")
	_check(unit.health.current_health == 140, "empieza con la vida maxima de la clase")
	_check(unit.abilities.get_abilities().size() == data.base_abilities.size(), "carga las habilidades de la clase")
	unit.queue_free()


func _test_target_abilities() -> void:
	print("Habilidades con objetivo:")
	var caster: Combatant = await _spawn(Combatant.Team.PLAYER, SHADOW_MAGE)
	var enemy: Combatant = await _spawn(Combatant.Team.ENEMY, null)
	caster.global_position = Vector2.ZERO
	var dart := caster.abilities.get_ability(DART)

	enemy.global_position = Vector2(dart.cast_range + 200.0, 0)
	_check(not caster.abilities.use_ability(DART), "fuera de rango falla")
	_check(caster.cooldowns.is_ready(dart.id), "fallar no consume el cooldown")

	enemy.global_position = Vector2(dart.cast_range - 50.0, 0)
	_check(caster.abilities.use_ability(DART), "en rango se lanza con apuntado automatico")
	_check(caster.current_target == enemy, "el apuntado automatico fija el objetivo")
	_check(not caster.cooldowns.is_ready(dart.id), "lanzar consume el cooldown")
	_check(not caster.abilities.use_ability(DART), "en cooldown no se puede relanzar")
	await _wait_physics_frames(60)
	_check(enemy.health.current_health == 100 - dart.damage, "el proyectil aplica su dano al llegar")

	_check(not caster.abilities.use_ability_at(MARK, Vector2(0, 300)),
		"apuntar a mano lejos del enemigo no elige objetivo")
	_check(caster.abilities.use_ability_at(MARK, enemy.global_position + Vector2(0, 30)),
		"apuntar a mano cerca del enemigo lo elige (ayuda de apuntado)")
	_check(enemy.effects.has_effect(DECAY.id), "la marca aplica su efecto")

	caster.queue_free()
	enemy.queue_free()


func _test_ground_ability() -> void:
	print("Habilidad de area:")
	var caster: Combatant = await _spawn(Combatant.Team.PLAYER, SHADOW_MAGE)
	var enemy: Combatant = await _spawn(Combatant.Team.ENEMY, null)
	var bystander: Combatant = await _spawn(Combatant.Team.ENEMY, null)
	caster.global_position = Vector2.ZERO
	enemy.global_position = Vector2(300, 0)
	bystander.global_position = Vector2(300, 400)
	var nova := caster.abilities.get_ability(NOVA)

	_check(caster.abilities.use_ability(NOVA), "el area se lanza sobre el enemigo mas cercano")
	_check(enemy.health.current_health == 100, "el area no golpea antes del retardo")
	await get_tree().create_timer(nova.impact_delay + 0.15).timeout
	_check(enemy.health.current_health == 100 - nova.damage, "el area golpea al detonar")
	_check(bystander.health.current_health == 100, "el area no golpea fuera de su radio")
	_check(caster.health.current_health == 100, "el area no golpea a su lanzador")

	caster.queue_free()
	enemy.queue_free()
	bystander.queue_free()


func _test_status_effects() -> void:
	print("Efectos de estado:")
	var unit: Combatant = await _spawn(Combatant.Team.ENEMY, null)
	unit.effects.apply(DECAY)
	unit.effects.apply(DECAY)
	_check(unit.effects.get_active_count() == 1, "reaplicar refresca, no apila")
	unit.take_damage(20)
	_check(unit.health.current_health == 100 - roundi(20 * DECAY.damage_taken_multiplier),
		"la marca amplifica el dano recibido")
	unit.take_damage(9999)
	_check(unit.effects.get_active_count() == 0, "morir limpia los efectos")
	unit.queue_free()


func _test_dash_and_self_area() -> void:
	print("Carga y area propia (Ironveil):")
	var tank: Combatant = await _spawn(Combatant.Team.PLAYER, IRONVEIL)
	var enemy: Combatant = await _spawn(Combatant.Team.ENEMY, null)
	tank.global_position = Vector2.ZERO
	enemy.global_position = Vector2(300, 0)
	var charge := tank.abilities.get_ability(1)
	_check(tank.abilities.use_ability(1), "la carga se lanza con objetivo en rango")
	await _wait_physics_frames(60)
	_check(tank.global_position.distance_to(enemy.global_position) < 80.0, "la carga lleva al lanzador junto al objetivo")
	_check(enemy.health.current_health == 100 - charge.damage, "la carga golpea al llegar")

	var bastion_index := 2
	_check(tank.abilities.use_ability(bastion_index), "Bastion se lanza sobre uno mismo")
	_check(tank.effects.has_effect(BASTION_EFFECT.id), "Bastion aplica su efecto al lanzador")
	var before := tank.health.current_health
	tank.take_damage(20)
	_check(tank.health.current_health == before - 10, "Bastion reduce el dano a la mitad")

	var quake := tank.abilities.get_ability(3)
	var health_before := enemy.health.current_health
	_check(tank.abilities.use_ability(3), "el area propia se lanza sin objetivo")
	await get_tree().create_timer(quake.impact_delay + 0.15).timeout
	_check(enemy.health.current_health == health_before - quake.damage, "el area propia golpea a los enemigos cercanos")
	_check(tank.health.current_health == before - 10, "el area propia no golpea al lanzador")
	tank.queue_free()
	enemy.queue_free()


func _test_gdd_classes() -> void:
	print("Clases base del GDD (Dawnkeeper, Shadowblade, Veilbinder):")
	for data: ClassData in [DAWNKEEPER, SHADOWBLADE, VEILBINDER]:
		_check(data.base_abilities.size() == 4, "%s tiene 4 habilidades" % data.display_name)
		_check(data.sprite_frames != null and data.sprite_frames.has_animation(&"idle"), "%s tiene sprites" % data.display_name)
		var tall := CharacterVisual.frames_height(data.sprite_frames)
		_check(tall == 80.0, "%s usa frames de 80 de alto (GDD)" % data.display_name)
		# Sin animacion propia de lanzamiento, CharacterVisual usa "attack".
		for ability in data.base_abilities:
			_check(data.sprite_frames.has_animation(ability.cast_animation) or data.sprite_frames.has_animation(&"attack"),
					"%s puede animar %s" % [data.display_name, ability.display_name])

	# Dawnkeeper: escudo que absorbe y curacion al lanzar.
	var healer: Combatant = await _spawn(Combatant.Team.PLAYER, DAWNKEEPER)
	var dummy: Combatant = await _spawn(Combatant.Team.ENEMY, null)
	healer.global_position = Vector2.ZERO
	dummy.global_position = Vector2(200, 0)
	healer.health.take_damage(30)
	var hp := healer.health.current_health
	_check(healer.abilities.use_ability(1), "Egida Solar se lanza")
	_check(healer.effects.get_shield() == 35, "Egida Solar da 35 de escudo")
	healer.take_damage(20)
	_check(healer.health.current_health == hp and healer.effects.get_shield() == 15, "el escudo absorbe el dano")
	healer.take_damage(25)
	_check(healer.health.current_health == hp - 10, "el dano sobrante atraviesa el escudo")
	_check(healer.effects.get_shield() == 0 and not healer.effects.has_effect(&"aegis"), "el escudo agotado se rompe")
	hp = healer.health.current_health
	_check(healer.abilities.use_ability(0), "Lanza de Alba se lanza")
	_check(healer.health.current_health == hp + 4, "Lanza de Alba cura al lanzador")
	hp = healer.health.current_health
	healer.abilities.use_ability(3)
	_check(healer.health.current_health == mini(hp + 20, healer.health.max_health), "Plegaria de Aurora cura 20 al instante")
	_check(healer.effects.has_effect(&"renewal"), "Plegaria deja curacion en el tiempo")
	healer.health.take_damage(40)
	hp = healer.health.current_health
	await get_tree().create_timer(1.1).timeout
	_check(healer.health.current_health > hp, "Renacer cura por segundo")
	healer.queue_free()
	dummy.queue_free()

	# Shadowblade: Filo Nocturno sube el dano infligido.
	var blade: Combatant = await _spawn(Combatant.Team.PLAYER, SHADOWBLADE)
	var target: Combatant = await _spawn(Combatant.Team.ENEMY, null)
	blade.global_position = Vector2.ZERO
	target.global_position = Vector2(60, 0)
	var cut := blade.abilities.get_ability(0)
	_check(blade.abilities.use_ability(0), "Tajo Umbrio golpea cuerpo a cuerpo")
	_check(target.health.current_health == 100 - cut.damage, "Tajo Umbrio hace su dano base")
	_check(blade.abilities.use_ability(3), "Filo Nocturno se lanza")
	var before := target.health.current_health
	await get_tree().create_timer(cut.cooldown + 0.05).timeout
	blade.abilities.use_ability(0)
	_check(target.health.current_health == before - roundi(cut.damage * 1.4), "Filo Nocturno: +40% de dano")
	blade.queue_free()
	target.queue_free()

	# Veilbinder: Desgaste baja el dano que inflige el enemigo.
	var binder: Combatant = await _spawn(Combatant.Team.PLAYER, VEILBINDER)
	var foe: Combatant = await _spawn(Combatant.Team.ENEMY, null)
	foe.effects.apply(load("res://data/effects/sapped.tres"))
	_check(foe.outgoing_damage(20) == 16, "Desgaste: el enemigo inflige -20%")
	_check(binder.abilities.use_ability(2), "Trama de Poder se lanza")
	_check(binder.outgoing_damage(20) == 25, "Trama de Poder: +25% de dano")
	var bhp := binder.health.current_health
	binder.take_damage(20)
	_check(binder.health.current_health == bhp - 17, "Trama de Poder: -15% de dano recibido")
	binder.queue_free()
	foe.queue_free()


func _test_loadout_builder() -> void:
	print("Loadout (nivel, talentos, gear):")
	var no_talents: Array[TalentData] = []
	var no_gear: Array[GearData] = []
	var level_one := LoadoutBuilder.build(SHADOW_MAGE, 1, no_talents, no_gear)
	var locked := 0
	for ability in SHADOW_MAGE.base_abilities:
		if ability.unlock_level > 1:
			locked += 1
	_check(level_one.base_abilities.size() == SHADOW_MAGE.base_abilities.size() - locked,
		"el nivel filtra las habilidades bloqueadas")
	_check(level_one != SHADOW_MAGE and level_one.base_abilities[0] != SHADOW_MAGE.base_abilities[0],
		"no modifica los recursos originales")

	var sharp: TalentData = null
	for talent in SHADOW_MAGE.talents:
		if talent.id == &"sm_sharp_darts":
			sharp = talent
	var talents: Array[TalentData] = [sharp]
	var with_talent := LoadoutBuilder.build(SHADOW_MAGE, 10, talents, no_gear)
	var dart_base := SHADOW_MAGE.base_abilities[0]
	_check(with_talent.base_abilities[0].damage == roundi(dart_base.damage * sharp.damage_multiplier),
		"el talento modifica solo su habilidad")
	_check(SHADOW_MAGE.base_abilities[0].damage == dart_base.damage, "el dato base sigue intacto")

	var gear: Array[GearData] = [CHAMPION_CROWN, GLADIUS]
	var totals := LoadoutBuilder.gear_totals(gear, PVP_RULES)
	_check(totals["damage_multiplier"] <= PVP_RULES.max_damage_multiplier + 0.0001, "PvP recorta el dano al tope")
	_check(totals["cooldown_multiplier"] >= PVP_RULES.min_cooldown_multiplier - 0.0001, "PvP recorta la reduccion de cooldown")
	var uncapped := LoadoutBuilder.gear_totals(gear)
	_check(uncapped["damage_multiplier"] > totals["damage_multiplier"], "sin reglas PvP no hay tope")


func _test_progression() -> void:
	print("Progresion:")
	var first := PROGRESSION.get_xp_to_next(1)
	var result := PROGRESSION.add_xp(1, 0, first - 1)
	_check(result["level"] == 1 and result["xp"] == first - 1, "sin llegar al umbral no sube")
	result = PROGRESSION.add_xp(1, first - 1, 1)
	_check(result["level"] == 2 and result["xp"] == 0, "al llegar al umbral sube de nivel")
	result = PROGRESSION.add_xp(1, 0, 999999)
	_check(result["level"] == PROGRESSION.max_level and result["xp"] == 0, "no pasa del nivel maximo")


func _test_rewards() -> void:
	print("Recompensas y perfil:")
	GameState.persist = false
	GameState.reset_progress()
	GameState.selected_class_id = &"shadow_mage"
	GameState.selected_mode = GameState.GameMode.PVE_DUNGEON
	var report := GameState.grant_match_rewards(true, 10)
	_check(report["xp"] == PROGRESSION.pve_clear_xp + 10, "completar la mazmorra da su experiencia")
	_check(report["loot"] != null, "completar la mazmorra da botin nuevo")
	_check(GameState.owns_gear((report["loot"] as GearData).id), "el botin entra al inventario")
	GameState.equip(&"shadow_mage", report["loot"])
	var loot: GearData = report["loot"]
	_check(GameState.get_equipped_in_slot(&"shadow_mage", loot.mode, loot.slot) == loot, "el botin se puede equipar")
	GameState.selected_mode = GameState.GameMode.PVP_BOT
	report = GameState.grant_match_rewards(false)
	_check(report["xp"] == PROGRESSION.pvp_loss_xp, "perder un duelo da experiencia de consuelo")
	GameState.reset_progress()


func _wait_physics_frames(count: int) -> void:
	for _i in count:
		await get_tree().physics_frame


func _spawn(team: Combatant.Team = Combatant.Team.PLAYER, data: ClassData = null) -> Combatant:
	var unit: Combatant = COMBATANT_SCENE.instantiate()
	unit.team = team
	unit.class_data = data
	add_child(unit)
	await get_tree().process_frame
	return unit


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("  OK    %s" % description)
	else:
		_failures += 1
		printerr("  FALLA %s" % description)
