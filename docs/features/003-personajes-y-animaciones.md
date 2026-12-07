# Feature 003 - Personajes y animaciones (Shadow Mage)

Estado: IMPLEMENTADA para el Shadow Mage. Verificada en Godot 4.7 headless
(prueba de humo 35/35) y con capturas renderizadas de la arena.
Rama: `claude/project-thread-utxfl0` (sale de `claude/project-thread-phah13`).

## 1. Especificacion

```
Feature: arte y animaciones de personaje, y VFX de habilidades.
Objetivo: que cada clase se lea de un vistazo y que cada habilidad tenga
  una animacion de lanzamiento y un efecto propio.
Debe: ser arte original, cargarse desde datos (.tres), no tocar la logica
  de combate y degradar al placeholder de poligonos si falta el arte.
No debe: cambiar dano, rangos, cooldowns ni el flujo de combate.
Prueba: tests/CharacterShowcase.tscn (F6) + jugar ArenaTest.
```

## 2. Diseno del Shadow Mage

- **Silueta**: hechicero encapuchado de tunica larga y acampanada; la
  capucha termina en punta caida hacia atras. Sin rostro visible: solo dos
  ojos violetas dentro de la sombra de la capucha.
- **Arma**: baston de madera oscura con un orbe umbrio engastado en dos
  puntas de metal. El orbe es la fuente de luz del personaje y "respira"
  en idle.
- **Detalle**: jirones de sombra suben desde el bajo dentado de la tunica;
  al correr quedan atras como estela.
- **Paleta** (16 colores): indigos `#22143A / #3A2264 / #583892`, ribete
  lavanda `#C4B0E8`, violeta de energia `#964AF0 / #E2BEFF`, madera
  `#4A322A`. Contorno `#120A1C` de 1 px para leerse sobre suelo oscuro.
- **Escala**: frame de 64x48 px de arte, dibujado a 2x en juego
  (1 px de arte = 2 px). Pies en la fila 44.
- **Orientacion**: dibujado mirando a la derecha; `flip_h` lo voltea.
  Mira hacia donde se mueve y, al lanzar, hacia su objetivo.

## 3. Animaciones

| Animacion | Frames | FPS | Bucle | Cuando |
| --- | --- | --- | --- | --- |
| `idle` | 6 | 6 | si | Quieto. El orbe pulsa y suben jirones. |
| `run` | 6 | 10 | si | Velocidad > 12. Inclinado, baston adelante, estela. |
| `attack` | 5 | 14 | no | Dardo de Sombra: amago, estocada, sale el dardo. |
| `cast_nova` | 7 | 12 | no | Nova Umbria: alza el baston, carga, golpea el suelo. |
| `cast_mark` | 6 | 12 | no | Marca de Decadencia: traza una runa con la mano libre. |
| `hurt` | 3 | 14 | no | Recibe dano sin estar lanzando. |
| `death` | 8 | 10 | no | Se desploma; queda la tunica vacia y el baston. |

Prioridad: `death` > lanzamiento / `hurt` > `run` > `idle`. Un lanzamiento
no se corta por recibir dano (solo destella en blanco) para que siempre se
vea entera la habilidad usada.

## 4. Efectos de habilidades

| Efecto | Habilidad | Campo de datos |
| --- | --- | --- |
| Orbe con estela (proyectil) | Dardo de Sombra | `AbilityData.projectile_frames` |
| Estallido de esquirlas | Dardo de Sombra | `AbilityData.impact_frames` |
| Circulo runico giratorio (telegrafo) | Nova Umbria | `AbilityData.telegraph_frames` |
| Implosion y onda de sombra | Nova Umbria | `AbilityData.impact_frames` |
| Sello a los pies del marcado | Marca de Decadencia | `StatusEffectData.overlay_frames` |

Los circulos de area se escalan a `area_radius`: cambiar el radio en el
`.tres` ajusta el efecto solo.

## 5. Arquitectura

- `scenes/characters/CharacterVisual.tscn` + `scripts/characters/CharacterVisual.gd`:
  hijo de `Combatant.tscn`. Solo **lee** al combatiente (velocidad,
  objetivo, senales `damaged`, `died`, `ability_used`). Oculta los
  poligonos placeholder solo si la clase trae `sprite_frames`.
  Dibuja un anillo del color del combatiente bajo los pies para
  distinguir al jugador del bot aunque usen la misma clase.
- `scripts/vfx/VfxBurst.gd`: efecto de un solo uso que vive en el mundo y
  se libera al terminar.
- `art/shaders/hit_flash.gdshader`: destello de dano por shader.
- Cambios minimos en codigo de combate, solo visuales: `Projectile`
  usa `projectile_frames` si existe y lanza `impact_frames` al impactar;
  `GroundAoe` muestra `telegraph_frames` y lanza `impact_frames` al
  detonar; `StatusEffectComponent.get_active_effects()` nuevo (lectura).

## 6. Pipeline de arte (reproducible)

Los PNG y los SpriteFrames se generan con Python + Pillow:

```bash
python3 tools/art/gen_shadow_mage.py        # personaje
python3 tools/art/gen_vfx_shadow_mage.py    # efectos
```

`tools/` tiene `.gdignore`, Godot no lo importa. Retocar un frame a mano
en Aseprite/LibreSprite es valido: basta con respetar el tamano de celda
(una fila por animacion) y no volver a ejecutar el generador.

### Anadir una clase nueva

1. Crear `tools/art/gen_<clase>.py` (copiar el del mago) o dibujar la hoja
   a mano con una fila por animacion.
2. Generar `art/characters/<clase>/<clase>_frames.tres` con las
   animaciones `idle, run, attack, hurt, death` + las `cast_*` propias.
3. En el `.tres` de la clase, rellenar `sprite_frames`; en cada habilidad,
   `cast_animation` y sus VFX.

## 7. Pendiente

- Vistas arriba/abajo (ahora solo izquierda/derecha con volteo).
- Siguiente clase (Ironveil, melee/tanque) con el mismo pipeline.
- Sonido de lanzamiento e impacto.
