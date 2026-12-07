# Alineacion del proyecto con el GDD v1.1

Que cumple ya el proyecto, que hace distinto y por que. Actualizar al
cerrar cada feature. GDD: `docs/GDD.md` (texto) y
`docs/GDD_Nexus_Arena_v1.1.pdf` (oficial).

## Cumple

| GDD | Proyecto |
| --- | --- |
| 5 clases base (sec. 4) | Ironveil, Dawnkeeper, Shadowblade, Shadow Mage y Veilbinder jugables (feature 007). |
| Pixel art 64x80, luz dinamica, VFX sobre sprites (1.4) | Formato 64x80 soportado en todo el juego; Dawnkeeper, Shadowblade y Veilbinder ya en 64x80 con luz de borde y VFX. Sprites de PixelLab en camino para las 5 base. |
| Lobby-based, sin mundo abierto (2) | Lobby -> seleccion -> partida instanciada (features 003, 005, 006). |
| Gear PvP y PvE separados (3.4) | GearData con modo PvP/PvE y topes PvP (`data/rules/pvp_rules.tres`). |
| Nivel solo desbloquea, no sube stats (3.2) | Las clases no ganan stats por nivel; solo talentos y la 4.a habilidad. |
| PvE solo (2.1) | Mazmorra Cripta Olvidada en oleadas. |
| Godot 4 + GDScript, todo en texto (6.1) | Si. Datos en .tres, sin C#. |
| Commit por feature, spec -> plan -> revision (7) | docs/features/NNN-*.md por feature. |

## Diferente hoy (decisiones tomadas o pendientes)

| Tema | GDD | Proyecto | Estado |
| --- | --- | --- | --- |
| Control | Tap/click para moverse y elegir objetivo | Joystick a la izquierda + botones de habilidad con auto-apuntado (estilo brawler movil) | Decidido por el usuario (2026-12-05/07). Revisar si el GDD se actualiza. |
| Nivel maximo | 20 | 10 (`data/progression/progression.tres`) | Pendiente: ampliar a 20 cuando existan ultimate y ramas 3-4. |
| 4.a habilidad | Nivel 5 | Nivel 3 (`unlock_level = 3`) | Pendiente de decidir; es un numero en cada .tres. |
| Ultimate | Nivel 10 | No existe | Pendiente. |
| Talentos | 3 ramas por clase, puntos libres, 4 niveles | 3 niveles (tiers) con 2 opciones cada uno | Pendiente: rediseñar como ramas (ej. Asesino/Duelista/Sombra del Shadow Mage). |
| Encantamientos | Slot extra a nivel 15 | No existe | Pendiente. |
| Formatos PvP | 1v1, 2v2, 3v3, 5v5 | Solo 1v1 contra bot | Pendiente (requiere aliados y online). |
| Aliados | Ironveil protege, Dawnkeeper cura aliados, Veilbinder buffa aliados | No hay aliados en partida: sus efectos van al propio heroe | Cuando haya 2v2+, los buffs/curas se extienden a aliados (ver feature 007). |
| Hub social, gremios, eventos, tienda, invasion PvPvE | Si | No | Fuera del MVP. |
| Razas | No aparecen | Picaro y Cazador con 4 razas (Humano, No-muerto, Elfo, Orco) | Extra del proyecto: se mantienen como clases adicionales; las 5 base del GDD no tienen raza. Confirmar con el usuario. |
| Arte por Aseprite | Animador humano en Aseprite | Generadores Python (provisional) + PixelLab (MCP) | `tools/art/import_pixellab.py` mete cualquier tira PNG en el formato del juego. |
