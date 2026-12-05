# Plan de Desarrollo - Nexus Arena

Fuente: `C:\Users\Adrian Fernandez\Downloads\GDD_Project (1).pdf`
Estado actual: ver `docs/PROGRESO.md`.

## 1. Objetivo del Proyecto

> Decision 2026-12-05: movil primero, en horizontal. Control: joystick
> virtual a la izquierda para moverse y barra de botones de habilidad
> abajo a la derecha (toque = auto, arrastrar = apuntar). PC queda como
> plataforma de pruebas con WASD + Q/E/R. Ver `docs/features/002-controles-moviles-y-bot.md`.

Crear un juego 2D lobby-based de arena PvP y PvE instanciado para PC y movil, con control tap/click, clases profundas, gear PvP/PvE separado y estetica pixel art premium.

El objetivo de produccion recomendado no debe ser construir todo el GDD desde el inicio. Primero se debe validar el nucleo:

- Combate 2D tap/click divertido.
- Una clase jugable con habilidades reales.
- Una arena 1v1 local o contra bot.
- Una estructura de datos escalable para clases, habilidades, talentos y gear.
- UI simple de lobby para entrar a una partida.

## 2. Alcance Recomendado del MVP

El MVP debe probar que Nexus Arena funciona como juego antes de invertir en sistemas grandes.

### MVP jugable

- Una arena PvP 1v1.
- Dos personajes usando la misma clase o dos clases simples.
- Movimiento tap/click.
- 3 habilidades activas base.
- Vida, energia/cooldowns, dano, curacion o escudo simple.
- Victoria/derrota.
- Menu principal basico.
- Selector de personaje/clase.
- Build exportable desde datos, aunque todavia sea sencilla.
- Arte placeholder con sprites simples.

### Fuera del MVP

- Matchmaking online.
- Ranked.
- 5v5.
- Gremios.
- Raids.
- Tienda.
- Pase de temporada.
- Invasiones PvPvE.
- Sistema completo de talentos de las 5 clases.

Estos sistemas quedan para fases posteriores porque dependen de que el combate base ya sea solido.

## 3. Pilares de Desarrollo

1. Combate primero: cada decision debe mejorar claridad, respuesta y profundidad del combate.
2. Datos separados de logica: clases, habilidades, talentos y gear deben vivir en Resources `.tres` o archivos de datos para facilitar balance.
3. PvP balanceado: el gear PvP debe tener caps y reglas separadas desde arquitectura, no como arreglo posterior.
4. Produccion modular: cada sistema debe poder probarse en escenas aisladas.
5. IA como apoyo tecnico: usar IA para generar planes, scripts y refactors pequenos, pero siempre con revision humana y commits limpios.

## 4. Arquitectura Inicial en Godot

Estructura sugerida:

```text
res://
  scenes/
	main/
	  Main.tscn
	lobby/
	  Lobby.tscn
	arena/
	  ArenaTest.tscn
	  ArenaController.tscn
	characters/
	  CharacterBody.tscn
	ui/
	  MainMenu.tscn
	  HUD.tscn
  scripts/
	core/
	  GameState.gd
	  MatchState.gd
	  InputRouter.gd
	combat/
	  Combatant.gd
	  HealthComponent.gd
	  AbilityRunner.gd
	  CooldownComponent.gd
	  StatusEffectComponent.gd
	movement/
	  TapMovementController.gd
	data/
	  ClassData.gd
	  AbilityData.gd
	  TalentData.gd
	  GearData.gd
	ai/
	  SimpleBotController.gd
  data/
	classes/
	abilities/
	talents/
	gear/
  art/
	characters/
	vfx/
	ui/
  tests/
```

## 5. Fases de Produccion

### Fase 0 - Preparacion del Proyecto

Duracion estimada: 2-4 dias.

Entregables:

- Configurar proyecto Godot 4 estandar con GDScript.
- Crear repositorio Git y primer commit limpio.
- Definir resolucion base, escalado movil/PC y controles.
- Crear carpetas del proyecto.
- Crear escena principal y autoloads necesarios.
- Crear documento de convenciones de codigo y nombres.

Criterio de terminado:

- El proyecto abre sin errores.
- Existe una escena principal ejecutable.
- Hay un flujo basico `Main -> Lobby -> ArenaTest`.

### Fase 1 - Prototipo de Combate

