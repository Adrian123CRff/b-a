extends Control
## Pantalla "Mi Personaje": talentos, equipo y estadisticas de la clase
## elegida en el lobby. Todo cambio se guarda al instante en el perfil.

var _gear_mode: GearData.Mode = GearData.Mode.PVP
var _talents_box: VBoxContainer
var _gear_box: VBoxContainer
var _stats_box: VBoxContainer
var _title: Label


func _ready() -> void:
	UiKit.background(self)
	var margin := UiKit.screen_margin(self)
	var root := UiKit.vbox(16)
	margin.add_child(root)

	var header := UiKit.hbox()
	root.add_child(header)
	_title = UiKit.label("", 34, UiKit.ACCENT)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	var back := UiKit.button("Volver")
	back.custom_minimum_size = Vector2(160, UiKit.BUTTON_HEIGHT)
	back.pressed.connect(func() -> void: SceneRouter.goto(&"lobby"))
	header.add_child(back)

	var columns := UiKit.hbox(16)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(columns)
	_talents_box = _scroll_column(columns, 1.2)
	_gear_box = _scroll_column(columns, 1.0)
	_stats_box = _scroll_column(columns, 1.0)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		SceneRouter.goto(&"lobby")
		get_viewport().set_input_as_handled()


func _scroll_column(parent: Control, stretch: float) -> VBoxContainer:
	var panel := UiKit.panel()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = stretch
	parent.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box := UiKit.vbox(10)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	return box


func _refresh() -> void:
	var class_id := GameState.selected_class_id
	var data := GameState.get_class_data(class_id)
	_title.text = "Mi Personaje  ·  %s  ·  Nivel %d" % [data.display_name, GameState.get_level(class_id)]
	_build_talents(class_id, data)
	_build_gear(class_id)
	_build_stats(class_id, data)


func _build_talents(class_id: StringName, data: ClassData) -> void:
	UiKit.clear(_talents_box)
	_talents_box.add_child(UiKit.label("Talentos", 24, UiKit.MUTED))
	_talents_box.add_child(UiKit.label("Uno por fila. Puedes cambiarlos cuando quieras.", 15, UiKit.MUTED))
	var level := GameState.get_level(class_id)
	for tier in [1, 2, 3]:
		var options: Array[TalentData] = []
		for talent in data.talents:
			if talent != null and talent.tier == tier:
				options.append(talent)
		if options.is_empty():
			continue
		var required := options[0].required_level
		var unlocked := level >= required
		var heading := "Fila %d" % tier if unlocked else "Fila %d  ·  se desbloquea en nivel %d" % [tier, required]
		_talents_box.add_child(UiKit.label(heading, 18, Color.WHITE if unlocked else UiKit.MUTED))
		var chosen := GameState.get_talent_choice(class_id, tier)
		for talent in options:
			var button := UiKit.button("%s\n%s" % [talent.display_name, talent.description], 15)
			button.custom_minimum_size = Vector2(0, 72)
			button.toggle_mode = true
			button.button_pressed = unlocked and chosen == talent.id
			button.disabled = not unlocked
			button.pressed.connect(_on_talent_pressed.bind(class_id, talent))
			_talents_box.add_child(button)


func _build_gear(class_id: StringName) -> void:
	UiKit.clear(_gear_box)
	_gear_box.add_child(UiKit.label("Equipo", 24, UiKit.MUTED))
	var tabs := UiKit.hbox(8)
	_gear_box.add_child(tabs)
	for mode in [GearData.Mode.PVP, GearData.Mode.PVE]:
		var tab := UiKit.button("PvP" if mode == GearData.Mode.PVP else "PvE")
		tab.toggle_mode = true
		tab.button_pressed = mode == _gear_mode
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_on_gear_tab_pressed.bind(mode))
		tabs.add_child(tab)
	var note := "Solo cuenta en duelos, con topes para que el equipo no decida la pelea." \
			if _gear_mode == GearData.Mode.PVP else "Solo cuenta en mazmorras. Se consigue al completarlas."
	_gear_box.add_child(UiKit.label(note, 15, UiKit.MUTED))

	var owned := GameState.get_inventory(_gear_mode)
	for slot in [GearData.Slot.WEAPON, GearData.Slot.ARMOR, GearData.Slot.TRINKET]:
		_gear_box.add_child(UiKit.label(GearData.SLOT_NAMES[slot], 18))
		var picker := OptionButton.new()
		picker.custom_minimum_size = Vector2(0, UiKit.BUTTON_HEIGHT)
		picker.add_item("(vacio)")
		picker.set_item_metadata(0, "")
		var equipped := GameState.get_equipped_in_slot(class_id, _gear_mode, slot)
		for item in owned:
			if item.slot != slot:
				continue
			picker.add_item("%s  ·  %s" % [item.display_name, item.get_summary()])
			var index := picker.item_count - 1
			picker.set_item_metadata(index, String(item.id))
			if equipped != null and equipped.id == item.id:
				picker.select(index)
		picker.item_selected.connect(_on_gear_selected.bind(picker, class_id, slot))
		_gear_box.add_child(picker)


func _build_stats(class_id: StringName, data: ClassData) -> void:
	UiKit.clear(_stats_box)
	_stats_box.add_child(UiKit.label("Estadisticas", 24, UiKit.MUTED))
	var rules: PvpRulesData = GameState.PVP_RULES if _gear_mode == GearData.Mode.PVP else null
	var built := LoadoutBuilder.build(data, GameState.get_level(class_id), GameState.get_selected_talents(class_id),
			GameState.get_equipped(class_id, _gear_mode), rules)
	_stats_box.add_child(UiKit.label("En %s:" % ("duelos (PvP)" if rules != null else "mazmorras (PvE)"), 16, UiKit.MUTED))
	_stats_box.add_child(UiKit.label("Vida: %d" % built.max_health, 18))
	_stats_box.add_child(UiKit.label("Velocidad: %d" % roundi(built.move_speed), 18))
	for ability in built.base_abilities:
		var parts: Array[String] = ["%.1f s" % ability.cooldown]
		if ability.damage > 0:
			parts.push_front("%d dano" % ability.damage)
		if ability.area_radius > 0.0:
			parts.append("radio %d" % roundi(ability.area_radius))
		_stats_box.add_child(UiKit.label("[%s] %s: %s" % [ability.hotkey_label, ability.display_name, ", ".join(parts)], 16))


func _on_talent_pressed(class_id: StringName, talent: TalentData) -> void:
	GameState.set_talent_choice(class_id, talent)
	_refresh.call_deferred()


func _on_gear_tab_pressed(mode: GearData.Mode) -> void:
	_gear_mode = mode
	_refresh.call_deferred()


func _on_gear_selected(index: int, picker: OptionButton, class_id: StringName, slot: GearData.Slot) -> void:
	var gear_id := StringName(str(picker.get_item_metadata(index)))
	if gear_id == &"":
		GameState.unequip(class_id, _gear_mode, slot)
	else:
		GameState.equip(class_id, GameState.find_gear(gear_id))
	_refresh.call_deferred()
