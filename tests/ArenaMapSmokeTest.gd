extends Node
## Prueba de humo de las arenas.
##
##     godot --headless res://tests/ArenaMapSmokeTest.tscn
## Construye cada arena de data/arenas/ y comprueba spawns, colisiones y
## que un combatiente choca con los muros de verdad. Sale con codigo 1
## si algo falla.

const MAP_SCENE: PackedScene = preload("res://scenes/arena/ArenaMap.tscn")
const COMBATANT_SCENE: PackedScene = preload("res://scenes/characters/Combatant.tscn")

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	var ids := ArenaMap.list_arena_ids()
	_check(ids.size() >= 2, "hay al menos dos arenas en data/arenas (%d)" % ids.size())
	for arena_id: StringName in ids:
		await _test_arena(arena_id)
	print("")
	print("Comprobaciones: %d    Fallos: %d" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func _test_arena(arena_id: StringName) -> void:
	print("Arena %s:" % arena_id)
	var layout := load(ArenaMap.ARENA_DIR + String(arena_id) + ".tres") as ArenaLayout
	_check(layout != null, "el recurso carga como ArenaLayout")
	if layout == null:
		return
	var map: ArenaMap = MAP_SCENE.instantiate()
	map.use_selected_arena = false
	map.layout = layout
	add_child(map)
	await get_tree().physics_frame

	var size := layout.get_size()
	_check(size.x >= 20 and size.y >= 14, "tamano razonable (%dx%d)" % [size.x, size.y])
	_check(map.get_world_rect().size == Vector2(size * ArenaMap.TILE_SIZE), "get_world_rect cubre el mapa")

	for team: int in [Combatant.Team.PLAYER, Combatant.Team.ENEMY]:
		_check(map.get_spawn_count(team) > 0, "spawn del equipo %d" % team)
		var spawn := map.get_spawn_position(team)
		_check(map.is_walkable(spawn), "el spawn del equipo %d es pisable" % team)
		_check(map.get_world_rect().has_point(spawn), "el spawn del equipo %d esta dentro" % team)

	var solid: TileMapLayer = map.get_node("%SolidLayer")
	var corner := solid.get_cell_tile_data(Vector2i.ZERO)
	_check(corner != null and corner.get_collision_polygons_count(0) > 0, "los muros tienen colision")
	_check(not map.is_walkable(map.get_world_rect().position + Vector2(4, 4)), "la esquina no es pisable")

	# Un combatiente que corre hacia el muro izquierdo debe quedarse dentro.
	var unit: Combatant = COMBATANT_SCENE.instantiate()
	add_child(unit)
	unit.global_position = map.get_spawn_position(Combatant.Team.PLAYER)
	for i in 240:
		unit.movement.command_move_direction(Vector2.LEFT)
		await get_tree().physics_frame
	_check(unit.global_position.x > map.get_world_rect().position.x + ArenaMap.TILE_SIZE,
			"el muro detiene al combatiente (x=%.0f)" % unit.global_position.x)
	unit.queue_free()

	_test_queries(map, layout)
	await _test_projectile_blocked(map, layout)
	await _test_bot_reaches(map)
	map.queue_free()
	await get_tree().process_frame


func _test_queries(map: ArenaMap, layout: ArenaLayout) -> void:
	var pillar := _find_symbol(layout, "o")
	_check(pillar != Vector2i(-1, -1), "la arena tiene pilares")
	_check(map.blocks_projectiles(_cell_center(map, pillar)), "un pilar para proyectiles")
	var pit := _find_symbol(layout, "_")
	if pit != Vector2i(-1, -1):
		_check(not map.blocks_projectiles(_cell_center(map, pit)), "un abismo no para proyectiles")
		_check(not map.is_walkable(_cell_center(map, pit)), "un abismo no se pisa")

	var from := map.get_spawn_position(Combatant.Team.PLAYER) + Vector2(0, -18)
	var to := map.get_spawn_position(Combatant.Team.ENEMY) + Vector2(0, -18)
	var path := map.find_path(from, to)
	_check(path.size() > 2, "hay camino A* entre los spawns (%d puntos)" % path.size())
	var all_walkable := true
	var continuous := true
	var previous := from
	for point in path:
		all_walkable = all_walkable and map.is_walkable(point)
		continuous = continuous and previous.distance_to(point) <= ArenaMap.TILE_SIZE * 1.5
		previous = point
	_check(all_walkable, "todo el camino es pisable")
	_check(continuous, "el camino va casilla a casilla")
	_check(path.size() > 0 and path[path.size() - 1].distance_to(to) < 1.0, "el camino acaba en el destino")
	var outside := map.get_world_rect().position - Vector2(64, 64)
	_check(not map.has_walkable_line(from, outside), "no hay linea andando hacia fuera del mapa")
	_check(map.find_projectile_block(from, outside) != Vector2.INF, "el muro exterior para proyectiles")


## Dispara un proyectil a un objetivo con un pilar en medio: debe chocar.
func _test_projectile_blocked(map: ArenaMap, layout: ArenaLayout) -> void:
	var pillar := _find_clear_pillar(layout)
	if pillar == Vector2i(-1, -1):
		print("  (sin pilar con hueco a los lados; se omite el proyectil)")
		return
	var center := _cell_center(map, pillar)
	# Pies a 32 px bajo el centro: el punto de mira queda a la altura del pilar.
	var shooter: Combatant = COMBATANT_SCENE.instantiate()
	var target: Combatant = COMBATANT_SCENE.instantiate()
	shooter.team = Combatant.Team.PLAYER
	target.team = Combatant.Team.ENEMY
	add_child(shooter)
	add_child(target)
	shooter.global_position = center + Vector2(-96, 32)
	target.global_position = center + Vector2(96, 32)
	var ability := AbilityData.new()
	ability.id = &"test_bolt"
	ability.damage = 50
	ability.projectile_speed = 600.0
	var before := target.health.current_health
	var projectile := AbilityProjectile.new()
	projectile.source = shooter
	projectile.target = target
	projectile.ability = ability
	add_child(projectile)
	projectile.global_position = shooter.get_aim_point()
	for i in 40:
		await get_tree().physics_frame
	_check(not is_instance_valid(projectile), "el proyectil desaparece al chocar")
	_check(target.health.current_health == before, "el pilar cubre: sin dano (%d -> %d)" % [before, target.health.current_health])
	shooter.queue_free()
	target.queue_free()
	await get_tree().process_frame


## Un bot con un rival al otro lado del mapa debe rodear lo que haga falta
## y acercarse (sin habilidades, solo movimiento).
func _test_bot_reaches(map: ArenaMap) -> void:
	var bot_body: Combatant = COMBATANT_SCENE.instantiate()
	var rival: Combatant = COMBATANT_SCENE.instantiate()
	bot_body.team = Combatant.Team.ENEMY
	rival.team = Combatant.Team.PLAYER
	add_child(bot_body)
	add_child(rival)
	bot_body.global_position = map.get_spawn_position(Combatant.Team.ENEMY)
	rival.global_position = map.get_spawn_position(Combatant.Team.PLAYER)
	var brain := SimpleBotController.new()
	brain.combatant = bot_body
	brain.opponent = rival
	brain.map = map
	brain.preferred_distance = 60.0
	brain.distance_tolerance = 20.0
	brain.aggression = 0.0
	bot_body.add_child(brain)
	var start := bot_body.global_position.distance_to(rival.global_position)
	for i in 900:
		await get_tree().physics_frame
	var end := bot_body.global_position.distance_to(rival.global_position)
	_check(end < 160.0, "el bot rodea obstaculos y llega al rival (%.0f -> %.0f px)" % [start, end])
	bot_body.queue_free()
	rival.queue_free()
	await get_tree().process_frame


func _find_symbol(layout: ArenaLayout, symbol: String) -> Vector2i:
	var size := layout.get_size()
	for y in size.y:
		for x in size.x:
			if layout.get_symbol(Vector2i(x, y)) == symbol:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## Un pilar con tres casillas pisables a cada lado en su fila y la de abajo.
func _find_clear_pillar(layout: ArenaLayout) -> Vector2i:
	var size := layout.get_size()
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x, y)
			if layout.get_symbol(cell) != "o":
				continue
			var clear := true
			for dx in [-4, -3, -2, -1, 1, 2, 3, 4]:
				for dy in [0, 1, 2]:
					clear = clear and ArenaMap.WALKABLE_SYMBOLS.contains(layout.get_symbol(cell + Vector2i(dx, dy)))
			if clear:
				return cell
	return Vector2i(-1, -1)


func _cell_center(map: ArenaMap, cell: Vector2i) -> Vector2:
	return map.to_global(Vector2(cell) * ArenaMap.TILE_SIZE + Vector2.ONE * ArenaMap.TILE_SIZE * 0.5)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FALLA ", label)
