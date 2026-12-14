class_name DatosCorredor
extends RefCounted
## v1.4 · TRAMOS: los tramos de tipo &"rail" se vuelan LIBRES dentro de un corredor amplio alrededor de su eje (la Curve3D
## del antiguo carril). Aquí viven todos los números y tablas del corredor: radio útil, empuje de la tormenta del borde,
## cuevas y coberturas, y los BIOMAS (piezas, niebla y enemigos propios de cada tramo del mundo). La lógica está en
## TramoRail (modo corredor), Limites (borde suave) y ControlBot (vuelo en libre siguiendo el eje).

## Radio útil (m): dentro no pasa nada; entre RADIO y RADIO_DURO el empuje devuelve al eje y el HUD avisa.
const RADIO: float = 110.0
## Radio útil por mundo cuando su decoración es densa cerca del eje (nodriza y final: astillero y núcleo). En raíl la nave
## iba dentro de un núcleo libre de ±22×±12 m; con 110 m el vuelo libre se metía en la decoración que era solo fondo y el
## bot no inmortal moría por choques (QA 20×: M5 6/20). Se puede afinar por tramo con "corredor_radio".
const RADIO_POR_MUNDO: Dictionary = {&"nodriza": 50.0, &"final": 50.0}


static func radio_de(mundo: StringName, datos_tramo: Dictionary) -> float:
	return float(datos_tramo.get("corredor_radio", RADIO_POR_MUNDO.get(mundo, RADIO)))


## Fracción del radio a la que el empuje manda del todo (RADIO * FRACCION_DURA = ~176 m).
const FRACCION_DURA: float = 1.6
## Fracción a la que el límite duro de seguridad reubica la nave (solo si se pierde de verdad).
const FRACCION_SEGURIDAD: float = 2.6
## Empuje de vuelta al eje (m/s): empieza suave al pasar el radio (progresivo: lineal + cuadrático del exceso) y se topa.
## Más allá de RADIO_DURO domina.
const EMPUJE_BASE: float = 45.0
const EMPUJE_POR_FRACCION: float = 170.0
const EMPUJE_MAX: float = 230.0
## Cadencia del aviso del Copiloto cuando la nave sale del radio útil y segundos que dura el aviso en el HUD.
const AVISO_CADA: float = 9.0
## Probabilidad de que un grupo del bioma "emboscada" (cañón) salga por detrás del jugador.
const EMBOSCADA_PROB: float = 0.45
## Distancia (m) por detrás a la que aparece la emboscada.
const EMBOSCADA_ATRAS: float = 120.0
## Estática del HUD en el borde (0 = nada, 1 = mucha): empieza en ESTATICA_MIN al pasar RADIO.
const ESTATICA_MIN: float = 0.35
const ESTATICA_MAX: float = 1.0
## Cuevas por tramo (si el tramo no dice "cuevas"): 2 a 4 en los raíles largos, 2 en los cortos.
const CUEVAS: int = 3
const CUEVAS_MAX: int = 4
const CUEVA_ANCHO: float = 74.0
const CUEVA_ALTO: float = 62.0
const CUEVA_LADO: float = 20.0
## Coberturas sueltas (rocas grandes a los lados) por cada 1000 m.
const COBERTURAS_POR_KM: float = 4.0
## Obstáculos de bioma: separación (m) entre grupos y separación lateral mínima del eje (fuera del núcleo libre y de la
## banda donde aparecen las torretas de las oleadas, |x| 32-44 y |y| ≤ 12: una torreta nunca nace dentro de una roca).
const PASO_BIOMA: float = 240.0
const LADO_MIN: float = 58.0
## Separación (m) entre grupos de vigas/módulos del bioma (los que declaran "estructuras").
const PASO_ESTRUCTURA: float = 360.0
## Bifurcación (v1.4): se elige la rama cuando su eje queda al menos DECISION_MARGEN m más cerca de la nave que el de la
## otra; si pasan DECISION_TOPE s desde el punto de decisión sin decantarse, manda la más cercana.
const DECISION_MARGEN: float = 35.0
const DECISION_TOPE: float = 20.0
## Distancia al final del tramo a la que se cierra (el eje no siempre se toca exacto).
const MARGEN_FIN: float = 12.0
## Tipos de enemigo que el bioma puede sustituir por los suyos (los especiales se respetan).
const CONVERTIBLES: Array[StringName] = [&"caza", &"interceptor", &"kamikaze", &"torreta", &"enjambre"]

