# PERF-TRANSICIONES — VECTOR ZERO v1.5

Medición y arreglo de las transiciones que se trababan (bloque 1 del traspaso de auditoría v1.5, 29 nov 2026).
Hecho por Claude Fable 5.2. Fallos asociados: docs/BUGS.md B-046 a B-053.

## Cómo se midió (y cómo repetirlo)

- **Equipo**: portátil de Juan, RTX 4060 Laptop (Vulkan, Forward+), pantalla completa sin bordes, preset por defecto.
  Mismo equipo y mismo recorrido para el antes y el después.
- **Build exportada de Windows** (release, PCK incrustado), nunca el editor:
  - *Antes*: código de la v1.4 (8e9d50e, la build que probó Juan) + solo la instrumentación.
  - *Después*: el código de la v1.5.
- **Instrumentación** (queda en el juego, apagada salvo con el argumento):
  - `src/autoload/traza.gd` (`-- --traza=archivo.csv`): por fase, duración, frames, **frame más largo**, frames de más de
    50 y 100 ms y pipelines compilados; `paso` = tiempo de cada paso síncrono; `tiron` = cada frame de 200 ms o más con
    el último paso dado.
  - `src/bot/recorrido_transiciones.gd` (`-- --recorrido=transiciones --vueltas=5`): maneja el flujo real emitiendo las
    señales de cada pantalla. Recorrido: menú ↔ opciones, hangar, galería, récords, cinemáticas (ver una y saltarla),
    campañas; Jugar → cinemática inicial → briefing → Misión 1 → 5 s de vuelo → pausa → hangar → menú. La vuelta 1 entra
    por Jugar (campaña nueva); las vueltas 2 a 5, por Continuar. `--aporrear` repite cada pedido (mismo frame, 2 y 8
    frames después), salta las escenas en plena transición y pide reiniciar durante la carga.
- **Datos aparte**: `tools/medir_transiciones.sh <exe> <etiqueta> [--frio] [--vueltas=5] [--intro-entera] [--aporrear]`
  usa `logs/medicion/appdata-<etiqueta>` como APPDATA. La partida de Juan no se toca.
- **Frío** = primera ejecución de un ejecutable nuevo con la carpeta de datos vacía. **Caliente** = segunda ejecución,
  5 vueltas seguidas. Las trazas completas están en `docs/perf-transiciones/*.csv`.

Cada fase va desde que se pide el cambio hasta que la pantalla nueva está puesta y la transición terminó. Lo que el
jugador nota como "se traba" es el **frame más largo**: un frame de 1.000 ms es un segundo con la imagen congelada.

## Qué bloqueaba (medido)

| Causa | Dónde | Medido antes |
|---|---|---|
| La misión entera se construía en **un solo frame** (`Mision._ready`: rocas ~380 ms, campo ~400-700 ms, nave ~80-400 ms, primer tramo 30-680 ms) y después el precalentado creaba 18 enemigos y efectos en otro frame | briefing → misión | 1,0 a 2,3 s congelado en caliente; **16,1 s** en frío (13,8 s compilando shaders dentro de `_crear_combate`) |
| Al terminar o saltar una escena, lo siguiente (otra escena o la misión) se montaba **en ese mismo frame, sin transición**: se quedaba la última imagen congelada | cinemática inicial → briefing | 0,8 a 1,5 s congelado |
| La cinemática se construía con las hojas cerradas, pero la animación de abrir usaba un Tween: tras un frame largo recibía todo el tiempo de golpe y **se saltaba** (la pantalla aparecía de un salto) | pantalla previa → cinemática inicial | frame de 0,9 s (caliente) y 3,3 s (frío) seguido de un salto |
| `Transicion.cambiar()` **descartaba en silencio** cualquier pedido que llegara con otra transición en marcha | saltar una escena mientras se abre la transición (menú Cinemáticas; mismo patrón al saltar los cierres tras una misión) | **el juego se queda pegado** sin pantalla (reproducido en la build vieja: 60 s sin responder) |
| La transición solo tapaba los clics: teclado y mando seguían llegando a la pantalla que se iba y a la que entraba | cualquier cambio | doble toque = pedido repetido |
| Una escena ya vista se saltaba sola si el botón con que se llegó seguía pulsado | Despegar → briefing | la escena no se llegaba a ver |
| El precalentado (18 enemigos de muestra + efectos) se repetía en **cada** carga de misión | toda carga | 0,3 a 0,5 s de más cada vez |
| Compilación de shaders la primera vez que se ve cada cosa (la cachea el controlador de la tarjeta **por ejecutable**) | primera visita al hangar, primera escena, primera misión | 2,7 s / 3,3 s / 16 s |

