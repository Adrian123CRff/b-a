# Convenciones de Codigo y Nombres - Nexus Arena

Documento vivo. Toda regla aqui existe para que el proyecto siga siendo
legible cuando tenga 200 scripts y dos personas trabajando en paralelo.

## 1. Nombres de archivos y carpetas

| Elemento | Convencion | Ejemplo |
| --- | --- | --- |
| Carpetas | `snake_case` | `scripts/combat/` |
| Escenas `.tscn` | `PascalCase` | `ArenaTest.tscn` |
| Scripts `.gd` | `PascalCase`, igual al nodo o clase | `HealthComponent.gd` |
| Recursos `.tres` | `snake_case` | `shadow_mage.tres` |
| Arte | `snake_case` | `shadow_mage_idle.png` |

Un script y la escena que lo usa comparten nombre: `Lobby.tscn` / `Lobby.gd`.

## 2. Estructura del proyecto

```
scenes/     escenas por area de juego (main, lobby, arena, characters, ui)
scripts/    logica por dominio (core, combat, movement, data, ai, ui)
data/       recursos .tres de balance (classes, abilities, effects, talents, gear)
art/        sprites, vfx y assets de UI (tema global en art/ui/nexus_theme.tres)
audio/      sfx/*.wav y music/*.ogg (generados por tools/audio/)
tests/      escenas y scripts de prueba aislados
docs/       plan, convenciones y documentacion tecnica
```

Regla: `scenes/` no contiene logica y `scripts/` no contiene datos de balance.
Si hay que tocar un numero para balancear, ese numero vive en `data/`.

## 3. Estilo GDScript

- Indentacion con tabuladores.
- Tipado estatico siempre que sea posible: `var hp: int = 100`.
- `snake_case` para variables y funciones, `PascalCase` para clases y nodos,
  `SCREAMING_SNAKE_CASE` para constantes.
- Prefijo `_` para miembros privados: `_current_target`.
- `StringName` (`&"nombre"`) para ids e input actions, no `String`.
- Comentarios de documentacion con `##` sobre la declaracion.

Orden dentro de un script:

1. `class_name` / `extends`
2. Comentario de documentacion `##`
3. `signal`
4. `enum`, `const`
5. `@export`
6. Variables publicas, luego privadas, luego `@onready`
7. `_ready`, `_process`, `_physics_process`, `_input`
8. Metodos publicos
9. Metodos privados

## 4. Nodos y escenas

- El nodo raiz de una escena lleva el nombre de la escena.
- Referencias a nodos propios con nombre unico (`%Nodo`), no rutas largas
  (`$VBox/HBox/Label`), que se rompen al reorganizar.
- Componentes reutilizables (vida, cooldowns, estados) son nodos hijos
  independientes, no codigo dentro del personaje.
- Cada sistema debe poder probarse en una escena aislada dentro de `tests/`.

## 5. Datos separados de logica

Clases, habilidades, talentos y gear son `Resource` en `data/`.
Cambiar un cooldown, un dano o un rango nunca debe requerir editar un `.gd`.
Si para balancear hay que tocar codigo, el diseno del dato esta mal.

## 6. Input

Acciones definidas en el Input Map, nunca teclas literales en el codigo.
La plataforma principal es movil (horizontal); PC sirve para probar rapido.

| Accion | PC | Movil |
| --- | --- | --- |
| `move_left/right/up/down` | WASD o flechas | Joystick virtual (pulgar izquierdo) |
| `ability_1` | Q o 1 | Boton grande de la barra |
| `ability_2` | E o 2 | Boton de la barra |
| `ability_3` | R o 3 | Boton de la barra |
| `ability_4` | F o 4 | Boton de la barra (se desbloquea en nivel 3) |
| `ui_cancel` | Esc | Boton "Salir" |

Botones de habilidad: toque corto = apuntado automatico al enemigo mas
cercano; mantener y arrastrar = apuntado manual, se lanza al soltar;
volver al centro del boton y soltar = cancelar.

`InputRouter` es la unica capa que conoce teclado, raton o touch. Los
controles tactiles siguen su propio indice de toque (multitouch), y
descartan los eventos de raton emulados desde touch
(`InputEvent.DEVICE_ID_EMULATION`) para no procesar un toque dos veces.

Nunca uses como `class_name` un nombre que ya exista en Godot (por
ejemplo `VirtualJoystick`, que es nativa desde 4.7): el proyecto no abre.
Ante la duda, busca el nombre en la referencia de clases de la version.

## 7. Interfaz y audio

- Textos y estilos vienen del tema global; en las escenas se usan
  variaciones (`AccentButton`, `MutedLabel`...) en vez de overrides sueltos.
- Cambios de pantalla siempre con `SceneRouter.goto()`.
- Sonidos siempre con `SoundManager`; no crear AudioStreamPlayers sueltos.
  Sonido de habilidad = `audio/sfx/cast_<ability_id>.wav`.
- Ver `docs/features/005-interfaz-y-audio.md`.

## 8. Commits

Formato: `tipo: descripcion corta en minusculas`.

Tipos: `feat`, `fix`, `refactor`, `chore`, `docs`, `test`, `art`, `balance`.

Un commit = una feature que funciona. No se commitea codigo que no corre.

## 9. Comandos utiles

```bash
godot                                  # abrir el editor en este proyecto
godot --headless --import              # reimportar assets sin abrir el editor
godot --headless --quit-after 120      # arrancar el juego y detectar errores
godot --headless res://tests/CombatSmokeTest.tscn   # prueba de humo del combate
godot --headless res://tests/UiFlowSmokeTest.tscn   # menus, pausa y resultados
godot --headless res://tests/ArenaMapSmokeTest.tscn # prueba de humo de las arenas
python tools/arena/validate_layouts.py              # valida los mapas sin Godot
python tools/arena/generate_tileset.py              # regenera el tileset del Nexo
```

## 10. Resolucion base

1280x720, estiramiento `canvas_items` con aspecto `expand`.
El filtro de texturas por defecto es `Nearest` para conservar el pixel art nitido.
Toda UI debe revisarse en una relacion de aspecto movil antes de darse por hecha.
