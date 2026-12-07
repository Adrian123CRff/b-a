# Feature 003 - Interfaz, menus y audio

Estado: IMPLEMENTADA. Probada sin pantalla con Godot 4.7.1
(`tests/UiFlowSmokeTest.tscn`) y con capturas renderizadas; falta probarla
en un movil Android.
Fases del plan: 3 (Lobby y flujo) y 4 (feedback sonoro, resultados).

## Flujo de pantallas

```
Main -> Lobby (menu principal) -> CharacterSelect -> ArenaTest
                ^                       ^                |
                |                       +-- Cambiar personaje
                +-------- Menu principal / Abandonar ----+
                          Revancha = recarga ArenaTest
```

Todos los cambios pasan por `SceneRouter.goto()`, que hace un fundido a
negro (`ScreenTransition`). El fundido bloquea toques y siempre deja el
arbol sin pausa y a velocidad normal.

## Pantallas

| Pantalla | Escena | Que hace |
| --- | --- | --- |
| Menu principal | `scenes/lobby/Lobby.tscn` | Jugar, Opciones, Salir (oculto en movil), marcador de la sesion y ultimo resultado. Atras de Android = salir. |
| Selector de personaje | `scenes/ui/CharacterSelect.tscn` | Una tarjeta por cada `.tres` de `data/classes/`, ficha con vida, velocidad, dificultad y habilidades. Guarda `GameState.selected_class_id`. |
| HUD de partida | `scenes/ui/MatchHud.tscn` | Paneles de vida con rastro de dano, marcador de sesion, cronometro, boton de pausa, joystick y barra de habilidades. |
| Cuenta atras | dentro del HUD | 3, 2, 1, ¡A LUCHAR!: la arena esta pausada mientras tanto. |
| Pausa | dentro del HUD | Continuar, Opciones, Abandonar. Se abre con el boton II, Esc, Atras de Android o al perder el foco la app. |
| Resultados | dentro del HUD | Victoria/derrota, duracion, dano infligido y recibido, habilidades usadas, vida restante. Revancha, Cambiar personaje, Menu principal. |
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

## Pendiente / ideas

- Vibracion en Android: el preset de exportacion necesita el permiso
  `VIBRATE`.
- La barra de vida sobre cada personaje usa el estilo global del tema
  (cian para los dos). Conviene teñir la del rival de rojo desde
  `Combatant`.
- Retratos y arte de tarjetas son provisionales hasta tener sprites.