Duracion estimada: 1-2 semanas.

Entregables:

- Movimiento tap/click.
- Personaje con vida, colisiones y orientacion.
- Sistema basico de habilidades.
- Cooldowns.
- Proyectil o ataque de area simple.
- HUD con vida y habilidades.
- Bot basico para pruebas.
- Condicion de victoria.

Clase inicial recomendada:

- Shadow Mage o Ironveil.

Recomendacion:

- Shadow Mage valida rango, areas, debuffs y lectura visual.
- Ironveil valida melee, tanqueo, control de posicion y colisiones.

Criterio de terminado:

- Un jugador puede entrar a una arena, moverse, usar 3 habilidades y ganar/perder contra un bot.

### Fase 2 - Sistema de Datos y Clases

Duracion estimada: 1-2 semanas.

Entregables:

- `ClassData` como Resource.
- `AbilityData` como Resource.
- `TalentData` como Resource.
- `GearData` separado para PvP y PvE.
- Carga dinamica de habilidades desde datos.
- Primera clase completa nivel 1-10.
- Tabla de escalado sin aumento directo de stats por nivel.

Criterio de terminado:

- Se puede cambiar una habilidad o cooldown editando datos, no reescribiendo logica.
- La progresion desbloquea habilidades segun nivel.

### Fase 3 - Lobby y Flujo de Juego

Duracion estimada: 1 semana.

Entregables:

- Menu principal funcional.
- Pantalla Mi Personaje.
- Selector de modo PvP.
- Entrada a arena 1v1.
- Retorno al lobby al terminar partida.
- Persistencia local temporal del roster.

Criterio de terminado:

- El flujo completo funciona: abrir juego, elegir personaje, entrar a arena, jugar, terminar, volver al lobby.

### Fase 4 - Vertical Slice PvP 1v1 / 2v2

Duracion estimada: 3-5 semanas.

Entregables:

- 2 clases jugables.
- 1 arena pulida.
- Habilidades con VFX placeholder claros.
- Talentos nivel 1 basicos.
- Gear PvP basico con caps.
- Bot mejorado o segundo jugador local.
- Feedback visual y sonoro minimo.
- Pantalla de resultados.

Criterio de terminado:

- La partida ya se siente como Nexus Arena, aunque use arte temporal.
- El combate permite decisiones: posicionamiento, cooldowns, burst, defensa y castigo.

### Fase 5 - PvE Instanciado Basico

Duracion estimada: 2-4 semanas.

Entregables:

- Dungeon corto solo.
- 2-3 tipos de enemigos.
- Oleadas o sala final.
- Recompensa PvE separada del PvP.
- Gear PvE inicial.

Criterio de terminado:

- El jugador puede entrar a una instancia PvE, derrotar enemigos, recibir recompensa y volver al lobby.

### Fase 6 - Online y Matchmaking Inicial

Duracion estimada: 4-8 semanas segun experiencia del equipo.

Entregables:

- Definir solucion de networking.
- Sincronizacion autoritativa o semiautoritativa de combate.
- Salas privadas primero.
- 1v1 online antes de matchmaking.
- Herramientas de debug de latencia.
- Replays/logs simples para bugs.

Criterio de terminado:

- Dos jugadores pueden jugar 1v1 online de forma estable en una sala privada.

### Fase 7 - Produccion Alpha

Duracion estimada: 2-4 meses.

Entregables:

- 5 clases base jugables.
- Talentos principales de cada clase.
- PvP 1v1, 2v2 y 3v3.
- PvE solo y grupal basico.
- Primer sistema de progresion nivel 1-20.
- Arte final para al menos 2 clases.
- UI final de lobby basico.
- Balance pass inicial.

Criterio de terminado:

- Build Alpha cerrada jugable por testers externos.

### Fase 8 - Beta y Live Ops Inicial

Duracion estimada: 3-6 meses.

Entregables:

- Ranked.
- Temporadas.
- Eventos rotativos.
- Gremios basicos.
- Horda.
- Monetizacion cosmetica.
- Pase de temporada.
- Analiticas.
- Herramientas internas de balance.

Criterio de terminado:

- Beta publica limitada con retencion, telemetria y ciclo de balance.

## 6. Orden Recomendado de Sistemas

