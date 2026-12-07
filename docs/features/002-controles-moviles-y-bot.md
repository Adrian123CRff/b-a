# Feature 002 - Controles moviles, bot y sensacion de golpe

Estado: IMPLEMENTADA, PENDIENTE DE PROBAR EN GODOT Y EN UN MOVIL
Fase del plan: 1 (Prototipo de Combate).

## 1. Especificacion

```
Feature: controles tactiles de arena, bot basico y feedback de combate.
Objetivo: jugar el 1v1 con los dos pulgares en un movil horizontal.
Debe: joystick a la izquierda, barra de habilidades abajo a la derecha,
  apuntado automatico con toque y manual arrastrando, bot que se mueve y
  ataca, y feedback claro (vida, dano, motivo de fallo).
No debe: depender de networking ni romper el control por teclado en PC.
Prueba: prueba de humo headless + partida manual en PC y en movil.
```

## 2. Decisiones

- **Movimiento**: joystick flotante (aparece donde se apoya el pulgar,
  en el 45% izquierdo de la pantalla). En PC, WASD o flechas.
  `TapMovementController` pasa a ser `MovementController` y acepta
  direccion (`command_move_direction`) ademas de destino.
- **Habilidades**: botones circulares en arco abajo a la derecha.
  Toque = apuntado automatico; arrastrar = apuntado manual con
  previsualizacion en el mundo; volver al centro y soltar = cancelar.
  En PC, Q/E/R (o 1/2/3) lanzan con apuntado automatico.
- **Apuntado automatico**: TARGET mantiene el objetivo actual si sigue en
  rango; si no, el enemigo mas cercano. GROUND cae sobre el enemigo mas
  cercano, recortado al alcance.
- **Apuntado manual**: TARGET elige al enemigo en rango mas alineado con
  la direccion arrastrada (maximo 35 grados). GROUND cae en el punto
  arrastrado, recortado al alcance en vez de fallar.
- **Bot** (`SimpleBotController`): mantiene ~300 px, se mueve de lado y
  lanza habilidades listas con probabilidad `aggression`. Lanza las areas
  donde esta el jugador en ese momento, asi que se pueden esquivar.
- **Feedback**: barras de vida en la HUD, anillo bajo el objetivo,
  destello blanco al recibir dano, numeros flotantes, aviso del motivo
  cuando una habilidad falla y borde rojo en su boton.

## 3. Bugs corregidos de la revision

1. `handheld/orientation` estaba en vertical; ahora es horizontal con sensor (4).
2. La vida maxima de `ClassData` no rellenaba la vida actual (`HealthComponent.setup`).
3. `InputRouter` asumia que la habilidad 2 era de area; ahora todo sale de los datos.
4. La Nova usaba un `await` en el lanzador; si se salia de la arena antes de
   detonar quedaba colgado. Ahora es un nodo `GroundAoe` del mundo.
5. La HUD tenia posiciones fijas; ahora esta anclada y respeta la zona
   segura (notch) en movil.
6. El bot usaba el color de la clase (los dos salian azules): `use_class_color`.

## 4. Pendiente

- Probarlo en el editor y en un Android real (la sesion que lo escribio
  no tenia Godot para ejecutarlo).
- Camara que siga al jugador si la arena crece.
- Disparos que puedan fallar (skillshots) y coberturas en el mapa.
- Sonido.
