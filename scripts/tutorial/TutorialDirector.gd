class_name TutorialDirector
extends Node
## Tutorial interactivo de primera vez, dentro de una arena real.
##
## Lo crea ArenaController en modo TUTORIAL. Avanza por pasos que se
## completan haciendo la accion, no leyendo:
##   1. Moverse con el joystick hasta el circulo marcado.
##   2. Atacar al muneco con el boton grande (auto-apuntado).
##   3. Mantener y arrastrar una habilidad para apuntar a mano.
##   4. Usar las otras habilidades.
##   5. Ganar un duelo corto contra un bot tranquilo.
## Una mano senala el control que toca usar. El jugador no puede morir
## (se cura al bajar de cierta vida) y puede saltar el tutorial cuando
## quiera. Al terminar se marca en PlayerProfile y da una recompensa.

signal finished

enum Step { MOVE, ATTACK, AIM, SKILLS, FIGHT, DONE }

const DUMMY_DATA: String = "res://data/enemies/ghoul.tres"
const REACH_DISTANCE: float = 56.0
const ATTACK_HITS: int = 3
## Por debajo de esta fraccion de vida, el jugador se cura (no puede perder).
const SAFETY_HEALTH: float = 0.35
## Si un paso se atasca, aparece "Siguiente" tras estos segundos.
const STUCK_SECONDS: float = 25.0
const STEP_TEXTS: Dictionary = {
	Step.MOVE: "Arrastra el pulgar izquierdo para moverte hasta el círculo brillante.",
	Step.ATTACK: "Toca el botón grande para atacar. El auto-apuntado elige al enemigo más cercano.",
	Step.AIM: "Mantén pulsada una habilidad y arrastra para apuntar. Suelta para lanzarla.",
	Step.SKILLS: "Usa tus otras habilidades: los botones pequeños alrededor del grande.",
	Step.FIGHT: "¡Último paso! Derrota al rival de práctica.",
}
const PC_HINTS: Dictionary = {
	Step.MOVE: "PC: WASD o flechas",
	Step.ATTACK: "PC: Q o 1",
	Step.AIM: "PC: mantén el clic sobre el botón y arrastra",
	Step.SKILLS: "PC: E, R o 2, 3",
}

var _controller: Node
var _map: ArenaMap
var _player: Combatant
var _hud: MatchHud

var _step: Step = Step.MOVE
var _target_ring: Node2D
var _dummy: Combatant
var _rival: Combatant
var _hits: int = 0
var _skills_used: Array[int] = []
var _step_time: float = 0.0

var _layer: CanvasLayer
var _panel: PanelContainer
var _step_label: Label
var _text_label: Label
var _hint_label: Label
var _next_button: Button
var _pointer: Control
var _pointer_tween: Tween


func setup(controller: Node, map: ArenaMap, player: Combatant, hud: MatchHud) -> void:
	_controller = controller
	_map = map
	_player = player
	_hud = hud


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay()
	# La ayuda fija del HUD se solapa con las instrucciones del tutorial.
	var hint := _hud.get_node_or_null("%HintLabel") as CanvasItem
	if hint != null:
		hint.hide()
	_player.abilities.ability_used.connect(_on_ability_used)
	_player.health.health_changed.connect(_on_player_health_changed)
	var bar := _hud.get_node("%AbilityBar") as AbilityBar
	bar.aim_released.connect(func(_index: int, _aim: Vector2) -> void:
		if _step == Step.AIM:
			_advance())
	_enter(Step.MOVE)


func _process(delta: float) -> void:
	# En pausa o con resultados, el HUD manda: el tutorial se aparta.
	_layer.visible = _step == Step.DONE or not get_tree().paused
	if get_tree().paused:
		return
	_step_time += delta
	if _step == Step.MOVE and is_instance_valid(_target_ring):
		if _player.global_position.distance_to(_target_ring.global_position) < REACH_DISTANCE:
			_advance()
	_next_button.visible = _step in [Step.AIM, Step.SKILLS] and _step_time > STUCK_SECONDS
	_update_pointer()


func current_step() -> Step:
	return _step


## Para pruebas y para el boton "Siguiente": completa el paso actual.
func force_advance() -> void:
	_advance()


# --- Pasos ---------------------------------------------------------------------------

func _advance() -> void:
	if _step == Step.DONE:
		return
	SoundManager.play_sfx(&"ability_ready", 0.0, -2.0)
	_enter(_step + 1)


func _enter(step: Step) -> void:
	_step = step
	_step_time = 0.0
	match step:
		Step.MOVE:
			_spawn_target_ring()
		Step.ATTACK:
			if is_instance_valid(_target_ring):
				_target_ring.queue_free()
			_spawn_dummy()
		Step.AIM:
			pass
		Step.SKILLS:
			_skills_used.clear()
			if _skills_needed() == 0:
				_advance.call_deferred()
				return
		Step.FIGHT:
			if is_instance_valid(_dummy):
				_dummy.queue_free()
			_spawn_rival()
		Step.DONE:
			_finish()
			return
	_step_label.text = tr("PASO %d / %d") % [step + 1, Step.DONE]
	_text_label.text = tr(STEP_TEXTS[step])
	_hint_label.text = tr(PC_HINTS.get(step, "")) if not OS.has_feature("mobile") else ""
	_hint_label.visible = not _hint_label.text.is_empty()
	_panel.pivot_offset = _panel.size * 0.5
	_panel.scale = Vector2(0.9, 0.9)
	create_tween().tween_property(_panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)


