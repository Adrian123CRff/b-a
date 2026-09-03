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

## Fase 1 - Prototipo de Combate  [EN CURSO]

- [x] Movimiento tap/click con marca visual de destino.
- [x] Personaje con vida, colisiones y orientacion.
- [x] Muros de arena que contienen al personaje.
- [x] Condicion de victoria/derrota y retorno al lobby con resultado.
- [x] Prueba de humo headless del nucleo de combate.
- [ ] Sistema basico de habilidades.
- [ ] Cooldowns.
- [ ] Proyectil o ataque de area simple.
- [ ] HUD con vida y habilidades.
- [ ] Bot basico.

Criterio pendiente: un jugador entra a la arena, se mueve, usa 3
habilidades y gana o pierde contra un bot.

Deuda tecnica conocida:

- `ArenaController` aplica dano con F1 como andamio temporal. Se elimina
  al implementar la primera habilidad real.

## Fases 2 a 8

Sin comenzar. Ver el plan de desarrollo.
