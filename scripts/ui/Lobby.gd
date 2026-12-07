extends Control
## Pantalla de inicio (estilo brawler movil).
##
## Disposicion pensada para jugar en horizontal con los pulgares:
## - Arriba izquierda: perfil (avatar, nombre, nivel de cuenta y XP) y trofeos.
## - Arriba centro: logo. Arriba derecha: monedas, gemas y ajustes.
## - Derecha: camino de trofeos, eventos y recompensa diaria.
## - Izquierda: Mi Personaje (elegir luchador) y Equipo (talentos y gear).
## - Centro: el personaje elegido en un pedestal runico (tocalo).
## - Abajo izquierda: tienda, coleccion y trofeos.
## - Abajo derecha: selector de modo y el gran boton JUGAR.
## Tienda y eventos aun no existen: avisan con "Próximamente".

const MODES: Array[Array] = [
	[GameState.GameMode.PVP_BOT, "DUELO", "1v1", HomeIcon.Kind.SWORDS],
	[GameState.GameMode.PVE_DUNGEON, "MAZMORRA", "PvE", HomeIcon.Kind.SKULL],
	[GameState.GameMode.TUTORIAL, "ENTRENAR", "Tutorial", HomeIcon.Kind.BOOK],
]
const YELLOW: Color = Color(1.0, 0.78, 0.18)
const BLUE: Color = Color(0.24, 0.52, 0.95)
const ORANGE: Color = Color(0.86, 0.45, 0.2)
const DARK: Color = Color(0.16, 0.15, 0.24)
const GOLD_TEXT: Color = Color(1.0, 0.85, 0.35)

@onready var _options: OptionsPanel = %Options

var _safe: Control
var _hero: FighterDisplay
var _hero_label: Label
var _name_label: Label
var _level_label: Label
var _xp_bar: ProgressBar
var _avatar: TextureRect
var _trophy_label: Label
var _coins_label: Label
var _gems_label: Label
var _road_label: Label
var _road_badge: Control
var _daily_badge: Control
var _daily_icon: HomeIcon
var _mode_icon: HomeIcon
var _mode_title: Label
var _mode_subtitle: Label
var _toast: Label
var _toast_tween: Tween


func _ready() -> void:
	SoundManager.play_music(&"menu")
	var backdrop := RuinsBackdrop.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	_safe = Control.new()
	_safe.name = "SafeArea"
	_safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe)
	_build_hero()
	_build_top_bar()
	_build_right_column()
	_build_left_column()
	_build_bottom_left()
	_build_bottom_right()
	_build_toast()
	move_child(_options, -1)
	_options.tutorial_requested.connect(_start_tutorial)
	PlayerProfile.changed.connect(_refresh)
	GameState.profile_changed.connect(_refresh)
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	_refresh()
	_show_last_result()
	_play_intro()


## Boton "atras" de Android: cierra ajustes o sale del juego.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _options.visible:
			_options.close()
		else:
			get_tree().quit()


# --- Construccion ---------------------------------------------------------------------

func _build_hero() -> void:
	_hero = FighterDisplay.new()
	_hero.pixel_scale = 5.0
	_hero.show_pedestal = true
	_hero.idle_action_interval = 7.0
	_hero.feet_margin = 120.0
	_place(_hero, 0.5, 1.0, Vector2(-220, -560), Vector2(220, 0))
	_safe.add_child(_hero)
	_hero.tapped.connect(func() -> void: SoundManager.play_ui(&"ui_select"))
	_hero_label = _outlined_label("", 24, Color.WHITE)
	_hero_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_hero_label, 0.5, 1.0, Vector2(-220, -92), Vector2(220, -60))
	_safe.add_child(_hero_label)