## Biomas por mundo. Cada ficha:
##   "densidad": multiplica los obstáculos de bioma (0 = sin rocas propias).
##   "forma": cómo aparecen las oleadas: &"emboscada" | &"enjambre" | &"torreta" | &"niebla".
##   "enemigos": tipos nativos (sustituyen a los convertibles de la oleada).
##   "niebla_color" / "niebla_densidad": entorno del bioma (transición suave).
##   "obstaculos": rocas de bioma por grupo de PASO_BIOMA.
##   "lado": rango lateral (m) de esas rocas; "alto": rango vertical.
##   "estructuras": vigas/módulos a los lados por grupo (0 = ninguna).
const BIOMAS: Dictionary = {
	# M1 · cinturón de asteroides.
	&"cinturon": {"densidad": 1.0, "forma": &"enjambre", "enemigos": [&"enjambre", &"caza"],
		"niebla_color": Color(0.45, 0.38, 0.26), "niebla_densidad": 0.0005, "obstaculos": 3, "lado": Vector2(50, 100), "alto": 60.0, "estructuras": 0},
	&"polvo_dorado": {"densidad": 0.5, "forma": &"niebla", "enemigos": [&"kamikaze", &"enjambre"],
		"niebla_color": Color(0.62, 0.52, 0.30), "niebla_densidad": 0.0016, "obstaculos": 1, "lado": Vector2(55, 105), "alto": 45.0, "estructuras": 0},
	&"escombros_mineros": {"densidad": 1.2, "forma": &"torreta", "enemigos": [&"torreta", &"caza"],
		"niebla_color": Color(0.40, 0.36, 0.30), "niebla_densidad": 0.0009, "obstaculos": 4, "lado": Vector2(48, 95), "alto": 55.0, "estructuras": 1},
	# M2 · cañón.
	&"canon_abierto": {"densidad": 0.9, "forma": &"emboscada", "enemigos": [&"francotirador", &"torreta"],
		"niebla_color": Color(0.66, 0.50, 0.34), "niebla_densidad": 0.0007, "obstaculos": 3, "lado": Vector2(50, 100), "alto": 70.0, "estructuras": 0},
	&"canon_garganta": {"densidad": 1.3, "forma": &"emboscada", "enemigos": [&"francotirador", &"torreta"],
		"niebla_color": Color(0.55, 0.42, 0.30), "niebla_densidad": 0.0012, "obstaculos": 4, "lado": Vector2(48, 92), "alto": 85.0, "estructuras": 0},
	&"canon_ruinas": {"densidad": 1.0, "forma": &"torreta", "enemigos": [&"torreta", &"francotirador"],
		"niebla_color": Color(0.60, 0.48, 0.36), "niebla_densidad": 0.0008, "obstaculos": 3, "lado": Vector2(52, 100), "alto": 60.0, "estructuras": 2},
	# M3 · estación orbital.
	&"estacion_exterior": {"densidad": 0.8, "forma": &"emboscada", "enemigos": [&"interceptor", &"torreta"],
		"niebla_color": Color(0.30, 0.36, 0.46), "niebla_densidad": 0.0004, "obstaculos": 2, "lado": Vector2(55, 105), "alto": 55.0, "estructuras": 2},
	&"estacion_hangares": {"densidad": 1.1, "forma": &"torreta", "enemigos": [&"torreta", &"francotirador"],
		"niebla_color": Color(0.34, 0.40, 0.50), "niebla_densidad": 0.0006, "obstaculos": 3, "lado": Vector2(48, 96), "alto": 45.0, "estructuras": 3},
	&"estacion_nucleo": {"densidad": 0.9, "forma": &"emboscada", "enemigos": [&"interceptor", &"francotirador"],
		"niebla_color": Color(0.28, 0.33, 0.44), "niebla_densidad": 0.0007, "obstaculos": 3, "lado": Vector2(50, 100), "alto": 50.0, "estructuras": 2},
	# M4 · tormenta de gas.
	&"tormenta_nubes": {"densidad": 0.6, "forma": &"niebla", "enemigos": [&"kamikaze", &"caza"],
		"niebla_color": Color(0.44, 0.48, 0.62), "niebla_densidad": 0.0022, "obstaculos": 1, "lado": Vector2(55, 105), "alto": 40.0, "estructuras": 0},
	&"tormenta_ojo": {"densidad": 1.1, "forma": &"enjambre", "enemigos": [&"enjambre", &"caza"],
		"niebla_color": Color(0.55, 0.58, 0.70), "niebla_densidad": 0.0009, "obstaculos": 3, "lado": Vector2(48, 98), "alto": 60.0, "estructuras": 0},
	&"tormenta_rayos": {"densidad": 0.9, "forma": &"niebla", "enemigos": [&"kamikaze", &"enjambre"],
		"niebla_color": Color(0.38, 0.42, 0.58), "niebla_densidad": 0.0028, "obstaculos": 2, "lado": Vector2(52, 100), "alto": 50.0, "estructuras": 1},
	# M5 · nodriza.
	&"nodriza_casco": {"densidad": 1.0, "forma": &"torreta", "enemigos": [&"torreta", &"interceptor"],
		"niebla_color": Color(0.34, 0.34, 0.38), "niebla_densidad": 0.0005, "obstaculos": 3, "lado": Vector2(50, 100), "alto": 60.0, "estructuras": 2},
	&"nodriza_talleres": {"densidad": 1.2, "forma": &"emboscada", "enemigos": [&"francotirador", &"torreta"],
		"niebla_color": Color(0.38, 0.37, 0.40), "niebla_densidad": 0.0007, "obstaculos": 4, "lado": Vector2(48, 96), "alto": 50.0, "estructuras": 3},
	&"nodriza_conductos": {"densidad": 1.3, "forma": &"enjambre", "enemigos": [&"enjambre", &"interceptor"],
		"niebla_color": Color(0.32, 0.33, 0.38), "niebla_densidad": 0.0011, "obstaculos": 4, "lado": Vector2(46, 90), "alto": 55.0, "estructuras": 1},
	# M6 · umbral final.
	&"final_umbral": {"densidad": 1.1, "forma": &"emboscada", "enemigos": [&"interceptor", &"espectro"],
		"niebla_color": Color(0.30, 0.26, 0.36), "niebla_densidad": 0.0010, "obstaculos": 3, "lado": Vector2(50, 100), "alto": 65.0, "estructuras": 1},
	&"final_corona": {"densidad": 1.2, "forma": &"torreta", "enemigos": [&"torreta", &"francotirador"],
		"niebla_color": Color(0.40, 0.30, 0.34), "niebla_densidad": 0.0008, "obstaculos": 4, "lado": Vector2(48, 95), "alto": 60.0, "estructuras": 2},
	&"final_abismo": {"densidad": 1.4, "forma": &"enjambre", "enemigos": [&"enjambre", &"espectro"],
		"niebla_color": Color(0.22, 0.20, 0.30), "niebla_densidad": 0.0016, "obstaculos": 4, "lado": Vector2(46, 92), "alto": 70.0, "estructuras": 0},
}

