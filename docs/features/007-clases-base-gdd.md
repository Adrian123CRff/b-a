# Feature 007 - Clases base del GDD y arte 64x80

Estado: IMPLEMENTADA. Las 5 clases base usan sprites de PixelLab
(`art/pixellab/<clase>/`, importados con `tools/art/import_pixellab.py`):
idle, run, attack, hurt y death. Las habilidades sin animacion propia
usan `attack` mas sus VFX.
Verificada en Godot 4.7.1 headless (CombatSmokeTest 98/98) y con capturas.
Rama: `claude/project-thread-bbqno8` (sale de `claude/project-thread-phah13`).

## 1. Especificacion

```
Feature: las 3 clases base del GDD que faltaban (Dawnkeeper, Shadowblade,
  Veilbinder) y el formato de arte del GDD (64x80 px).
Debe: kit de 4 habilidades por clase, datos en .tres, sprites, animaciones
  y VFX con el mismo sistema que Shadow Mage e Ironveil; el juego acepta
  frames 64x80 y 64x48 a la vez; importar arte de PixelLab sin codigo.
No debe: cambiar el balance de las clases existentes.
Prueba: tests/CombatSmokeTest.tscn y tests/CharacterShowcase.tscn (F6).
```

## 2. Encaje con las razas (superado: las razas se quitaron en la feature 008)

Las 5 clases del GDD son los **heroes base del roster** y no tienen raza
(como Shadow Mage e Ironveil). Picaro y Cazador, con sus 4 razas, siguen
como clases extra del proyecto. Si mas adelante se quieren razas para
una clase base, se usa el mismo patron de `docs/RAZAS_Y_CLASES.md`
(`<clase>_<raza>.tres` con `race`/`archetype`).

## 3. Kits

### Dawnkeeper - Soporte (vida 120, velocidad 255, dificultad 2)

| Tecla | Habilidad | Tipo | Efecto |
| --- | --- | --- | --- |
| Q | Lanza de Alba | Proyectil (430) | 14 de dano y te cura 4. Recarga 1.1 s |
| E | Egida Solar | Propia | Escudo que absorbe 35 de dano durante 4 s. Recarga 10 s |
| R | Sello del Amanecer | Area a distancia (380, radio 105) | 14 de dano + Deslumbrado (-40% velocidad 2 s), aviso 0.6 s |
| F | Plegaria de Aurora (nv. 3) | Propia | Cura 20 + Renacer (4 por segundo durante 5 s). Recarga 16 s |

### Shadowblade - Asesino (vida 100, velocidad 300, dificultad 3)

| Tecla | Habilidad | Tipo | Efecto |
| --- | --- | --- | --- |
| Q | Tajo Umbrio | Cuerpo a cuerpo (95) | 15 de dano. Recarga 0.7 s |
| E | Paso Sombrio | Carga al objetivo (360) | 12 de dano + Expuesto (+20% dano recibido 3 s) |
| R | Danza de Cuchillas | Area alrededor (105) | 26 de dano. Recarga 8 s |
| F | Filo Nocturno (nv. 3) | Propia | +40% de dano y +25% de velocidad 3 s. Recarga 14 s |

### Veilbinder - Hibrido (vida 105, velocidad 265, dificultad 3)

| Tecla | Habilidad | Tipo | Efecto |
| --- | --- | --- | --- |
| Q | Hilo del Velo | Proyectil (440) | 11 de dano + Desgaste (el enemigo inflige -20% 3 s) |
| E | Ligadura | Area a distancia (380, radio 95) | 10 de dano + Atado (-70% velocidad 1.5 s) |
| R | Trama de Poder | Propia | +25% de dano y -15% de dano recibido 5 s |
| F | Ruptura del Velo (nv. 3) | Proyectil (420) | 18 de dano + Velo Roto (+25% dano recibido 4 s) |

Como aun no hay aliados en partida, curas, escudos y buffs van al propio
heroe. Con 2v2+ se anadira un apuntado a aliados (`Targeting.ALLY`).

