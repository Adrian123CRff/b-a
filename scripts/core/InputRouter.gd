class_name InputRouter
extends Node
## Traduce la entrada del jugador en ordenes para su combatiente.
##
## Vive en la arena, no dentro del personaje, para que el mismo
## Combatant.tscn sirva igual para el jugador y para un bot. Es la unica
## capa que conoce teclado, raton o touch:
## - Movimiento: joystick virtual (movil) o move_* / WASD (PC).
## - Habilidades: barra tactil (toque = auto, arrastrar = apuntar) o
##   acciones ability_1..4 (siempre apuntado automatico).

const ABILITY_ACTIONS: Array[StringName] = [&"ability_1", &"ability_2", &"ability_3", &"ability_4"]
const NO_AIM: int = -1

@export var combatant: Combatant
@export var joystick: ThumbJoystick
@export var ability_bar: AbilityBar
@export var aim_indicator: AimIndicator

var _aiming_index: int = NO_AIM
var _aim: Vector2 = Vector2.ZERO


func _ready() -> void:
	if ability_bar != null:
		ability_bar.bind_combatant(combatant)
		ability_bar.quick_cast.connect(_on_quick_cast)
		ability_bar.aim_changed.connect(_on_aim_changed)
		ability_bar.aim_released.connect(_on_aim_released)
		ability_bar.aim_cancelled.connect(_on_aim_cancelled)
	combatant.died.connect(func(_c: Combatant) -> void: _on_aim_cancelled(_aiming_index))


func _physics_process(_delta: float) -> void:
	if combatant == null or not combatant.is_alive():
		return
	var direction := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if joystick != null and joystick.is_active():
		direction = joystick.get_output()
	combatant.movement.command_move_direction(direction)
	# El jugador puede moverse mientras apunta: la previsualizacion le sigue.
	if _aiming_index != NO_AIM:
		_refresh_aim_preview()


func _unhandled_input(event: InputEvent) -> void:
	if combatant == null or not combatant.is_alive():
		return
	for index in ABILITY_ACTIONS.size():
		if event.is_action_pressed(ABILITY_ACTIONS[index]):
			combatant.abilities.use_ability(index)
			get_viewport().set_input_as_handled()
			return


func _on_quick_cast(index: int) -> void:
	combatant.abilities.use_ability(index)


func _on_aim_changed(index: int, aim: Vector2) -> void:
	_aiming_index = index
	_aim = aim
	_refresh_aim_preview()


func _on_aim_released(index: int, aim: Vector2) -> void:
	_on_aim_cancelled(index)
	var ability := combatant.abilities.get_ability(index)
	if ability != null:
		combatant.abilities.use_ability_at(index, _aim_to_world(ability, aim))


func _on_aim_cancelled(_index: int) -> void:
	_aiming_index = NO_AIM
	if aim_indicator != null:
		aim_indicator.hide_aim()


func _refresh_aim_preview() -> void:
	var ability := combatant.abilities.get_ability(_aiming_index)
	if ability == null or aim_indicator == null:
		return
	aim_indicator.show_aim(combatant, ability, _aim_to_world(ability, _aim))


## Convierte el arrastre del boton (-1..1) en un punto del mundo dentro
## del alcance de la habilidad. Sin camara, pantalla y mundo comparten ejes.
func _aim_to_world(ability: AbilityData, aim: Vector2) -> Vector2:
	return combatant.global_position + aim * ability.cast_range
