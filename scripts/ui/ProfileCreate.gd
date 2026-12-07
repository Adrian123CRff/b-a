extends Control
## Creacion de la cuenta la primera vez que se abre el juego.
##
## Paso 1: nombre de jugador (con boton de nombre al azar).
## Paso 2: personaje principal (el que sale en la pantalla de inicio y en
## el avatar). Al confirmar se guarda la cuenta y empieza el tutorial
## guiado; desde ahi se puede saltar.

const STEP_NAME: int = 0
const STEP_HERO: int = 1

var _step: int = STEP_NAME
var _name_edit: LineEdit
var _error_label: Label
var _content: Control
var _chosen: ClassData
var _hero_display: FighterDisplay
var _hero_name: Label
var _hero_role: Label
var _hero_desc: Label
var _hero_group: ButtonGroup = ButtonGroup.new()


func _ready() -> void:
	SoundManager.play_music(&"menu")
	var backdrop := RuinsBackdrop.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.01, 0.06, 0.45)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_content = Control.new()
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_show_name_step()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _step == STEP_HERO:
		_show_name_step()


# --- Paso 1: nombre ---------------------------------------------------------------

func _show_name_step() -> void:
	_step = STEP_NAME
	UiKit.clear(_content)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.add_child(center)
	var column := UiKit.vbox(18)
	column.custom_minimum_size = Vector2(620, 0)
	center.add_child(column)

	var logo := UiKit.logo(62)
	column.add_child(logo)
	var panel := UiKit.panel(620)
	column.add_child(panel)
	var box := UiKit.vbox(14)
	panel.add_child(box)
	var title := UiKit.label(tr("¡Bienvenido al Nexo!"), 32, Color(1.0, 0.85, 0.4))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var hint := UiKit.label(tr("Elige tu nombre de luchador. Podrás cambiarlo luego en Ajustes."), 18, UiKit.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)

	var row := UiKit.hbox(10)
	box.add_child(row)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = tr("Tu nombre")
	_name_edit.max_length = PlayerProfile.NAME_MAX
	_name_edit.custom_minimum_size = Vector2(0, 64)
	_name_edit.add_theme_font_size_override("font_size", 28)
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_edit.text = PlayerProfile.player_name
	_name_edit.text_submitted.connect(func(_t: String) -> void: _confirm_name())
	_name_edit.text_changed.connect(func(_t: String) -> void: _error_label.text = "")
	row.add_child(_name_edit)
	var dice := UiKit.chunky_button(tr("Al azar"), Color(0.35, 0.42, 0.62), 20)
	dice.custom_minimum_size = Vector2(150, 64)
	dice.pressed.connect(func() -> void:
		_name_edit.text = PlayerProfile.random_name()
		_error_label.text = "")
	row.add_child(dice)

	_error_label = UiKit.label("", 18, Color(1.0, 0.5, 0.5))
	_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_error_label)
	var next := UiKit.chunky_button(tr("CONTINUAR"), Color(1.0, 0.78, 0.18), 30, Color(0.2, 0.12, 0.02))
	next.custom_minimum_size = Vector2(0, 80)
	next.set_meta(&"sfx", &"ui_confirm")
	next.pressed.connect(_confirm_name)
	box.add_child(next)
	if not DisplayServer.is_touchscreen_available():
		_name_edit.grab_focus.call_deferred()


func _confirm_name() -> void:
	var error := PlayerProfile.validate_name(_name_edit.text)
	if not error.is_empty():
		_error_label.text = tr(error)
		SoundManager.play_ui(&"ui_error")
		return
	PlayerProfile.player_name = _name_edit.text.strip_edges()
	_show_hero_step()


# --- Paso 2: personaje principal ----------------------------------------------------

