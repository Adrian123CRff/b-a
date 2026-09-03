extends Node2D
## Marca visual del punto ordenado.
##
## Retroalimentacion minima pero indispensable: sin ella el jugador no
## sabe si su tap fue registrado y el control tap/click se siente roto.

const PULSE_SECONDS: float = 0.35


func _ready() -> void:
	hide()


func show_at(world_position: Vector2) -> void:
	global_position = world_position
	scale = Vector2.ONE
	modulate.a = 1.0
	show()

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.8, 1.8), PULSE_SECONDS)
	tween.tween_property(self, "modulate:a", 0.0, PULSE_SECONDS)
	tween.chain().tween_callback(hide)
