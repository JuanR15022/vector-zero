class_name DatosModoExtra
extends RefCounted
## Datos de los modos extra sin historia (fase 9C):
##   - Infinito: rondas crecientes con jefe cada 3 rondas y tienda del comerciante entre rondas.
##   - Asalto: partida corta de 5 etapas (4 de oleadas + etapa final contra jefe), tienda tras etapas 2 y 4.

const MODOS: Array[StringName] = [&"infinito", &"asalto"]

const INFINITO: Dictionary = {
	"nombre": "MODO_INFINITO",
	"desc": "MODO_INFINITO_DESC",
	"vidas": 1,
	"cada_jefe": 3,
	"creditos_ronda": 150,
	"creditos_jefe": 320,
	"curacion_ronda": 0.25,
	"vida_por_ronda": 0.08,
	"dano_por_ronda": 0.05,
	"jefes": [&"j1", &"j2", &"j3", &"j4", &"j5", &"j6"],
	# Puntos extra por ronda superada (× número de ronda) y segundos de respiro entre rondas sin tienda.
	"bono_ronda": 400,
	"respiro": 3.0,
	# Tope del factor de vida/daño enemigo (para que la ronda 40 siga siendo jugable).
	"factor_max": 3.0,
	# v1.3: con el overshoot el bot aguanta más rondas; 1500 s se le quedaban cortos sin haber caído (QA: "no terminó").
	"tiempo_max_bot": 2700.0,
}

const ASALTO: Dictionary = {
	"nombre": "MODO_ASALTO",
	"desc": "MODO_ASALTO_DESC",
	"vidas": 2,
	"total_etapas": 5,
	"creditos_etapa": 180,
	"creditos_victoria": 650,
	"curacion_etapa": 0.30,
	"tiendas_tras_etapa": [2, 4],
	"jefe_final": &"j5",
	"bono_etapa": 1500,
	"bono_victoria": 12000,
	# Bono de tiempo si se gana antes de `tiempo_objetivo` s (pierde `bono_tiempo_decae` por segundo de más).
	"tiempo_objetivo": 900.0,
	"bono_tiempo": 8000,
	"bono_tiempo_decae": 10,
	"respiro": 3.0,
	"tiempo_max_bot": 1500.0,
}

## Créditos de la partida (cartera solo de la corrida: lo que se compra al comerciante vale para esa partida) y
## créditos permanentes al terminar (se gastan en el hangar): 1 por cada `puntos_por_credito` puntos, más `credito_ronda` por cada
## ronda superada del Infinito, `credito_etapa` por cada etapa del Asalto y `bono_victoria` si se gana el Asalto, hasta
## `tope_creditos`. v1.2: antes eran 1 por 250 puntos (unos 100-200 cr por corrida); ahora una corrida de ~10-15 min paga lo
## que una misión de campaña (~1.200-2.500 cr), para que los modos extra sean una vía real para las naves caras.
const ECONOMIA: Dictionary = {
	"cartera_inicial": 400,
	"puntos_por_credito": 25,
	"tope_creditos": 2500,
	"credito_ronda": 35,
	"credito_etapa": 120,
	"bono_victoria": 700,
}

