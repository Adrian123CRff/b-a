# Razas y clases - Nexus Arena

> **ARCHIVADO (2026-12-07):** Picaro y Cazador con sus razas se quitaron del
> juego (feature 008). Solo quedan las 5 clases base del GDD. Este documento
> queda como referencia por si se recuperan las razas (estan en el
> historial de git).

Documento vivo. Define como se combinan razas y clases y el kit de cada
combinacion jugable. Los numeros viven en `data/` (aqui son referencia).

## 0. Clases base del GDD (sin raza)

El GDD v1.1 (`docs/GDD.md`) define 5 clases base: **Ironveil, Dawnkeeper,
Shadowblade, Shadow Mage y Veilbinder**. Son los heroes base del roster y
no tienen raza. Sus kits estan en `docs/features/007-clases-base-gdd.md`
(Dawnkeeper, Shadowblade, Veilbinder) y `docs/features/004` (Shadow Mage,
Ironveil). Picaro y Cazador, con razas, son clases extra del proyecto
que el GDD no menciona (ver `docs/ALINEACION_GDD.md`).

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
| **Elfo** | Naturaleza y luna: velocidad, precision, desvanecerse | Mas rapido y mas alcance, menos vida; enraizar, casi intangible un momento | Piel palida, orejas puntiagudas, verde bosque o azul plata, VFX plata lunar y hojas |
| **Orco** | Furia y fuerza bruta | Mas vida, golpes lentos y fuertes, aturdir, sangrado, curarse en combate | Piel verde, colmillos, cresta, pintura de guerra roja, cuero y hierro |

Comparativa por arquetipo (vida / velocidad):

| | Humano | No-muerto | Elfo | Orco |
| --- | --- | --- | --- | --- |
| Picaro | 105 / 285 | 110 / 275 | 95 / 295 | 125 / 265 |
| Cazador | 95 / 265 | 95 / 260 | 90 / 270 | 110 / 255 |

"Aturdido" se implementa como un frenazo del 85% durante 1 s (el sistema
de estados aun no tiene inmovilizacion total ni silencio).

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

### Picaro Elfo - Danzante del Bosque (`rogue_elf`)

Vida 95, velocidad 295. El mas rapido: entra, enraiza y desaparece.

| Tecla | Habilidad | Tipo | Efecto |
| --- | --- | --- | --- |
| Q | Corte Lunar | Objetivo, cuerpo a cuerpo | 13 de dano, recarga 0.8 s |
| E | Paso del Viento | Carga al objetivo (360) | 10 de dano, carga muy rapida |
| R | Abrojos de Espina | Area a distancia (300) | 10 de dano + Enraizado (-65% velocidad 2 s) |
| F | Fundirse con el Bosque (nv. 3) | Propia | 40% menos dano y +50% velocidad 2.5 s |

### Picaro Orco - Destripador (`rogue_orc`)

Vida 125, velocidad 265. El mas resistente: aturde, desangra y se cura.

| Tecla | Habilidad | Tipo | Efecto |
| --- | --- | --- | --- |
| Q | Tajo Brutal | Objetivo, cuerpo a cuerpo | 18 de dano, recarga 1.1 s |
| E | Embestida Salvaje | Carga al objetivo (300) | 14 de dano + Aturdido 1 s |
| R | Torbellino Sangriento | Area alrededor (120) | 16 de dano + Sangrado (3/s durante 4 s) |
| F | Sed de Sangre (nv. 3) | Propia | Cura 25 y +30% velocidad 3 s |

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

### Cazador Elfo - Centinela Lunar (`hunter_elf`)

Vida 90, velocidad 270. El mayor alcance; inmoviliza y castiga desde lejos.

| Tecla | Habilidad | Tipo | Efecto |
| --- | --- | --- | --- |
| Q | Flecha Lunar | Proyectil (480) | 12 de dano, muy rapida |
| E | Flecha de Raices | Proyectil (460) | 12 de dano + Enraizado 2 s |
| R | Lluvia de Estrellas | Area a distancia (500) | 24 de dano en radio 110, aviso 0.75 s |
| F | Fundirse con el Bosque (nv. 3) | Propia | 40% menos dano y +50% velocidad 2.5 s |

### Cazador Orco - Rastreador de Guerra (`hunter_orc`)

Vida 110, velocidad 255. Menos alcance y mas golpe: hachas, cepos y gritos.

| Tecla | Habilidad | Tipo | Efecto |
| --- | --- | --- | --- |
| Q | Flecha Dentada | Proyectil (420) | 10 de dano + Sangrado 4 s |
| E | Hacha Arrojadiza | Proyectil (360) | 20 de dano + Aturdido 1 s |
| R | Grito de Guerra | Area alrededor (150) | 6 de dano + Intimidado (+20% dano recibido 3 s) |
| F | Cepo de Hierro (nv. 3) | Area pequena (240) | 15 de dano + Aturdido |

## 5. Como anadir una combinacion nueva

1. Crear las habilidades en `data/abilities/` (prefijo `<arquetipo><raza>_`,
   p. ej. `re_` para un Picaro Elfo) y sus efectos en `data/effects/`.
2. Crear `data/classes/<arquetipo>_<raza>.tres` con `race` y `archetype`.
3. Registrar el id en `GameState.CLASS_PATHS`.
4. Anadir su look en `tools/art/gen_races.py` (`LOOKS`), generar sprites
   y VFX, y enlazarlos en `tools/art/apply_visuals.py`.

## 6. Pendiente

- Talentos de las 8 combinaciones con raza (ahora no tienen).
- Aturdir y silenciar de verdad (requiere soporte en el sistema de estados).
- Elegir raza y clase por separado en el selector (ahora cada combinacion
  es una tarjeta).
- Balance real jugando: los numeros son una primera pasada.
