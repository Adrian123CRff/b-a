# Plan de Desarrollo - Nexus Arena

Fuente: `docs/GDD_Nexus_Arena_v1.1.pdf` (oficial; texto en `docs/GDD.md`, diferencias en `docs/ALINEACION_GDD.md`).
Estado actual: ver `docs/PROGRESO.md`.

## 1. Objetivo del Proyecto

> Vision vigente (confirmada 2026-12-07): **brawler de arena para MOVIL**,
> en horizontal, de partidas cortas, en la linea de los brawlers moviles
> del mercado pero con identidad propia: razas + clases (cada combinacion
> tiene su kit, ver `docs/RAZAS_Y_CLASES.md`), PvP y PvE instanciado y
> estetica pixel art oscura del Nexo. PC queda como plataforma de pruebas
> (WASD + Q/E/R). El GDD original describia un MMO de tocar para moverse y
> seleccionar objetivo; esa parte queda descartada.

Crear un juego 2D movil de arena PvP y PvE con:

- **Control de brawler**: joystick virtual a la izquierda, botones de
  habilidad a la derecha (toque = auto-apuntado, arrastrar = apuntar).
- **Partidas rapidas** (1-3 minutos) que se encadenan desde una pantalla
  de inicio con un boton JUGAR grande.
- **Cuenta y meta-progresion**: perfil con nombre y personaje principal,
  trofeos, nivel de cuenta, monedas/gemas, recompensa diaria, camino de
  trofeos; progreso por personaje (niveles, talentos, gear).
- **Experiencia de primera vez completa**: pantalla de carga, creacion de
  perfil, tutorial jugable y ajustes de movil (graficos, controles
  tactiles, audio, idioma).

El objetivo de produccion no es construir todo a la vez. Primero se valida
el nucleo: combate tactil divertido, una arena 1v1 contra bot y el bucle
inicio -> partida -> recompensa -> inicio.

## 2. Alcance Recomendado del MVP

### Experiencia movil (flujo de pantallas)

Lo que un jugador ve en orden. Ver `docs/features/006-experiencia-movil-primera-vez.md`.

1. Pantalla de carga con arte (rota entre variantes: arena + dos luchadores).
2. Primera vez: crear perfil (nombre) y elegir personaje principal.
3. Tutorial jugable guiado (se puede saltar y repetir desde Ajustes).
4. Pantalla de inicio: perfil, trofeos, monedas/gemas, personaje destacado,
   Mi Personaje, Equipo, selector de modo y JUGAR.
5. Carga -> partida -> resultados (XP, trofeos, monedas, botin) -> inicio.
6. Ajustes accesibles desde inicio y pausa.

### MVP jugable

- Una arena PvP 1v1 contra bot.
- Varias clases/razas con 3-4 habilidades.
- Joystick + botones con auto-apuntado.
- Vida, cooldowns, dano, curacion o escudo simple.
- Victoria/derrota con recompensas.
- Flujo movil completo (lista de arriba).
- Build Android exportable.
- Arte pixel art original (placeholder aceptable mientras se valida).

### Fuera del MVP

- Matchmaking online.
- Ranked.
- 5v5.
- Gremios.
- Raids.
- Tienda real (monedas/gemas ya existen pero no se gastan).
- Pase de temporada y eventos (la pantalla de inicio ya tiene su sitio).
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

- Movimiento con joystick virtual (WASD en PC).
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
- Experiencia movil de primera vez: pantalla de carga, creacion de perfil
  con personaje principal, tutorial jugable, ajustes completos y pantalla
  de inicio estilo brawler (feature 006).

Criterio de terminado:

- El flujo completo funciona: abrir juego, crear perfil, tutorial, inicio,
  JUGAR, partida, resultados con trofeos y monedas, volver al inicio.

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
2. Movimiento con joystick virtual (WASD en PC).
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

### Movil primero

Todo se disena para pulgares en horizontal: botones de 64 px o mas, nada
interactivo donde se apoyan las manos salvo los controles de juego, zona
segura del notch, partidas cortas y que una llamada pause la partida. PC
sirve para probar rapido. La UI debe probarse pronto en un movil real.

## 10. Primer Sprint Recomendado

Duracion: 1 semana.

Objetivo:

Tener una arena de prueba ejecutable con movimiento con joystick y un personaje con vida.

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
- Flujo movil completo: carga, perfil, tutorial, inicio, ajustes.
- Build exportable para Android (y PC para pruebas).

Esta version es la mejor candidata para mostrar a testers, amigos o posibles colaboradores.

## 12. Siguiente Paso Concreto

El siguiente paso recomendado es construir la base tecnica del Sprint 1:

1. Ordenar la estructura de carpetas.
2. Crear escena principal.
3. Crear arena de prueba.
4. Implementar movimiento con joystick.
5. Implementar vida y dano.

Despues de eso, se puede empezar a convertir el GDD en tareas tecnicas pequenas y commits verificables.
