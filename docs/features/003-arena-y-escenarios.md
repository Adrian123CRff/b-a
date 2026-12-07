# Feature 003 - Arenas, escenarios, camara y ambiente

Estado: IMPLEMENTADA. (2026-12-07: casillas de 64 px y tileset por arena, ver feature 008.) Pruebas de humo pasadas en Godot 4.7.1 (headless) y
capturas renderizadas; falta jugarla en un Android real.
Fase del plan: 1-4 (arena jugable -> "1 arena pulida" de la vertical slice).

## 1. Especificacion

```
Feature: arenas con tileset propio, coberturas, puntos de aparicion,
  camara que sigue al jugador e iluminacion de ambiente.
Objetivo: que la pelea tenga un escenario con decisiones de posicion
  (cubrirse, rodear, evitar abismos) y que se vea como Nexus Arena.
Debe: mapas definidos como datos, colisiones fiables, simetria justa
  para 1v1, rendimiento movil (GL Compatibility).
No debe: tocar la logica de combate ni la HUD.
Prueba: tests/ArenaMapSmokeTest.tscn + tools/arena/validate_layouts.py.
```

## 2. Como esta hecho

| Pieza | Archivo |
| --- | --- |
| Tileset (arte original, procedural) | `art/arena/nexus_tileset.png` + `.tres` |
| Generador del tileset | `tools/arena/generate_tileset.py` |
| Formato de mapa (Resource) | `scripts/arena/ArenaLayout.gd` |
| Mapas | `data/arenas/foso_del_nexo.tres`, `data/arenas/ruinas_gemelas.tres` |
| Constructor del mapa | `scripts/arena/ArenaMap.gd` + `scenes/arena/ArenaMap.tscn` |
| Camara | `scripts/arena/ArenaCamera.gd` |
| Validador sin Godot | `tools/arena/validate_layouts.py` |

**Mapas como texto.** Cada arena es un `ArenaLayout` con filas de
simbolos (`#` muro, `o` pilar, `*` cristal, `L` brasero, `_` abismo,
`+` runa, `=` conducto, `A`/`B` aparicion por equipo...; la lista
completa esta en `ArenaLayout.gd`). Disenar o retocar una arena es editar
ese `.tres`; no hay que pintar tiles a mano ni tocar codigo.

**Colisiones.** Las da el tileset (capa de fisica 1, la de los
combatientes). Muros y abismos ocupan el tile entero; pilares, cristales y
braseros son octogonos algo menores que el tile para no enganchar al
rodearlos. Los abismos bloquean el paso pero no la vision: los
proyectiles los cruzan.

**Puntos de aparicion.** `ArenaMap.get_spawn_position(team, index)`.
`ArenaController` coloca a cada combatiente en el suyo al empezar, asi
que cambiar de mapa no requiere mover nodos en `ArenaTest.tscn`.

**Eleccion de arena.** `GameState.selected_arena_id` (por defecto
`foso_del_nexo`). Para un selector en el lobby: `ArenaMap.list_arena_ids()`
devuelve las arenas disponibles.

**Camara.** Sigue al jugador con suavizado, se inclina hacia el rival
(`focus_weight`) para mantenerlo a la vista, adelanta un poco la
direccion de movimiento y nunca ensena fuera del mapa; si el mapa es mas
pequeno que la pantalla en un eje, lo centra. `shake()` da un temblor
corto (ya se usa cuando el jugador recibe dano). El apuntado manual no
cambia: se calcula relativo al personaje, no a la pantalla.

**Ambiente.** `CanvasModulate` oscurece la escena y unas pocas
`PointLight2D` (nucleo de runas, braseros con parpadeo, cristales) la
iluminan. Tope de luces: `max_lights` (la mitad en movil). Las runas
laten y hay motas de energia flotando (`CPUParticles2D`, valido en GL
Compatibility). Todo se ajusta por arena en su `.tres` (colores, numero
de motas) y se puede apagar con `lights_enabled`.

## 3. Arenas

- **Foso del Nexo** (46x26 tiles): 1v1 compacta. Nucleo de runas en el
  centro, pilares sueltos que cortan la linea de vision, un abismo por
  flanco y dos muros cortos.
- **Ruinas Gemelas** (56x32 tiles): mas grande. Abismo central que solo se
  cruza por el puente del Nexo o rodeando por arriba/abajo, muros en L para
  emboscar y dos puntos de aparicion por equipo (lista para 2v2).

Las dos tienen simetria rotacional de 180 grados (justas para 1v1) y el
validador comprueba que un cuerpo de 2x2 tiles llega de un spawn al otro.

![Foso del Nexo](../img/arena_foso_del_nexo.png)
![Ruinas Gemelas](../img/arena_ruinas_gemelas.png)
![En partida](../img/arena_en_partida.png)

## 4. Como crear una arena nueva

1. Copia `data/arenas/foso_del_nexo.tres` con otro nombre e `id`.
2. Edita `rows`. Todas las filas con el mismo ancho, borde de `#`,
   al menos una `A` y una `B`, pasos de 2 tiles minimo.
3. `python tools/arena/validate_layouts.py`
4. `godot --headless res://tests/ArenaMapSmokeTest.tscn`
5. Pon su id en `GameState.selected_arena_id` para probarla.

Para cambiar el arte, edita `tools/arena/generate_tileset.py` y vuelve a
ejecutarlo. Si se anade un tile, hay que declararlo tambien en
`art/arena/nexus_tileset.tres` y en las constantes de `ArenaMap.gd`.

## 5. Pendiente / ideas

- ~~Ordenar por Y personajes y pilares~~: hecho. `ArenaTest` y `Enemies`
  ordenan por Y y `SolidLayer` tambien; el suelo va en z -10, las areas y
  el apuntado en -5, proyectiles y destellos en 5, numeros en 10
  (constantes `ArenaMap.Z_*`).
- ~~Proyectiles contra obstaculos~~: hecho. Chocan con muros, pilares,
  cristales y braseros (`ArenaMap.find_projectile_block`), no con abismos.
  El auto-apuntado prefiere enemigos a la vista.
- ~~Bot que esquiva obstaculos~~: hecho. Si un obstaculo tapa al rival,
  lo rodea con `ArenaMap.find_path` (AStarGrid2D); si el siguiente paso
  choca, cambia de lado; no dispara contra un pilar.
- Selector de arena en el lobby.
- Probar en Android el coste de las luces; si cuesta, bajar `max_lights`.