func _skills_needed() -> int:
	return mini(2, maxi(_player.abilities.get_abilities().size() - 1, 0))


func _on_ability_used(ability: AbilityData) -> void:
	var index := _player.abilities.get_abilities().find(ability)
	match _step:
		Step.ATTACK:
			if index == 0:
				_hits += 1
				if _hits >= ATTACK_HITS:
					_advance()
		Step.SKILLS:
			if index > 0 and not _skills_used.has(index):
				_skills_used.append(index)
				if _skills_used.size() >= _skills_needed():
					_advance()


func _on_player_health_changed(current: int, maximum: int) -> void:
	var floor_health := int(maximum * SAFETY_HEALTH)
	if current > 0 and current < floor_health:
		_player.health.heal(floor_health - current)


func _spawn_target_ring() -> void:
	var start := _player.global_position
	var goal := start
	for offset: Vector2 in [Vector2(260, -140), Vector2(260, 140), Vector2(-260, -140), Vector2(0, -220), Vector2(220, 0)]:
		if _map.is_walkable(start + offset):
			goal = start + offset
			break
	_target_ring = TargetRing.new()
	_target_ring.global_position = goal
	_map.get_parent().add_child(_target_ring)


func _spawn_dummy() -> void:
	var data := load(DUMMY_DATA) as ClassData
	var position := _free_point_near(_player.global_position, Vector2(220, 0))
	_dummy = _controller.spawn_enemy(data, position, tr("Muñeco de práctica"), false)
	_dummy.face_towards(_player.global_position)
	# El muneco no muere: se recupera tras cada golpe.
	_dummy.damaged.connect(func(_amount: int) -> void:
		if is_instance_valid(_dummy):
			_dummy.health.heal.call_deferred(9999))


func _spawn_rival() -> void:
	var ids := GameState.get_class_ids()
	ids.erase(GameState.selected_class_id)
	var class_id: StringName = ids.pick_random() if not ids.is_empty() else GameState.selected_class_id
	var empty_talents: Array[TalentData] = []
	var empty_gear: Array[GearData] = []
	var data := LoadoutBuilder.build(GameState.get_class_data(class_id), 1, empty_talents, empty_gear)
	var position := _free_point_near(_player.global_position, Vector2(320, 0))
	_rival = _controller.spawn_enemy(data, position, tr("Rival de práctica"), true)
	_rival.face_towards(_player.global_position)
	for child in _rival.get_children():
		if child is SimpleBotController:
			var brain := child as SimpleBotController
			brain.aggression = 0.18
			brain.think_interval = 0.8
	_rival.died.connect(func(_c: Combatant) -> void: _advance(), CONNECT_ONE_SHOT)


func _free_point_near(origin: Vector2, offset: Vector2) -> Vector2:
	for candidate: Vector2 in [origin + offset, origin - offset, origin + Vector2(offset.y, offset.x),
			origin - Vector2(offset.y, offset.x)]:
		if _map.is_walkable(candidate):
			return candidate
	return origin + offset


