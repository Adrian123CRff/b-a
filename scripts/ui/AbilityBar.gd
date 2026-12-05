class_name AbilityBar
extends HBoxContainer
## Botones de habilidad con refresco de cooldown.

var combatant: Combatant
var _buttons: Array[Button] = []


func _ready() -> void:
	combatant = get_tree().get_first_node_in_group("player") as Combatant
	for index in 3:
		var button := Button.new()
		button.custom_minimum_size = Vector2(150, 64)
		button.pressed.connect(_on_ability_pressed.bind(index))
		add_child(button)
		_buttons.append(button)


func _process(_delta: float) -> void:
	if combatant == null:
		return
	var abilities := combatant.abilities.get_abilities()
	for index in _buttons.size():
		var button := _buttons[index]
		if index >= abilities.size():
			button.hide()
			continue
		button.show()
		var ability := abilities[index]
		var remaining := combatant.cooldowns.get_remaining(ability.id)
		button.text = "%s  %s\n%s" % [ability.hotkey_label, ability.display_name, "%.1f s" % remaining if remaining > 0.0 else "Listo"]
		button.disabled = remaining > 0.0


func _on_ability_pressed(index: int) -> void:
	if combatant == null or index >= combatant.abilities.get_abilities().size():
		return
	var ability := combatant.abilities.get_abilities()[index]
	if ability.targeting == AbilityData.Targeting.GROUND:
		combatant.abilities.request_ground_aim(index)
	else:
		combatant.abilities.use_ability(index)