func _show_hero_step() -> void:
	_step = STEP_HERO
	UiKit.clear(_content)
	var margin := UiKit.screen_margin(_content, 32)
	var root := UiKit.vbox(16)
	margin.add_child(root)

	var header := UiKit.hbox(16)
	root.add_child(header)
	var back := Button.new()
	back.text = tr("Atrás")
	back.theme_type_variation = &"GhostButton"
	back.custom_minimum_size = Vector2(140, 60)
	back.set_meta(&"sfx", &"ui_back")
	back.pressed.connect(_show_name_step)
	header.add_child(back)
	var title := UiKit.label(tr("Elige tu personaje principal, %s") % PlayerProfile.player_name, 32, Color(1.0, 0.85, 0.4))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)

	var body := UiKit.hbox(24)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	# Izquierda: lista de personajes con retrato.
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(360, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	var first: Button = null
	for class_id in GameState.get_class_ids():
		var data := GameState.get_class_data(class_id)
		if data == null:
			continue
		var button := _hero_button(data)
		grid.add_child(button)
		if first == null or class_id == GameState.selected_class_id:
			first = button

	# Centro: el personaje en grande.
	_hero_display = FighterDisplay.new()
	_hero_display.custom_minimum_size = Vector2(380, 0)
	_hero_display.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hero_display.pixel_scale = 6.0
	_hero_display.show_pedestal = true
	_hero_display.feet_margin = 70.0
	_hero_display.idle_action_interval = 3.5
	body.add_child(_hero_display)

	# Derecha: ficha y confirmar.
	var info := UiKit.vbox(12)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(info)
	_hero_name = UiKit.label("", 40, Color.WHITE)
	info.add_child(_hero_name)
	_hero_role = UiKit.label("", 20, UiKit.ACCENT)
	info.add_child(_hero_role)
	_hero_desc = UiKit.label("", 18, Color(1, 1, 1, 0.8))
	_hero_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.add_child(_hero_desc)
	var note := UiKit.label(tr("Podrás jugar con todos los personajes; el principal es tu avatar y el que te recibe al entrar."), 15, UiKit.MUTED)
	info.add_child(note)
	var confirm := UiKit.chunky_button(tr("¡A LUCHAR!"), Color(1.0, 0.78, 0.18), 32, Color(0.2, 0.12, 0.02))
	confirm.custom_minimum_size = Vector2(0, 90)
	confirm.set_meta(&"sfx", &"ui_confirm")
	confirm.pressed.connect(_confirm_hero)
	info.add_child(confirm)

	if first != null:
		first.button_pressed = true
		first.pressed.emit()


func _hero_button(data: ClassData) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.button_group = _hero_group
	button.custom_minimum_size = Vector2(168, 180)
	button.set_meta(&"sfx", &"ui_select")
	var box := UiKit.vbox(2)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(box)
	var picture := TextureRect.new()
	picture.texture = UiKit.portrait(data.sprite_frames)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(picture)
	var label := UiKit.label(data.display_name, 17, Color.WHITE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	button.pressed.connect(_select_hero.bind(data))
	var pressed := UiKit.chunky_style(Color(0.36, 0.22, 0.62), 12, 3)
	pressed.border_color = Color(1.0, 0.82, 0.35)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	return button


func _select_hero(data: ClassData) -> void:
	_chosen = data
	_hero_display.frames = data.sprite_frames
	_hero_display.rune_color = data.body_color.lightened(0.2)
	_hero_display.play_action()
	_hero_name.text = data.display_name
	_hero_role.text = "%s  ·  %s %d/3" % [data.role, tr("Dificultad"), data.difficulty]
	_hero_desc.text = data.description


func _confirm_hero() -> void:
	if _chosen == null:
		return
	PlayerProfile.create(PlayerProfile.player_name, _chosen.id)
	GameState.select_class(_chosen.id)
	# Primera vez: tutorial guiado (se puede saltar desde dentro).
	GameState.selected_mode = GameState.GameMode.TUTORIAL
	SceneRouter.goto_loading(&"arena", tr("Preparando tu entrenamiento..."))
