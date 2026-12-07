# Progreso - Nexus Arena

Seguimiento del plan en `PLAN_DESARROLLO_NEXUS_ARENA.md`.
Una fase solo se marca completa cuando cumple su criterio de terminado.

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

- Los proyectiles son dirigidos y no fallan. Para un arena shooter
  conviene pasar a disparos que puedan esquivarse.
- El dano por tiempo de la Marca tambien se amplifica con su propio
  multiplicador (4 -> 5 por tick). Decidir si es intencionado.
- No hay camara: la arena cabe en 1280x720.

## Interfaz y audio (adelanto de Fases 3 y 4)  [IMPLEMENTADO, FALTA MOVIL]

- [x] Menu principal, selector de personaje, pausa, opciones y resultados.
- [x] HUD pulido: vida con rastro de dano, marcador, cronometro, cuenta atras.
- [x] Tema visual tactil global.
- [x] Buses de audio, SoundManager, efectos y musica originales.
- [x] El jugador usa la clase elegida en el selector.

Ver `docs/features/003-interfaz-y-audio.md`.

## Fases 2 a 8

Sin comenzar. Ver el plan de desarrollo.
