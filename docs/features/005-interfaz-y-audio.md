# Feature 005 - Interfaz, menus y audio

Estado: IMPLEMENTADA. Probada sin pantalla con Godot 4.7.1
(`tests/UiFlowSmokeTest.tscn`) y con capturas renderizadas; falta probarla
en un movil Android.
Fases del plan: 3 (Lobby y flujo) y 4 (feedback sonoro, resultados).

## Flujo de pantallas

> Actualizado en la feature 006: el juego arranca en la pantalla de carga,
> pasa por la creacion de perfil y el tutorial la primera vez, y el menu
> principal es ahora la pantalla de inicio estilo brawler. Ver
> `docs/features/006-experiencia-movil-primera-vez.md`.

```
Main -> Lobby (menu principal) -> CharacterSelect (clase + modo) -> ArenaTest
          |                              ^                            |
          +-> Mi Personaje               +----- Cambiar personaje ----+
          ^------------------ Menu principal / Abandonar -------------+
                              Revancha = misma clase y modo
```

Rutas de `SceneRouter`: `lobby`, `character_select`, `character`, `arena`.

Todos los cambios pasan por `SceneRouter.goto()`, que hace un fundido a
negro (`ScreenTransition`). El fundido bloquea toques y siempre deja el
arbol sin pausa y a velocidad normal.

## Pantallas

| Pantalla | Escena | Que hace |
| --- | --- | --- |
| Menu principal | `scenes/lobby/Lobby.tscn` | Jugar, Mi Personaje, Opciones, Salir (oculto en movil), marcador de la sesion, ultimo resultado y personaje actual. Atras de Android = salir. |
| Selector | `scenes/ui/CharacterSelect.tscn` | Una tarjeta por clase de `GameState.CLASS_PATHS` con su nivel; ficha con XP, estadisticas y habilidades (las bloqueadas, atenuadas). Botones Duelo 1v1 / Mazmorra / Mi Personaje. |
| Mi Personaje | `scenes/lobby/Character.tscn` | Talentos y equipo (hilo de progresion). Usa `UiKit`, que ahora toma el tema global. |
| HUD de partida | `scenes/ui/MatchHud.tscn` | Panel del jugador y del enemigo enfocado (objetivo actual o rival PvP), marcador de sesion u oleada, cronometro, avisos grandes, pausa, joystick y barra de habilidades. |
| Cuenta atras | dentro del HUD | 3, 2, 1, ¡A LUCHAR!: la arena esta pausada mientras tanto. |
| Pausa | dentro del HUD | Continuar, Opciones, Abandonar. Se abre con el boton II, Esc, Atras de Android o al perder el foco la app. |
| Resultados | dentro del HUD | Victoria/derrota, duracion, dano infligido y recibido, habilidades usadas, enemigos derrotados, XP, subida de nivel y botin (informe de `GameState.grant_match_rewards`). Revancha, Cambiar personaje, Menu principal. Sustituye a `ResultsPanel`. |
| Opciones | `scenes/ui/OptionsPanel.tscn` | Volumen general, musica y efectos; vibracion (solo movil); ayuda de controles. Se guarda en `user://settings.cfg`. |

## Tema visual

`art/ui/nexus_theme.tres` es el tema global (`gui/theme/custom`).
Fondo azul noche, acento violeta y foco cian. Variaciones de tipo:

- `AccentButton`: accion principal de cada pantalla.
- `GhostButton`: acciones secundarias sobre el juego (Volver, Pausa).
- `TitleLabel`, `HeaderLabel`, `MutedLabel`, `HudLabel`.
- `CardPanel`, `HudPanel`.

Reglas tactiles: botones de al menos 64 px de alto (los principales 76-84),
sliders de 48 px, nada interactivo en las esquinas donde caen los pulgares
salvo los controles de juego.

## Audio

- Buses (`default_bus_layout.tres`): Master -> Music, SFX, UI.
- `SoundManager` (autoload): `play_sfx(&"id")`, `play_ui(&"id")`,
  `play_ability_cast(ability)`, `play_music(&"menu" | &"battle")` con
  fundido cruzado, `set_music_ducked()` en pausa.
- Todo boton suena solo al pulsarse. Metadato `sfx` para cambiar el sonido
  (`&"ui_back"`, `&"ui_confirm"`) o `&""` para silenciarlo.
- Sonido de una habilidad: `audio/sfx/cast_<ability_id>.wav`. Si no
  existe, se usa `cast_target`, `cast_ground` o `cast_self` segun su
  apuntado. Una clase nueva suena sin tocar codigo.
- Todo el audio es original: lo genera `tools/audio/generate_audio.py`
  (sintesis con numpy, musica en .ogg con ffmpeg). Volver a ejecutarlo
  reproduce los mismos archivos.

## Como se conecta la arena

`ArenaController` no toca nodos de interfaz. Llama a `MatchHud`:
`bind_player`, `register_enemy` (cada enemigo que aparece),
`set_enemy_focus`, `show_wave`, `show_banner`, `start_countdown` y
`show_results(report, subtitulo)`. El HUD responde con las senales
`countdown_finished`, `rematch_requested`, `change_character_requested` y
`quit_requested`.

## Pendiente / ideas

- Vibracion en Android: el preset de exportacion necesita el permiso
  `VIBRATE`.
- Pestaña PvP/PvE de Mi Personaje: el estado pulsado sale con un tono
  marron; revisar cuando esa pantalla pase a escena.
- Retratos y arte de tarjetas son provisionales hasta tener sprites.
