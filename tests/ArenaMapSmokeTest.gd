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
	map.queue_free()
	await get_tree().process_frame


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FALLA ", label)
