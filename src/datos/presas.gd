class_name DatosPresas
extends RefCounted
## v1.2 · TÚ PERSIGUES: aeronaves que HUYEN y el jugador las caza. La IA de presa (Presa) usa el nivel de pilotaje de la
## v1.1 (DatosPilotaje: novato / medio / as) para decidir cómo escapa:
##   novato: va recto a su salida con vaivén nervioso, tarda en reaccionar, casi no usa bengalas y a veces se estrella
##           contra el terreno (derribo del jugador con el bono MANIOBRA).
##   medio:  rompe (quiebre) cuando lo apuntan, suelta bengalas ante los misiles, usa algún pasaje estrecho y pide refuerzos.
##   as:     usa los pasajes estrechos de la zona, bengalas al verse fijado, tijeras, vueltas y turbo de huida; pide refuerzos.
## Todo escapa a un PUNTO DE ESCAPE (borde de la zona, a través de rutas intermedias): si llega, se va. Todos los números
## de balance de la huida, las recompensas y el desafío de cacería viven aquí.

const NIVELES: Array[StringName] = [&"novato", &"medio", &"as"]
## Tipo de enemigo de cada nivel (el mismo que usa DatosPilotaje.POR_TIPO: Aguijón, Lanza y Espectro).
const TIPO_POR_NIVEL: Dictionary = {&"novato": &"caza", &"medio": &"interceptor", &"as": &"espectro"}

## velocidad / giro: factores sobre los de su tipo. reaccion: s que tarda en reaccionar al verse acosado. acoso: distancia (m)
## a la que se siente perseguido. vaiven (rad) y vaiven_hz: error de rumbo nervioso. fuga: peso (0-1) de alejarse del
## jugador frente a seguir su ruta. quiebre_*: maniobra evasiva si lo apuntan de cerca (enfriamiento, duración, alcance, cono
## del jugador). tijera: quiebres seguidos a lados alternos. vuelta_*: pirueta vertical (0 = no la usa). turbo_*: arranque de
## velocidad (factor, duración, enfriamiento). bengalas: probabilidad de soltarlas ante un misil. bengalas_fijado: las suelta
## al verse fijado. pasaje: probabilidad de escapar por un pasaje estrecho de la zona (pasaje_alcance m). refuerzos: veces que
## pide ayuda (refuerzos_tras: s acosado antes de pedirla, refuerzos_vida: o al bajar de esta fracción de vida).
const FICHAS: Dictionary = {
	&"novato": {"velocidad": 0.95, "giro": 0.8, "reaccion": 1.2, "acoso": 220.0, "vaiven": 0.34, "vaiven_hz": 1.7, "fuga": 0.35,
		"quiebre_cd": 6.0, "quiebre_dur": 0.9, "quiebre_alcance": 150.0, "quiebre_cono": 0.5, "tijera": 0,
		"vuelta_cd": 0.0, "turbo_factor": 1.0, "turbo_dur": 0.0, "turbo_cd": 0.0,
		"bengalas": 0.15, "bengalas_fijado": false, "pasaje": 0.0, "pasaje_alcance": 0.0,
		"refuerzos": 0, "refuerzos_tras": 0.0, "refuerzos_vida": 0.0},
	&"medio": {"velocidad": 1.0, "giro": 1.0, "reaccion": 0.55, "acoso": 260.0, "vaiven": 0.1, "vaiven_hz": 1.2, "fuga": 0.55,
		"quiebre_cd": 4.2, "quiebre_dur": 0.85, "quiebre_alcance": 190.0, "quiebre_cono": 0.42, "tijera": 0,
		"vuelta_cd": 11.0, "turbo_factor": 1.1, "turbo_dur": 1.4, "turbo_cd": 9.0,
		"bengalas": 0.7, "bengalas_fijado": false, "pasaje": 0.45, "pasaje_alcance": 520.0,
		"refuerzos": 1, "refuerzos_tras": 14.0, "refuerzos_vida": 0.45},
	&"as": {"velocidad": 0.88, "giro": 1.25, "reaccion": 0.15, "acoso": 300.0, "vaiven": 0.0, "vaiven_hz": 1.0, "fuga": 0.7,
		"quiebre_cd": 3.0, "quiebre_dur": 0.75, "quiebre_alcance": 230.0, "quiebre_cono": 0.38, "tijera": 2,
		"vuelta_cd": 8.0, "turbo_factor": 1.28, "turbo_dur": 1.6, "turbo_cd": 7.0,
		"bengalas": 0.95, "bengalas_fijado": true, "pasaje": 0.9, "pasaje_alcance": 700.0,
		"refuerzos": 2, "refuerzos_tras": 10.0, "refuerzos_vida": 0.55},
}