## Material de las vigas/módulos de bioma según el mundo (todos existen en Materiales). &"" si el mundo no tiene.
const MATERIAL_ESTRUCTURA: Dictionary = {
	&"asteroides": &"mina_metal", &"canon": &"arenisca_oscura", &"estacion": &"estacion_acero",
	&"tormenta": &"torre_metal", &"nodriza": &"grafito_claro", &"final": &"poliedro_negro",
}


## Bioma activo a la distancia `d` según la lista del tramo [{"desde": m, "bioma": nombre}] (ordenada por "desde").
## Devuelve &"" si el tramo no declara biomas.
static func bioma_defecto(lista: Array, d: float) -> StringName:
	var activo: StringName = &""
	for item: Dictionary in lista:
		if d >= float(item.get("desde", 0.0)):
			activo = StringName(String(item.get("bioma", "")))
	return activo


static func ficha(nombre: StringName) -> Dictionary:
	return BIOMAS.get(nombre, {}) as Dictionary


static func material_estructura(mundo: StringName) -> StringName:
	return StringName(String(MATERIAL_ESTRUCTURA.get(mundo, "")))


## Tipo de enemigo que sale en el bioma para un tipo pedido por la oleada. Los especiales (portador, espectro,
## bloqueador, divisor, minador...) se respetan; los genéricos toman un tipo nativo del bioma (si tiene).
static func tipo_enemigo(bioma: StringName, tipo: StringName, rng: RandomNumberGenerator) -> StringName:
	var f: Dictionary = ficha(bioma)
	var nativos: Array = f.get("enemigos", [])
	if nativos.is_empty() or not (tipo in CONVERTIBLES):
		return tipo
	return StringName(String(nativos[rng.randi_range(0, nativos.size() - 1)]))


## Cómo colocar el grupo de una oleada en este bioma.
static func forma(bioma: StringName) -> StringName:
	return StringName(String(ficha(bioma).get("forma", "enjambre")))


## Color y densidad de niebla del bioma (Color(0, 0, 0, 0) / -1 si el bioma no los define).
static func niebla(bioma: StringName) -> Array:
	var f: Dictionary = ficha(bioma)
	if f.is_empty():
		return [Color(0.0, 0.0, 0.0, 0.0), -1.0]
	return [f.get("niebla_color", Color(0.0, 0.0, 0.0, 0.0)), float(f.get("niebla_densidad", -1.0))]
