class_name LoadingVignetteData
extends Resource
## Una variante de la pantalla de carga: que arena se ve de fondo y que
## dos luchadores aparecen enfrentados.
##
## Anadir una pantalla de carga nueva es crear otro .tres en
## data/ui/loading/ (no toca codigo). Los luchadores pueden ser clases
## jugables o enemigos: solo hace falta que tengan sprite_frames.

@export var id: StringName = &""
## Id de una arena de data/arenas/ (fondo).
@export var arena_id: StringName = &"foso_del_nexo"
## Punto de la arena (en casillas) donde se centra la camara.
@export var focus_cell: Vector2i = Vector2i(22, 13)
@export var camera_zoom: float = 1.6
@export var left_fighter: ClassData
@export var right_fighter: ClassData
@export var left_rune_color: Color = Color(0.72, 0.45, 1.0)
@export var right_rune_color: Color = Color(1.0, 0.75, 0.35)
## Frase bajo el logo (opcional).
@export var tagline: String = ""
