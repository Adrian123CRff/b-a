extends Node2D
## Vitrina de animaciones: muestra cada animacion de una clase en bucle,
## mirando a ambos lados, junto a los efectos de sus habilidades.
## Abrir CharacterShowcase.tscn y pulsar F6. No toca el combate.

const CLASS_PATH: String = "res://data/classes/shadow_mage.tres"
const PIXEL_SCALE: float = 2.0
const COLUMN_WIDTH: float = 170.0
const LOOP_PAUSE_SECONDS: float = 0.6

var _class: ClassData


func _ready() -> void:
	_class = load(CLASS_PATH) as ClassData
	var title := Label.new()
	title.text = "%s  -  animaciones (fila de abajo: mirando a la izquierda)" % _class.display_name
	title.position = Vector2(24, 16)
	add_child(title)
	var names := _class.sprite_frames.get_animation_names()
	for i in names.size():
		var x := 90.0 + i * COLUMN_WIDTH
		_add_character(names[i], Vector2(x, 250), false)
		_add_character(names[i], Vector2(x, 440), true)
		var label := Label.new()
		label.text = names[i]
		label.position = Vector2(x - 40, 270)
		add_child(label)
	_add_vfx_row()


func _add_character(anim: StringName, at: Vector2, flipped: bool) -> void:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = _class.sprite_frames
	sprite.scale = Vector2.ONE * PIXEL_SCALE
	sprite.flip_h = flipped
	sprite.position = at + Vector2(0, -40)
	add_child(sprite)
	sprite.play(anim)
	# Las animaciones sin bucle se repiten tras una pausa.
	sprite.animation_finished.connect(func() -> void:
		await get_tree().create_timer(LOOP_PAUSE_SECONDS).timeout
		sprite.play(anim))


func _add_vfx_row() -> void:
	var x := 90.0
	for ability in _class.base_abilities:
		for frames in [ability.projectile_frames, ability.impact_frames, ability.telegraph_frames]:
			if frames == null:
				continue
			_add_vfx(frames, Vector2(x, 600), ability.display_name)
			x += COLUMN_WIDTH
		if ability.status_effect != null and ability.status_effect.overlay_frames != null:
			_add_vfx(ability.status_effect.overlay_frames, Vector2(x, 600), ability.status_effect.display_name)
			x += COLUMN_WIDTH


func _add_vfx(frames: SpriteFrames, at: Vector2, caption: String) -> void:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.scale = Vector2.ONE * PIXEL_SCALE
	sprite.position = at
	add_child(sprite)
	sprite.play(&"default")
	sprite.animation_finished.connect(func() -> void:
		await get_tree().create_timer(LOOP_PAUSE_SECONDS).timeout
		sprite.play(&"default"))
	var label := Label.new()
	label.text = caption
	label.position = at + Vector2(-60, 70)
	add_child(label)
