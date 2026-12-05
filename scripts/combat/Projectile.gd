class_name AbilityProjectile
extends Area2D
## Proyectil visual que persigue a su objetivo y se descarta si muere.

var target: Combatant
var source: Combatant
var ability: AbilityData


func _ready() -> void:
	var shape := CircleShape2D.new()
	shape.radius = 7.0
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)
	var visual := Polygon2D.new()
	visual.color = ability.vfx_color
	visual.polygon = PackedVector2Array([Vector2(0, -8), Vector2(8, 0), Vector2(0, 8), Vector2(-8, 0)])
	add_child(visual)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target) or not target.is_alive():
		queue_free()
		return
	var direction := global_position.direction_to(target.global_position)
	global_position += direction * ability.projectile_speed * delta


func _on_body_entered(body: Node2D) -> void:
	if body != target or not target.is_alive():
		return
	if ability.status_effect != null:
		target.effects.apply(ability.status_effect)
	target.take_damage(ability.damage)
	queue_free()
