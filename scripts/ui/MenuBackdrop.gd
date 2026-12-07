class_name MenuBackdrop
extends Control
## Fondo animado de los menus: degradado, rejilla hexagonal y particulas.
##
## Todo se dibuja por codigo: no necesita texturas ni shaders, asi que
## cuesta poco en moviles de gama baja.

@export var top_color: Color = Color(0.09, 0.07, 0.2)
@export var bottom_color: Color = Color(0.03, 0.03, 0.08)
@export var grid_color: Color = Color(0.55, 0.36, 0.96, 0.07)
@export var particle_colors: Array[Color] = [Color(0.55, 0.36, 0.96, 0.55), Color(0.22, 0.74, 0.97, 0.5)]
@export var particle_count: int = 42
@export var hex_size: float = 46.0

var _particles: Array[Dictionary] = []
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for i in particle_count:
		_particles.append({
			"pos": Vector2(rng.randf(), rng.randf()),
			"speed": rng.randf_range(0.008, 0.03),
			"radius": rng.randf_range(1.2, 3.4),
			"phase": rng.randf() * TAU,
			"color": particle_colors[i % particle_colors.size()],
		})


func _process(delta: float) -> void:
	_time += delta
	for p in _particles:
		var pos: Vector2 = p["pos"]
		pos.y -= p["speed"] * delta
		pos.x += sin(_time * 0.6 + p["phase"]) * 0.0006
		if pos.y < -0.02:
			pos.y = 1.02
		p["pos"] = pos
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([top_color, top_color, bottom_color, bottom_color]))
	_draw_hex_grid()
	for p in _particles:
		var pos: Vector2 = p["pos"]
		var color: Color = p["color"]
		var twinkle := 0.6 + 0.4 * sin(_time * 2.0 + p["phase"])
		var center := Vector2(pos.x * w, pos.y * h)
		draw_circle(center, p["radius"] * 2.6, Color(color, color.a * 0.15 * twinkle))
		draw_circle(center, p["radius"], Color(color, color.a * twinkle))


func _draw_hex_grid() -> void:
	var r := hex_size
	var dx := sqrt(3.0) * r
	var dy := 1.5 * r
	var drift := fmod(_time * 6.0, dy * 2.0)
	var rows := int(size.y / dy) + 3
	var cols := int(size.x / dx) + 2
	for row in range(-1, rows):
		for col in range(-1, cols):
			var center := Vector2(col * dx + (dx * 0.5 if row % 2 != 0 else 0.0), row * dy - drift)
			# Mas visible arriba, se desvanece hacia abajo.
			var fade := clampf(1.0 - center.y / size.y, 0.15, 1.0)
			var points := PackedVector2Array()
			for k in 7:
				var angle := deg_to_rad(60.0 * k - 30.0)
				points.append(center + Vector2(cos(angle), sin(angle)) * r * 0.92)
			draw_polyline(points, Color(grid_color, grid_color.a * fade), 1.0, true)
