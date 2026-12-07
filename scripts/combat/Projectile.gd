class_name AbilityProjectile
extends Node2D
## Proyectil dirigido: persigue al centro del objetivo y no falla.
## Si el objetivo muere en vuelo, se descarta sin aplicar nada.

## Distancia a la que se considera que el proyectil ha impactado.
const HIT_DISTANCE: float = 10.0


## 1 pixel de arte = 2 pixeles de juego, como los personajes.
const PIXEL_SCALE: float = 2.0

var target: Combatant
var source: Combatant
var ability: AbilityData


func _ready() -> void:
	if ability.projectile_frames != null:
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = ability.projectile_frames
		sprite.scale = Vector2.ONE * PIXEL_SCALE
		add_child(sprite)
		sprite.play(&"default")
		return
	var visual := Polygon2D.new()
	visual.color = ability.vfx_color
	visual.polygon = PackedVector2Array([Vector2(10, 0), Vector2(0, 6), Vector2(-8, 0), Vector2(0, -6)])
	add_child(visual)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not target.is_alive():
		queue_free()
		return
	var aim := target.get_aim_point()
	var step := ability.projectile_speed * delta
	if global_position.distance_to(aim) <= step + HIT_DISTANCE:
		_hit()
		return
	rotation = global_position.angle_to_point(aim)
	global_position = global_position.move_toward(aim, step)


func _hit() -> void:
	VfxBurst.spawn(get_parent(), ability.impact_frames, global_position, PIXEL_SCALE, rotation)
	if ability.status_effect != null:
		target.effects.apply(ability.status_effect)
	if ability.damage > 0:
		target.take_damage(ability.damage)
	queue_free()
