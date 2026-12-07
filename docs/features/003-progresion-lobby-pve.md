# Feature 003 - Progresion, lobby, segunda clase y mazmorra PvE

Estado: IMPLEMENTADA, PENDIENTE DE PROBAR EN GODOT
Fases del plan: 2, 3, 4 (parcial) y 5.

## Que hay

- **Datos nuevos** (`scripts/data/`): `TalentData`, `GearData`,
  `GearCatalogData`, `PvpRulesData`, `ProgressionData`, `WaveData`,
  `DungeonData` y `LoadoutBuilder`.
- **Progresion**: niveles 1-10 por clase. Subir no da estadisticas:
  la 4a habilidad se desbloquea en nivel 3 y las filas de talentos en
  2, 5 y 8. Experiencia: duelo ganado 60, perdido 20, mazmorra 80 + bajas.
- **Talentos**: 3 filas x 2 opciones por clase, en `talents` del `.tres`
  de la clase. Cambian una habilidad (dano, cooldown, alcance, radio) o al
  personaje (vida, velocidad).
- **Gear**: arma, armadura y abalorio. El PvP solo cuenta en duelos y con
  topes (+30 vida, +10% dano, -8% cooldown, +6% velocidad); el PvE solo en
  mazmorras y sin topes. Se empieza con una pieza de cada modo.
- **Ironveil**: tanque cuerpo a cuerpo. Golpe de Escudo, Carga de Hierro
  (carga hasta el objetivo y golpea al llegar), Bastion (mitad de dano 3 s)
  y Quiebratierra (area a su alrededor, nivel 3).
- **Shadow Mage**: gana Velo de Sombras (nivel 3): velocidad y menos dano.
- **Mazmorra "Cripta Olvidada"**: 3 oleadas de Necrofagos, Hechiceros
  Malditos y un Bruto jefe con un pisoton telegrafiado.
- **Lobby y Mi Personaje** construidos por codigo (`UiKit`), botones de
  60 px de alto como minimo para el dedo. Perfil guardado en
  `user://nexus_arena_save.json`.
- **Resultados**: victoria/derrota, experiencia, subida de nivel y botin.

## Cambios de reglas

- Los multiplicadores de efectos de estado ahora se multiplican entre si
  (antes se quedaba el mayor/menor, y un escudo de 0.5 no hacia nada).
- Los combatientes caidos dejan de bloquear el paso.

## Balance inicial (todo en `.tres`)

Valores de partida pensados para probar, no definitivos. Si la mazmorra
es demasiado dura, bajar `damage` de `ghoul_claw.tres` o `ai_aggression`
en `data/enemies/*.tres`.
