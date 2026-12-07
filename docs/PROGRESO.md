# Progreso - Nexus Arena

Seguimiento del plan en `PLAN_DESARROLLO_NEXUS_ARENA.md`.
Una fase solo se marca completa cuando cumple su criterio de terminado.

## GDD oficial v1.1 (2026-12-07)

- [x] GDD en `docs/GDD_Nexus_Arena_v1.1.pdf` y en texto `docs/GDD.md`.
- [x] Diferencias con el proyecto en `docs/ALINEACION_GDD.md`.
- [x] Las 5 clases base jugables (feature 007: Dawnkeeper, Shadowblade, Veilbinder nuevas).
- [x] Formato de arte 64x80 del GDD soportado en todo el juego.
- [x] Sprites de PixelLab de las 5 clases base (idle, run, attack, hurt, death).
- [ ] Animaciones de lanzamiento propias por habilidad (hoy usan attack + VFX).
- [x] Roster = solo las 5 clases base; arena-mazmorra "Cripta del Juramento" a escala de los heroes (feature 008).
- [ ] Nivel maximo 20, Ultimate, talentos en 3 ramas, encantamientos.

## Fase 0 - Preparacion del Proyecto  [COMPLETA]

- [x] Proyecto Godot 4.7 con GDScript.
- [x] Repositorio Git con historial limpio.
- [x] Resolucion base 1280x720, escalado `canvas_items` / `expand`.
- [x] Input Map para mouse y touch (`move_command`, `ability_1..3`).
- [x] Estructura de carpetas de la seccion 4 del plan.
- [x] Escena principal y autoloads (`GameState`, `SceneRouter`).
- [x] Documento de convenciones (`CONVENCIONES.md`).

Criterio cumplido: el proyecto abre sin errores y el flujo
`Main -> Lobby -> ArenaTest -> Lobby` funciona.

## Fase 1 - Prototipo de Combate  [PENDIENTE DE PRUEBA MANUAL]

- [x] Movimiento con joystick virtual (movil) y WASD (PC).
- [x] Personaje con vida, colisiones y orientacion.
- [x] Muros de arena que contienen al personaje.
- [x] Condicion de victoria/derrota y retorno al lobby con resultado.
- [x] Prueba de humo headless del nucleo de combate.
- [x] Sistema basico de habilidades (feature 001).
- [x] Cooldowns.
- [x] Proyectil y ataque de area con telegrafo.
- [x] HUD con vida y barra de habilidades tactil (feature 002).
- [x] Bot basico (feature 002).

Criterio: un jugador entra a la arena, se mueve, usa 3 habilidades y
gana o pierde contra un bot. Esta implementado; falta confirmarlo
jugando en el editor y en un movil Android.

Deuda tecnica conocida:

- Los proyectiles son dirigidos: solo fallan si un obstaculo se cruza.
  Para un arena shooter conviene pasar a disparos que puedan esquivarse.
- El dano por tiempo de la Marca tambien se amplifica con su propio
  multiplicador (4 -> 5 por tick). Decidir si es intencionado.
- ~~No hay camara~~: resuelto en la feature 003 (camara, arenas, ambiente).

## Arenas y escenarios (feature 003)

- [x] Tileset original del Nexo (suelo, muros, pilares, cristales, braseros, abismo, runas).
- [x] Dos arenas definidas como datos: Foso del Nexo y Ruinas Gemelas.
- [x] Colisiones desde el tileset, puntos de aparicion por equipo.
- [x] Camara que sigue al jugador, limitada al mapa, con temblor.
- [x] Iluminacion de ambiente, runas animadas y particulas.
- [x] Prueba de humo `tests/ArenaMapSmokeTest.tscn` y validador de mapas.
- [x] Proyectiles que chocan con obstaculos, bot con camino A* y orden en Y.

## Interfaz y audio  [IMPLEMENTADO, FALTA PROBAR EN MOVIL]

- [x] Menu principal, selector de personaje y modo, pausa, opciones.
- [x] HUD pulido: vida con rastro de dano, marcador/oleadas, cronometro,
      cuenta atras, avisos, resultados con estadisticas, XP y botin.
- [x] Tema visual tactil global y transiciones entre pantallas.
- [x] Buses de audio, SoundManager, efectos y musica originales.

