class_name DamageNumber
extends Label
## Numero flotante de dano: sube y se desvanece.

const LIFETIME_SECONDS: float = 0.7
const RISE_PIXELS: float = 48.0
const LABEL_SIZE: Vector2 = Vector2(80, 30)

var color: Color = Color.WHITE


static func spawn(parent: Node, world_position: Vector2, amount: int, number_color: Color) -> void:
	if not bool(GameSettings.get_value(&"damage_numbers")):
		return
	var number := DamageNumber.new()
	number.text = str(amount)
	number.color = number_color
	# La posicion se fija antes de entrar al arbol: _ready la usa para la animacion.
	number.position = world_position - LABEL_SIZE * 0.5
	parent.add_child(number)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	size = LABEL_SIZE
	add_theme_font_size_override("font_size", 24)
	add_theme_color_override("font_color", color)
	add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	add_theme_constant_override("outline_size", 6)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", position.y - RISE_PIXELS, LIFETIME_SECONDS) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, LIFETIME_SECONDS * 0.6).set_delay(LIFETIME_SECONDS * 0.4)
	tween.chain().tween_callback(queue_free)