## Refuerzos que pide cada nivel (grupos {"tipo", "cantidad"}; salen por detrás de la presa, lejos del jugador).
const REFUERZOS: Dictionary = {
	&"medio": [{"tipo": &"enjambre", "cantidad": 3}],
	&"as": [{"tipo": &"caza", "cantidad": 2}, {"tipo": &"interceptor", "cantidad": 1}],
}
## Cuánto lo ayudan los refuerzos de la segunda petición (as): una salva más pequeña.
const REFUERZOS_SEGUNDA: Array[Dictionary] = [{"tipo": &"enjambre", "cantidad": 3}]

## Ruta de huida: puntos intermedios antes del escape (cada uno a esta fracción del límite de la zona, mínimo entre ellos
## en m), radio (m) a partir del cual "llega" y se va, y distancia de aparición al jugador (mínimo y máximo, m).
const RUTA: Dictionary = {"intermedios": 2, "fraccion_min": 0.35, "fraccion_max": 0.7, "separacion_min": 260.0,
	"escape_fraccion": 0.78, "llegada": 45.0, "aparicion_min": 300.0, "aparicion_max": 520.0, "intentos": 24, "libre": 26.0}
## Pasaje: aproximación (m antes de la boca), radio para dar por alcanzado un punto, tiempo máximo atravesándolo (s) y
## espera hasta intentar otro (s).
const PASAJE: Dictionary = {"aproximacion": 90.0, "llegada": 24.0, "tiempo_max": 14.0, "espera": 10.0}
## Maniobras: velocidad extra en un quiebre, giro extra en quiebre y vuelta, vuelta (duración, distancia a la que la usa, fracción
## de subida antes de dejarse caer), segundos sin avanzar que cuentan como atasco, enfriamiento entre peticiones de refuerzos y
## dónde salen (m detrás de la presa y m entre ellos), y espera antes de buscar su primer pasaje.
const MANIOBRA: Dictionary = {"quiebre_velocidad": 1.08, "giro_maniobra": 1.8, "vuelta_dur": 1.5, "vuelta_alcance": 120.0,
	"vuelta_subida": 0.55, "atasco": 10.0, "refuerzo_cd": 8.0, "refuerzo_atras": 40.0, "refuerzo_lado": 55.0, "pasaje_primera_espera": 4.0}
## Fracción de la distancia de acoso por debajo de la cual un choque suyo contra el terreno cuenta como maniobra del jugador.
const ACOSO_MANIOBRA: float = 0.75

## Recompensa por derribar a la presa antes de que escape: puntos de bono (sin multiplicador) y créditos. Los créditos de
## la campaña se pagan completos la primera vez y al `REPETIDA` % las siguientes.
const RECOMPENSA: Dictionary = {
	&"novato": {"puntos": 600, "creditos": 80},
	&"medio": {"puntos": 1000, "creditos": 140},
	&"as": {"puntos": 1600, "creditos": 240},
}
const REPETIDA: float = 0.5
## Tiempo (s) que la presa tiene para escapar por nivel, retraso del primer aviso y reintentos si la retiran (reaparecer).
const TIEMPO_ESCAPE: Dictionary = {&"novato": 70.0, &"medio": 80.0, &"as": 90.0}
const REINTENTO_ESPERA: float = 6.0
const REINTENTOS_MAX: int = 2

## Objetivo opcional de cacería en la campaña: se define en cada misión (datos/misiones/mN.gd, objetivo "caceria" con
## "presa": {"nivel", "aparece"}); el texto del HUD sale de "OBJ_CACERIA_<NIVEL>" y "aparece" son los segundos desde que se
## entra a la zona abierta.

## Desafío de vuelo libre "Cacería de Presas" (id &"caceria" en DatosDesafios.IDS): tres presas seguidas (novato, medio y as)
## con su tiempo; si una escapa se empieza de nuevo (hasta `intentos`). El récord es el tiempo total de la cacería.
const DESAFIO: Dictionary = {
	"inicio": 25.0,
	"espera_reintento": 20.0,
	"entre_presas": 4.0,
	"intentos": 3,
	"etapas": [{"nivel": &"novato", "tiempo": 60.0}, {"nivel": &"medio", "tiempo": 70.0}, {"nivel": &"as", "tiempo": 85.0}],
}


static func existe(nivel: StringName) -> bool:
	return FICHAS.has(nivel)


static func ficha(nivel: StringName) -> Dictionary:
	return FICHAS.get(nivel, FICHAS[&"medio"])


static func tipo_de(nivel: StringName) -> StringName:
	return StringName(TIPO_POR_NIVEL.get(nivel, &"caza"))


static func recompensa(nivel: StringName) -> Dictionary:
	return RECOMPENSA.get(nivel, RECOMPENSA[&"novato"])


static func tiempo_escape(nivel: StringName) -> float:
	return float(TIEMPO_ESCAPE.get(nivel, 70.0))
