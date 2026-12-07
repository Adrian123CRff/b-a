# Nexus Arena - Game Design Document v1.1 (oficial)

Version en texto del documento oficial `docs/GDD_Nexus_Arena_v1.1.pdf`
(Tech Stack & AI Workflow integrado). **El PDF manda**: si este resumen y
el PDF no coinciden, corrige este archivo. Lo que el proyecto hace hoy
distinto al GDD esta en `docs/ALINEACION_GDD.md`.

| Genero | Plataforma | Modelo | Estado | Equipo |
| --- | --- | --- | --- | --- |
| PvP Arena + PvE | PC / Movil (iOS y Android) | Free to Play | Pre-produccion | 2 personas + IA (Claude) |

Un juego de arena PvP 2D con mecanicas tap, sistema de clases profundo,
pixel art moderno y contenido PvE instanciado para equipos pequenos.

## 1. Vision general

### 1.1 Concepto
Combate PvP 2D por instancias, control tap/click, sistema de clases
profundo y PvE instanciado en solitario y grupal. **No es un MMORPG**: sin
mundo abierto persistente, sin economia masiva entre jugadores, sin
servidores de miles de jugadores. Todo se accede desde un menu principal
(lobby-based).

### 1.2 Inspiraciones
- **Warspear Online**: tap/click 2D, PvP de facciones, vista top-down, clases.
- **Hades**: pixel art moderno con iluminacion dinamica, escala de
  personajes, VFX sobre sprites.
- **Battlerite / Albion Online**: lobby-based, sin mundo abierto; Hellgates
  2v2, gear PvP/PvE separado, gremios.
- **Guild Wars 2**: PvP donde el gear no importa; builds y especializacion.
- **Dark Souls**: invasion PvPvE (invadir la mazmorra de otros en tiempo real).

### 1.3 Publico objetivo
Jugadores de MMORPG moviles (Warspear, Lineage), de arena competitiva
(WoW Arena, Battlerite), de PC/indie que valoran el pixel art, y grupos
de 2-5 amigos.

### 1.4 Propuesta unica (USP)
- 2D tap con profundidad (builds, talentos, encantamientos).
- PvP + PvE sin conflicto: gear separado.
- **Pixel art premium: frame-by-frame a 64x80 px con iluminacion dinamica y VFX HD.**
- Invasion PvPvE.
- Lobby-based liviano: partidas instanciadas rapidas y estables.

## 2. Estructura (lobby-based)

### 2.1 Menu principal
- **Mi Personaje**: roster, builds, equipo.
- **PvP**: 1v1, 2v2, 3v3, 5v5 (ranked y casual, historial).
- **PvE**: solo, grupal, horda (mazmorra, dificultad, busqueda de grupo).
- **Gremio**: raids, gestion, ranking.
- **Eventos**: temporales y estacionales.
- **Tienda / Progresion**: cosmeticos, pase, logros.

### 2.2 Hub social
Antes del menu: taberna/campamento con avatares de otros jugadores en
tiempo real, chat y exhibicion del personaje. Sin gameplay.

## 3. Personajes y progresion

### 3.1 Roster
Roster unificado; cada heroe de clase sube de nivel por separado. La
experiencia va a la clase jugada.

### 3.2 Niveles (maximo 20)
El nivel NO sube stats: solo desbloquea contenido.

| Nivel | Desbloqueo |
| --- | --- |
| 1 | 3 habilidades activas base |
| 3 | Rama de talentos nivel 1 |
| 5 | 4.a habilidad activa |
| 8 | Rama de talentos nivel 2 |
| 10 | Habilidad Ultimate |
| 13 | Rama de talentos nivel 3 |
| 15 | Slot de encantamiento extra |
| 18 | Rama de talentos nivel 4 (especializacion final) |
| 20 | Nivel maximo |

### 3.3 Talentos
Cada clase tiene 3 ramas de especializacion; puntos libres entre ellas.
Ejemplo Shadow Mage: **Asesino** (rafaga en 2-3 s, fragil, 2v2),
**Duelista** (dano sostenido + sangrado, 3v3), **Sombra** (movilidad,
invisibilidad, trampas, 5v5).

### 3.4 Gear
- **PvP**: solo en arenas; stats balanceados con topes por temporada.
- **PvE**: solo en mazmorras, raids y horda; sin topes.

## 4. Clases base

| Clase | Rol | Dificultad | Formato ideal |
| --- | --- | --- | --- |
| **Ironveil** | Absorbe dano, protege aliados, control de posicion | 1 | 2v2, 3v3 |
| **Dawnkeeper** | Curacion, soporte, control suave, escudos | 2 | 3v3, 5v5 |
| **Shadowblade** | Burst corto alcance, asesino, alta movilidad | 3 | 2v2, 3v3 |
| **Shadow Mage** | Dano a distancia, control de area, debuffs | 2 | 3v3, 5v5 |
| **Veilbinder** | Buffs, debuffs, rol hibrido, disrupcion | 3 | 5v5, raids |

## 5. Modos PvP

| Formato | Duracion | Composicion |
| --- | --- | --- |
| 1v1 | 3-5 min | Libre (duelo de habilidad) |
| 2v2 | 5-8 min | Libre (burst y peeling) |
| 3v3 | 8-12 min | 1 tanque + 1 heal + 1 DPS (formato principal) |
| 5v5 | 12-18 min | 2 tanques + 1 heal + 2 DPS |

## 6. Stack tecnologico
- **Godot 4, GDScript** (no .NET): todo el proyecto es texto (.gd, .tscn,
  .tres) y la IA puede leerlo y editarlo; sin AOT en movil.
- **IA**: Claude Code (herramienta principal), Godot MCP (editar el arbol
  de nodos en vivo), plantilla Claude Code Game Studios.
- **Complementarias**: Git/GitHub (commit limpio por feature), **Aseprite**
  (sprites frame-by-frame a 64x80), **Figma** (UI/UX).

## 7. Workflow diario ("anti vibe coding")
`Especificacion (<20 lineas) -> Plan (200-500 lineas) -> Revision humana -> Implementacion IA`

1. Manana: especificar la feature del dia (sacada de este GDD); Claude
   propone el plan con archivos y casos borde; el programador lo aprueba.
2. Durante el dia: Claude implementa; pruebas continuas en Godot; commit
   obligatorio por cada submodulo que funcione al 100%.
3. Arte: el animador exporta spritesheets; Claude programa las maquinas
   de estado de animacion segun los estados del gameplay.
