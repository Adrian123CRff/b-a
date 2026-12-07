# Feature 006 - Experiencia movil: carga, perfil, tutorial, inicio y ajustes

Estado: IMPLEMENTADA. Probada sin pantalla con Godot 4.7.1
(`tests/FirstRunSmokeTest.tscn`, `tests/UiFlowSmokeTest.tscn`) y con
capturas (`tests/ScreenshotTour.tscn`); falta probarla en un movil Android.

## Por que

El plan original venia de un GDD tipo MMO (tocar para moverse) y no tenia
nada de lo que espera un jugador de movil al abrir un brawler: pantalla de
carga, crear su cuenta, un tutorial que se juega y ajustes de movil. Esta
feature monta ese flujo. Referencias de layout del usuario: inicio con
perfil arriba a la izquierda, monedas/gemas/ajustes arriba a la derecha,
personaje en pedestal al centro, JUGAR grande abajo a la derecha; carga
con logo, dos luchadores enfrentados y barra de progreso.

## Flujo

```
Main -> Carga -> (sin cuenta) Crear perfil -> Carga -> Tutorial -> Inicio
             \-> (con cuenta) Inicio
Inicio -> JUGAR -> Carga -> Arena -> Resultados -> Inicio
```

Rutas nuevas de `SceneRouter`: `loading`, `profile_create`. `lobby` es la
pantalla de inicio. `SceneRouter.goto(&"arena")` pasa sola por la carga;
`goto_loading(ruta, texto, precargas)` sirve para cualquier otra.

## Piezas

| Pieza | Archivo | Que hace |
| --- | --- | --- |
| Cuenta | `scripts/core/PlayerProfile.gd` (autoload) | Nombre, personaje principal, tutorial hecho, trofeos (+8/-4, min 0), nivel de cuenta (250 XP x nivel), monedas, gemas, recompensa diaria con racha (7 dias), camino de trofeos (10 hitos). Guarda en `user://profile.json`. |
| Carga | `scenes/ui/LoadingScreen.tscn` | Arena real de fondo, dos `FighterDisplay` sobre circulos runicos, logo, barra con %, consejo. Carga en hilo con `ResourceLoader.load_threaded_*`; minimo 1,6 s. |
| Variantes de carga | `data/ui/loading/*.tres` (`LoadingVignetteData`) | Arena, punto de camara, luchador izquierdo y derecho, colores de runa, frase. Anadir una = crear otro `.tres`. Al entrar a partida, la izquierda es tu personaje y el fondo tu arena. |
| Crear perfil | `scenes/ui/ProfileCreate.tscn` | Paso 1 nombre (3-16, boton al azar). Paso 2 personaje principal con todos los de `GameState.CLASS_PATHS`. Confirmar lanza el tutorial. |
| Tutorial | `scripts/tutorial/TutorialDirector.gd` | Modo `GameMode.TUTORIAL` de la arena. 5 pasos: moverse al circulo, atacar al muneco (3 golpes con el boton grande), apuntar arrastrando, usar 2 habilidades mas, ganar a un bot tranquilo. Mano que senala el control, no se puede morir, "Saltar tutorial" siempre visible, "Siguiente" si un paso se atasca 25 s. Recompensa 100 monedas + 5 gemas la primera vez. |
| Inicio | `scenes/lobby/Lobby.tscn` | Ver distribucion abajo. Todo por codigo en `Lobby.gd`. |
| Ajustes | `scenes/ui/OptionsPanel.tscn` | Pestanas Audio, Graficos, Controles, Juego. En partida se oculta la seccion de cuenta. |
| Idiomas | `scripts/core/Localization.gd`, `data/i18n/en.json` | El texto fuente es espanol; cada idioma es un JSON "espanol": "traduccion". Lo que falte se ve en espanol. |
| Piezas visuales | `FighterDisplay`, `RuinsBackdrop`, `HomeIcon`, `UiKit.chunky_button/logo/portrait` | Personaje en exhibicion (tocalo para que ataque), fondo de ruinas con braseros violetas, iconos vectoriales (sin emojis), botones grandes con borde. |

## Pantalla de inicio

- Arriba izquierda: avatar (personaje principal), nombre, nivel y XP de cuenta (toca = ajustes de cuenta); trofeos.
- Arriba centro: logo. Arriba derecha: monedas y gemas con "+" (tienda: proximamente) y ajustes.
- Derecha: camino de trofeos (con "!" si hay hito), Eventos (proximamente), calendario de recompensa diaria (con "!").
- Izquierda: MI PERSONAJE (selector de personaje) y EQUIPO (talentos y gear).
- Centro: personaje elegido en pedestal runico con haz de luz.
- Abajo izquierda: Tienda, Coleccion, Trofeos. Abajo derecha: modo (Duelo / Mazmorra / Entrenar, toca para cambiar) y JUGAR.

## Ajustes

| Pestana | Opciones |
| --- | --- |
| Audio | Volumen general, musica, efectos e interfaz. |
| Graficos | Calidad baja/media/alta (particulas y luces; en movil empieza en media), limite de FPS 30/60/90/120, contador de FPS, temblor de pantalla, numeros de dano. |
| Controles | Joystick flotante o fijo, tamano (80-130 %), opacidad, modo zurdo (joystick a la derecha, botones a la izquierda en espejo), vibracion (solo movil). |
| Juego | Idioma (Espanol/English), ayuda de controles, restablecer ajustes; cuenta: cambiar nombre, repetir tutorial, borrar cuenta y progreso (dos toques). |

La calidad se aplica sola a cada `GPUParticles2D`, `CPUParticles2D` y
`PointLight2D` que entra al arbol (`GameSettings._on_node_added`): ninguna
escena tiene que conocerla.

## Recompensas de partida

`GameState.grant_match_rewards` anade al informe lo que da la cuenta:
`trophies` (solo PvP), `coins` y `account_xp`. Los resultados de la
partida los muestran.

## Pendiente / ideas

- Tienda, eventos, pase y coleccion real (hoy Coleccion abre el selector).
- Retrato propio por personaje para el avatar (hoy es el primer frame del idle).
- Mas variantes de carga cuando haya arenas nuevas.
- Traducir Mi Personaje, el selector y los datos (nombres de habilidades).
- Probar en Android: teclado virtual en el nombre, zona segura, rendimiento en calidad baja.