1. Proyecto base y control de versiones.
2. Movimiento tap/click.
3. Combatant + vida + muerte.
4. Habilidades activas.
5. Cooldowns y UI HUD.
6. Arena 1v1 local.
7. Bot basico.
8. Datos de clase/habilidad.
9. Lobby minimo.
10. Selector de personaje.
11. Progresion nivel 1-10.
12. Talentos simples.
13. Gear PvP/PvE separado.
14. PvE dungeon basico.
15. Networking privado.
16. Matchmaking.
17. Ranked y temporadas.
18. Gremios, raids, eventos e invasiones.

## 7. Roles para Equipo de 2 Personas + IA

### Programador principal

- Arquitectura Godot.
- Integracion de sistemas.
- Networking.
- Herramientas internas.
- Revision de codigo generado por IA.

### Artista / disenador

- Pixel art.
- Animaciones.
- UI en Figma.
- VFX.
- Balance de clases junto al programador.

### IA

- Generar planes de implementacion por feature.
- Crear scripts iniciales.
- Refactorizar sistemas pequenos.
- Escribir datos `.tres` o plantillas.
- Generar documentacion tecnica.
- Proponer casos de prueba.

## 8. Workflow Diario Recomendado

1. Elegir una feature pequena.
2. Escribir especificacion de menos de 20 lineas.
3. Pedir plan tecnico antes de implementar.
4. Revisar el plan manualmente.
5. Implementar en ciclos cortos.
6. Probar dentro de Godot.
7. Corregir bugs.
8. Hacer commit cuando la feature funcione.

Ejemplo de feature diaria:

```text
Feature: habilidad Fire Bolt.
Objetivo: el Shadow Mage lanza un proyectil hacia el objetivo clicado.
Debe: consumir cooldown, aplicar dano, mostrar VFX placeholder y no atravesar paredes.
No debe: depender de networking todavia.
Prueba: arena local con bot inmovil.
```

## 9. Riesgos Principales

### Scope creep

El GDD incluye PvP, PvE, raids, gremios, eventos, tienda e invasiones. Para un equipo pequeno, intentar construir todo a la vez puede matar el proyecto. La defensa es una vertical slice pequena y muy pulida.

### Networking temprano

El online es caro y cambia la arquitectura. Conviene prototipar combate local primero, pero no escribirlo de una forma imposible de sincronizar luego.

### Balance de clases

Cinco clases con tres ramas cada una pueden explotar en complejidad. Primero crear una clase profunda y otra clase contraste.

### Arte premium

Sprites frame-by-frame de 64x80 con VFX HD requieren mucho tiempo. Usar placeholders hasta que el combate este validado.

### Movil + PC

Disenar desde el inicio para ambas entradas: mouse y touch. La UI debe probarse temprano en resoluciones moviles.

## 10. Primer Sprint Recomendado

Duracion: 1 semana.

Objetivo:

Tener una arena de prueba ejecutable con movimiento tap/click y un personaje con vida.

Tareas:

- Crear estructura de carpetas.
- Crear `Main.tscn`.
- Crear `Lobby.tscn`.
- Crear `ArenaTest.tscn`.
- Crear `CharacterBody.tscn`.
- Crear `TapMovementController.gd`.
- Crear `Combatant.gd`.
- Crear `HealthComponent.gd`.
- Crear HUD simple.
- Crear bot inmovil.
- Crear condicion de victoria.

Resultado esperado:

- El jugador abre el proyecto, entra a una arena, mueve el personaje y puede derrotar un objetivo.

## 11. Definicion de Vertical Slice

Una vertical slice convincente de Nexus Arena debe incluir:

- Lobby simple.
- Arena 1v1.
- 2 clases jugables.
- 3 habilidades por clase.
- 1 talento por clase.
- HUD claro.
- Arte temporal legible.
- Musica/sonido minimo.
- Fin de partida.
- Build exportable para PC.

Esta version es la mejor candidata para mostrar a testers, amigos o posibles colaboradores.

## 12. Siguiente Paso Concreto

El siguiente paso recomendado es construir la base tecnica del Sprint 1:

1. Ordenar la estructura de carpetas.
2. Crear escena principal.
3. Crear arena de prueba.
4. Implementar movimiento tap/click.
5. Implementar vida y dano.

Despues de eso, se puede empezar a convertir el GDD en tareas tecnicas pequenas y commits verificables.
