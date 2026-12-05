class_name GroundTelegraph
extends Node2D
## Circulo temporal de advertencia para impactos de area.

var radius: float = 100.0
var color: Color = Color(0.55, 0.3, 0.9, 0.5)


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, color, 4.0, true)
	draw_circle(Vector2.ZERO, radius, Color(color, 0.12))