## 4. Mecanicas nuevas (genericas, por datos)

| Campo | Recurso | Que hace |
| --- | --- | --- |
| `shield_amount` | StatusEffectData | Escudo que absorbe dano; al agotarse termina el efecto |
| `heal_per_tick` | StatusEffectData | Curacion en el tiempo |
| `damage_dealt_multiplier` | StatusEffectData | Buff (>1) o debuff (<1) del dano que inflige el portador |
| `self_effect` | AbilityData | Efecto sobre el lanzador al usar la habilidad (con cualquier apuntado) |
| `heal` | AbilityData | Ahora cura al lanzar con cualquier apuntado (antes solo SELF) |

`Combatant.outgoing_damage()` aplica los buffs/debuffs en los tres sitios
donde se hace dano (golpe directo, proyectil y area).

## 5. Formato de arte 64x80 (GDD 1.4)

- Pies en la fila `alto - 4` (76 en 64x80, 44 en el antiguo 64x48).
  `CharacterVisual.feet_row()` y `frames_height()` lo usan en todo el juego
  (partida, selector, inicio, carga y vitrina).
- Con frames altos la barra de vida sube 30 px y el punto de impacto pasa
  a 46 px sobre los pies (`Combatant.aim_offset`).
- `FighterDisplay` reduce la escala un 20% con 64x80 para que el heroe
  ocupe lo mismo en las pantallas de menu.

## 6. Pipeline de arte

| Herramienta | Uso |
| --- | --- |
| `tools/art/rig.py` | Rig 64x80: esqueleto posable, sombreado por volumen con luz clave arriba-izquierda, rampas de 5 tonos con matiz desplazado, luz de borde del color de la clase, contorno selectivo y emisivos |
| `tools/art/hero_specs.py` | Ficha de cada heroe (proporciones, ropa, cabeza, armas, paleta) |
| `tools/art/gen_heroes.py` | Animaciones y hoja de cada heroe (provisional) |
| `tools/art/gen_vfx_gdd.py` | VFX de las 3 clases en `art/vfx/gdd/` |
| `tools/art/import_pixellab.py` | Mete en el juego los PNG de PixelLab de `art/pixellab/<clase>/` |

Para reemplazar los sprites provisionales por los de PixelLab:

```bash
python3 tools/art/import_pixellab.py --all
```

El importador encaja todo a 64x80 con los pies en la fila 76, traduce
nombres (walk -> run, etc.), sintetiza `hurt` y `death` si faltan, y
reescribe `art/characters/<clase>/<clase>_frames.tres`, al que ya apunta
la clase. Las animaciones de lanzamiento que falten usan `attack`.

## 7. Prompts de PixelLab

Tamano 64x80, vista low top-down, solo mirando a la derecha (el juego
voltea), fondo transparente. Prompts por clase en la hoja del proyecto
`prompts_personajes.md` (carpeta del proyecto `nexus-arena/pixellab/`).

## 8. Sprites de PixelLab (2026-12-07)

- Generados con el MCP de PixelLab (create_character v3, 64x64, vista low
  top-down, solo este) + 5 animaciones por clase. 35 de 40 generaciones
  de la prueba gratis.
- PixelLab solo hace personajes cuadrados y entrega las animaciones en un
  lienzo de 84-88 px. El importador los deja en frames de 88x80 (alto 80
  del GDD; ancho del lienzo para no cortar armas), pies en la fila 76.
- Con este arte (personaje ~60 px de alto) la barra de vida sube 46 px y
  el punto de impacto queda a 58 px sobre los pies; las tarjetas del
  selector usan escala 2 en vez de 3.
- Ya NO hay que ejecutar `gen_shadow_mage.py` ni `gen_ironveil.py`:
  sobrescribirian los sprites de PixelLab de esas clases. `gen_heroes.py`
  queda como respaldo (rig provisional) para clases sin arte.
- Pendiente: animaciones de lanzamiento propias (cast_*) y dash con las
  generaciones que queden; el importador las recoge si se llaman
  `<clase>_cast_<nombre>_<n>.png`.