func _build_top_bar() -> void:
	# Perfil.
	var profile := _card_button(Vector2(330, 92))
	_place(profile, 0.0, 0.0, Vector2(16, 14), Vector2(346, 106))
	profile.pressed.connect(func() -> void: _options.open_tab(3))
	_safe.add_child(profile)
	var row := UiKit.hbox(10)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_top = 8
	row.offset_right = -10
	row.offset_bottom = -8
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.chunky_style(Color(0.35, 0.25, 0.6), 10, 3))
	frame.custom_minimum_size = Vector2(72, 72)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(frame)
	_avatar = TextureRect.new()
	_avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_avatar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_avatar)
	var info := UiKit.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(info)
	var name_row := UiKit.hbox(8)
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(name_row)
	_name_label = _outlined_label("", 22, Color.WHITE)
	_name_label.clip_text = true
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_name_label)
	_level_label = _outlined_label("", 20, GOLD_TEXT)
	name_row.add_child(_level_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(0, 22)
	_xp_bar.show_percentage = false
	_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.35, 0.75, 1.0)
	fill.set_corner_radius_all(6)
	_xp_bar.add_theme_stylebox_override("fill", fill)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.03, 0.03, 0.08)
	track.border_color = Color(0.35, 0.75, 1.0, 0.5)
	track.set_border_width_all(1)
	track.set_corner_radius_all(6)
	_xp_bar.add_theme_stylebox_override("background", track)
	info.add_child(_xp_bar)

	# Trofeos.
	var trophies := _card_button(Vector2(130, 92))
	_place(trophies, 0.0, 0.0, Vector2(356, 14), Vector2(486, 106))
	trophies.pressed.connect(_on_trophy_road)
	_safe.add_child(trophies)
	var trophy_box := UiKit.vbox(0)
	trophy_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	trophy_box.alignment = BoxContainer.ALIGNMENT_CENTER
	trophy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trophies.add_child(trophy_box)
	var trophy_icon := HomeIcon.make(HomeIcon.Kind.TROPHY, 46, Color(1.0, 0.78, 0.25))
	trophy_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	trophy_box.add_child(trophy_icon)
	_trophy_label = _outlined_label("0", 22, GOLD_TEXT)
	_trophy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trophy_box.add_child(_trophy_label)

	# Logo.
	var logo := UiKit.logo(58)
	_place(logo, 0.5, 0.0, Vector2(-170, 4), Vector2(170, 150))
	_safe.add_child(logo)

	# Monedas, gemas y ajustes.
	var settings := _card_button(Vector2(72, 72))
	_place(settings, 1.0, 0.0, Vector2(-88, 18), Vector2(-16, 90))
	settings.pressed.connect(_options.open)
	settings.add_child(_centered_icon(HomeIcon.Kind.GEAR, 44, Color(0.85, 0.88, 0.95)))
	_safe.add_child(settings)
	_gems_label = _currency_pill(HomeIcon.Kind.GEM, Color(0.3, 0.95, 0.55), Vector2(-268, 26), Vector2(-100, 82))
	_coins_label = _currency_pill(HomeIcon.Kind.COIN, Color(1.0, 0.8, 0.25), Vector2(-470, 26), Vector2(-280, 82))


func _build_right_column() -> void:
	# Camino de trofeos.
	var road := _card_button(Vector2(110, 96))
	_place(road, 1.0, 0.0, Vector2(-430, 112), Vector2(-320, 208))
	road.pressed.connect(_on_trophy_road)
	_safe.add_child(road)
	var road_box := UiKit.vbox(0)
	road_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	road_box.alignment = BoxContainer.ALIGNMENT_CENTER
	road_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	road.add_child(road_box)
	var star := HomeIcon.make(HomeIcon.Kind.STAR, 44, Color(1.0, 0.8, 0.3))
	star.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	road_box.add_child(star)
	_road_label = _outlined_label("", 18, Color.WHITE)
	_road_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	road_box.add_child(_road_label)
	_road_badge = _badge(road)

	# Eventos.
	var events := UiKit.chunky_button("", Color(0.42, 0.24, 0.62), 22)
	_place(events, 1.0, 0.0, Vector2(-306, 112), Vector2(-16, 208))
	events.pressed.connect(_coming_soon.bind("Eventos"))
	_safe.add_child(events)
	var events_row := UiKit.hbox(8)
	events_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	events_row.offset_left = 14
	events_row.offset_right = -10
	events_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	events.add_child(events_row)
	events_row.add_child(HomeIcon.make(HomeIcon.Kind.TROPHY, 56, Color(1.0, 0.78, 0.25)))
	var events_text := UiKit.vbox(0)
	events_text.alignment = BoxContainer.ALIGNMENT_CENTER
	events_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	events_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	events_row.add_child(events_text)
	events_text.add_child(_outlined_label(tr("EVENTOS"), 26, Color.WHITE))
	events_text.add_child(_outlined_label(tr("Próximamente"), 16, Color(1, 1, 1, 0.7)))
	events_row.add_child(HomeIcon.make(HomeIcon.Kind.SWORDS, 56))

	# Recompensa diaria.
	var daily := _card_button(Vector2(88, 88))
	_place(daily, 1.0, 0.0, Vector2(-104, 222), Vector2(-16, 310))
	daily.pressed.connect(_on_daily)
	_safe.add_child(daily)
	_daily_icon = HomeIcon.make(HomeIcon.Kind.CALENDAR, 58, Color(0.92, 0.3, 0.32))
	_daily_icon.set_anchors_preset(Control.PRESET_CENTER)
	_daily_icon.position = Vector2(-29, -29)
	_daily_icon.size = Vector2(58, 58)
	daily.add_child(_daily_icon)
	_daily_badge = _badge(daily)