No se encontró ningún `await` de una señal que pueda no llegar en el flujo de pantallas (el único `await` de señal de
`src/` fuera de herramientas es el del aviso de logros, sobre su propio Tween). Los `load()`/`preload` síncronos no
pesan: los recursos ya se piden en segundo plano al arrancar (`Precalentado`, `ResourceLoader.load_threaded_request`).
El tiempo se iba en **construir nodos por código** y en **compilar shaders**, no en leer disco.

## Qué se cambió

1. **Transición nueva** (`src/ui/transicion.gd`): máquina de estados propia (libre → cerrando → cerrada → abriendo),
   movida con tiempo real y con tope de 50 ms de animación por frame: siempre termina y nunca se salta. Un pedido que
   llega cerrando se pone en cola; con las hojas cerradas corre en el acto; abriendo, vuelve a cerrar y lo ejecuta.
   **Ningún pedido se pierde.** Mientras no esté libre, teclas, botones del mando y clics no llegan a las pantallas.
2. **Carga de misión por etapas** (`Mision`, `CampoAsteroides`, `Flujo`): la pantalla de carga sale en el acto y la
   misión se construye paso a paso debajo, un paso por frame; las rocas y las piezas del mundo se trocean a 13 ms por
   frame. El juego queda en pausa de carga hasta destaparla (nada corre a medio montar). Mismo orden y mismo azar que
   la construcción de golpe, que siguen usando el bot y las pruebas. Una sola carga aunque se pida varias veces.
3. **Final de escena por la transición** (`Flujo._reproducir_cinematica`): la última imagen se queda hasta que cierran
   las hojas y lo siguiente se monta con ellas cerradas.
4. **Precalentado repartido y una vez por sesión** (`Precalentado`): 3 enemigos de muestra por frame.
5. **Escenas**: el botón con que se llegó no las salta (hay que soltarlo una vez).
6. **Reiniciar misión** pasa por la transición y se ignora durante una carga.

No se alargó ninguna transición para tapar un bloqueo: la animación dura lo mismo (≈0,57 s de punta a punta).

## Antes y después — en caliente (5 vueltas, segunda ejecución)

Milisegundos. "Duración" = mediana de las 5 vueltas. "Frame más largo" = mediana / peor de las 5.

| Transición | Antes: duración | Antes: frame (mediana) | Antes: frame (peor) | Después: duración | Después: frame (mediana) | Después: frame (peor) |
|---|---|---|---|---|---|---|
| menu>opciones | 563 | 53 | 105 | 576 | 41 | 60 |
| opciones>menu | 573 | 50 | 58 | 577 | 45 | 49 |
| menu>hangar | 574 | 110 | 992 | 625 | 103 | 220 |
| hangar>menu | 576 | 62 | 169 | 577 | 55 | 64 |
| menu>galeria | 565 | 84 | 183 | 577 | 36 | 59 |
| galeria>menu | 569 | 44 | 48 | 576 | 42 | 46 |
| menu>records | 569 | 23 | 129 | 576 | 18 | 19 |
| records>menu | 569 | 39 | 53 | 577 | 43 | 44 |
| menu>cinematicas | — | — | — | 573 | 14 | 15 |
| cinematicas>escena | — | — | — | 644 | 99 | 250 |
| escena>cinematicas | — | — | — | 573 | 18 | 21 |
| cinematicas>menu | — | — | — | 577 | 50 | 51 |
| menu>campanas | 566 | 25 | 304 | 576 | 24 | 28 |
| campanas>cine_intro | 1317 | 882 | 882 | 648 | 114 | 114 |
| cine_intro>briefing_m1 | 1555 | 1547 | 1547 | 577 | 25 | 25 |
| campanas>hangar | 570 | 101 | 283 | 618 | 94 | 105 |
| hangar>briefing_m1 | 594 | 106 | 1043 | 628 | 95 | 103 |
| briefing_m1>mision | 1163 | 1027 | 2341 | 1364 | 137 | 152 |
| mision:vuelo_5s | 5000 | 13 | 45 | 5000 | 10 | 12 |
| mision>pausa | 28 | 31 | 65 | 17 | 19 | 22 |
| pausa>hangar | 641 | 222 | 606 | 682 | 157 | 167 |

