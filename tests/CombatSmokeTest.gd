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
	_check(unit.abilities.get_abilities().size() == 3, "carga las 3 habilidades de la clase")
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