func _finish() -> void:
	if is_instance_valid(_target_ring):
		_target_ring.queue_free()
	_hide_pointer()
	var reward := PlayerProfile.complete_tutorial()
	SoundManager.play_sfx(&"victory", 0.0)
	_panel.hide()
	_next_button.hide()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(center)
	var card := UiKit.panel(560)
	center.add_child(card)
	var box := UiKit.vbox(14)
	card.add_child(box)
	var title := UiKit.label(tr("¡Entrenamiento completado!"), 36, Color(1.0, 0.85, 0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var text := tr("Ya sabes moverte, atacar, apuntar y ganar un duelo.")
	if int(reward["coins"]) > 0:
		text += "\n" + tr("Recompensa: +%d monedas y +%d gemas") % [reward["coins"], reward["gems"]]
	var body := UiKit.label(text, 20, Color.WHITE)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(body)
	var go := UiKit.chunky_button(tr("IR AL INICIO"), Color(1.0, 0.78, 0.18), 30, Color(0.2, 0.12, 0.02))
	go.name = "FinishButton"
	go.custom_minimum_size = Vector2(0, 84)
	go.set_meta(&"sfx", &"ui_confirm")
	go.pressed.connect(_leave)
	box.add_child(go)
	finished.emit()


func _leave() -> void:
	GameState.selected_mode = GameState.GameMode.PVP_BOT
	SceneRouter.goto(&"lobby")


func _skip() -> void:
	PlayerProfile.skip_tutorial()
	_leave()


# --- Interfaz -----------------------------------------------------------------------------

func _build_overlay() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 3
	add_child(_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)

	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"HudPanel"
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.offset_left = -330
	_panel.offset_right = 330
	_panel.offset_top = 112
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_panel)
	var box := UiKit.vbox(4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)
	_step_label = UiKit.label("", 16, Color(1.0, 0.85, 0.35))
	_step_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_step_label)
	_text_label = UiKit.label("", 24, Color.WHITE)
	_text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_text_label)
	_hint_label = UiKit.label("", 15, UiKit.MUTED)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_hint_label)

	var skip := Button.new()
	skip.name = "SkipButton"
	skip.text = tr("Saltar tutorial")
	skip.theme_type_variation = &"GhostButton"
	skip.set_meta(&"sfx", &"ui_back")
	skip.offset_left = 16
	skip.offset_top = 128
	skip.offset_right = 216
	skip.offset_bottom = 184
	skip.pressed.connect(_skip)
	root.add_child(skip)

	_next_button = Button.new()
	_next_button.text = tr("Siguiente")
	_next_button.theme_type_variation = &"GhostButton"
	_next_button.anchor_left = 0.5
	_next_button.anchor_right = 0.5
	_next_button.offset_left = -90
	_next_button.offset_right = 90
	_next_button.offset_top = 260
	_next_button.offset_bottom = 316
	_next_button.pressed.connect(_advance)
	_next_button.hide()
	root.add_child(_next_button)

	_pointer = PointerHand.new()
	_pointer.size = Vector2(64, 64)
	_pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_pointer)
	_pointer_tween = create_tween().set_loops()
	_pointer_tween.tween_property(_pointer, "scale", Vector2(0.85, 0.85), 0.45).set_trans(Tween.TRANS_SINE)
	_pointer_tween.tween_property(_pointer, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)


## Coloca la mano sobre el control que toca usar en este paso.
func _update_pointer() -> void:
	var target := Vector2.INF
	match _step:
		Step.MOVE:
			var joystick := _hud.get_node("%Joystick") as ThumbJoystick
			if joystick != null and not joystick.is_active():
				target = joystick.global_position + joystick._rest_center()
		Step.ATTACK, Step.AIM:
			target = _ability_button_center(0 if _step == Step.ATTACK else 1)
		Step.SKILLS:
			for index in range(1, _player.abilities.get_abilities().size()):
				if not _skills_used.has(index):
					target = _ability_button_center(index)
					break
	if target == Vector2.INF:
		_hide_pointer()
		return
	_pointer.show()
	_pointer.pivot_offset = Vector2(8, 4)
	_pointer.position = target - Vector2(8, 4)


func _ability_button_center(index: int) -> Vector2:
	var bar := _hud.get_node("%AbilityBar") as AbilityBar
	for child in bar.get_children():
		if child is AbilityButton and (child as AbilityButton).index == index:
			return (child as Control).get_global_rect().get_center()
	return Vector2.INF


func _hide_pointer() -> void:
	if _pointer != null:
		_pointer.hide()


## Circulo de destino del paso de movimiento.
class TargetRing extends Node2D:
	var _time: float = 0.0

	func _ready() -> void:
		z_index = ArenaMap.Z_GROUND_FX

	func _process(delta: float) -> void:
		_time += delta
		queue_redraw()

	func _draw() -> void:
		var pulse := 0.6 + 0.4 * sin(_time * 4.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 46.0, Color(1.0, 0.85, 0.3, 0.18 * pulse))
		draw_arc(Vector2.ZERO, 46.0, 0.0, TAU, 48, Color(1.0, 0.85, 0.3, 0.9 * pulse), 4.0, true)
		draw_arc(Vector2.ZERO, 30.0 + 10.0 * pulse, 0.0, TAU, 48, Color(1.0, 0.95, 0.6, 0.6), 2.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Flecha que rebota encima.
		var y := -60.0 - 10.0 * sin(_time * 5.0)
		draw_colored_polygon(PackedVector2Array([Vector2(-14, y), Vector2(14, y), Vector2(0, y + 18)]), Color(1.0, 0.85, 0.3))


## Mano que senala (dibujada: dedo, palma y destello en la punta).
class PointerHand extends Control:
	func _draw() -> void:
		var tip := Vector2(8, 4)
		draw_circle(tip, 14.0, Color(1, 1, 1, 0.35))
		var skin := Color(1.0, 0.86, 0.72)
		var outline := Color(0.15, 0.08, 0.05)
		var finger := PackedVector2Array([tip + Vector2(-6, 0), tip + Vector2(6, 0), tip + Vector2(8, 30), tip + Vector2(-4, 30)])
		var palm := PackedVector2Array([tip + Vector2(-8, 26), tip + Vector2(26, 24), tip + Vector2(30, 52), tip + Vector2(0, 60), tip + Vector2(-10, 44)])
		draw_colored_polygon(palm, skin)
		draw_colored_polygon(finger, skin)
		draw_polyline(palm + PackedVector2Array([palm[0]]), outline, 2.5, true)
		draw_polyline(finger + PackedVector2Array([finger[0]]), outline, 2.5, true)
