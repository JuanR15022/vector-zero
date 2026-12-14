class_name DatosPilotaje
extends RefCounted
## v1.1 · Perseguidores contra el terreno. Nivel de pilotaje de cada enemigo que persigue al jugador y cómo reacciona
## cuando este se mete por un sitio estrecho (cañón, túnel, entre rocas, bajo una estructura):
## - novato: sondas cortas, reacciona tarde y con pulso nervioso; a veces duda y pierde la fijación, a veces entra y se
##   estrella (derribo del jugador con el bono MANIOBRA).
## - medio: frena, rodea por encima o por un lado y vuelve a buscar al jugador con retraso.
## - as (y jefes): sigue el mismo hueco por la estela del jugador o esquiva con maniobras; casi nunca se estrella.
## Nadie atraviesa paredes: todo contacto es un choque (según la probabilidad del nivel) o un roce que lo desvía.

const NIVELES: Array[StringName] = [&"novato", &"medio", &"as"]
## Nivel por tipo de enemigo (los que no aparecen no persiguen). Los jefes cuentan como ases.
const POR_TIPO: Dictionary = {&"caza": &"novato", &"enjambre": &"novato", &"kamikaze": &"novato", &"interceptor": &"medio",
	&"espectro": &"as", &"divisor": &"novato", &"divisor_cria": &"novato", &"vesper": &"as"}
const NIVEL_JEFE: StringName = &"as"

## sonda_tiempo / sonda_min: alcance de la sonda frontal (s de vuelo a su velocidad, con un mínimo en m).
## palpadores: sondas diagonales (lados, arriba, abajo) además de la frontal. margen: holgura lateral que busca (m).
## reaccion: s que tarda en hacer caso a un obstáculo en un sitio estrecho (reaccion_abierto: en campo abierto).
## peso_evasion: cuánto manda la normal del obstáculo sobre su rumbo.
## error: amplitud (m) del vaivén de su puntería al seguir la cola en un sitio estrecho (error_abierto: factor fuera).
## prob_dudar: al ver al jugador meterse por lo estrecho, probabilidad de no atreverse (rompe y pierde la fijación).
## prob_choque: probabilidad de estrellarse al tocar geometría persiguiendo en un sitio estrecho (si no, roza y se
## desvía); prob_choque_abierto: lo mismo en campo abierto.
## rodea: frena y rodea (rodeo_freno: factor de velocidad; rodeo_desvio: m por encima/al lado; rodeo_cola: s que sigue
## rodeando tras salir el jugador). rastro: sigue la estela del jugador (rastro_adelanto: puntos por delante del más
## cercano). pausa_fijar: s sin poder fijar tras dudar o rodear.
const FICHAS: Dictionary = {
	&"novato": {"sonda_tiempo": 0.55, "sonda_min": 22.0, "palpadores": false, "margen": 1.5, "reaccion": 0.42,
		"reaccion_abierto": 0.1, "peso_evasion": 1.3, "error": 9.0, "error_abierto": 0.25, "error_frecuencia": 1.9,
		"prob_dudar": 0.35, "prob_choque": 1.0, "prob_choque_abierto": 0.15, "rodea": false, "rodeo_freno": 1.0,
		"rodeo_desvio": 0.0, "rodeo_cola": 0.0, "rastro": false, "rastro_adelanto": 0, "pausa_fijar": 2.5},
	&"medio": {"sonda_tiempo": 1.2, "sonda_min": 45.0, "palpadores": true, "margen": 8.0, "reaccion": 0.1,
		"reaccion_abierto": 0.07, "peso_evasion": 2.2, "error": 1.5, "error_abierto": 0.3, "error_frecuencia": 1.2,
		"prob_dudar": 0.0, "prob_choque": 0.04, "prob_choque_abierto": 0.02, "rodea": true, "rodeo_freno": 0.62,
		"rodeo_desvio": 62.0, "rodeo_cola": 1.2, "rastro": false, "rastro_adelanto": 0, "pausa_fijar": 1.8},
	&"as": {"sonda_tiempo": 1.3, "sonda_min": 50.0, "palpadores": true, "margen": 3.5, "reaccion": 0.0,
		"reaccion_abierto": 0.0, "peso_evasion": 2.4, "error": 0.0, "error_abierto": 0.0, "error_frecuencia": 1.0,
		"prob_dudar": 0.0, "prob_choque": 0.03, "prob_choque_abierto": 0.015, "rodea": false, "rodeo_freno": 1.0,
		"rodeo_desvio": 0.0, "rodeo_cola": 0.0, "rastro": true, "rastro_adelanto": 4, "pausa_fijar": 0.0},
}

## Detección de "el jugador está en un sitio estrecho": 4 sondas perpendiculares a su rumbo (derecha, izquierda, arriba,
## abajo) de `sonda` m, `hz` veces por segundo. Es estrecho si hay pared a los dos lados (o arriba y abajo) y el hueco
## entre ellas mide menos de `hueco_max` m. `memoria`: s que el paso sigue contando como reciente tras salir.
## Estela del jugador: un punto cada `rastro_paso` s, los últimos `rastro_puntos`.
## `alcance_reaccion`: solo reaccionan los perseguidores a menos de esto del jugador (m).
const ESTRECHO: Dictionary = {"sonda": 44.0, "hueco_max": 72.0, "hz": 10.0, "memoria": 2.5, "rastro_paso": 0.1,
	"rastro_puntos": 45, "alcance_reaccion": 280.0}
## Ángulo (rad) de las sondas diagonales y su alcance respecto a la frontal.
const PALPADOR_ANGULO: float = 0.5
const PALPADOR_ALCANCE: float = 0.6
## Fracción del radio del enemigo que cuenta como casco al tocar geometría.
const CASCO: float = 0.75
## Roce (contacto sin estrellarse): fijación que pierde, rebote hacia fuera de la pared y cada cuánto suelta chispas (s).
const ROCE: Dictionary = {"perdida_fijar": 0.5, "rebote": 0.6, "intervalo_fx": 0.25}
## Un choque hasta estos segundos después de dejar la persecución todavía cuenta como maniobra del jugador.
const GRACIA_CHOQUE: float = 1.5
## Niveles a los que un paso estrecho les cuesta (dudan, se estrellan o rodean y llegan tarde). A un as no se le despista
## así: el bot de campaña solo se mete por un pasaje si lo persigue alguno de estos.
const DESPISTABLES: Array[StringName] = [&"novato", &"medio"]
## El novato que duda rompe hacia arriba y tarda este factor más en volver a perseguir.
const DUDA_ENFRIAMIENTO: float = 1.4


## Comprobación del bot en la pista de persecución (misión "persecucion"): con al menos `pasos_min` pasos estrechos por
## nivel, la fracción de pasos que acaban en choque debe quedar en estos márgenes (novatos a veces; medios y ases casi nunca).
const QA: Dictionary = {"pasos_min": 10, "novato_min": 0.06, "novato_max": 0.6, "medio_max": 0.12, "as_max": 0.1}


static func nivel_de(tipo: StringName) -> StringName:
	return StringName(POR_TIPO.get(tipo, &""))


static func ficha(nivel: StringName) -> Dictionary:
	return FICHAS.get(nivel, FICHAS[&"medio"])
