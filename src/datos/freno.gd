class_name DatosFreno
extends RefCounted
## v1.4 · FRENO LIBRE y SOBREVUELO (hover). El freno ya no gasta la barra de turbo ni se bloquea: se puede frenar siempre,
## también disparando o con la barra vacía. Contrapeso (no bloquea nada): frenar mucho rato CALIENTA los frenos y, con ellos
## calientes, la nave tarda más en recuperar velocidad al soltar. Lógica en src/nave/vuelo.gd.
## SOBREVUELO: mantener el freno A FONDO en vuelo libre detiene la nave y la deja suspendida; el stick sigue girando (con
## calma), se puede desplazar despacio de lado y en vertical (ControlFuente.deriva) y avanzar a paso lento con freno + turbo.
## Se sale soltando el freno: el motor arranca en frío (acelera desde cero y el turbo no entra hasta que termina el arranque).

## Calor de los frenos (0..1): segundos frenando en marcha para llenarlo y segundos sin frenar para enfriarlo del todo.
## (Con 5 s / 3,5 s / 0,7 el bot, que frena a ráfagas junto a los jefes, no acababa con el jefe 3: solo debe pesar el
## frenazo largo de verdad.)
## CALOR_GRACIA: los primeros segundos de cada frenada no calientan (un frenazo normal, o las ráfagas del bot, salen gratis).
const CALOR_GRACIA: float = 2.5
const CALOR_LLENAR: float = 8.0
const CALOR_ENFRIAR: float = 2.0
## Con los frenos al rojo (calor 1) la aceleración al recuperar velocidad pierde esta fracción (0,6 = acelera al 40 %).
const CALOR_PERDIDA: float = 0.6
## Calor desde el que el HUD avisa "FRENOS CALIENTES".
const CALOR_AVISO: float = 0.6

## Sobrevuelo: presión mínima del gatillo para contar como "a fondo" y segundos sosteniéndolo para entrar.
const HOVER_PRESION: float = 0.9
const HOVER_SOSTENER: float = 0.9
## Con el stick más allá de esto (viraje cerrado frenando) la carga del sobrevuelo no sube: no se entra sin querer.
const HOVER_STICK_MAX: float = 0.6
## La carga para entrar se pierde a este ritmo (1/s) al aflojar el freno antes de tiempo.
const HOVER_DESCARGA: float = 3.0
## Frenada final hasta detenerse (m/s²) y factor del giro mientras se sobrevuela ("con calma").
const HOVER_FRENADA: float = 45.0
const HOVER_GIRO: float = 0.6
## Desplazamiento lento lateral / vertical (m/s) y su respuesta (1/s); avance a paso lento con freno + turbo (m/s).
const HOVER_DERIVA: float = 13.0
const HOVER_DERIVA_RESPUESTA: float = 5.0
const HOVER_AVANCE: float = 15.0
## Inclinación visual al desplazarse de lado (rad).
const HOVER_ALABEO: float = 0.22
## Al salir: segundos de arranque en frío (la aceleración sube de ARRANQUE_FACTOR a 1 y el turbo espera a que termine).
const ARRANQUE_T: float = 1.2
const ARRANQUE_FACTOR: float = 0.12
## Presión de freno que usa el bot para sus frenadas tácticas (por debajo de HOVER_PRESION: no entra en sobrevuelo sin querer).
const BOT_PRESION: float = 0.8
