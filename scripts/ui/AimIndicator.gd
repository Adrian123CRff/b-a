class_name AimIndicator
extends Node2D
## Previsualizacion en el mundo del apuntado manual.
##
## Debe estar en el origen de la arena: dibuja en coordenadas globales.
## Muestra el alcance de la habilidad y, segun su tipo, el area donde
## caera (GROUND) o la linea hacia la que se busca objetivo (TARGET).

var _origin: Vector2 = Vector2.ZERO
var _point: Vector2 = Vector2.ZERO
var _ability: AbilityData
var _active: bool = false


func show_aim(combatant: Combatant, ability: AbilityData, world_point: Vector2) -> void:
	_origin = combatant.global_position
	_ability = ability
	_point = _origin + (world_point - _origin).limit_length(ability.cast_range)
	_active = true
	queue_redraw()


func hide_aim() -> void:
	if not _active:
		return
	_active = false
	queue_redraw()


func is_active() -> bool:
	return _active


func _draw() -> void:
	if not _active or _ability == null:
		return
	var color := Color(_ability.vfx_color, 0.9)
	draw_arc(_origin, _ability.cast_range, 0.0, TAU, 72, Color(1, 1, 1, 0.18), 2.0, true)
	if _ability.targeting == AbilityData.Targeting.GROUND:
		draw_circle(_point, _ability.area_radius, Color(color, 0.18))
		draw_arc(_point, _ability.area_radius, 0.0, TAU, 48, color, 3.0, true)
	else:
		draw_line(_origin, _point, Color(color, 0.6), 6.0, true)
		draw_circle(_point, 9.0, color)