func _build_left_column() -> void:
	var heroes := _big_menu_button(tr("MI PERSONAJE"), BLUE, HomeIcon.Kind.PERSON)
	_place(heroes, 0.0, 0.5, Vector2(16, -190), Vector2(280, -70))
	heroes.pressed.connect(func() -> void: SceneRouter.goto(&"character_select"))
	_safe.add_child(heroes)
	var gear := _big_menu_button(tr("EQUIPO"), ORANGE, HomeIcon.Kind.SHIELD)
	_place(gear, 0.0, 0.5, Vector2(16, -54), Vector2(280, 66))
	gear.pressed.connect(func() -> void: SceneRouter.goto(&"character"))
	_safe.add_child(gear)


func _build_bottom_left() -> void:
	var items: Array[Array] = [
		[HomeIcon.Kind.SHOP, "Tienda", func() -> void: _coming_soon("Tienda")],
		[HomeIcon.Kind.CARDS, "Colección", func() -> void: SceneRouter.goto(&"character_select")],
		[HomeIcon.Kind.TROPHY, "Trofeos", _on_trophy_road],
	]
	for i in items.size():
		var item: Array = items[i]
		var button := _card_button(Vector2(104, 104))
		_place(button, 0.0, 1.0, Vector2(16 + i * 116, -120), Vector2(120 + i * 116, -16))
		button.pressed.connect(item[2])
		_safe.add_child(button)
		var box := UiKit.vbox(0)
		box.set_anchors_preset(Control.PRESET_FULL_RECT)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(box)
		var icon := HomeIcon.make(item[0], 54, Color(0.55, 0.75, 1.0) if item[0] == HomeIcon.Kind.CARDS else Color(1.0, 0.78, 0.25))
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(icon)
		var label := _outlined_label(tr(item[1]), 16, Color.WHITE)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(label)


func _build_bottom_right() -> void:
	var mode := _card_button(Vector2(150, 120))
	_place(mode, 1.0, 1.0, Vector2(-490, -136), Vector2(-340, -16))
	mode.pressed.connect(_cycle_mode)
	_safe.add_child(mode)
	var box := UiKit.vbox(0)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mode.add_child(box)
	_mode_icon = HomeIcon.make(HomeIcon.Kind.SWORDS, 52)
	_mode_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_mode_icon)
	_mode_title = _outlined_label("", 20, Color.WHITE)
	_mode_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_mode_title)
	_mode_subtitle = _outlined_label("", 16, GOLD_TEXT)
	_mode_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_mode_subtitle)

	var play := UiKit.chunky_button(tr("JUGAR"), YELLOW, 56, Color(0.18, 0.1, 0.02))
	play.name = "PlayButton"
	play.set_meta(&"sfx", &"ui_confirm")
	_place(play, 1.0, 1.0, Vector2(-328, -136), Vector2(-16, -16))
	play.pressed.connect(_on_play)
	_safe.add_child(play)
	# Accesible como %PlayButton (pruebas).
	play.owner = self
	play.unique_name_in_owner = true
	# Late suave para invitar a tocarlo.
	play.pivot_offset = Vector2(156, 60)
	var pulse := play.create_tween().set_loops()
	pulse.tween_property(play, "scale", Vector2(1.03, 1.03), 0.7).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(play, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)


func _build_toast() -> void:
	_toast = _outlined_label("", 26, Color.WHITE)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_toast, 0.5, 0.0, Vector2(-400, 160), Vector2(400, 200))
	_toast.modulate.a = 0.0
	_safe.add_child(_toast)


# --- Estado ------------------------------------------------------------------------------

