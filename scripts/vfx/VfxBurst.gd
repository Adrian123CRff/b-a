class_name VfxBurst
extends AnimatedSprite2D
## Efecto visual de un solo uso: reproduce su animacion "default" y se
## libera al terminar. Vive en el mundo, no en quien lo crea, para que el
## efecto sobreviva aunque el proyectil o el area ya se hayan liberado.
## layer: z_index; negativo = bajo los personajes (efectos de suelo).

## Seguro por si la animacion viene marcada en bucle por error.
const MAX_LIFETIME: float = 3.0


static func spawn(parent: Node, frames: SpriteFrames, world_position: Vector2,
		pixel_scale: float = 2.0, rotation_radians: float = 0.0, layer: int = 5) -> VfxBurst:
	if frames == null or parent == null or not frames.has_animation(&"default"):
		return null
	var burst := VfxBurst.new()
	burst.sprite_frames = frames
	burst.scale = Vector2.ONE * pixel_scale
	burst.rotation = rotation_radians
	burst.z_index = layer
	parent.add_child(burst)
	burst.global_position = world_position
	return burst


func _ready() -> void:
	animation_finished.connect(queue_free)
	play(&"default")
	get_tree().create_timer(MAX_LIFETIME).timeout.connect(_on_lifetime_timeout)


func _on_lifetime_timeout() -> void:
	if is_instance_valid(self):
		queue_free()
