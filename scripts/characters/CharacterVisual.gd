class_name CharacterVisual
extends Node2D
## Capa visual de un Combatant: sprite animado, destello de dano y sellos
## de efectos de estado.
##
## Solo LEE al Combatant padre (velocidad, objetivo, senales) y nunca
## cambia su logica. Si la clase no tiene sprite_frames, se oculta y el
## combatiente conserva su placeholder de poligonos.
##
## Prioridad de animaciones: death > lanzamiento/hurt > run > idle.
## Un lanzamiento no se interrumpe con hurt (solo destella), para que el
## jugador siempre vea completa la animacion de la habilidad que uso.

const ANIM_IDLE: StringName = &"idle"
const ANIM_RUN: StringName = &"run"
const ANIM_ATTACK: StringName = &"attack"
const ANIM_HURT: StringName = &"hurt"
const ANIM_DEATH: StringName = &"death"
## Bucle opcional mientras el combatiente hace una carga (dash).
const ANIM_DASH: StringName = &"dash"
## Velocidad minima para considerar que el personaje corre.
const RUN_SPEED_THRESHOLD: float = 12.0
## Escala del pixel art: 1 pixel de arte = 2 pixeles de juego.
const PIXEL_SCALE: float = 2.0
## Margen de los pies al borde inferior del frame: los pies van en la
## fila (alto - 4). 64x48 (arte antiguo) -> fila 44; 64x80 (GDD) -> fila 76.
const FEET_MARGIN: float = 4.0
## Frames mas altos que esto son el formato del GDD (64x80): personaje
## mas alto, asi que la barra de vida y el punto de impacto suben.
const TALL_FRAME_MIN: float = 60.0
## Cuanto sube la barra de vida y el punto de apuntado con frames altos.
const TALL_HEALTH_BAR_LIFT: float = 46.0
const TALL_AIM_OFFSET: Vector2 = Vector2(0, -58)
const FLASH_SECONDS: float = 0.16
## Mezcla del color del combatiente sobre el sprite cuando no usa el de
## su clase (p. ej. el bot rojo con la misma clase que el jugador).
const TEAM_TINT_STRENGTH: float = 0.35
## Anillo de equipo bajo los pies (color del combatiente), para distinguir
## de un vistazo al jugador del rival aunque compartan clase.
const TEAM_RING_RADIUS: float = 26.0
const TEAM_RING_ALPHA: float = 0.55

var _combatant: Combatant
var _action_playing: bool = false
var _dead: bool = false
var _facing_left: bool = false
var _flash_tween: Tween
## id del efecto -> AnimatedSprite2D del sello activo.
var _overlays: Dictionary[StringName, AnimatedSprite2D] = {}
## Habilidad de carga cuyo impacto se dibuja al terminar el dash.
var _pending_dash_ability: AbilityData

@onready var _sprite: AnimatedSprite2D = %Sprite
@onready var _overlay_root: Node2D = %EffectOverlays


func _ready() -> void:
	_combatant = get_parent() as Combatant
	set_process(false)
	if _combatant == null:
		hide()
		return
	# Los hijos estan listos antes que el padre: esperamos a que el
	# Combatant aplique su ClassData antes de leerla.
	_setup.call_deferred()


func _process(_delta: float) -> void:
	_sync_overlays()
	if _dead:
		return
	var velocity := _combatant.velocity
	if absf(velocity.x) > 4.0:
		_set_facing_left(velocity.x < 0.0)
	if not _action_playing:
		if _combatant.movement.is_dashing() and _sprite.sprite_frames.has_animation(ANIM_DASH):
			_play_loop(ANIM_DASH)
		else:
			_play_loop(ANIM_RUN if velocity.length() > RUN_SPEED_THRESHOLD else ANIM_IDLE)


