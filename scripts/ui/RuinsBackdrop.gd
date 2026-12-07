class_name RuinsBackdrop
extends Control
## Fondo de la pantalla de inicio: santuario en ruinas del Nexo, con
## columnas rotas, suelo de losas, niebla y braseros de fuego violeta.
##
## Se dibuja por codigo (sin texturas grandes ni shaders) para que cueste
## poco en moviles. Los braseros usan el tile del tileset de la arena.

const TILESET: Texture2D = preload("res://art/arena/nexus_tileset.png")
const BRAZIER_REGION: Rect2 = Rect2(4 * 32, 1 * 32, 32, 32)
const PILLAR_REGION: Rect2 = Rect2(2 * 32, 1 * 32, 32, 32)

@export var sky_top: Color = Color(0.1, 0.2, 0.26)
@export var sky_bottom: Color = Color(0.09, 0.07, 0.17)
@export var floor_color: Color = Color(0.13, 0.12, 0.2)
@export var flame_color: Color = Color(0.75, 0.4, 1.0)
@export var horizon: float = 0.58

var _time: float = 0.0
## Columnas: [x relativa, ancho relativo, altura relativa, profundidad 0..1].
var _pillars: Array[Array] = [
	[0.04, 0.07, 0.95, 1.0], [0.16, 0.05, 0.7, 0.6], [0.28, 0.035, 0.5, 0.25],
	[0.69, 0.035, 0.52, 0.25], [0.8, 0.05, 0.75, 0.6], [0.92, 0.07, 0.9, 1.0],
	[0.4, 0.025, 0.32, 0.0], [0.58, 0.025, 0.36, 0.0],
]
## Braseros: [x relativa, y relativa (pies), escala].
var _braziers: Array[Array] = [[0.21, 0.66, 2.6], [0.33, 0.6, 1.9], [0.67, 0.6, 1.9], [0.79, 0.66, 2.6]]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var horizon_y := h * horizon
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, horizon_y), Vector2(0, horizon_y)]),
			PackedColorArray([sky_top, sky_top, sky_bottom, sky_bottom]))
	# Suelo de losas en perspectiva.
	draw_rect(Rect2(0, horizon_y, w, h - horizon_y), floor_color)
	var vanish := Vector2(w * 0.5, horizon_y - h * 0.25)
	for i in range(-8, 9):
		var bottom := Vector2(w * 0.5 + i * w * 0.12, h)
		var t := (horizon_y - vanish.y) / (bottom.y - vanish.y)
		draw_line(vanish.lerp(bottom, t), bottom, Color(0, 0, 0, 0.25), 2.0)
	var rows := 7
	for r in rows:
		var t := pow(float(r + 1) / rows, 1.7)
		var y := lerpf(horizon_y, h, t)
		draw_line(Vector2(0, y), Vector2(w, y), Color(0, 0, 0, 0.22), 2.0)
	# Columnas, de lejos a cerca.
	var sorted := _pillars.duplicate()
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
	for pillar: Array in sorted:
		_draw_pillar(pillar, w, h, horizon_y)
	# Niebla baja.
	for band in 3:
		var y := horizon_y + h * (0.02 + band * 0.06) + sin(_time * 0.4 + band) * 6.0
		var fog := Color(0.55, 0.75, 0.85, 0.06)
		draw_rect(Rect2(0, y, w, h * 0.08), fog)
	for brazier: Array in _braziers:
		_draw_brazier(Vector2(w * brazier[0], h * brazier[1]), brazier[2] * h / 720.0)
	# Vineta: oscurece bordes para centrar la mirada.
	var edge := Color(0, 0, 0, 0.5)
	var clear := Color(0, 0, 0, 0)
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w * 0.18, 0), Vector2(w * 0.18, h), Vector2(0, h)]),
			PackedColorArray([edge, clear, clear, edge]))
	draw_polygon(PackedVector2Array([Vector2(w * 0.82, 0), Vector2(w, 0), Vector2(w, h), Vector2(w * 0.82, h)]),
			PackedColorArray([clear, edge, edge, clear]))


func _draw_pillar(pillar: Array, w: float, h: float, horizon_y: float) -> void:
	var depth: float = pillar[3]
	var pw: float = w * pillar[1]
	var ph: float = h * pillar[2]
	var base_y := lerpf(horizon_y + 6.0, h * 0.86, depth)
	var x: float = w * pillar[0] - pw * 0.5
	var stone := Color(0.2, 0.22, 0.3).lerp(Color(0.32, 0.31, 0.42), depth)
	stone = stone.lerp(sky_top, (1.0 - depth) * 0.45)
	var top_y := base_y - ph
	# Cuerpo con borde superior roto.
	var poly := PackedVector2Array([
		Vector2(x, base_y), Vector2(x, top_y + ph * 0.04), Vector2(x + pw * 0.3, top_y),
		Vector2(x + pw * 0.45, top_y + ph * 0.05), Vector2(x + pw * 0.7, top_y + ph * 0.015),
		Vector2(x + pw, top_y + ph * 0.07), Vector2(x + pw, base_y)])
	draw_colored_polygon(poly, stone)
	# Sombra lateral y bloques.
	draw_rect(Rect2(x + pw * 0.72, top_y + ph * 0.07, pw * 0.28, ph * 0.93), Color(0, 0, 0, 0.25))
	var blocks := 6
	for b in range(1, blocks):
		var y := top_y + ph * b / blocks
		draw_line(Vector2(x, y), Vector2(x + pw, y), Color(0, 0, 0, 0.3), 2.0)
	# Capitel y base.
	draw_rect(Rect2(x - pw * 0.12, base_y - ph * 0.05, pw * 1.24, ph * 0.05), stone.darkened(0.2))


func _draw_brazier(feet: Vector2, scale_factor: float) -> void:
	var size_px := 32.0 * scale_factor
	var rect := Rect2(feet.x - size_px * 0.5, feet.y - size_px, size_px, size_px)
	draw_texture_rect_region(TILESET, rect, BRAZIER_REGION, Color(0.85, 0.8, 1.0))
	var tip := Vector2(feet.x, rect.position.y + size_px * 0.28)
	# Halo.
	draw_circle(tip, size_px * 0.9, Color(flame_color, 0.07))
	draw_circle(tip, size_px * 0.5, Color(flame_color, 0.1))
	# Llama: tres lenguas que se mecen.
	for i in 3:
		var sway := sin(_time * (5.0 + i) + feet.x) * size_px * 0.06
		var height := size_px * (0.75 - i * 0.18) * (0.9 + 0.1 * sin(_time * 9.0 + i * 2.0))
		var width := size_px * (0.34 - i * 0.08)
		var color := flame_color.lightened(i * 0.25)
		var flame := PackedVector2Array([
			tip + Vector2(-width * 0.5, 0), tip + Vector2(sway - width * 0.25, -height * 0.55),
			tip + Vector2(sway * 1.6, -height), tip + Vector2(sway + width * 0.25, -height * 0.55),
			tip + Vector2(width * 0.5, 0)])
		draw_colored_polygon(flame, Color(color, 0.85))
