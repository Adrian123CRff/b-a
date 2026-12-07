class_name ArenaMap
extends Node2D
## Construye una arena jugable a partir de un ArenaLayout.
##
## Pinta suelo, runas, muros y obstaculos con el tileset del Nexo
## (art/arena/nexus_tileset.tres), crea las luces y las particulas de
## ambiente y expone los puntos de aparicion. Las colisiones vienen del
## propio tileset: muros, pilares, cristales, braseros y abismos estan en
## la capa de fisica 1, la misma que usan los combatientes.
##
## La arena que se carga es GameState.selected_arena_id si existe su
## recurso en data/arenas/; si no, la exportada en `layout`.

## Casillas de 64 px: el arte se dibuja a 32 px y se amplia x2, la misma
## densidad de pixel que los personajes (un heroe mide unas 2 casillas).
const TILE_SIZE: int = 64
const ARENA_DIR: String = "res://data/arenas/"
const SOURCE_ID: int = 0

# Coordenadas en el atlas art/arena/nexus_tileset.png (8x3).
const FLOOR_VARIANTS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
const TILE_FLOOR_CRACKED := Vector2i(4, 0)
const TILE_GRATE := Vector2i(5, 0)
const TILE_SPAWN_PLAYER := Vector2i(6, 0)
const TILE_SPAWN_ENEMY := Vector2i(7, 0)
const TILE_WALL_TOP := Vector2i(0, 1)
const TILE_WALL_FACE := Vector2i(1, 1)
const TILE_PILLAR := Vector2i(2, 1)
const TILE_CRYSTAL := Vector2i(3, 1)
const TILE_BRAZIER := Vector2i(4, 1)
const TILE_PIT := Vector2i(5, 1)
const TILE_PIT_EDGE := Vector2i(0, 2)
const TILE_RUNE := Vector2i(6, 1)
const TILE_CONDUIT := Vector2i(7, 1)
## Solo en tilesets que los tengan (p. ej. la mazmorra); si no, se usa el
## suelo o la fachada normal.
const TILE_WALL_FACE_UPPER := Vector2i(1, 2)
const TILE_FLOOR_BONES := Vector2i(5, 2)
const TILE_FLOOR_BLOOD := Vector2i(6, 2)
const TILE_FLOOR_MOSS := Vector2i(7, 2)
const EXTRA_FLOOR_VARIANTS: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 3), Vector2i(2, 3), Vector2i(3, 3)]
## Las luces de braseros y faroles van a la altura de la llama (los
## obstaculos altos se dibujan hacia arriba desde su casilla).
const FLAME_LIGHT_OFFSET := Vector2(0, -44)

const WALKABLE_SYMBOLS: String = ".,+=gABbrm"
## Lo que detiene un proyectil: muros, pilares, cristales y braseros.
## Los abismos no: por encima de un pozo se puede disparar.
const PROJECTILE_BLOCKING_SYMBOLS: String = "#o*L"
## Capas de dibujo. Los personajes y los obstaculos van en 0 ordenados por
## Y; el suelo y las areas por debajo, los numeros y destellos por encima.
const Z_VOID: int = -20
const Z_FLOOR: int = -10
const Z_GROUND_FX: int = -5
const Z_AIR_FX: int = 5
const Z_OVERLAY: int = 10
## Distancia de los pies al centro del circulo de colision del
## Combatant; se suma al centro del tile para que aparezca centrado.
const SPAWN_FOOT_OFFSET := Vector2(0, 18)

@export var layout: ArenaLayout
## Falso = ignora GameState y usa siempre `layout` (escenas de prueba).
@export var use_selected_arena: bool = true
@export var lights_enabled: bool = true
## Tope de luces dinamicas. En movil se usa la mitad.
@export_range(0, 32) var max_lights: int = 12
@export var rune_pulse_speed: float = 1.6

var _spawns: Dictionary = {}  # Team (int) -> Array[Vector2] en coordenadas locales
var _flicker_lights: Array[PointLight2D] = []
var _flicker_base: Array[float] = []
var _time: float = 0.0
var _light_texture: GradientTexture2D
var _void: Polygon2D
var _astar: AStarGrid2D

