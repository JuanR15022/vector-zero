class_name DatosSigilo
extends RefCounted
## v1.4 · SIGILO en vuelo libre: si la geometría del mundo (roca, cueva, cañón, estructura) corta la línea entre un enemigo y
## la nave, ese enemigo pierde el rastro al cabo de PERDER_T s, va al último punto donde la vio y la BUSCA con un patrón en
## anillos; la redescubre al recuperar la línea de visión o si la nave dispara cerca. Los misiles enemigos pierden el blanco
## si la cobertura corta su línea. Lógica: src/enemigos/sigilo.gd (detector, uno por nave), src/enemigos/busqueda.gd
## (patrón de búsqueda) y src/combate/misil.gd. En raíl no se aplica. Jefes, sus partes, VESPER, presas, minas y proyectiles
## interceptables no pierden nunca el rastro (los jefes no rompen sus fases; la cobertura sí para sus disparos y misiles).

## Frecuencia (Hz) a la que se revisa la línea de visión de CADA enemigo (un rayo por enemigo y revisión, repartidos).
const HZ: float = 8.0
## Segundos sin línea de visión para perder el rastro.
const PERDER_T: float = 1.6
## Un caza que ya va persiguiendo a la nave (pegado a su cola) aguanta este tiempo sin verla antes de perderla.
const PERDER_PERSIGUIENDO: float = 3.5
## Tipos que no pierden nunca el rastro.
const FIRMES: Array[StringName] = [&"vesper", &"parte_jefe", &"mina", &"orbe", &"misil_fragata", &"esfera", &"roca_jefe",
	&"torreta_fragata"]
## Tipos que salen a buscar (el resto, sin rastro, solo deja de apuntar y de disparar).
const BUSCADORES: Array[StringName] = [&"caza", &"enjambre", &"interceptor", &"espectro", &"kamikaze", &"divisor", &"divisor_cria"]
## Búsqueda: factor de su velocidad, radio del primer anillo (m), cuánto crece cada vuelta (m), radio máximo, puntos por
## vuelta, distancia a la que da un punto por alcanzado (m) y altura que alterna entre puntos (m).
const BUSCAR_VELOCIDAD: float = 0.8
const BUSCAR_RADIO: float = 55.0
const BUSCAR_CRECE: float = 30.0
const BUSCAR_RADIO_MAX: float = 190.0
const BUSCAR_PUNTOS: int = 5
const BUSCAR_LLEGADA: float = 22.0
const BUSCAR_ALTO: float = 18.0
## Segundos como mucho yendo a un mismo punto (si no llega, pasa al siguiente) y alcance de la sonda de rocas (m).
const BUSCAR_PUNTO_T: float = 7.0
const BUSCAR_SONDA: float = 45.0
## Disparar delata: los enemigos a menos de OIDO m recuperan el rastro (y saben dónde está la nave).
const OIDO: float = 420.0
## Al redescubrir, un enemigo no ataca al instante: espera mínima antes de su siguiente ataque (s).
const REACCION: float = 0.7
## Misiles enemigos: cada cuántos ticks revisan su línea y segundos sin línea para perder el blanco.
const MISIL_CADA: int = 6
const MISIL_PERDER_T: float = 0.35
## El HUD muestra "DETECTADO" estos segundos al ser redescubierto.
const AVISO_DETECTADO: float = 1.6
## Bot: se esconde con el escudo a cero y el casco por debajo de BOT_CASCO, si encuentra cobertura a menos de BOT_RADIO m
## (prueba BOT_DIRECCIONES direcciones y los BOT_ENEMIGOS enemigos más cercanos); se queda como mucho BOT_ESPERA_MAX s o
## hasta recuperar BOT_ESCUDO_SALIR de escudo, y no lo repite hasta pasados BOT_ENFRIAMIENTO s.
const BOT_CASCO: float = 0.55
const BOT_RADIO: float = 90.0
const BOT_DIRECCIONES: int = 8
const BOT_ENEMIGOS: int = 4
const BOT_ESPERA_MAX: float = 9.0
const BOT_ESCUDO_SALIR: float = 0.6
const BOT_ENFRIAMIENTO: float = 25.0
## Bot: sobrevuela para apuntar a un blanco fijo a menos de esta distancia (m) si no hay enemigos cerca ni misil encima.
const BOT_HOVER_FIJO: float = 170.0
## ...y solo con el cielo despejado: ningún enemigo a menos de esto (m). Quieto ante una Cañonera es un blanco fácil.
const BOT_HOVER_DESPEJADO: float = 450.0

## Estados que lee el HUD (IndicadorSigilo) y emite Eventos.sigilo_cambio.
const LIBRE: StringName = &"libre"
const DETECTADO: StringName = &"detectado"
const CUBIERTO: StringName = &"cubierto"
const BUSCADO: StringName = &"buscado"
const OCULTO: StringName = &"oculto"
