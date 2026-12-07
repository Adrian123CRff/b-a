class_name ArenaLayout
extends Resource
## Descripcion de un mapa de arena como texto.
##
## Cada fila de `rows` es una fila de casillas de 64x64; todas deben tener el
## mismo ancho. ArenaMap la convierte en suelo, muros, obstaculos, luces y
## puntos de aparicion, asi que disenar o balancear un mapa no toca codigo.
##
## Simbolos:
##   #  muro (el tile de fachada sale solo si hay suelo debajo)
##   .  suelo            ,  suelo agrietado    g  rejilla
##   +  runa del Nexo (brilla)                  =  conducto de energia
##   o  pilar (cobertura)  *  cristal (cobertura + luz fria)
##   L  brasero (cobertura + luz calida)        _  abismo (no se cruza a pie)
##   A  aparicion equipo jugador                B  aparicion equipo enemigo
##   b  huesos   r  sangre   m  musgo (suelo decorado; solo en tilesets que
##      los tengan, como la mazmorra; si no, suelo normal)
##
## Valida los mapas sin Godot con: python tools/arena/validate_layouts.py

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var rows: PackedStringArray = PackedStringArray()
## Tileset del mapa. Vacio = el del Nexo (art/arena/nexus_tileset.tres).
@export var tileset: TileSet

@export_group("Ambiente")
## Tinte global de la escena (CanvasModulate). Blanco = sin oscurecer.
@export var ambient_color: Color = Color(0.7, 0.72, 0.85)
## Color que se ve fuera del mapa en pantallas muy anchas.
@export var void_color: Color = Color(0.03, 0.025, 0.06)
@export var crystal_light_color: Color = Color(0.35, 0.9, 1.0)
@export var brazier_light_color: Color = Color(1.0, 0.62, 0.3)
@export var core_light_color: Color = Color(0.4, 0.85, 1.0)
## Particulas de polvo de energia flotando. 0 = desactivadas.
@export_range(0, 200) var mote_amount: int = 48
@export var mote_color: Color = Color(0.55, 0.9, 1.0, 0.55)


func get_size() -> Vector2i:
	if rows.is_empty():
		return Vector2i.ZERO
	return Vector2i(rows[0].length(), rows.size())


## Simbolo en una casilla; fuera del mapa cuenta como muro.
func get_symbol(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= rows.size():
		return "#"
	var row := rows[cell.y]
	if cell.x < 0 or cell.x >= row.length():
		return "#"
	return row[cell.x]
