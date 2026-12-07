class_name AbilityBar
extends Control
## Barra de habilidades tactil, abajo a la derecha, al alcance del pulgar.
##
## Crea un AbilityButton por habilidad del combatiente y reenvia sus
## senales. No lanza nada por si misma: InputRouter decide que hacer con
## cada intencion, asi la barra no sabe nada de reglas de combate.

signal quick_cast(index: int)
signal aim_changed(index: int, aim: Vector2)
signal aim_released(index: int, aim: Vector2)
signal aim_cancelled(index: int)

## Centro de cada boton respecto a la esquina inferior derecha de la barra.
## El primero (la habilidad de uso constante) es el mas grande y el mas
## cercano al pulgar; los demas forman un arco a su alrededor.
const SLOT_CENTERS: Array[Vector2] = [
	Vector2(-110, -110), Vector2(-265, -78), Vector2(-212, -228), Vector2(-80, -268),
]
const SLOT_SIZES: Array[float] = [128.0, 96.0, 96.0, 88.0]

var _combatant: Combatant
var _buttons: Array[AbilityButton] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameSettings.changed.connect(_on_setting_changed)


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if _combatant != null and key in [&"controls_scale", &"controls_opacity", &"left_handed"]:
		_rebuild()


func bind_combatant(combatant: Combatant) -> void:
	_combatant = combatant
	_combatant.abilities.ability_failed.connect(_on_ability_failed)
	_combatant.abilities.abilities_changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for button in _buttons:
		remove_child(button)
		button.queue_free()
	_buttons.clear()
	var abilities := _combatant.abilities.get_abilities()
	# Ajustes: tamano, opacidad y modo zurdo (la barra pasa a la izquierda,
	# en espejo, y el joystick a la derecha).
	var scale_factor := float(GameSettings.get_value(&"controls_scale"))
	var left_handed := bool(GameSettings.get_value(&"left_handed"))
	var side := 0.0 if left_handed else 1.0
	modulate.a = float(GameSettings.get_value(&"controls_opacity"))
	for slot in mini(abilities.size(), SLOT_CENTERS.size()):
		var button := AbilityButton.new()
		button.index = slot
		button.ability = abilities[slot]
		button.cooldowns = _combatant.cooldowns
		var center := SLOT_CENTERS[slot] * scale_factor
		if left_handed:
			center.x = -center.x
		var half := SLOT_SIZES[slot] * 0.5 * scale_factor
		button.anchor_left = side
		button.anchor_top = 1.0
		button.anchor_right = side
		button.anchor_bottom = 1.0
		button.offset_left = center.x - half
		button.offset_top = center.y - half
		button.offset_right = center.x + half
		button.offset_bottom = center.y + half
		button.quick_cast.connect(quick_cast.emit)
		button.aim_changed.connect(aim_changed.emit)
		button.aim_released.connect(aim_released.emit)
		button.aim_cancelled.connect(aim_cancelled.emit)
		add_child(button)
		_buttons.append(button)


func _on_ability_failed(ability: AbilityData, _reason: String) -> void:
	for button in _buttons:
		if button.ability == ability:
			button.flash_failure()
