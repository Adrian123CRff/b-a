# Feature 001 - Shadow Mage: sistema de habilidades base

Estado: IMPLEMENTADA. El apuntado de la seccion 2 se reemplazo por el de la
feature 002 (joystick + barra tactil); el resto sigue vigente.
Fase del plan: 1 (Prototipo de Combate), sistemas 4 y 5 del orden recomendado.
Fuente de diseno: GDD seccion 4 (Shadow Mage) y seccion 3.2 (niveles).

---

## 1. Especificacion (menos de 20 lineas)

```
Feature: Shadow Mage - las 3 habilidades activas base de nivel 1.
Objetivo: el jugador selecciona un enemigo y usa 3 habilidades con
  cooldown que cubren dano a distancia, control de area y un debuff.
Debe: cargarse desde recursos .tres, respetar rango y cooldown, mostrar
  una barra de habilidades usable con mouse y con tap, y permitir
  balancear sin editar ni una linea de GDScript.
No debe: depender de networking, talentos, gear ni progresion.
Prueba: arena local contra el muneco + prueba de humo headless.
```

## 2. Decision de diseno aprobada: apuntado hibrido

- El tap sobre un enemigo lo **selecciona**. El tap sobre el suelo **mueve**.
- Habilidades de tipo `TARGET`: impactan al objetivo seleccionado si esta
  en rango. No fallan.
- Habilidades de tipo `GROUND`: se apuntan en dos pasos. Pulsar la tecla
  entra en modo apuntado y muestra un circulo fantasma; el siguiente tap
  confirma el punto. `Esc` o click derecho cancelan.

Razon: el GDD cita Warspear (tap/target) y Battlerite (skillshot) a la vez.
El hibrido conserva la accesibilidad movil de Warspear y mantiene skill
real en el posicionamiento de las areas, que es justo lo que define al
Shadow Mage ("control de area"). El apuntado en dos pasos funciona con un
solo dedo, requisito de la plataforma movil.

## 3. Las 3 habilidades

Cubren exactamente lo que la Fase 1 del plan quiere validar con esta clase:
rango, areas, debuffs y lectura visual.

| Tecla | Nombre | Tipo | Efecto | Rango | CD |
| --- | --- | --- | --- | --- | --- |
| Q | Dardo de Sombra | TARGET | Proyectil, dano directo bajo | 420 | 1.2 s |
| W | Nova Umbria | GROUND | Area con retardo telegrafiado | 480 / radio 110 | 6 s |
| E | Marca de Decadencia | TARGET | Dano en el tiempo + amplifica dano recibido | 380 | 10 s |

Valores iniciales (todos en `.tres`, ninguno en codigo):

- **Dardo de Sombra**: 18 de dano, velocidad de proyectil 900, sin retardo.
  Es el relleno del kit; su cooldown corto define el ritmo del combate.
- **Nova Umbria**: 32 de dano, retardo de impacto 0.6 s. El retardo es
  deliberado: da lectura visual al rival y convierte el area en una
  decision de prediccion, no en dano garantizado.
- **Marca de Decadencia**: 4 de dano por tick, tick cada 1 s, duracion 6 s,
  multiplicador de dano recibido 1.25. Es el habilitador de burst: marcar
  y luego meter Nova pega mucho mas que el orden inverso. Ahi vive la
  decision de rotacion que pide el criterio de la Fase 4.

Recurso: **solo cooldowns** en el MVP. `AbilityData` reserva el campo
`resource_cost` para cuando se decida si habra energia o mana, de forma
que anadirlo despues no toque la logica.

## 4. Arquitectura

### 4.1 Capa de datos (`scripts/data/`, recursos en `data/`)

Todo `Resource`, todo editable desde el inspector de Godot.

```
ClassData          id, display_name, role, difficulty, max_health,
                   move_speed, body_color, base_abilities: Array[AbilityData]

AbilityData        id, display_name, description, hotkey_label,
                   targeting: {SELF, TARGET, GROUND},
                   cast_range, cooldown, resource_cost,
                   damage, heal, area_radius, impact_delay,
                   projectile_speed, status_effect: StatusEffectData,
                   unlock_level, vfx_color

StatusEffectData   id, display_name, duration, damage_per_tick,
                   tick_interval, damage_taken_multiplier,
                   move_speed_multiplier, vfx_color
```

Archivos:

```
data/classes/shadow_mage.tres
data/abilities/shadow_dart.tres
data/abilities/umbral_nova.tres
data/abilities/mark_of_decay.tres
data/effects/decay.tres
```

`data/effects/` es una carpeta nueva, no listada en la seccion 4 del plan.
Se anade porque los efectos de estado se comparten entre habilidades y
clases; embeberlos dentro de cada `.tres` de habilidad duplicaria valores
de balance en varios sitios.

### 4.2 Componentes de runtime (`scripts/combat/`)

- **`CooldownComponent`**: un diccionario de cooldowns por id de habilidad.
  API: `start(id, duration)`, `is_ready(id)`, `get_remaining(id)`,
  `get_fraction(id)`. Senales `cooldown_started`, `cooldown_finished`.
  No sabe nada de habilidades; solo cuenta tiempo.