@onready var _floor_layer: TileMapLayer = %FloorLayer
@onready var _decor_layer: TileMapLayer = %DecorLayer
@onready var _rune_layer: TileMapLayer = %RuneLayer
@onready var _solid_layer: TileMapLayer = %SolidLayer
@onready var _lights_root: Node2D = %Lights
@onready var _ambient: CanvasModulate = %Ambient
@onready var _motes: CPUParticles2D = %Motes


func _ready() -> void:
	add_to_group(&"arena_map")
	# El suelo va por debajo de todo lo que se ordena por Y; los obstaculos
	# (SolidLayer) se ordenan con los personajes: si pasas por detras de un
	# pilar, el pilar te tapa.
	y_sort_enabled = true
	_solid_layer.y_sort_enabled = true
	for layer: TileMapLayer in [_floor_layer, _decor_layer, _rune_layer]:
		layer.z_index = Z_FLOOR
	_motes.z_index = Z_AIR_FX
	_void = Polygon2D.new()
	_void.name = "Void"
	_void.z_index = Z_VOID
	add_child(_void)
	move_child(_void, 0)
	var selected := _load_selected_layout()
	if selected != null:
		layout = selected
	build()


func _process(delta: float) -> void:
	_time += delta
	_rune_layer.modulate.a = 0.7 + 0.3 * sin(_time * rune_pulse_speed)
	for i in _flicker_lights.size():
		var light := _flicker_lights[i]
		var flicker := sin(_time * 11.0 + i * 1.7) * 0.06 + sin(_time * 23.0 + i * 0.9) * 0.04
		light.energy = _flicker_base[i] + flicker


## Reconstruye todo el mapa desde `layout`. Se puede llamar de nuevo para
## cambiar de arena sin recargar la escena.
func build() -> void:
	for layer: TileMapLayer in [_floor_layer, _decor_layer, _rune_layer, _solid_layer]:
		layer.clear()
	for child in _lights_root.get_children():
		child.queue_free()
	_flicker_lights.clear()
	_flicker_base.clear()
	_astar = null
	_spawns = {Combatant.Team.PLAYER: [], Combatant.Team.ENEMY: []}
	if layout == null or layout.rows.is_empty():
		push_error("ArenaMap: no hay ArenaLayout asignado.")
		return

	_apply_tileset()
	var size := layout.get_size()
	var crystals: Array[Vector2] = []
	var braziers: Array[Vector2] = []
	var core_sum := Vector2.ZERO
	var core_count := 0

	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x, y)
			var symbol := layout.get_symbol(cell)
			var center := _floor_layer.map_to_local(cell)
			if symbol != "#" and symbol != "_":
				_floor_layer.set_cell(cell, SOURCE_ID, _floor_variant(cell, symbol))
			match symbol:
				"#":
					var below := layout.get_symbol(cell + Vector2i.DOWN)
					var tile := TILE_WALL_FACE if below != "#" and below != "_" else TILE_WALL_TOP
					if tile == TILE_WALL_TOP and below == "#" and _has_tile(TILE_WALL_FACE_UPPER):
						# Muro de dos casillas: la de arriba es la parte alta de la fachada.
						var below2 := layout.get_symbol(cell + Vector2i(0, 2))
						if below2 != "#" and below2 != "_":
							tile = TILE_WALL_FACE_UPPER
					_solid_layer.set_cell(cell, SOURCE_ID, tile)
				"_":
					var above := layout.get_symbol(cell + Vector2i.UP)
					var pit_tile := TILE_PIT if above == "_" or above == "#" else TILE_PIT_EDGE
					_solid_layer.set_cell(cell, SOURCE_ID, pit_tile)
				"o":
					_solid_layer.set_cell(cell, SOURCE_ID, TILE_PILLAR)
				"*":
					_solid_layer.set_cell(cell, SOURCE_ID, TILE_CRYSTAL)
					crystals.append(center + (FLAME_LIGHT_OFFSET if _is_tall(TILE_CRYSTAL) else Vector2.ZERO))
				"L":
					_solid_layer.set_cell(cell, SOURCE_ID, TILE_BRAZIER)
					braziers.append(center + (FLAME_LIGHT_OFFSET if _is_tall(TILE_BRAZIER) else Vector2.ZERO))
				"+":
					_rune_layer.set_cell(cell, SOURCE_ID, TILE_RUNE)
					core_sum += center
					core_count += 1
				"=":
					_rune_layer.set_cell(cell, SOURCE_ID, TILE_CONDUIT)
				"A":
					_decor_layer.set_cell(cell, SOURCE_ID, TILE_SPAWN_PLAYER)
					_spawns[Combatant.Team.PLAYER].append(center + SPAWN_FOOT_OFFSET)
				"B":
					_decor_layer.set_cell(cell, SOURCE_ID, TILE_SPAWN_ENEMY)
					_spawns[Combatant.Team.ENEMY].append(center + SPAWN_FOOT_OFFSET)

	_ambient.color = layout.ambient_color if lights_enabled else Color.WHITE
	_build_lights(crystals, braziers, core_sum / core_count if core_count > 0 else Vector2.INF)
	_build_motes()
	_build_void()


