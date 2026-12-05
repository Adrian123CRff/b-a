class_name GroundAoe
extends Node2D
## Area telegrafiada: se dibuja, espera impact_delay y aplica la habilidad
## a los enemigos que sigan dentro del radio en el momento de detonar.
##
## Es un nodo del mundo y no una corrutina del lanzador: si la escena se
## cierra antes de detonar, el area desaparece con ella sin dejar un
## await colgado sobre un objeto ya liberado.

## Tiempo que se ve el destello de la detonacion.
const FLASH_SECONDS: float = 0.18

var source: Combatant
var ability: AbilityData

var _elapsed: float = 0.0
var _detonated: bool = false


func _process(delta: float) -> void:
	_elapsed += delta
	if not _detonated and _elapsed >= ability.impact_delay:
		_detonate()
	if _detonated and _elapsed >= ability.impact_delay + FLASH_SECONDS:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var radius := ability.area_radius
	var color := ability.vfx_color
	if _detonated:
		draw_circle(Vector2.ZERO, radius, Color(color, 0.55))
		return
	# El relleno crece hasta el borde: el rival lee cuanto falta para esquivar.
	var progress := clampf(_elapsed / maxf(ability.impact_delay, 0.01), 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(color, 0.12))
	draw_circle(Vector2.ZERO, radius * progress, Color(color, 0.25))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(color, 0.9), 3.0, true)


func _detonate() -> void:
	_detonated = true
	if not is_instance_valid(source):
		return
	for node in get_tree().get_nodes_in_group("combatants"):
		var combatant := node as Combatant
		if combatant == null or not source.is_enemy(combatant) or not combatant.is_alive():
			continue
		if combatant.global_position.distance_to(global_position) > ability.area_radius:
			continue
		if ability.status_effect != null:
			combatant.effects.apply(ability.status_effect)
		if ability.damage > 0:
			combatant.take_damage(ability.damage)