Lo importante:
- **briefing → misión**: frame más largo de **1.027 ms (peor 2.341) a 137 ms (peor 152)**. La carga dura parecido (1,2 s
  → 1,4 s), pero ahora con la pantalla de carga animándose en vez de la imagen congelada.
- **cinemática inicial → briefing**: de **1.547 ms congelado a 25 ms**.
- **pantalla previa → cinemática inicial**: de **882 ms a 114 ms**, y la apertura ya no se salta.
- Menús: sin cambios de duración; desaparecen los picos sueltos (hangar 992 → 220, campañas 304 → 28).
- Los 100-240 ms que quedan en hangar, escenas y pausa → hangar ocurren **con las hojas cerradas** (se construye la
  pantalla): no se ven.

## Antes y después — 5 veces seguidas en la misma ejecución (vueltas 2 a 5 de la corrida en frío)

| Transición | Antes: duración | Antes: frame (mediana) | Antes: frame (peor) | Después: duración | Después: frame (mediana) | Después: frame (peor) |
|---|---|---|---|---|---|---|
| menu>opciones | 566 | 46 | 220 | 589 | 65 | 93 |
| opciones>menu | 570 | 48 | 81 | 578 | 53 | 68 |
| menu>hangar | 577 | 94 | 203 | 668 | 143 | 192 |
| hangar>menu | 570 | 80 | 374 | 599 | 77 | 114 |
| menu>galeria | 563 | 37 | 41 | 570 | 48 | 58 |
| galeria>menu | 569 | 39 | 134 | 575 | 42 | 56 |
| menu>records | 561 | 29 | 32 | 577 | 16 | 28 |
| records>menu | 564 | 41 | 53 | 574 | 49 | 58 |
| menu>cinematicas | — | — | — | 575 | 14 | 21 |
| cinematicas>escena | — | — | — | 659 | 103 | 189 |
| escena>cinematicas | — | — | — | 572 | 23 | 29 |
| cinematicas>menu | — | — | — | 576 | 47 | 76 |
| menu>campanas | 564 | 30 | 32 | 574 | 27 | 35 |
| campanas>cine_intro | — | — | — | — | — | — |
| cine_intro>briefing_m1 | — | — | — | — | — | — |
| campanas>hangar | 604 | 166 | 216 | 651 | 127 | 234 |
| hangar>briefing_m1 | 606 | 149 | 360 | 676 | 147 | 188 |
| briefing_m1>mision | 1513 | 1376 | 1815 | 1723 | 188 | 335 |
| mision:vuelo_5s | 5007 | 56 | 90 | 5004 | 12 | 15 |
| mision>pausa | 22 | 30 | 38 | 22 | 23 | 31 |
| pausa>hangar | 700 | 242 | 326 | 759 | 240 | 332 |

Repetir el recorrido no degrada nada: la quinta vuelta tarda lo mismo que la segunda (ver las trazas).

## Antes y después — en frío (primera ejecución de un ejecutable nuevo, vuelta 1)

| Transición | Antes: duración | Antes: frame (mediana) | Antes: frame (peor) | Después: duración | Después: frame (mediana) | Después: frame (peor) |
|---|---|---|---|---|---|---|
| menu>opciones | 568 | 57 | 57 | 623 | 97 | 97 |
| opciones>menu | 562 | 45 | 45 | 593 | 57 | 57 |
| menu>hangar | 3113 | 2655 | 2655 | 4459 | 3934 | 3934 |
| hangar>menu | 572 | 100 | 104 | 596 | 74 | 74 |
| menu>galeria | 563 | 93 | 93 | 609 | 85 | 85 |
| galeria>menu | 571 | 37 | 37 | 579 | 53 | 53 |
| menu>records | 575 | 27 | 27 | 577 | 25 | 25 |
| records>menu | 574 | 41 | 41 | 574 | 51 | 51 |
| menu>cinematicas | — | — | — | 583 | 23 | 23 |
| cinematicas>escena | — | — | — | 5066 | 4503 | 4503 |
| escena>cinematicas | — | — | — | 575 | 28 | 28 |
| cinematicas>menu | — | — | — | 586 | 61 | 61 |
| menu>campanas | 567 | 27 | 27 | 572 | 49 | 49 |
| campanas>cine_intro | 3814 | 3325 | 3325 | 4277 | 3723 | 3723 |
| cine_intro>briefing_m1 | 824 | 812 | 812 | 570 | 40 | 40 |
| campanas>hangar | — | — | — | — | — | — |
| hangar>briefing_m1 | — | — | — | — | — | — |
| briefing_m1>mision | 21864 | 16119 | 16119 | 8515 | 5494 | 5494 |
| mision:vuelo_5s | 5005 | 175 | 175 | 5002 | 18 | 18 |
| mision>pausa | 81 | 45 | 45 | 67 | 28 | 28 |
| pausa>hangar | 855 | 416 | 416 | 766 | 242 | 242 |

