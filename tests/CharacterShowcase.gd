extends Node2D
## Vitrina de animaciones: muestra cada animacion de una clase en bucle,
## mirando a ambos lados, junto a los efectos de sus habilidades.
## Abrir CharacterShowcase.tscn y pulsar F6. Clic, toque o cualquier
## tecla pasa al siguiente personaje. No toca el combate.

const CLASS_PATHS: Array[String] = [
	"res://data/classes/shadow_mage.tres",
	"res://data/classes/ironveil.tres",
	"res://data/classes/dawnkeeper.tres",
	"res://data/classes/shadowblade.tres",
	"res://data/classes/veilbinder.tres",
	"res://data/classes/rogue_human.tres",
	"res://data/classes/rogue_undead.tres",
	"res://data/classes/hunter_human.tres",
	"res://data/classes/hunter_undead.tres",
	"res://data/classes/rogue_elf.tres",
	"res://data/classes/rogue_orc.tres",
	"res://data/classes/hunter_elf.tres",
	"res://data/classes/hunter_orc.tres",
	"res://data/enemies/ghoul.tres",
	"res://data/enemies/brute.tres",
	"res://data/enemies/hexer.tres",
]
const PIXEL_SCALE: float = 2.0
const COLUMN_WIDTH: float = 170.0
const LOOP_PAUSE_SECONDS: float = 0.6

var _class: ClassData
var _index: int = 0


func _ready() -> void:
	_show(0)


func _unhandled_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) \
			or (event is InputEventMouseButton and event.pressed) \
			or (event is InputEventScreenTouch and event.pressed)
	if pressed:
		_show((_index + 1) % CLASS_PATHS.size())


func _show(index: int) -> void:
	_index = index
	for child in get_children():
		child.queue_free()
	_class = load(CLASS_PATHS[index]) as ClassData
	var title := Label.new()
	title.text = "%s  (%d/%d)  -  fila de abajo: mirando a la izquierda  -  clic/tecla: siguiente" % [
			_class.display_name, index + 1, CLASS_PATHS.size()]
	title.position = Vector2(24, 16)
	add_child(title)
	var names := _class.sprite_frames.get_animation_names()
	var column := minf(COLUMN_WIDTH, 1180.0 / maxf(names.size(), 1))
	for i in names.size():
		var x := 70.0 + i * column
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
	# Pies alineados en `at` para cualquier alto de frame (48 u 80).
	var frame_height := CharacterVisual.frames_height(_class.sprite_frames)
	sprite.position = at - Vector2(0, (CharacterVisual.feet_row(frame_height) - frame_height * 0.5) * PIXEL_SCALE)
	add_child(sprite)
	sprite.play(anim)
	# Las animaciones sin bucle se repiten tras una pausa.
	sprite.animation_finished.connect(func() -> void:
		await get_tree().create_timer(LOOP_PAUSE_SECONDS).timeout
		if is_instance_valid(sprite):
			sprite.play(anim))


func _add_vfx_row() -> void:
	var x := 90.0
	for ability in _class.base_abilities:
		for frames: SpriteFrames in [ability.projectile_frames, ability.impact_frames, ability.telegraph_frames]:
			if frames == null or x > 1200.0:
				continue
			_add_vfx(frames, Vector2(x, 600), ability.display_name)
			x += COLUMN_WIDTH
		if ability.status_effect != null and ability.status_effect.overlay_frames != null and x <= 1200.0:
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
		if is_instance_valid(sprite):
			sprite.play(&"default"))
	var label := Label.new()
	label.text = caption
	label.position = at + Vector2(-60, 70)
	add_child(label)