## Punto de aparicion global para un equipo. Con varios jugadores por
## equipo, `index` reparte los puntos en orden y luego repite.
func get_spawn_position(team: int, index: int = 0) -> Vector2:
	var points: Array = _spawns.get(team, [])
	if points.is_empty():
		push_warning("ArenaMap: el mapa no tiene spawn para el equipo %d." % team)
		return get_world_rect().get_center()
	return to_global(points[index % points.size()])


func get_spawn_count(team: int) -> int:
	return (_spawns.get(team, []) as Array).size()


## Rectangulo del mapa (muros incluidos) en coordenadas globales.
func get_world_rect() -> Rect2:
	if layout == null:
		return Rect2(global_position, Vector2.ZERO)
	return Rect2(global_position, Vector2(layout.get_size() * TILE_SIZE))


func world_to_cell(world_position: Vector2) -> Vector2i:
	return _floor_layer.local_to_map(_floor_layer.to_local(world_position))


## Verdadero si se puede pisar el punto. Util para la IA y para validar
## destinos de habilidades de desplazamiento.
func is_walkable(world_position: Vector2) -> bool:
	if layout == null:
		return false
	return WALKABLE_SYMBOLS.contains(layout.get_symbol(world_to_cell(world_position)))


## Ids de las arenas disponibles en data/arenas/, para un selector.
static func list_arena_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for file: String in ResourceLoader.list_directory(ARENA_DIR):
		if file.ends_with(".tres"):
			ids.append(StringName(file.get_basename()))
	return ids


## Verdadero si un proyectil que pasa por este punto choca con algo.
func blocks_projectiles(world_position: Vector2) -> bool:
	if layout == null:
		return false
	return PROJECTILE_BLOCKING_SYMBOLS.contains(layout.get_symbol(world_to_cell(world_position)))


## Primer punto del segmento en el que un proyectil chocaria, o
## Vector2.INF si el camino esta libre. Muestrea cada cuarto de casilla.
func find_projectile_block(from: Vector2, to: Vector2) -> Vector2:
	return _first_cell_hit(from, to, true)


## Verdadero si se puede ir andando en linea recta (sin abismos ni muros).
## Muestrea el segmento; `clearance` ensancha la comprobacion a los lados
## para que un cuerpo con radio no roce las esquinas.
func has_walkable_line(from: Vector2, to: Vector2, clearance: float = 0.0) -> bool:
	if _first_cell_hit(from, to, false) != Vector2.INF:
		return false
	if clearance <= 0.0 or from.is_equal_approx(to):
		return true
	var side := (to - from).normalized().orthogonal() * clearance
	return _first_cell_hit(from + side, to + side, false) == Vector2.INF \
			and _first_cell_hit(from - side, to - side, false) == Vector2.INF


