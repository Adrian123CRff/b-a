# Feature 008 - Roster del GDD y arena-mazmorra a escala

Estado: IMPLEMENTADA. Pruebas de humo en verde en Godot 4.7.1 (combate
98/98, arena 76/76, flujos de UI) y capturas en partida.
Rama: `claude/project-thread-bbqno8`.

## 1. Especificacion

```
Feature: dejar solo las 5 clases base del GDD y una primera zona de pelea
  con ambiente de mazmorra a la escala de los personajes nuevos.
Debe: el heroe (~60 px de arte, x2) no debe verse mas grande que el
  escenario; misma densidad de pixel en personajes y mapa.
No debe: cambiar balance de combate ni el formato de mapas (texto).
Prueba: tests/ArenaMapSmokeTest.tscn, tools/arena/validate_layouts.py.
```

## 2. Roster

Jugables: Ironveil, Dawnkeeper, Shadowblade, Shadow Mage y Veilbinder.
Se quitaron Picaro y Cazador (Humano, No-muerto, Elfo y Orco): clases,
habilidades, efectos, sprites y VFX (`art/vfx/races/`). Siguen en el
historial de git si se quieren recuperar. Los enemigos de la mazmorra
(Necrofago, Bruto, Hechicero Maldito) se mantienen.

## 3. Escala

- Casillas de **64 px** (`ArenaMap.TILE_SIZE`): el arte del escenario se
  dibuja a 32 px y se amplia x2, igual que los personajes. Un heroe mide
  unas 2 casillas de alto y 1 de ancho.
- El tileset del Nexo se amplio x2 (mismas arenas, el doble de grandes
  respecto al heroe). Las luces y las motas se escalaron a juego.
- El validador ya no exige huecos de 2x2: un cuerpo cabe en 1 casilla.

## 4. Cripta del Juramento (arena por defecto)

`data/arenas/cripta_del_juramento.tres`, 30x20 casillas (1920x1280 px),
simetria de 180 grados. Columnas, faroles de almas (luz verde), braseros
(luz calida con parpadeo), un foso por flanco, bloques de muro con
fachada alta y el circulo de runas del juramento en el centro (luz roja).

Tileset `art/arena/dungeon_tileset.png/.tres` (`tools/arena/generate_dungeon_tileset.py`):
- Misma rejilla que el del Nexo y extras: columnas, faroles y braseros
  de **1x2 casillas** (se dibujan hacia arriba y se ordenan en Y por su
  base), parte alta de la fachada de muro, y suelos con huesos (`b`),
  sangre (`r`) y musgo (`m`).
- Cada arena elige su tileset con `ArenaLayout.tileset` (vacio = Nexo).

![Cripta del Juramento](../img/arena_cripta_del_juramento.png)

## 5. Pendiente / ideas

- Arte de escenario con PixelLab (tilesets top-down) cuando haya plan de
  pago: la prueba gratis no incluye herramientas de mapas.
- Antorchas de pared, cadenas y telaranas como decoracion sin colision.
- Selector de arena en el lobby (`ArenaMap.list_arena_ids()`).
