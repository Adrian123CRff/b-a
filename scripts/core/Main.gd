extends Node
## Punto de entrada del juego.
##
## Decide a donde va el jugador al abrir la app y lo manda a traves de la
## pantalla de carga (que precarga clases y arena mientras tanto):
## - Sin cuenta: creacion de perfil (nombre + personaje principal).
## - Con cuenta: pantalla de inicio.
## El tutorial lo lanza la creacion de perfil la primera vez.

const BOOT_PRELOAD: PackedStringArray = [
	"res://scenes/lobby/Lobby.tscn",
	"res://scenes/arena/ArenaTest.tscn",
	"res://scenes/characters/Combatant.tscn",
]


func _ready() -> void:
	var extra := BOOT_PRELOAD.duplicate()
	for class_id in GameState.get_class_ids():
		extra.append(GameState.CLASS_PATHS[class_id])
	var next := &"lobby" if PlayerProfile.has_profile() else &"profile_create"
	SceneRouter.goto_loading(next, tr("Preparando el Nexo..."), extra)