## Camino andando entre dos puntos globales, como lista de puntos globales
## (centros de casilla, el ultimo es `to` si es pisable). Vacio si no hay
## camino. Usa A* sobre la rejilla del mapa; las diagonales solo se usan
## si no recortan una esquina.
func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	if layout == null:
		return result
	var grid := _get_astar()
	var from_cell := world_to_cell(from)
	var to_cell := _nearest_walkable_cell(world_to_cell(to))
	if not grid.is_in_boundsv(from_cell) or not grid.is_in_boundsv(to_cell):
		return result
	var cells := grid.get_id_path(from_cell, to_cell, true)
	for i in cells.size():
		# La primera casilla es donde ya estamos.
		if i == 0 and cells.size() > 1:
			continue
		result.append(to_global(_floor_layer.map_to_local(cells[i])))
	if not result.is_empty() and is_walkable(to) and to_cell == world_to_cell(to):
		result[result.size() - 1] = to
	return result


func _first_cell_hit(from: Vector2, to: Vector2, for_projectiles: bool) -> Vector2:
	if layout == null:
		return Vector2.INF
	var length := from.distance_to(to)
	var steps := maxi(1, ceili(length / (TILE_SIZE * 0.25)))
	for i in steps + 1:
		var point := from.lerp(to, float(i) / steps)
		var blocked := blocks_projectiles(point) if for_projectiles else not is_walkable(point)
		if blocked:
			return point
	return Vector2.INF


func _get_astar() -> AStarGrid2D:
	if _astar != null:
		return _astar
	_astar = AStarGrid2D.new()
	var size := layout.get_size()
	_astar.region = Rect2i(Vector2i.ZERO, size)
	_astar.cell_size = Vector2(TILE_SIZE, TILE_SIZE)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x, y)
			if not WALKABLE_SYMBOLS.contains(layout.get_symbol(cell)):
				_astar.set_point_solid(cell, true)
	return _astar


## La casilla pisable mas cercana (en anillos) por si el destino cae en un
## obstaculo, p. ej. un rival pegado a un pilar.
func _nearest_walkable_cell(cell: Vector2i) -> Vector2i:
	var grid := _get_astar()
	if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell):
		return cell
	for radius in range(1, 4):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var candidate := cell + Vector2i(dx, dy)
				if grid.is_in_boundsv(candidate) and not grid.is_point_solid(candidate):
					return candidate
	return cell


## Fondo enorme del vacio: rellena lo que la camara muestre fuera del mapa
## en pantallas mas anchas que 16:9. Es un hijo con z bajo para quedar
## debajo del suelo aunque el mapa se ordene por Y.
func _build_void() -> void:
	var size := Vector2(layout.get_size() * TILE_SIZE)
	_void.color = layout.void_color
	_void.polygon = PackedVector2Array([
		Vector2(-4096, -4096), Vector2(size.x + 4096, -4096),
		Vector2(size.x + 4096, size.y + 4096), Vector2(-4096, size.y + 4096)])


func _load_selected_layout() -> ArenaLayout:
	if not use_selected_arena:
		return null
	var arena_id: StringName = GameState.selected_arena_id
	if arena_id == &"":
		return null
	var path := ARENA_DIR + String(arena_id) + ".tres"
	if not ResourceLoader.exists(path):
		push_warning("ArenaMap: no existe la arena '%s', uso la del editor." % arena_id)
		return null
	return load(path) as ArenaLayout


## Variante de suelo estable por casilla (no cambia entre partidas).
func _floor_variant(cell: Vector2i, symbol: String) -> Vector2i:
	if symbol == ",":
		return TILE_FLOOR_CRACKED
	if symbol == "g":
		return TILE_GRATE
	for pair: Array in [["b", TILE_FLOOR_BONES], ["r", TILE_FLOOR_BLOOD], ["m", TILE_FLOOR_MOSS]]:
		if symbol == pair[0] and _has_tile(pair[1]):
			return pair[1]
	var h := absi((cell.x * 73856093) ^ (cell.y * 19349663)) % 10
	if h < 5:
		return FLOOR_VARIANTS[0]
	if h >= 8 and _has_tile(EXTRA_FLOOR_VARIANTS[0]):
		return EXTRA_FLOOR_VARIANTS[(h + cell.x) % EXTRA_FLOOR_VARIANTS.size()]
	return FLOOR_VARIANTS[1 + h % 3]