- **briefing → misión en frío**: de **16,1 s congelado (21,9 s en total, sin nada en pantalla)** a 5,5 s (8,5 s en
  total, con la pantalla de carga puesta). En otra corrida en frío del código nuevo (`frio2.csv`): 4,1 s.
- **Lo que NO se arregló**: la primera vez que se ve cada cosa (hangar, primera escena, primera misión) el controlador
  de la tarjeta compila sus shaders y ese frame dura 2 a 5 s. Pasa **una sola vez por ejecutable y controlador**: en
  la segunda ejecución ya no está (tabla en caliente). No se puede entregar hecho: la caché es del controlador, no de
  la carpeta del juego (comprobado: con la carpeta de datos vacía pero el ejecutable ya usado, la primera visita al
  hangar tarda 0,2 s; con la caché de shaders de Godot ya copiada pero en una tarjeta que nunca había corrido ese
  ejecutable —la Iris Xe—, tarda 5 s). El horneado de shaders de la exportación de Godot no actúa en exportación sin pantalla y no cubre materiales
  creados por código. Queda propuesto: una pantalla "Preparando gráficos (solo la primera vez)" que recorra hangar,
  una escena y una misión antes del menú.
- Cortes de plano de la cinemática inicial en frío (frame más largo por plano, ms). Antes: plano_1=27 plano_2=102 plano_3=29 plano_4=439 plano_5=39 plano_6=174 plano_7=33 plano_8=63 plano_9=19. Después:
  plano_1=10 plano_2=11 plano_3=14 plano_4=635 plano_5=33 plano_6=10 plano_7=39 plano_8=11 plano_9=10. El corte al plano 4 sigue dando un tirón la primera vez (compila shaders del escenario nuevo).

## Arranque (hasta que corre el primer script)

| | Antes | Después |
|---|---|---|
| 5 arranques seguidos en caliente | 4,5 · 3,8 · 3,6 · 3,8 · 3,8 s | 4,2 · 3,6 · 3,6 · 3,7 · 3,6 s |
| Primera ejecución de un ejecutable nuevo | 19,0 s | 8,7 s |

El arranque no cambió (no se tocó): la diferencia en frío es ruido de la primera ejecución (antivirus y controlador).
Hubo **un** arranque de 105 s en la build de antes (`antes-caliente.csv`), justo después de cerrar la corrida en frío;
no se repitió en 12 arranques más y no se pudo explicar: queda anotado, no arreglado.

## Varios intentos seguidos sin quedarse pegado

| Prueba | Build de antes | Build de después |
|---|---|---|
| Recorrido normal, 5 vueltas (frío y caliente) | llega a todo | llega a todo |
| Recorrido **aporreando**, 5 vueltas (`--aporrear`) | **PEGADO en la vuelta 1**: al saltar una escena del menú Cinemáticas con la transición abriéndose, el pedido de volver se descarta y el juego queda sin pantalla (60 s, `antes-aporreo.csv`) | 5 de 5 vueltas, 0 fallos, **una** misión montada en cada carga (`despues-aporreo.csv`) |

## Pruebas automáticas

`tests/test_transiciones.gd` (10 pruebas, corren en `tools/check.sh`): la transición siempre termina y ejecuta cada
acción una vez; no pierde pedidos hechos cerrando, dentro de otra acción ni abriendo; aguanta 40 pedidos seguidos con
frames irregulares; da al menos 2 frames a la pantalla nueva antes de abrir; tapa la entrada mientras dura; la misión
por etapas sale idéntica a la de golpe (M1 y M5: tramos, rocas, piezas, formas, enemigos, azar, posición de la nave);
se puede quitar a media carga; el flujo monta una sola misión aunque se pida 3 veces y suelta la pausa de carga;
cancelar la carga 5 veces en distintos momentos deja el menú limpio; el botón de llegada no salta la escena.

## Pendiente

- Pantalla "Preparando gráficos" para la primera ejecución (compilación de shaders del controlador).
- `mision.rocas_tramo_N` (140-240 ms por tramo) no está troceado: es el frame más largo que queda en la carga.
- El arranque de 105 s visto una vez.