func _refresh() -> void:
	var selected := GameState.get_class_data(GameState.selected_class_id)
	if selected != null:
		_hero.frames = selected.sprite_frames
		_hero.rune_color = Color(0.72, 0.45, 1.0)
		_hero_label.text = "%s  ·  %s %d" % [selected.display_name.to_upper(), tr("NV."), GameState.get_level(selected.id)]
	var main := GameState.get_class_data(PlayerProfile.main_class_id) if GameState.CLASS_PATHS.has(PlayerProfile.main_class_id) else selected
	if main != null:
		_avatar.texture = UiKit.portrait(main.sprite_frames)
	_name_label.text = PlayerProfile.player_name if PlayerProfile.has_profile() else tr("Jugador")
	_level_label.text = "%s %d" % [tr("NV."), PlayerProfile.account_level]
	_xp_bar.max_value = PlayerProfile.get_account_xp_to_next()
	_xp_bar.value = PlayerProfile.account_xp
	_xp_bar.tooltip_text = "%d / %d XP" % [PlayerProfile.account_xp, PlayerProfile.get_account_xp_to_next()]
	_trophy_label.text = str(PlayerProfile.trophies)
	_coins_label.text = _format_number(PlayerProfile.coins)
	_gems_label.text = str(PlayerProfile.gems)
	var milestone := PlayerProfile.next_milestone()
	_road_label.text = "%d/%d" % [PlayerProfile.best_trophies, milestone] if milestone > 0 else tr("Completo")
	_road_badge.visible = PlayerProfile.can_claim_milestone()
	_daily_badge.visible = PlayerProfile.can_claim_daily()
	_daily_icon.caption = str(PlayerProfile.daily_day())
	_daily_icon.queue_redraw()
	_refresh_mode()


func _refresh_mode() -> void:
	var entry := _current_mode_entry()
	_mode_icon.kind = entry[3]
	_mode_icon.queue_redraw()
	_mode_title.text = tr(entry[1])
	_mode_subtitle.text = tr(entry[2])


func _current_mode_entry() -> Array:
	for entry in MODES:
		if entry[0] == GameState.selected_mode:
			return entry
	return MODES[0]


func _show_last_result() -> void:
	match GameState.consume_match_result():
		GameState.MatchResult.VICTORY:
			var report := GameState.last_report
			var text := tr("¡VICTORIA!")
			if int(report.get("trophies", 0)) > 0:
				text += "  +%d %s" % [int(report["trophies"]), tr("trofeos")]
			_show_toast(text, Color(0.5, 1.0, 0.6))
		GameState.MatchResult.DEFEAT:
			_show_toast(tr("Derrota. ¡A por la revancha!"), Color(1.0, 0.6, 0.6))


# --- Acciones ------------------------------------------------------------------------------

func _on_play() -> void:
	if GameState.selected_mode == GameState.GameMode.TUTORIAL:
		_start_tutorial()
		return
	SceneRouter.goto_loading(&"arena")


func _start_tutorial() -> void:
	GameState.selected_mode = GameState.GameMode.TUTORIAL
	SceneRouter.goto_loading(&"arena", tr("Preparando tu entrenamiento..."))


func _cycle_mode() -> void:
	var index := MODES.find(_current_mode_entry())
	GameState.selected_mode = MODES[(index + 1) % MODES.size()][0]
	_refresh_mode()


func _on_daily() -> void:
	var day := PlayerProfile.daily_day()
	var coins := PlayerProfile.claim_daily()
	if coins > 0:
		SoundManager.play_ui(&"ui_confirm")
		_show_toast(tr("Recompensa diaria (día %d): +%d monedas") % [day, coins], GOLD_TEXT)
	else:
		_show_toast(tr("Ya reclamaste hoy. Vuelve mañana (racha: %d días)") % day, Color.WHITE)


func _on_trophy_road() -> void:
	var coins := PlayerProfile.claim_milestone()
	if coins > 0:
		SoundManager.play_ui(&"ui_confirm")
		_show_toast(tr("¡Hito del camino de trofeos! +%d monedas") % coins, GOLD_TEXT)
		return
	var target := PlayerProfile.next_milestone()
	if target < 0:
		_show_toast(tr("Camino de trofeos completado"), GOLD_TEXT)
	else:
		_show_toast(tr("Próximo hito: %d trofeos (tienes %d). Gana duelos para subir.") % [target, PlayerProfile.trophies], Color.WHITE)