const ASALTO_ETAPAS: Array[Dictionary] = [
	{"nombre": "ASALTO_ETAPA_1", "grupos": [{"tipo": &"caza", "cantidad": 4}, {"tipo": &"enjambre", "cantidad": 5}]},
	{"nombre": "ASALTO_ETAPA_2", "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"divisor", "cantidad": 1}, {"tipo": &"minador", "cantidad": 1}, {"tipo": &"caza", "cantidad": 2}]},
	{"nombre": "ASALTO_ETAPA_3", "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"francotirador", "cantidad": 1}, {"tipo": &"ariete", "cantidad": 1}, {"tipo": &"bloqueador", "cantidad": 1}, {"tipo": &"kamikaze", "cantidad": 2}]},
	{"nombre": "ASALTO_ETAPA_4", "grupos": [{"tipo": &"fragata", "cantidad": 1}, {"tipo": &"vesper", "cantidad": 1}, {"tipo": &"espectro", "cantidad": 1}, {"tipo": &"caza", "cantidad": 2}]},
	{"nombre": "ASALTO_ETAPA_5", "jefe": &"j5"},
]


static func datos(modo: StringName) -> Dictionary:
	return INFINITO if modo == &"infinito" else ASALTO


## Factor de vida y de daño enemigo en la ronda `ronda` del Infinito (crece lineal hasta factor_max).
static func factor_ronda(ronda: int, clave: String) -> float:
	var por_ronda: float = float(INFINITO["vida_por_ronda" if clave == "vida" else "dano_por_ronda"])
	return minf(float(INFINITO["factor_max"]), 1.0 + por_ronda * float(maxi(0, ronda - 1)))


static func definicion_mision(modo: StringName) -> Dictionary:
	var es_infinito: bool = modo == &"infinito"
	var entorno: Dictionary = DatosMisionM4.ENTORNO.duplicate(true) if es_infinito else DatosMisionM5.ENTORNO.duplicate(true)
	if not es_infinito:
		entorno["mundo"] = &"estacion"
		entorno["luz_sombras"] = true
	var arena: Dictionary = {
		"tipo": &"arena",
		"nombre": "MODO_INFINITO" if es_infinito else "MODO_ASALTO",
		"distancia_entrada": 360.0,
		"forma": &"esfera",
		"radio": 520.0,
		"aviso_limite": 0.85,
		"limite_duro": 1.35,
		"asteroides": 22,
		"radio_asteroide": Vector2(7.0, 22.0),
		"hueco_centro": 330.0,
		# Sin piezas del generador de mundo: la arena queda despejada para jefes y oleadas (solo rocas sueltas).
		"mundo": &"",
		"rocas_fuera": 1.15,
		"fin": &"externo",
		"oleadas": [],
	}
	return {
		"id": modo,
		"nombre": "MODO_INFINITO" if es_infinito else "MODO_ASALTO",
		"entorno": entorno,
		"tiempo_max_bot": float((INFINITO if es_infinito else ASALTO)["tiempo_max_bot"]),
		"tramos": [arena],
	}


static func oleada_infinito(ronda: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var grupos: Array[Dictionary] = []
	var base_cazas: int = mini(7, 2 + ronda)
	grupos.append({"tipo": &"caza", "cantidad": base_cazas})
	if ronda >= 2:
		grupos.append({"tipo": &"enjambre", "cantidad": mini(8, 3 + ronda)})
	if ronda >= 3:
		# v1.2: con los nuevos del paquete P (Hidra y Bloqueador entre los medios; Ariete y Francotirador entre los pesados).
		var medios: Array[StringName] = [&"interceptor", &"kamikaze", &"minador", &"portador", &"divisor", &"bloqueador"]
		var elegido: StringName = medios[rng.randi_range(0, medios.size() - 1)]
		grupos.append({"tipo": elegido, "cantidad": mini(4, 1 + int(ronda / 2))})
	if ronda >= 4:
		var pesados: Array[StringName] = [&"canonera", &"espectro", &"fragata", &"ariete", &"francotirador"]
		var elegido_p: StringName = pesados[rng.randi_range(0, pesados.size() - 1)]
		grupos.append({"tipo": elegido_p, "cantidad": 1 if elegido_p == &"fragata" else mini(3, 1 + int(ronda / 4))})
	# v1.2: VESPER se presenta en las rondas 7, 10, 13... (en los modos extra se le derriba de verdad).
	if ronda >= 7 and ronda % 3 == 1:
		grupos.append({"tipo": &"vesper", "cantidad": 1})
	return grupos


static func etapa_asalto(etapa: int) -> Dictionary:
	var idx: int = clampi(etapa - 1, 0, ASALTO_ETAPAS.size() - 1)
	return ASALTO_ETAPAS[idx] as Dictionary


static func es_jefe_infinito(ronda: int) -> bool:
	var cada: int = maxi(1, int(INFINITO["cada_jefe"]))
	return ronda > 0 and ronda % cada == 0


static func jefe_infinito(ronda: int) -> StringName:
	var lista: Array = INFINITO["jefes"] as Array
	var cada: int = maxi(1, int(INFINITO["cada_jefe"]))
	var idx: int = maxi(0, int(ronda / cada) - 1) % lista.size()
	return StringName(lista[idx])
