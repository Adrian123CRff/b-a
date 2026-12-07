# Razas y clases - Nexus Arena

Documento vivo. Define como se combinan razas y clases y el kit de cada
combinacion jugable. Los numeros viven en `data/` (aqui son referencia).

## 1. Regla de diseno

**Una clase es un arquetipo; la raza decide su kit.** Un Picaro Humano y
un Picaro No-muerto comparten rol (DPS cuerpo a cuerpo movil), animaciones
base y numero de habilidades, pero sus 4 habilidades son distintas y
expresan la identidad de la raza.

| Elemento | Lo fija la clase (arquetipo) | Lo fija la raza |
| --- | --- | --- |
| Rol, rango de juego, vida/velocidad base | si | ajuste fino |
| Estructura del kit (Q basica, E movilidad o golpe fuerte, R area, F defensiva) | si | |
| Efectos de las habilidades (veneno, necrosis, red, evasion...) | | si |
| Aspecto (paleta, cara, ropa, armas, color de los VFX) | silueta | si |

Implementacion: cada combinacion es su propio `ClassData`
(`data/classes/<arquetipo>_<raza>.tres`) con los campos `race`,
`race_name`, `archetype` y `archetype_name`. Asi el resto del juego
(lobby, progresion, bot, mazmorra) no necesita saber nada de razas, y
anadir una combinacion es anadir datos, no codigo.

## 2. Razas

| Raza | Identidad | Mecanicas tipicas | Paleta |
| --- | --- | --- | --- |
| **Humano** | Disciplina y tecnica: acero, punteria, reflejos | Dano directo limpio, movilidad, control por herramientas (redes) | Piel calida, cuero, tela de colores vivos |
| **No-muerto** | Lo que no muere pudre: plaga, necrosis, espectros | Dano en el tiempo, debilitar (mas dano recibido), miedo/ralentizar, aguante | Piel gris verdosa, ojos que brillan, jirones, verde toxico o cian espectral |

Razas propuestas para mas adelante (sin implementar): **Elfo** (naturaleza,
precision, invisibilidad breve) y **Orco** (furia, golpes que aturden, mas
vida). Siguen la misma regla: mismo arquetipo, kit propio.

## 3. Picaro (arquetipo `rogue`)

DPS cuerpo a cuerpo y movilidad. Entra, castiga y sale. Dificultad 2.

### Picaro Humano - Duelista (`rogue_human`)

Vida 105, velocidad 285. Gana por tecnica: rafagas limpias y esquivar.

| Tecla | Habilidad | Tipo | Efecto |
| --- | --- | --- | --- |
| Q | Estocada | Objetivo, cuerpo a cuerpo | 14 de dano, recarga 0.8 s |
| E | Embestida | Carga al objetivo | 12 de dano al llegar, recarga 6 s |
| R | Torbellino de Acero | Area alrededor | 22 de dano en radio 115, recarga 8 s |
| F | Evasion (nv. 3) | Propia | Recibe 50% de dano y +35% velocidad 2 s, recarga 14 s |

### Picaro No-muerto - Acechador de la Plaga (`rogue_undead`)

Vida 110, velocidad 275. Gana por desgaste: todo envenena y aguanta mas.

| Tecla | Habilidad | Tipo | Efecto |
| --- | --- | --- | --- |
| Q | Hoja Putrida | Objetivo, cuerpo a cuerpo | 9 de dano + Veneno de Plaga |
| E | Salto Sepulcral | Carga al objetivo | 10 de dano + Veneno de Plaga |
| R | Nube de Plaga | Area a distancia (320) | 8 de dano + Veneno, aviso 0.5 s |
| F | Voluntad Imperecedera (nv. 3) | Propia | Cura 30 y recibe 25% menos dano 3 s |

Veneno de Plaga: 3 de dano por segundo durante 5 s y -10% de velocidad.

## 4. Cazador (arquetipo `hunter`)

DPS a distancia. Mantiene la distancia y controla el espacio.

### Cazador Humano - Tirador (`hunter_human`)

Vida 95, velocidad 265. Dano alto y directo; la red castiga a quien se acerca.

| Tecla | Habilidad | Tipo | Efecto |
| --- | --- | --- | --- |
| Q | Disparo Certero | Proyectil (460) | 13 de dano, recarga 0.9 s |
| E | Flecha Perforante | Proyectil (520) | 24 de dano, recarga 5 s |
| R | Lluvia de Flechas | Area a distancia (480) | 26 de dano en radio 115, aviso 0.7 s |
| F | Red de Caza (nv. 3) | Area pequena (260) | 4 de dano + Enredado (-55% velocidad 2.5 s) |

### Cazador No-muerto - Arquero Espectral (`hunter_undead`)

Vida 95, velocidad 260. Menos dano directo, mas desgaste y control.

| Tecla | Habilidad | Tipo | Efecto |
| --- | --- | --- | --- |
| Q | Flecha Necrotica | Proyectil (440) | 9 de dano + Necrosis (3/s durante 4 s) |
| E | Flecha de Hueso | Proyectil (500) | 16 de dano + Huesos Quebradizos (+15% dano recibido 4 s) |
| R | Lamento Espectral | Area alrededor (150) | 8 de dano + Pavor (-50% velocidad 2.5 s) |
| F | Descarga Espectral (nv. 3) | Area a distancia (480) | 20 de dano + Necrosis, aviso 0.8 s |

## 5. Como anadir una combinacion nueva

1. Crear las habilidades en `data/abilities/` (prefijo `<arquetipo><raza>_`,
   p. ej. `re_` para un Picaro Elfo) y sus efectos en `data/effects/`.
2. Crear `data/classes/<arquetipo>_<raza>.tres` con `race` y `archetype`.
3. Registrar el id en `GameState.CLASS_PATHS`.
4. Anadir su look en `tools/art/gen_races.py` (`LOOKS`), generar sprites
   y VFX, y enlazarlos en `tools/art/apply_visuals.py`.

## 6. Pendiente

- Talentos de las 4 combinaciones nuevas (ahora no tienen).
- Elegir raza y clase por separado en el selector (ahora cada combinacion
  es una tarjeta).
- Balance real jugando: los numeros son una primera pasada.