func _coming_soon(feature: String) -> void:
	SoundManager.play_ui(&"ui_error")
	_show_toast(tr("%s: próximamente") % tr(feature), Color.WHITE)


func _show_toast(text: String, color: Color) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", color)
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


func _play_intro() -> void:
	_hero.modulate.a = 0.0
	_hero.position.y += 30.0
	var tween := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_hero, "modulate:a", 1.0, 0.5)
	tween.tween_property(_hero, "position:y", _hero.position.y - 30.0, 0.5)


## En movil, aparta la interfaz del notch y de las esquinas redondeadas.
func _apply_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var window_size := Vector2(DisplayServer.window_get_size())
	if safe.size == Vector2.ZERO or window_size == Vector2.ZERO:
		return
	var to_viewport := get_viewport().get_visible_rect().size / window_size
	_safe.offset_left = safe.position.x * to_viewport.x
	_safe.offset_top = safe.position.y * to_viewport.y
	_safe.offset_right = -(window_size.x - safe.end.x) * to_viewport.x
	_safe.offset_bottom = -(window_size.y - safe.end.y) * to_viewport.y


# --- Ayudantes de construccion ----------------------------------------------------------------

## Fija anclas (las dos iguales) y desplazamientos de un control.
func _place(control: Control, anchor_x: float, anchor_y: float, top_left: Vector2, bottom_right: Vector2) -> void:
	control.anchor_left = anchor_x
	control.anchor_right = anchor_x
	control.anchor_top = anchor_y
	control.anchor_bottom = anchor_y
	control.offset_left = top_left.x
	control.offset_top = top_left.y
	control.offset_right = bottom_right.x
	control.offset_bottom = bottom_right.y


func _card_button(min_size: Vector2) -> Button:
	var button := UiKit.chunky_button("", DARK, 20)
	button.custom_minimum_size = min_size
	return button


func _big_menu_button(text: String, color: Color, icon_kind: HomeIcon.Kind) -> Button:
	var button := UiKit.chunky_button("", color, 26)
	var row := UiKit.hbox(10)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 16
	row.offset_right = -12
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(row)
	var icon := HomeIcon.make(icon_kind, 62, Color.WHITE)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var label := _outlined_label(text, 26, Color.WHITE)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(label)
	return button


func _currency_pill(kind: HomeIcon.Kind, color: Color, top_left: Vector2, bottom_right: Vector2) -> Label:
	var pill := PanelContainer.new()
	var style := UiKit.chunky_style(Color(0.08, 0.07, 0.14, 0.9), 22, 3)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	pill.add_theme_stylebox_override("panel", style)
	_place(pill, 1.0, 0.0, top_left, bottom_right)
	_safe.add_child(pill)
	var row := UiKit.hbox(6)
	pill.add_child(row)
	row.add_child(HomeIcon.make(kind, 40, color))
	var label := _outlined_label("0", 22, Color.WHITE)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	var plus := UiKit.chunky_button("", Color(0.3, 0.78, 0.3), 18)
	plus.custom_minimum_size = Vector2(42, 42)
	plus.add_theme_stylebox_override("normal", UiKit.chunky_style(Color(0.3, 0.78, 0.3), 8, 2))
	plus.add_child(_centered_icon(HomeIcon.Kind.PLUS, 24, Color.WHITE))
	plus.pressed.connect(_coming_soon.bind("Tienda"))
	row.add_child(plus)
	return label


func _centered_icon(kind: HomeIcon.Kind, icon_size: float, color: Color) -> HomeIcon:
	var icon := HomeIcon.make(kind, icon_size, color)
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	return icon


## Circulo rojo con "!" en la esquina de un boton.
func _badge(parent: Control) -> Control:
	var badge := Label.new()
	badge.text = "!"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 20)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.92, 0.2, 0.25)
	style.border_color = Color.WHITE
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	badge.add_theme_stylebox_override("normal", style)
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.offset_left = -20
	badge.offset_top = -10
	badge.offset_right = 8
	badge.offset_bottom = 18
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(badge)
	return badge


func _outlined_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1))
	label.add_theme_constant_override("outline_size", maxi(font_size / 4, 4))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _format_number(value: int) -> String:
	var text := str(value)
	var result := ""
	while text.length() > 3:
		result = " " + text.right(3) + result
		text = text.left(text.length() - 3)
	return text + result
