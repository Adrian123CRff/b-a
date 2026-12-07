extends Node2D
## Pantalla de carga: una arena de fondo, dos luchadores enfrentados sobre
## circulos runicos, el logo y una barra "Cargando arena... 75%".
##
## Carga la escena de SceneRouter.pending_route (y los recursos extra de
## pending_preload) de uno en uno, un recurso por frame, en el hilo
## principal. Antes usaba ResourceLoader.load_threaded_*, pero en algunos
## PC (Windows, desde el editor) la carga en hilos se quedaba colgada y la
## barra no llegaba nunca al 100%. Ademas hay un tope de seguridad
## (MAX_SECONDS): pase lo que pase, la pantalla de carga sigue adelante.
## Cada vez sale una variante distinta de data/ui/loading/ (rotativa);
## al entrar a una partida, la variante usa la arena elegida y el
## personaje del jugador a la izquierda.

const VIGNETTE_DIR: String = "res://data/ui/loading/"
## Tiempo minimo en pantalla: que se lea el consejo y no parpadee.
const MIN_SECONDS: float = 1.6
## Tope de seguridad: si algo se atasca, se continua igualmente.
const MAX_SECONDS: float = 10.0
const MAP_SCENE: PackedScene = preload("res://scenes/arena/ArenaMap.tscn")
const TIPS: Array[String] = [
	"Toca una habilidad para lanzarla con auto-apuntado; mantén y arrastra para apuntar tú.",
	"Los pilares y cristales bloquean proyectiles: úsalos como cobertura.",
	"Las áreas marcadas en el suelo se pueden esquivar si te mueves a tiempo.",
	"Subir de nivel no da estadísticas: desbloquea habilidades y talentos.",
	"El equipo PvP tiene topes: en el duelo gana quien juega mejor.",
	"Reclama tu recompensa diaria en el calendario de la pantalla de inicio.",
	"En Ajustes puedes cambiar el tamaño del joystick o activar el modo zurdo.",
	"Cada victoria en duelo suma trofeos; cada hito del camino de trofeos da monedas.",
]

var _paths: PackedStringArray = PackedStringArray()
## Indice del siguiente recurso de _paths por cargar.
var _next_index: int = 0
var _elapsed: float = 0.0
var _shown_progress: float = 0.0
var _finished: bool = false
## Mantiene vivos los recursos cargados hasta cambiar de escena.
var _loaded: Array[Resource] = []

var _bar: ProgressBar
var _percent: Label
var _caption: Label


func _ready() -> void:
	SoundManager.play_music(&"menu")
	var vignette := _pick_vignette()
	_build_world(vignette)
	_build_ui(vignette)
	_start_loading()


func _process(delta: float) -> void:
	if _finished:
		return
	_elapsed += delta
	_load_next()
	var real := _real_progress()
	# La barra avanza suave y nunca pasa del tiempo minimo.
	var cap := clampf(_elapsed / MIN_SECONDS, 0.0, 1.0)
	var target := minf(real, cap)
	_shown_progress = move_toward(_shown_progress, target, delta * 1.5)
	_bar.value = _shown_progress * 100.0
	_percent.text = "%d%%" % roundi(_shown_progress * 100.0)
	var done := real >= 1.0 and _shown_progress >= 1.0
	if not done and _elapsed >= MAX_SECONDS:
		push_warning("LoadingScreen: la carga tardo mas de %.0f s (%d/%d recursos); se continua igualmente." % [MAX_SECONDS, _next_index, _paths.size()])
		done = true
	if done:
		_finished = true
		SceneRouter.finish_loading()


# --- Carga ------------------------------------------------------------------------

func _start_loading() -> void:
	var target := SceneRouter.get_path_of(SceneRouter.pending_route)
	if target.is_empty():
		# Sin destino (p. ej. se abrio la escena sola): vuelve al inicio.
		SceneRouter.pending_route = &"lobby"
		target = SceneRouter.get_path_of(&"lobby")
	_paths.append(target)
	for path in SceneRouter.pending_preload:
		if not _paths.has(path) and ResourceLoader.exists(path):
			_paths.append(path)
	SceneRouter.pending_preload = PackedStringArray()


## Carga un recurso por frame para que la barra y la animacion sigan vivas.
## El destino va el ultimo: los recursos extra ya estan en cache para entonces.
func _load_next() -> void:
	if _next_index >= _paths.size():
		return
	# Orden: extras primero (indices 1..n-1) y el destino (indice 0) al final.
	var index := _next_index + 1 if _next_index + 1 < _paths.size() else 0
	var path := _paths[index]
	var resource := load(path)
	if resource == null:
		push_error("LoadingScreen: no se pudo cargar %s." % path)
	else:
		_loaded.append(resource)
	_next_index += 1


func _real_progress() -> float:
	if _paths.is_empty():
		return 1.0
	return float(_next_index) / _paths.size()


# --- Variante -----------------------------------------------------------------------

func _pick_vignette() -> LoadingVignetteData:
	var all: Array[LoadingVignetteData] = []
	for file: String in ResourceLoader.list_directory(VIGNETTE_DIR):
		if file.ends_with(".tres"):
			var data := load(VIGNETTE_DIR + file) as LoadingVignetteData
			if data != null and data.left_fighter != null and data.right_fighter != null:
				all.append(data)
	var chosen: LoadingVignetteData = all.pick_random() if not all.is_empty() else LoadingVignetteData.new()
	if SceneRouter.pending_route != &"arena":
		return chosen
	# Entrando a partida: tu personaje a la izquierda, en la arena elegida.
	var match_vignette := chosen.duplicate() as LoadingVignetteData
	var player := GameState.get_class_data(GameState.selected_class_id)
	if player != null:
		match_vignette.left_fighter = player
	match_vignette.arena_id = GameState.selected_arena_id
	if match_vignette.right_fighter == player or match_vignette.right_fighter == null:
		var others := GameState.get_class_ids()
		others.erase(GameState.selected_class_id)
		if not others.is_empty():
			match_vignette.right_fighter = GameState.get_class_data(others.pick_random())
	return match_vignette


