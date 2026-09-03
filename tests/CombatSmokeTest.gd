extends Node
## Prueba de humo del nucleo de combate.
##
## Se ejecuta sin abrir el editor:
##     godot --headless res://tests/CombatSmokeTest.tscn
## Termina con codigo 1 si alguna comprobacion falla, para poder
## engancharla a un hook de commit o a integracion continua mas adelante.

const COMBATANT_SCENE: PackedScene = preload("res://scenes/characters/Combatant.tscn")
## Cuadros de fisica maximos antes de dar por fallido un desplazamiento.
const MOVEMENT_TIMEOUT_FRAMES: int = 300

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	await _test_health_basics()
	await _test_death()
	await _test_movement()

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


func _spawn() -> Combatant:
	var unit: Combatant = COMBATANT_SCENE.instantiate()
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