- **`AbilityRunner`**: dueno de la lista de habilidades del combatiente.
  Valida en orden (vivo, habilidad existe, cooldown listo, objetivo valido,
  rango) y ejecuta. Senales `ability_used(ability)` y
  `ability_failed(ability, reason)`, esta ultima para que el HUD avise
  "fuera de rango" o "en cooldown".
  Es el unico lugar que sabe como se resuelve una habilidad.

- **`StatusEffectComponent`**: efectos activos sobre un combatiente.
  Aplica dano por tick, y expone `get_damage_taken_multiplier()` y
  `get_move_speed_multiplier()` que el resto del sistema consulta.
  Refrescar un efecto ya activo reinicia su duracion, no lo apila.

- **`Projectile`** (`scenes/combat/Projectile.tscn`): viaja hacia el
  objetivo y aplica el efecto al llegar. Como el apuntado es dirigido,
  persigue al objetivo y no falla; si el objetivo muere en vuelo, se
  destruye sin impactar.

- **`GroundAoe`** (`scenes/combat/GroundAoe.tscn`): dibuja el telegrafo,
  espera `impact_delay` y aplica el efecto a los combatientes enemigos
  dentro del radio en el momento de la detonacion, no antes.

### 4.3 Seleccion de objetivo

`Combatant` gana `current_target: Combatant`. Vive en el combatiente, no en
el `InputRouter`, porque el bot tambien necesita objetivo y debe usar
exactamente la misma API. Un anillo bajo los pies marca al seleccionado.

`InputRouter` pasa a distinguir:

1. Modo apuntado activo -> el tap confirma el punto de la habilidad.
2. Tap sobre un enemigo -> lo selecciona.
3. Tap sobre el suelo -> ordena movimiento.

### 4.4 HUD (`scripts/ui/`, `scenes/ui/`)

- **`AbilityBar`**: tres botones con letra de atajo, oscurecimiento
  proporcional al cooldown y contador de segundos. Son botones reales para
  que el movil funcione sin teclado, requisito del GDD.
- Vida del jugador y vida del objetivo seleccionado en la parte superior.

### 4.5 Cambios en lo ya existente

| Archivo | Cambio |
| --- | --- |
| `Combatant.gd` | Aplica `ClassData`, expone `current_target`, `take_damage` pasa por el multiplicador de estados |
| `TapMovementController.gd` | La velocidad se multiplica por el modificador de estados |
| `InputRouter.gd` | Seleccion de objetivo, teclas de habilidad y modo apuntado |
| `ArenaController.gd` | Se elimina el andamio F1; conecta el HUD |
| `ArenaTest.tscn` | Barra de habilidades y vida del objetivo |
| `CombatSmokeTest.gd` | Comprobaciones nuevas |

## 5. Casos borde a cubrir

1. Usar una habilidad sin objetivo seleccionado -> falla con motivo, no crashea.
2. Objetivo fuera de rango -> falla, y **no** consume el cooldown.
3. Objetivo muere mientras el proyectil esta en vuelo -> el proyectil se
   descarta sin aplicar dano.
4. Objetivo muere antes de que detone la Nova -> los muertos no reciben dano.
5. Reaplicar Marca de Decadencia sobre un objetivo ya marcado -> refresca
   la duracion, no acumula dos instancias de dano por tick.
6. El combatiente muere con efectos activos -> los efectos se limpian y
   dejan de tickear.
7. Cancelar el modo apuntado con `Esc` -> no lanza la habilidad ni gasta cooldown.
8. Pulsar una habilidad todavia bloqueada por nivel -> no aparece en la barra.
9. Cambiar de objetivo con una habilidad en modo apuntado -> el apuntado se
   mantiene; solo el tap de confirmacion lo resuelve.

## 6. Division en commits

**Commit 1 - Capa de datos, cooldowns y primera habilidad**
`ClassData` / `AbilityData` / `StatusEffectData`, los `.tres`,
`CooldownComponent`, `AbilityRunner`, seleccion de objetivo, Dardo de
Sombra con proyectil, barra de habilidades y pruebas.
Al terminar: el jugador selecciona al muneco y lo mata con Q.

**Commit 2 - Area, debuff y estados**
`StatusEffectComponent`, `GroundAoe`, modo apuntado, Nova Umbria,
Marca de Decadencia, VFX placeholder y pruebas.
Al terminar: las 3 habilidades funcionan y la rotacion marca-nova pega
mas que el orden inverso.

## 7. Criterio de terminado

- Las 3 habilidades se usan con teclado y con tap.
- Cambiar dano, rango o cooldown se hace editando un `.tres`.
- La prueba de humo headless cubre los 9 casos borde y pasa sin fallos.
- El andamio F1 ya no existe.
- Queda pendiente para la siguiente feature: el bot que se mueve y
  responde, para cerrar el criterio de terminado de la Fase 1.

## 8. Fuera de alcance

Talentos, gear, progresion de nivel real (se cablea a nivel 1 con el campo
`unlock_level` ya funcionando), la 4a habilidad, la Ultimate, networking,
arte definitivo y sonido.