Ver `docs/features/005-interfaz-y-audio.md`.

## Experiencia movil de primera vez (feature 006)  [IMPLEMENTADA, FALTA PROBAR EN MOVIL]

- [x] Pantalla de carga rotativa (7 variantes en `data/ui/loading/`).
- [x] Cuenta del jugador (`PlayerProfile`): nombre, personaje principal,
      trofeos, nivel de cuenta, monedas, gemas, recompensa diaria y camino
      de trofeos.
- [x] Creacion de perfil la primera vez.
- [x] Tutorial jugable de 5 pasos, con mano guia; se puede saltar y repetir.
- [x] Pantalla de inicio estilo brawler con personaje destacado.
- [x] Ajustes en pestanas: audio, graficos, controles tactiles, juego/idioma, cuenta.
- [x] Ingles para menus, tutorial y ajustes (`data/i18n/en.json`).
- [x] Prueba de humo `tests/FirstRunSmokeTest.tscn` y capturas `tests/ScreenshotTour.tscn`.
- [ ] Tienda, eventos y pase (los botones existen y dicen "Proximamente").
- [ ] Traducir el resto de pantallas (Mi Personaje, selector, nombres de habilidades).

## Fase 2 - Sistema de Datos y Clases  [IMPLEMENTADA, PENDIENTE DE PRUEBA]

- [x] `ClassData`, `AbilityData`, `TalentData`, `GearData` como Resource.
- [x] Gear PvP y PvE separados; topes PvP en `data/rules/pvp_rules.tres`.
- [x] `LoadoutBuilder`: aplica nivel, talentos y gear sin tocar los `.tres`.
- [x] Progresion 1-10 en `data/progression/progression.tres`. Subir de nivel
      no da estadisticas: desbloquea la 4a habilidad (nv. 3) y filas de
      talentos (nv. 2, 5 y 8).

## Fase 3 - Lobby y Flujo de Juego  [IMPLEMENTADA, PENDIENTE DE PRUEBA]

- [x] Lobby con selector de clase, progreso y modos.
- [x] Pantalla Mi Personaje: talentos, equipo PvP/PvE y estadisticas.
- [x] Persistencia local en `user://nexus_arena_save.json`.
- [x] Pantalla de resultados y vuelta al lobby.

## Fase 4 - Vertical Slice PvP 1v1  [PARCIAL]

- [x] 2 clases: Shadow Mage (distancia) e Ironveil (cuerpo a cuerpo, carga).
- [x] Talentos (3 filas x 2 opciones por clase) y gear PvP con topes.
- [x] Bot que usa cualquier clase con parametros de IA por clase.
- [x] Sonido original (efectos y musica). VFX siguen siendo placeholders.
- [ ] 2v2.

## Fase 5 - PvE Instanciado Basico  [IMPLEMENTADA, PENDIENTE DE PRUEBA]

- [x] Mazmorra "Cripta Olvidada": 3 oleadas.
- [x] 3 enemigos: Necrofago (melee), Hechicero Maldito (distancia), Bruto (jefe).
- [x] Recompensa PvE separada: experiencia y gear PvE nuevo.

## Fases 6 a 8

Sin comenzar (online, alpha, live ops). Ver el plan de desarrollo.

## Arte y animaciones (feature 004)  [HEROES Y ENEMIGOS HECHOS]

- [x] Sprites originales del Shadow Mage: idle, run, attack, cast_nova,
      cast_mark, hurt, death.
- [x] VFX de las 3 habilidades y sello de la Marca.
- [x] Vitrina `tests/CharacterShowcase.tscn` para revisar animaciones.
- [x] Ironveil: 9 animaciones y VFX (golpe, carga, quiebratierra, bastion).
- [x] Velo de Sombras del Shadow Mage.
- [x] Enemigos PvE: Necrofago, Bruto, Hechicero Maldito.
- [x] Sistema raza + clase (`docs/RAZAS_Y_CLASES.md`): Picaro y Cazador en
      Humano y No-muerto, jugables, con sprites, animaciones y VFX.
- [x] Selector de personaje con el sprite animado de cada clase.
- [x] Razas Elfo y Orco: Picaro y Cazador de cada una (8 clases con raza).
- [ ] Talentos de las clases con raza.
