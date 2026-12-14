# Pruebas para Juan · VECTOR ZERO v1.6 (antes del 3 dic)

Cinco pruebas cortas que solo puedes hacer tú: con el mando de verdad, frente al PC o con tus oídos. Todo lo demás ya se
comprobó en automático (`tools/check.sh`, el bot y las pruebas; detalle en docs/PROGRESO.md). Si algo falla, una línea en
el traspaso (`## Mensajes de Juan`) basta: qué hiciste, qué esperabas y qué pasó.

**Abrir el juego:** el acceso directo de siempre (ya apunta a la v1.6, `build\VECTOR-ZERO.exe`). La v1.5 quedó en
`build\anteriores\`. Tu partida tiene copia en
`%APPDATA%\Godot\app_userdata\VECTOR ZERO-copias\2026-11-29-antes-auditoria`.

## 1. Mando en los menús (5 min) · tu mando físico
Lo que se arregló (B-063): el stick que "sube y baja solo", la cruceta que no repetía, las diagonales que no navegaban y
el menú que seguía navegando solo al desconectar el mando. **Todo esto se probó emulado, nunca con un mando real.**
1. Menú principal: empuja el stick hacia abajo y suéltalo de golpe, 10 veces. Cada empujón baja **una** opción; nunca
   sube sola de vuelta.
2. Mantén el stick abajo 2 s: baja una, espera un poco y luego repite seguido. Haz lo mismo con la **cruceta** mantenida.
3. Opciones: recorre las pestañas y los deslizadores con stick y cruceta; vuelve con Círculo/B.
4. En vuelo, pausa (Options/Start), muévete por la pausa y **ciérrala con Círculo/B**: la nave NO debe hacer un tonel al
   volver (B-064).
5. Desconecta el mando con el stick inclinado (o apágalo) en un menú: el foco se queda quieto. Vuelve a conectarlo:
   responde sin reiniciar el juego. Repite en vuelo: al reconectar, la nave no queda girando sola.
6. Tienda del comerciante (en una misión con créditos): compra una oferta del medio. El foco pasa a la siguiente, no a
   la primera (B-065).

## 2. Voces nuevas con ElevenLabs (2–3 min) · tus oídos
Ponte audífonos y reproduce estos clips en orden. Cada fila muestra la misma escena con música, efectos y subtítulos.

| Escena | 1. ElevenLabs | 2. Piper (v1.5) | 3. Kokoro |
|---|---|---|---|
| Hangar de la misión 1 (20 s por clip) | [Abrir](muestra-voces/hangar_m1_elevenlabs.mp4) | [Abrir](muestra-voces/hangar_m1_actual.mp4) | [Abrir](muestra-voces/hangar_m1_nueva.mp4) |
| Cierre de la misión 1 (27–29 s por clip) | [Abrir](muestra-voces/cierre_m1_elevenlabs.mp4) | [Abrir](muestra-voces/cierre_m1_actual.mp4) | [Abrir](muestra-voces/cierre_m1_nueva.mp4) |

Al escuchar a Clara, Mateo, Ábaco y Méndez, fíjate en la actuación, las pausas, si se entiende la voz sobre la música y
si el subtítulo acompaña la frase. Si algo te molesta, deja el personaje, el minuto del clip y una frase sobre qué pasó
en «Mensajes de Juan» del traspaso. Las líneas 08–10 de `docs/muestra-voces/` son de radio si quieres comparar también los avisos cortos.

## 3. El primer jefe (5 min) · frente al PC
Taladro-K7 era "demasiado fácil y no hace nada especial". Ahora tiene tres fases con ataques propios y cada ataque se
avisa en pantalla (cartel con su nombre), con un sonido propio y con la voz del copiloto (B-060, B-061).
1. Juega la Misión 1 hasta el jefe (o elígela en el selector si ya la pasaste).
2. Mira si entiendes qué va a hacer antes de que lo haga: el rayo del taladro que barre, cuando se entierra y reaparece,
   y la embestida de la última fase.
3. Choca a propósito contra el casco, despacio y con turbo: rebotas y te hace daño; no lo atraviesas ni te quedas
   trabado dentro (B-059).
4. Dime: ¿muy difícil, bien o todavía fácil? Medido con el bot: 47 s de pelea con la nave de serie (antes 27 s).

## 4. Transiciones (3 min) · frente al PC
Lo que se arregló (bloque 1): tirones y cuelgues al cambiar de pantalla, sobre todo de la pantalla previa a la
cinemática de la primera misión.
1. Abre el juego en frío (recién encendido el PC, si puedes). Entra y sal de Opciones, del selector y del hangar 5 veces.
2. Entra a la Misión 1 desde el menú: la pantalla previa y la cinemática deben fluir sin congelarse.
3. Pulsa Aceptar varias veces seguidas durante una transición: no debe cargar dos veces ni quedarse pegado.
Tabla de lo medido, antes y después, en `docs/PERF-TRANSICIONES.md`.

## 5. Naves que ya no se atraviesan (2 min) · frente al PC
1. En la cinemática inicial y en la del final de la Misión 1 (el jefe cae), mira que ninguna nave atraviese a otra
   (B-058).