# --- Construccion -------------------------------------------------------------------

func _build_world(vignette: LoadingVignetteData) -> void:
	var map: ArenaMap = MAP_SCENE.instantiate()
	map.use_selected_arena = false
	var layout_path := ArenaMap.ARENA_DIR + String(vignette.arena_id) + ".tres"
	if ResourceLoader.exists(layout_path):
		map.layout = load(layout_path) as ArenaLayout
	add_child(map)
	var camera := Camera2D.new()
	camera.zoom = Vector2.ONE * vignette.camera_zoom
	camera.position = Vector2(vignette.focus_cell) * ArenaMap.TILE_SIZE
	add_child(camera)
	camera.make_current()
	# Paneo lento para que el fondo este vivo.
	var pan := create_tween().set_loops()
	pan.tween_property(camera, "position", camera.position + Vector2(40, 10), 6.0).set_trans(Tween.TRANS_SINE)
	pan.tween_property(camera, "position", camera.position, 6.0).set_trans(Tween.TRANS_SINE)


func _build_ui(vignette: LoadingVignetteData) -> void:
	var dim_layer := CanvasLayer.new()
	dim_layer.layer = 1
	add_child(dim_layer)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.06, 0.3)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim_layer.add_child(dim)

	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)

	_add_fighter(root, vignette.left_fighter, vignette.left_rune_color, false)
	_add_fighter(root, vignette.right_fighter, vignette.right_rune_color, true)

	var logo := UiKit.logo(84)
	logo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	logo.position = Vector2(-200, 24)
	logo.size = Vector2(400, 0)
	logo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.add_child(logo)
	if not vignette.tagline.is_empty():
		var tagline := UiKit.label(tr(vignette.tagline).to_upper(), 20, Color(1, 1, 1, 0.75))
		tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tagline.set_anchors_preset(Control.PRESET_CENTER_TOP)
		tagline.offset_left = -300
		tagline.offset_right = 300
		tagline.offset_top = 232
		tagline.offset_bottom = 262
		root.add_child(tagline)

	# Barra de progreso abajo al centro.
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.offset_left = -420
	bottom.offset_right = 420
	bottom.offset_top = -150
	bottom.offset_bottom = -16
	bottom.add_theme_constant_override("separation", 8)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	_caption = UiKit.label(SceneRouter.pending_caption.to_upper(), 26, Color(1.0, 0.88, 0.6))
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_color_override("font_outline_color", Color(0.1, 0.05, 0.15))
	_caption.add_theme_constant_override("outline_size", 6)
	bottom.add_child(_caption)
	var bar_holder := Control.new()
	bar_holder.custom_minimum_size = Vector2(540, 38)
	bar_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bottom.add_child(bar_holder)
	_bar = ProgressBar.new()
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", _bar_style(Color(0.06, 0.04, 0.1), Color(0.75, 0.6, 0.35)))
	_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.62, 0.36, 1.0), Color(0, 0, 0, 0)))
	bar_holder.add_child(_bar)
	_percent = UiKit.label("0%", 20, Color.WHITE)
	_percent.set_anchors_preset(Control.PRESET_FULL_RECT)
	_percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_percent.add_theme_color_override("font_outline_color", Color.BLACK)
	_percent.add_theme_constant_override("outline_size", 5)
	bar_holder.add_child(_percent)
	var tip := UiKit.label(tr(TIPS.pick_random()), 16, Color(1, 1, 1, 0.65))
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(tip)


func _add_fighter(root: Control, data: ClassData, rune: Color, right_side: bool) -> void:
	if data == null or data.sprite_frames == null:
		return
	var fighter := FighterDisplay.new()
	fighter.frames = data.sprite_frames
	fighter.pixel_scale = 6.0
	fighter.flip = right_side
	fighter.rune_color = rune
	fighter.idle_action_interval = 2.4 if right_side else 2.0
	fighter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fighter.feet_margin = 70.0
	var anchor := 0.84 if right_side else 0.16
	fighter.anchor_left = anchor
	fighter.anchor_right = anchor
	fighter.anchor_top = 1.0
	fighter.anchor_bottom = 1.0
	fighter.offset_left = -200
	fighter.offset_right = 200
	fighter.offset_top = -440
	fighter.offset_bottom = -60
	root.add_child(fighter)
	var name_label := UiKit.label(data.display_name.to_upper(), 22, rune.lightened(0.3))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.1))
	name_label.add_theme_constant_override("outline_size", 6)
	name_label.anchor_left = anchor
	name_label.anchor_right = anchor
	name_label.anchor_top = 1.0
	name_label.anchor_bottom = 1.0
	name_label.offset_left = -200
	name_label.offset_right = 200
	# Encima de la cabeza, para no chocar con la barra.
	name_label.offset_top = -390
	name_label.offset_bottom = -360
	root.add_child(name_label)


func _bar_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(3 if border.a > 0.0 else 0)
	style.set_corner_radius_all(8)
	return style
