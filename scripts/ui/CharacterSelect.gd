extends Control
## Selector de personaje.
##
## Lista las clases de res://data/classes/ (GameState.get_available_classes),
## muestra sus habilidades y guarda la eleccion en GameState antes de
## entrar a la arena. Una clase nueva aparece aqui sin tocar este script.

const ICON_SIZE: float = 56.0
const TARGETING_NAMES: Dictionary = {
	AbilityData.Targeting.SELF: "Propia",
	AbilityData.Targeting.TARGET: "Objetivo",
	AbilityData.Targeting.GROUND: "Área",
}

@onready var _card_row: HBoxContainer = %CardRow
@onready var _class_name: Label = %ClassName
@onready var _class_role: Label = %ClassRole
@onready var _class_stats: Label = %ClassStats
@onready var _ability_list: VBoxContainer = %AbilityList
@onready var _back_button: Button = %BackButton
@onready var _play_button: Button = %PlayButton
@onready var _details: Control = %Details

var _group: ButtonGroup = ButtonGroup.new()
var _selected: ClassData


func _ready() -> void:
	SoundManager.play_music(&"menu")
	_back_button.pressed.connect(_go_back)
	_play_button.pressed.connect(_on_play_pressed)

	var classes := GameState.get_available_classes()
	var initial: ClassCard = null
	for data in classes:
		var card := ClassCard.new()
		card.class_data = data
		card.button_group = _group
		card.pressed.connect(_select.bind(data))
		_card_row.add_child(card)
		if initial == null or data.id == GameState.selected_class_id:
			initial = card
	_play_button.disabled = classes.is_empty()
	if initial != null:
		initial.button_pressed = true
		_select(initial.class_data, false)
		if not DisplayServer.is_touchscreen_available():
			initial.grab_focus()
	else:
		_class_name.text = "No hay clases"
		_class_role.text = "Añade un ClassData en res://data/classes/"


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		_go_back()
		get_viewport().set_input_as_handled()


func _select(data: ClassData, animate: bool = true) -> void:
	_selected = data
	_class_name.text = data.display_name
	_class_role.text = data.role
	_class_stats.text = "Vida %d   ·   Velocidad %d   ·   Dificultad %d/3" % [
		data.max_health, roundi(data.move_speed), data.difficulty]
	for child in _ability_list.get_children():
		child.queue_free()
	for ability in data.base_abilities:
		if ability != null:
			_ability_list.add_child(_make_ability_row(ability))
	if animate:
		_details.modulate.a = 0.4
		create_tween().tween_property(_details, "modulate:a", 1.0, 0.18)


func _make_ability_row(ability: AbilityData) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)

	var icon := Control.new()
	icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon.draw.connect(func() -> void:
		var c := Vector2(ICON_SIZE, ICON_SIZE) * 0.5
		icon.draw_circle(c, ICON_SIZE * 0.5, Color(0.04, 0.04, 0.08, 0.9))
		icon.draw_circle(c, ICON_SIZE * 0.5 - 4.0, Color(ability.vfx_color, 0.9))
		icon.draw_arc(c, ICON_SIZE * 0.5, 0.0, TAU, 32, Color(1, 1, 1, 0.5), 2.0, true)
		icon.draw_string(icon.get_theme_default_font(), Vector2(0, c.y + 8.0), ability.hotkey_label,
				HORIZONTAL_ALIGNMENT_CENTER, ICON_SIZE, 22, Color.WHITE))
	row.add_child(icon)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	var title := Label.new()
	title.text = ability.display_name
	title.add_theme_font_size_override("font_size", 22)
	text.add_child(title)
	var description := Label.new()
	description.text = ability.description
	description.theme_type_variation = &"MutedLabel"
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size = Vector2(280, 0)
	text.add_child(description)
	var stats := Label.new()
	stats.text = _ability_stats(ability)
	stats.add_theme_font_size_override("font_size", 15)
	stats.add_theme_color_override("font_color", Color(ability.vfx_color.lightened(0.45), 1.0))
	text.add_child(stats)
	row.add_child(text)
	return row


func _ability_stats(ability: AbilityData) -> String:
	var parts: PackedStringArray = []
	parts.append(TARGETING_NAMES.get(ability.targeting, "-"))
	parts.append("Recarga %.1f s" % ability.cooldown)
	if ability.targeting != AbilityData.Targeting.SELF:
		parts.append("Alcance %d" % roundi(ability.cast_range))
	if ability.damage > 0:
		parts.append("Daño %d" % ability.damage)
	if ability.heal > 0:
		parts.append("Cura %d" % ability.heal)
	return "  ·  ".join(parts)


func _go_back() -> void:
	SceneRouter.goto(&"lobby")


func _on_play_pressed() -> void:
	if _selected == null:
		return
	GameState.selected_class_id = _selected.id
	SceneRouter.goto(&"arena_test")