## Usa el tileset del mapa (ArenaLayout.tileset) en todas las capas.
func _apply_tileset() -> void:
	if layout.tileset == null:
		return
	for layer: TileMapLayer in [_floor_layer, _decor_layer, _rune_layer, _solid_layer]:
		if layer.tile_set != layout.tileset:
			layer.tile_set = layout.tileset


func _has_tile(coords: Vector2i) -> bool:
	var source := _solid_layer.tile_set.get_source(SOURCE_ID) as TileSetAtlasSource
	return source != null and source.has_tile(coords)


## Verdadero si el obstaculo ocupa 2 casillas de alto en el atlas.
func _is_tall(coords: Vector2i) -> bool:
	var source := _solid_layer.tile_set.get_source(SOURCE_ID) as TileSetAtlasSource
	return source != null and source.has_tile(coords) and source.get_tile_size_in_atlas(coords).y > 1


func _build_lights(crystals: Array[Vector2], braziers: Array[Vector2], core: Vector2) -> void:
	if not lights_enabled:
		return
	var budget: int = int(max_lights * 0.5) if OS.has_feature("mobile") else max_lights
	if core != Vector2.INF and budget > 0:
		_add_light(core, layout.core_light_color, 380.0, 1.1, false)
		budget -= 1
	for pos: Vector2 in braziers:
		if budget <= 0:
			break
		_add_light(pos, layout.brazier_light_color, 320.0, 1.05, true)
		budget -= 1
	for pos: Vector2 in crystals:
		if budget <= 0:
			break
		_add_light(pos, layout.crystal_light_color, 230.0, 0.9, false)
		budget -= 1


func _add_light(at: Vector2, color: Color, radius: float, energy: float, flicker: bool) -> void:
	var light := PointLight2D.new()
	light.texture = _get_light_texture()
	light.texture_scale = radius * 2.0 / _light_texture.width
	light.color = color
	light.energy = energy
	light.position = at
	_lights_root.add_child(light)
	if flicker:
		_flicker_lights.append(light)
		_flicker_base.append(energy)


func _get_light_texture() -> GradientTexture2D:
	if _light_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1, 1, 1, 1))
		gradient.set_color(1, Color(1, 1, 1, 0))
		gradient.add_point(0.45, Color(1, 1, 1, 0.45))
		_light_texture = GradientTexture2D.new()
		_light_texture.gradient = gradient
		_light_texture.width = 256
		_light_texture.height = 256
		_light_texture.fill = GradientTexture2D.FILL_RADIAL
		_light_texture.fill_from = Vector2(0.5, 0.5)
		_light_texture.fill_to = Vector2(0.5, 0.0)
	return _light_texture


func _build_motes() -> void:
	_motes.emitting = false
	if layout.mote_amount <= 0:
		_motes.visible = false
		return
	var rect := Rect2(Vector2.ZERO, Vector2(layout.get_size() * TILE_SIZE))
	_motes.visible = true
	_motes.amount = layout.mote_amount
	_motes.lifetime = 6.0
	_motes.preprocess = 6.0
	_motes.position = rect.get_center()
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_motes.emission_rect_extents = rect.size * 0.5
	_motes.direction = Vector2.UP
	_motes.spread = 25.0
	_motes.gravity = Vector2.ZERO
	_motes.initial_velocity_min = 6.0
	_motes.initial_velocity_max = 18.0
	_motes.scale_amount_min = 2.0
	_motes.scale_amount_max = 4.0
	var fade := Gradient.new()
	fade.set_color(0, Color(layout.mote_color, 0.0))
	fade.set_color(1, Color(layout.mote_color, 0.0))
	fade.add_point(0.3, layout.mote_color)
	fade.add_point(0.7, layout.mote_color)
	_motes.color_ramp = fade
	_motes.emitting = true