func _draw() -> void:
	if _combatant == null or _dead or _sprite.sprite_frames == null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_arc(Vector2.ZERO, TEAM_RING_RADIUS, 0.0, TAU, 36,
			Color(_combatant.body_color, TEAM_RING_ALPHA), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _setup() -> void:
	var data := _combatant.class_data
	var frames: SpriteFrames = data.sprite_frames if data != null else null
	if frames == null:
		hide()
		return
	_sprite.sprite_frames = frames
	_sprite.scale = Vector2.ONE * PIXEL_SCALE
	var frame_height := _frame_height(frames)
	_sprite.position = Vector2(0, -(feet_row(frame_height) - frame_height * 0.5) * PIXEL_SCALE)
	if frame_height > TALL_FRAME_MIN:
		_combatant.aim_offset = TALL_AIM_OFFSET
		var bar := _combatant.get_node_or_null(^"%HealthBar") as Control
		if bar != null:
			bar.position.y -= TALL_HEALTH_BAR_LIFT
	if not _combatant.use_class_color:
		_sprite.self_modulate = Color.WHITE.lerp(_combatant.body_color, TEAM_TINT_STRENGTH)
	_facing_left = _combatant.team == Combatant.Team.ENEMY
	_sprite.flip_h = _facing_left
	_hide_placeholder()
	queue_redraw()

	_combatant.damaged.connect(_on_damaged)
	_combatant.died.connect(_on_died)
	_combatant.abilities.ability_used.connect(_on_ability_used)
	_combatant.movement.dash_finished.connect(_on_dash_finished)
	_sprite.animation_finished.connect(_on_animation_finished)
	_sprite.play(ANIM_IDLE)
	set_process(true)


func _hide_placeholder() -> void:
	for node_name in [&"Body", &"FacingIndicator"]:
		var node := _combatant.get_node_or_null(NodePath("%" + String(node_name))) as CanvasItem
		if node != null:
			node.hide()


func _frame_height(frames: SpriteFrames) -> float:
	if frames.has_animation(ANIM_IDLE) and frames.get_frame_count(ANIM_IDLE) > 0:
		var texture := frames.get_frame_texture(ANIM_IDLE, 0)
		if texture != null:
			return float(texture.get_height())
	return 48.0


## Fila de los pies para un frame de este alto (comun a todo el arte).
static func feet_row(frame_height: float) -> float:
	return frame_height - FEET_MARGIN


## Alto del frame de idle de unos SpriteFrames (48 si no hay).
static func frames_height(frames: SpriteFrames) -> float:
	if frames != null and frames.has_animation(ANIM_IDLE) and frames.get_frame_count(ANIM_IDLE) > 0:
		var texture := frames.get_frame_texture(ANIM_IDLE, 0)
		if texture != null:
			return float(texture.get_height())
	return 48.0


func _play_loop(anim: StringName) -> void:
	if _sprite.animation != anim or not _sprite.is_playing():
		if _sprite.sprite_frames.has_animation(anim):
			_sprite.play(anim)


func _play_action(anim: StringName) -> void:
	if not _sprite.sprite_frames.has_animation(anim):
		anim = ANIM_ATTACK
		if not _sprite.sprite_frames.has_animation(anim):
			return
	_action_playing = true
	_sprite.play(anim)
	_sprite.frame = 0


func _set_facing_left(value: bool) -> void:
	_facing_left = value
	_sprite.flip_h = value


func _face_point(world_point: Vector2) -> void:
	var dx := world_point.x - _combatant.global_position.x
	if absf(dx) > 2.0:
		_set_facing_left(dx < 0.0)


func _nearest_enemy() -> Combatant:
	var best: Combatant = null
	var best_distance := INF
	for node in get_tree().get_nodes_in_group("combatants"):
		var other := node as Combatant
		if other == null or not _combatant.is_enemy(other) or not other.is_alive():
			continue
		var distance := _combatant.global_position.distance_squared_to(other.global_position)
		if distance < best_distance:
			best = other
			best_distance = distance
	return best


func _flash(color: Color) -> void:
	var flash_material := _sprite.material as ShaderMaterial
	if flash_material == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	flash_material.set_shader_parameter(&"flash_color", color)
	flash_material.set_shader_parameter(&"flash", 0.85)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_sprite, "material:shader_parameter/flash", 0.0, FLASH_SECONDS)


func _sync_overlays() -> void:
	var active: Dictionary[StringName, bool] = {}
	if not _dead:
		for effect in _combatant.effects.get_active_effects():
			if effect.overlay_frames == null:
				continue
			active[effect.id] = true
			if not _overlays.has(effect.id):
				_overlays[effect.id] = _create_overlay(effect)
	for effect_id in _overlays.keys():
		if not active.has(effect_id):
			_overlays[effect_id].queue_free()
			_overlays.erase(effect_id)


func _create_overlay(effect: StatusEffectData) -> AnimatedSprite2D:
	var overlay := AnimatedSprite2D.new()
	overlay.sprite_frames = effect.overlay_frames
	overlay.scale = Vector2.ONE * PIXEL_SCALE
	if effect.overlay_on_body:
		overlay.position = Combatant.BODY_CENTER_OFFSET
		overlay.z_index = 1
	_overlay_root.add_child(overlay)
	overlay.play(&"default")
	return overlay


func _on_ability_used(ability: AbilityData) -> void:
	if _dead:
		return
	var target := _combatant.current_target
	if ability.targeting == AbilityData.Targeting.GROUND or not is_instance_valid(target):
		target = _nearest_enemy()
	if target != null:
		_face_point(target.global_position)
	_play_action(ability.cast_animation)
	_spawn_melee_impact(ability)


## Las habilidades TARGET sin proyectil golpean al instante (o al llegar
## de la carga): el impacto se dibuja aqui porque no hay nodo de proyectil.
func _spawn_melee_impact(ability: AbilityData) -> void:
	if ability.impact_frames == null or ability.targeting != AbilityData.Targeting.TARGET \
			or ability.projectile_speed > 0.0:
		return
	if ability.dash_to_target:
		_pending_dash_ability = ability
		return
	var target := _combatant.current_target
	if is_instance_valid(target):
		VfxBurst.spawn(_combatant.get_parent(), ability.impact_frames, target.get_aim_point(), PIXEL_SCALE)


func _on_dash_finished(reached: bool) -> void:
	var ability := _pending_dash_ability
	_pending_dash_ability = null
	if not reached or ability == null or _dead:
		return
	var target := _combatant.current_target
	if is_instance_valid(target) and target.is_alive():
		VfxBurst.spawn(_combatant.get_parent(), ability.impact_frames, target.get_aim_point(), PIXEL_SCALE)


func _on_damaged(_amount: int) -> void:
	if _dead:
		return
	_flash(Color.WHITE)
	if not _action_playing:
		_play_action(ANIM_HURT)


func _on_died(_combatant_ref: Combatant) -> void:
	_dead = true
	queue_redraw()
	_action_playing = true
	_flash(Color(0.8, 0.5, 1.0))
	if _sprite.sprite_frames.has_animation(ANIM_DEATH):
		_sprite.play(ANIM_DEATH)
		_sprite.frame = 0


func _on_animation_finished() -> void:
	if _dead:
		return
	_action_playing = false
