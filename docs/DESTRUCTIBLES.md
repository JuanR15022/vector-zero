# Obstáculos destructibles (v1.2)

Algunos obstáculos (no todos) se rompen a tiros para abrir paso en línea recta: rocas flotantes, asteroides chicos, restos, módulos
débiles y tapones agrietados que cierran una boca de pasaje estrecho.

## Cómo se distinguen
Material propio (`mundo_destructible.gdshader`, `Materiales.destructible`): el tono del material del mundo, pero con una red de
grietas emisivas que **laten** y un halo en el borde que se ve de lejos. Color de grieta por mundo (`DatosDestructibles.ESTILO`).
Cuanto más dañado, más brilla y más rápido late. La geometría normal del mundo nunca brilla ni late.

## Qué pasa al dañarlo
- Es un `StaticBody3D` de la capa MUNDO con `salud` (`Destructible`): el rayo del pool de proyectiles y el del misil lo encuentran
  igual que a una roca y le aplican `Salud.recibir`. Los disparos y misiles enemigos no le hacen nada (`ignora_bando`).
- Cada cuarto de vida perdido suelta esquirlas y chispas. Misiles del jugador: impacto directo + daño de área
  (`Destructible.explosion_en`, llamado desde `Misil._detonar`). Explosiones medianas y grandes (`Explosiones.crear`) también.
- Al romperse (vida 0) no se libera el nodo: se apaga. Fragmentos con física propia (`Fragmentos`: arrays + un MultiMesh, sin
  RigidBody; tope por preset 48/96/160 y se borran solos a los ~2,6 s), polvo, chispas, anillo y luz breve
  (`EfectosMundo.rotura_destructible`), sonido (`roca_rompe`/`roca_agrieta`), puntaje pequeño si lo rompe el jugador.
- Escombros: una pasada por los enemigos (O(enemigos) por rotura) pone en cola un golpe por `Salud.recibir` que llega
  distancia / velocidad segundos después (tope de pendientes); los destructibles vecinos reciben una fracción (reacción en
  cadena corta) y la nave solo si está encima y lo rompió ella.

## Dónde hay (todo con azar propio `rng_destruct`; no toca `Juego.rng` ni la geometría de siempre)
- Rocas pequeñas que ya ponía el generador (`GeneradorMundo.roca`, radio 4-15 m): una fracción se marca `"destructible"`; siguen en
  `piezas` tal cual (las pruebas de rutas libres las siguen viendo) y `CampoAsteroides` las dibuja como `Destructible`.
- Rocas sueltas de las zonas y del borde del raíl (`campo.rocas`): igual, salvo las que están dentro del corredor del raíl.
- Extras en espacio libre: en cada zona abierta y al lado del raíl (fuera del corredor y de la banda de torretas), con el estilo del
  mundo (roca, bloque, módulo, octaedro). No están en `piezas`.
- Tapones: en una boca de algunos pasajes cerrados (túnel, arco, desfiladero): el atajo se abre a tiros. No están en `piezas`.
- Nunca en la ruta obligatoria: las mismas reservas que cualquier pieza (corredor del raíl, rutas del bot, blancos, Núcleos, rescate,
  portal, apariciones). Sin destructibles: la pista de persecución, la escena de prueba y las arenas de jefe.
- Tope por misión: `DatosDestructibles.MAX_POR_MISION` (tapones y extra primero).

## Bot
`ControlBot._destructible_a_romper`: si no persigue a nadie, la ruta apunta hacia él, lo alcanza a romper antes de llegar
(`BOT_DPS`) y sin él el camino queda libre, dispara y sigue recto (sin turbo). Si no, esquiva como siempre.

Pruebas: `tests/test_destructibles.gd`.
