class_name Progreso
extends RefCounted
## Progreso de campaña, economía y desbloqueos (GDD §4, §5.2, §9, §10). Funciones puras sobre la sección "progreso" del
## guardado (un Dictionary que viaja como JSON: los números pueden volver como float, por eso todo se lee con int()).
##
## Esquema (versión 3 del guardado):
##   creditos: int · mejoras: {armas, escudo, motor: 0..5} · naves: [ids desbloqueados] · nave, dificultad: elegidas
##   misiones: {id: {completada: [dificultades], record, medalla (mejor rango), medallas_pagadas: [rangos + "as"],
##              insignias: [...], nucleos: [5 bool], secretos: [ids], opcional: bool, rescate: bool,
##              desafios: [ids de DatosDesafios superados]}}
##   arcade: {dificultad: [récords ordenados de mayor a menor (máx. 10)]} · arcade_completo: bool
##   (v3) pintura: equipada · pinturas: [desbloqueadas] · galeria: [fichas desbloqueadas] · derrotados: [tipos de
##   enemigo e ids de jefe derrotados alguna vez] · iniciales: las últimas usadas en un récord arcade.
##   (v4, fase 9C) armas: [ids de DatosRareza] · arma_primaria, arma_secundaria · pilotos: [ids] · piloto ·
##   records_infinito / records_asalto: {dificultad: [top 10]} · asalto_completo: bool.
##   (historia) fragmentos_leidos: [ids de DatosArchivo ya mostrados] · final_verdadero_visto: bool (versión ampliada de
##   la escena poscréditos). La escena poscréditos vista va en cinematicas_vistas. Todo con valor por defecto seguro.
##   (v5, campaña lineal) misiones_desbloqueadas: [ids de campaña que se pueden jugar]. Empieza en ["m1"]; completar una
##   misión en campaña abre la siguiente. La migración desde v4 abre lo completado y la siguiente de cada una.


static func nuevo() -> Dictionary:
	return {
		"creditos": 0,
		"mejoras": {"armas": 0, "escudo": 0, "motor": 0},
		"naves": ["vector"],
		"nave": "vector",
		"dificultad": "normal",
		"misiones": {},
		"arcade": {},
		"arcade_completo": false,
		"records_infinito": {},
		"records_asalto": {},
		"asalto_completo": false,
		"pintura": "estandar",
		"pinturas": ["estandar"],
		"armas": ["laser_estandar", "misil_estandar"],
		"arma_primaria": "laser_estandar",
		"arma_secundaria": "misil_estandar",
		"pilotos": ["mateo"],
		"piloto": "mateo",
		"galeria": [],
		"derrotados": [],
		"cinematicas_vistas": [],
		"fragmentos_leidos": [],
		"final_verdadero_visto": false,
		"iniciales": String(DatosCampana.ARCADE["iniciales"]),
		"misiones_desbloqueadas": [String(DatosCampana.ORDEN[0])],
	}


static func _ficha_vacia() -> Dictionary:
	var nucleos: Array = []
	nucleos.resize(DatosCampana.NUCLEOS_POR_MISION)
	nucleos.fill(false)
	return {"completada": [], "record": 0, "medalla": "", "medallas_pagadas": [], "insignias": [], "nucleos": nucleos,
		"secretos": [], "opcional": false, "rescate": false, "desafios": []}


## Completa y corrige un progreso leído del disco (claves que faltan, tipos, números que vuelven como float).
static func normalizar(p: Dictionary) -> Dictionary:
	# Si el guardado se cerró en MODO PRUEBA, primero se devuelve el progreso a la foto de antes (nunca queda "con todo").
	ModoPrueba.restaurar_al_arrancar(p)
	var base: Dictionary = nuevo()
	p["creditos"] = maxi(0, int(p.get("creditos", 0))) if _es_numero(p.get("creditos")) else 0
	var mejoras: Dictionary = p.get("mejoras") if p.get("mejoras") is Dictionary else {}
	for rama: String in DatosMejoras.RAMAS:
		var nivel: Variant = mejoras.get(rama, 0)
		mejoras[rama] = clampi(int(nivel), 0, DatosMejoras.NIVEL_MAX) if _es_numero(nivel) else 0
	p["mejoras"] = mejoras
	for clave: String in ["nave", "dificultad"]:
		if not p.get(clave) is String:
			p[clave] = base[clave]
	if not p.get("misiones") is Dictionary:
		p["misiones"] = {}
	var misiones: Dictionary = p["misiones"]
	for id: Variant in misiones.keys():
		if not misiones[id] is Dictionary:
			misiones.erase(id)
			continue
		var entrada: Dictionary = misiones[id]
		entrada.merge(_ficha_vacia())
		entrada["record"] = int(entrada["record"]) if _es_numero(entrada["record"]) else 0
		var nucleos: Array = entrada["nucleos"] if entrada["nucleos"] is Array else []
		nucleos.resize(DatosCampana.NUCLEOS_POR_MISION)
		for i: int in range(nucleos.size()):
			nucleos[i] = _verdadero(nucleos[i])
		entrada["nucleos"] = nucleos
		if not entrada["desafios"] is Array:
			entrada["desafios"] = []
	for clave: String in ["arcade", "records_infinito", "records_asalto"]:
		if not p.get(clave) is Dictionary:
			p[clave] = {}
	if not p.get("naves") is Array:
		p["naves"] = ["vector"]
	for clave: String in ["pinturas", "armas", "pilotos", "galeria", "derrotados", "cinematicas_vistas", "fragmentos_leidos"]:
		if not p.get(clave) is Array:
			p[clave] = (base[clave] as Array).duplicate()
	for base_a: String in ["laser_estandar", "misil_estandar"]:
		if not base_a in (p["armas"] as Array):
			(p["armas"] as Array).append(base_a)
	if not "mateo" in (p["pilotos"] as Array):
		(p["pilotos"] as Array).append("mateo")
	if not p.get("pintura") is String:
		p["pintura"] = base["pintura"]
	if not p.get("arma_primaria") is String or not DatosRareza.existe(StringName(String(p["arma_primaria"]))):
		p["arma_primaria"] = base["arma_primaria"]
	if not p.get("arma_secundaria") is String or not DatosRareza.existe(StringName(String(p["arma_secundaria"]))):
		p["arma_secundaria"] = base["arma_secundaria"]
	if not p.get("piloto") is String or not DatosPilotos.existe(StringName(String(p["piloto"]))):
		p["piloto"] = base["piloto"]
	if not p.get("arcade_completo") is bool:
		p["arcade_completo"] = false
	if not p.get("asalto_completo") is bool:
		p["asalto_completo"] = false
	if not p.get("final_verdadero_visto") is bool:
		p["final_verdadero_visto"] = false
	if not p.get("iniciales") is String or not iniciales_validas(String(p["iniciales"])):
		p["iniciales"] = base["iniciales"]
	if not p.get("misiones_desbloqueadas") is Array:
		migrar_campana_lineal(p)
	_completar_desbloqueo(p)
	actualizar_naves(p)
	return p


static func _es_numero(valor: Variant) -> bool:
	return valor is int or valor is float


## Solo `true` cuenta (en Godot 4 comparar int con bool da error).
static func _verdadero(valor: Variant) -> bool:
	return valor is bool and valor


## Ficha de una misión (la crea si no existe).
static func ficha(p: Dictionary, id: StringName) -> Dictionary:
	var misiones: Dictionary = p["misiones"]
	var clave: String = String(id)
	if not misiones.has(clave):
		misiones[clave] = _ficha_vacia()
	return misiones[clave]


static func completada(p: Dictionary, id: StringName, dificultad: StringName = &"") -> bool:
	var misiones: Dictionary = p["misiones"]
	if not misiones.has(String(id)):
		return false
	# Una ficha antigua o dañada (sin "completada" o con otro tipo) cuenta como no completada, sin error.
	var dato: Variant = misiones[String(id)]
	if not dato is Dictionary or not (dato as Dictionary).get("completada") is Array:
		return false
	var hechas: Array = (dato as Dictionary)["completada"]
	if dificultad == &"":
		return not hechas.is_empty()
	# Completar en una dificultad mayor también cuenta.
	var minimo: int = DatosDificultad.ORDEN.find(dificultad)
	for hecha: Variant in hechas:
		if DatosDificultad.ORDEN.find(StringName(hecha)) >= minimo:
			return true
	return false


# --- Campaña lineal (v1.3) -------------------------------------------------------------------------------------------

## ¿Se puede jugar esta misión de campaña? m1 siempre; las demás al completar la anterior. El MODO PRUEBA (código
## "juanjose") las abre todas mientras dure. El bot y las pruebas lanzan cualquier misión con --mision=mN sin pasar por aquí.
static func mision_desbloqueada(p: Dictionary, id: StringName) -> bool:
	if not id in DatosCampana.ORDEN:
		return false
	if id == DatosCampana.ORDEN[0] or ModoPrueba.en_progreso(p):
		return true
	return String(id) in (p.get("misiones_desbloqueadas", []) as Array)


static func desbloquear_mision(p: Dictionary, id: StringName) -> bool:
	if not id in DatosCampana.ORDEN:
		return false
	if not p.get("misiones_desbloqueadas") is Array:
		p["misiones_desbloqueadas"] = []
	var lista: Array = p["misiones_desbloqueadas"] as Array
	if String(id) in lista:
		return false
	lista.append(String(id))
	return true


## Migración a la campaña lineal (guardado v4 → v5): queda abierto todo lo que el jugador ya completó y la siguiente
## misión de cada una (así nadie pierde una misión que podía jugar en orden).
static func migrar_campana_lineal(p: Dictionary) -> void:
	p["misiones_desbloqueadas"] = [String(DatosCampana.ORDEN[0])]
	_completar_desbloqueo(p)


## Lo completado y la siguiente de cada completada siempre quedan abiertos (idempotente).
static func _completar_desbloqueo(p: Dictionary) -> void:
	desbloquear_mision(p, DatosCampana.ORDEN[0])
	if not p.get("misiones") is Dictionary:
		return
	# Queda abierto todo hasta la siguiente a la más avanzada que completó (quien completó m3 sin m1, de la época en que
	# se elegía cualquier misión, conserva también m1 y m2).
	var ultima: int = -1
	for i: int in DatosCampana.ORDEN.size():
		if completada(p, DatosCampana.ORDEN[i]):
			ultima = i
	for i: int in mini(ultima + 2, DatosCampana.ORDEN.size()):
		desbloquear_mision(p, DatosCampana.ORDEN[i])


## Siguiente misión de la historia: la primera abierta sin completar; si ya están todas, la última abierta.
static func siguiente_mision(p: Dictionary) -> StringName:
	var ultima: StringName = DatosCampana.ORDEN[0]
	for id: StringName in DatosCampana.ORDEN:
		if not mision_desbloqueada(p, id):
			continue
		if not completada(p, id):
			return id
		ultima = id
	return ultima


## Misiones de campaña abiertas, en orden.
static func misiones_abiertas(p: Dictionary) -> Array[StringName]:
	var salida: Array[StringName] = []
	for id: StringName in DatosCampana.ORDEN:
		if mision_desbloqueada(p, id):
			salida.append(id)
	return salida


## Marca un Núcleo de Datos (1..5) como recogido; devuelve true si es la primera vez.
static func marcar_nucleo(p: Dictionary, id: StringName, indice: int) -> bool:
	if indice < 1 or indice > DatosCampana.NUCLEOS_POR_MISION:
		return false
	var nucleos: Array = ficha(p, id)["nucleos"]
	if _verdadero(nucleos[indice - 1]):
		return false
	nucleos[indice - 1] = true
	return true


## Núcleo recogido en vuelo libre: se marca y se cobra al momento (autoguardado, GDD §10.2). Devuelve los créditos.
static func cobrar_nucleo(p: Dictionary, id: StringName, indice: int) -> int:
	if ModoPrueba.bloquea_registro(p):
		return 0
	if not marcar_nucleo(p, id, indice):
		return 0
	var pago: int = int(DatosCampana.ECONOMIA["nucleo"])
	p["creditos"] = int(p["creditos"]) + pago
	actualizar_naves(p)
	return pago


## Marca un desafío de vuelo libre como superado; true si es la primera vez.
static func marcar_desafio(p: Dictionary, id: StringName, desafio: StringName) -> bool:
	if not desafio in DatosDesafios.IDS:
		return false
	var lista: Array = ficha(p, id)["desafios"]
	if String(desafio) in lista:
		return false
	lista.append(String(desafio))
	return true


## Desafío superado en vuelo libre: se marca y se cobra al momento (150 cr la primera vez). Devuelve los créditos.
static func cobrar_desafio(p: Dictionary, id: StringName, desafio: StringName) -> int:
	if ModoPrueba.bloquea_registro(p):
		return 0
	if not marcar_desafio(p, id, desafio):
		return 0
	var pago: int = int(DatosDesafios.GENERAL["pago"])
	p["creditos"] = int(p["creditos"]) + pago
	actualizar_naves(p)
	return pago


static func total_desafios(p: Dictionary) -> int:
	var total: int = 0
	for id: Variant in p["misiones"]:
		total += ((p["misiones"][id] as Dictionary).get("desafios", []) as Array).size()
	return total


## Misiones con la Medalla de As.
static func ases(p: Dictionary) -> int:
	var total: int = 0
	for id: Variant in p["misiones"]:
		if "as" in ((p["misiones"][id] as Dictionary)["insignias"] as Array):
			total += 1
	return total


static func registrar_derrotados(p: Dictionary, lista: Array) -> void:
	var derrotados: Array = p["derrotados"]
	for tipo: Variant in lista:
		if not String(tipo) in derrotados:
			derrotados.append(String(tipo))


static func total_nucleos(p: Dictionary) -> int:
	var total: int = 0
	for id: Variant in p["misiones"]:
		for tomado: Variant in (p["misiones"][id] as Dictionary)["nucleos"]:
			if _verdadero(tomado):
				total += 1
	return total


## Misiones con medalla de Plata o mejor.
static func platas(p: Dictionary) -> int:
	var total: int = 0
	for id: Variant in p["misiones"]:
		var medalla: String = String((p["misiones"][id] as Dictionary)["medalla"])
		if DatosCampana.RANGOS.find(StringName(medalla)) >= DatosCampana.RANGOS.find(&"plata"):
			total += 1
	return total


## Aplica el resultado de una misión (Mision.resultado) y devuelve el desglose de créditos ganados (GDD §5.2).
## Arcade no da créditos. Vuelo libre solo cuenta Núcleos nuevos. Una misión fallida no da nada.
## Créditos: (pago base + 1 por cada 40 puntos) × dificultad + Núcleos nuevos + secretos nuevos + opcional/rescate
## (repetidos al 50 %) + bono único por cada rango de medalla (y la de As) que no se hubiera pagado antes.
static func registrar(p: Dictionary, r: Dictionary) -> Dictionary:
	var creditos: Dictionary = {"base": 0, "puntaje": 0, "nucleos": 0, "secretos": 0, "opcional": 0, "rescate": 0,
		"medallas": 0, "desafios": 0, "total": 0}
	var modo: String = String(r.get("modo", "campana"))
	var id: StringName = StringName(String(r.get("mision", "prueba")))
	# La escena de prueba no da progreso ni créditos; el MODO PRUEBA (código de la pausa) tampoco: ni créditos, ni medallas,
	# ni Núcleos, ni derrotados (esa partida no cuenta).
	if id == &"prueba" or DatosMisionArenaJefe.es_arena(id) or ModoPrueba.bloquea_registro(p):
		return creditos
	# Galería: lo derrotado cuenta en cualquier modo, aunque la misión se pierda.
	registrar_derrotados(p, r.get("derrotados", []))
	for arma_id: Variant in r.get("armas_halladas", []):
		desbloquear_arma(p, StringName(String(arma_id)))
	if modo in ["infinito", "asalto"]:
		# Modo extra (fase 9C): lo comprado al comerciante era de la partida; al hangar llega 1 cr por cada
		# DatosModoExtra.ECONOMIA["puntos_por_credito"] puntos + un bono por ronda/etapa superada y por ganar el Asalto
		# (con tope), ganada o perdida (v1.2: infinito y asalto pagan de forma clara).
		var eco: Dictionary = DatosModoExtra.ECONOMIA
		var por_puntos: int = floori(float(int(r.get("puntaje", 0))) / float(eco["puntos_por_credito"]))
		var clave_rondas: String = "credito_ronda" if modo == "infinito" else "credito_etapa"
		var por_rondas: int = maxi(0, int(r.get("rondas_superadas", 0))) * int(eco[clave_rondas])
		var por_victoria: int = int(eco["bono_victoria"]) if modo == "asalto" and bool(r.get("victoria", false)) else 0
		creditos["extra"] = mini(int(eco["tope_creditos"]), por_puntos + por_rondas + por_victoria)
		creditos["total"] = int(creditos["extra"])
		p["creditos"] = int(p["creditos"]) + int(creditos["total"])
		actualizar_naves(p)
		return creditos
	if modo == "arcade" or not (bool(r.get("completada", false)) or modo == "vuelo_libre"):
		actualizar_naves(p)
		return creditos
	var economia: Dictionary = DatosCampana.ECONOMIA
	var f: Dictionary = ficha(p, id)
	for indice: Variant in r.get("nucleos", []):
		if marcar_nucleo(p, id, int(indice)):
			creditos["nucleos"] += int(economia["nucleo"])
	for desafio: Variant in r.get("desafios", []):
		if marcar_desafio(p, id, StringName(String(desafio))):
			creditos["desafios"] += int(DatosDesafios.GENERAL["pago"])
	if modo != "vuelo_libre":
		var dificultad: StringName = StringName(String(r.get("dificultad", "normal")))
		var factor: float = float(DatosDificultad.nivel(dificultad)["creditos"])
		var puntaje: int = int(r.get("puntaje", 0))
		creditos["base"] = roundi(float(DatosCampana.ficha(id)["pago"]) * factor)
		creditos["puntaje"] = roundi(float(floori(float(puntaje) / float(economia["puntos_por_credito"]))) * factor)
		# v1.4 (DatosVidas): las naves perdidas y seguir tras una derrota se llevan parte de la paga de la misión.
		var perdida: float = clampf(float(r.get("penalizacion_creditos", 0.0)), 0.0, 1.0)
		if perdida > 0.0:
			creditos["perdidos"] = -roundi(float(int(creditos["base"]) + int(creditos["puntaje"])) * perdida)
		var secretos: Dictionary = r.get("creditos_secretos", {})
		for secreto: Variant in r.get("secretos", []):
			if not String(secreto) in (f["secretos"] as Array):
				(f["secretos"] as Array).append(String(secreto))
				creditos["secretos"] += int(secretos.get(String(secreto), 0))
		if not (r.get("opcionales", []) as Array).is_empty():
			creditos["opcional"] = _pago_unico(int(economia["opcional"]), bool(f["opcional"]))
			f["opcional"] = true
		if not (r.get("rescates", []) as Array).is_empty():
			creditos["rescate"] = _pago_unico(int(economia["rescate"]), bool(f["rescate"]))
			f["rescate"] = true
		var ganadas: Array[String] = rangos_hasta(String(r.get("medalla", "")))
		var insignias: Array = r.get("insignias", [])
		if "as" in insignias:
			ganadas.append("as")
		for medalla: String in ganadas:
			if not medalla in (f["medallas_pagadas"] as Array):
				(f["medallas_pagadas"] as Array).append(medalla)
				creditos["medallas"] += int((economia["medallas"] as Dictionary)[medalla])
		if DatosCampana.RANGOS.find(StringName(String(r.get("medalla", "")))) > DatosCampana.RANGOS.find(StringName(String(f["medalla"]))):
			f["medalla"] = String(r["medalla"])
		for insignia: Variant in insignias:
			if not String(insignia) in (f["insignias"] as Array):
				(f["insignias"] as Array).append(String(insignia))
		f["record"] = maxi(int(f["record"]), puntaje)
		if not String(dificultad) in (f["completada"] as Array):
			(f["completada"] as Array).append(String(dificultad))
		# v1.3 campaña lineal: completarla abre la siguiente.
		desbloquear_mision(p, id)
		var siguiente_id: StringName = DatosCampana.siguiente(id)
		if siguiente_id != &"":
			desbloquear_mision(p, siguiente_id)
	var total: int = 0
	for clave: String in creditos:
		if clave != "total":
			total += int(creditos[clave])
	var bono_piloto: float = DatosPilotos.bono_creditos(piloto_equipado(p))
	if bono_piloto > 1.0 and modo != "vuelo_libre":
		total = roundi(float(total) * bono_piloto)
	creditos["total"] = total
	p["creditos"] = int(p["creditos"]) + total
	actualizar_naves(p)
	return creditos


static func _pago_unico(pago: int, repetido: bool) -> int:
	return roundi(float(pago) * float(DatosCampana.ECONOMIA["repeticion"])) if repetido else pago


## Rangos de medalla hasta `medalla` incluida (bronce → plata → oro).
static func rangos_hasta(medalla: String) -> Array[String]:
	var lista: Array[String] = []
	var tope: int = DatosCampana.RANGOS.find(StringName(medalla))
	for i: int in range(tope + 1):
		lista.append(String(DatosCampana.RANGOS[i]))
	return lista


# --- Hangar -----------------------------------------------------------------------------------------------------

static func niveles(p: Dictionary) -> Dictionary:
	return (p.get("mejoras", {}) as Dictionary).duplicate()


## Compra el siguiente nivel de la rama si hay créditos; devuelve true si se compró.
static func comprar_mejora(p: Dictionary, rama: String) -> bool:
	if not rama in DatosMejoras.RAMAS:
		return false
	var mejoras: Dictionary = p["mejoras"]
	var coste: int = DatosMejoras.coste(int(mejoras[rama]))
	if coste < 0 or int(p["creditos"]) < coste:
		return false
	p["creditos"] = int(p["creditos"]) - coste
	mejoras[rama] = int(mejoras[rama]) + 1
	return true


## ¿Se cumple alguna de las condiciones de desbloqueo? ({} = desde el inicio.)
static func cumple(p: Dictionary, condicion: Dictionary) -> bool:
	if condicion.is_empty():
		return true
	if condicion.has("mision") and completada(p, StringName(String(condicion["mision"]))):
		return true
	if condicion.has("mision_normal") and completada(p, StringName(String(condicion["mision_normal"])), &"normal"):
		return true
	if condicion.has("platas") and platas(p) >= int(condicion["platas"]):
		return true
	if condicion.has("nucleos") and total_nucleos(p) >= int(condicion["nucleos"]):
		return true
	if condicion.has("mision_dificil") and completada(p, StringName(String(condicion["mision_dificil"])), &"dificil"):
		return true
	if condicion.has("mision_pesadilla") and completada(p, StringName(String(condicion["mision_pesadilla"])), &"pesadilla"):
		return true
	if condicion.has("desafios") and total_desafios(p) >= int(condicion["desafios"]):
		return true
	if condicion.has("ases") and ases(p) >= int(condicion["ases"]):
		return true
	if condicion.has("arcade_completo") and bool(p.get("arcade_completo", false)):
		return true
	if condicion.has("asalto_completo") and bool(p.get("asalto_completo", false)):
		return true
	if condicion.has("nave") and String(condicion["nave"]) in (p.get("naves", []) as Array):
		return true
	if condicion.has("derrotado") and String(condicion["derrotado"]) in (p.get("derrotados", []) as Array):
		return true
	return false


## Naves abiertas: las que cumplen su condición de desbloqueo y las compradas con créditos (quedan en la lista "naves").
static func naves_desbloqueadas(p: Dictionary) -> Array[StringName]:
	var lista: Array[StringName] = []
	var guardadas: Array = p.get("naves", []) if p.get("naves") is Array else []
	for id: StringName in DatosNaves.ORDEN:
		if String(id) in guardadas or cumple(p, (DatosNaves.FICHAS[id] as Dictionary)["desbloqueo"]):
			lista.append(id)
	return lista


## Precio en créditos de una nave (0 = no se vende: la Albatros).
static func precio_nave(id: StringName) -> int:
	return int((DatosNaves.FICHAS.get(id, {}) as Dictionary).get("precio", 0))


## Compra una nave con créditos (hangar): descuenta el precio y la deja desbloqueada para siempre. false si no hay créditos,
## ya la tenía o no se vende.
static func comprar_nave(p: Dictionary, id: StringName, equipar_al_comprar: bool = false) -> bool:
	var precio: int = precio_nave(id)
	if precio <= 0 or id in naves_desbloqueadas(p) or int(p.get("creditos", 0)) < precio:
		return false
	p["creditos"] = int(p["creditos"]) - precio
	if not p.get("naves") is Array:
		p["naves"] = ["vector"]
	(p["naves"] as Array).append(String(id))
	if equipar_al_comprar:
		p["nave"] = String(id)
	actualizar_naves(p)
	return true


static func actualizar_naves(p: Dictionary) -> void:
	var lista: Array = p.get("naves", []) if p.get("naves") is Array else []
	for id: StringName in naves_desbloqueadas(p):
		if not String(id) in lista:
			lista.append(String(id))
	p["naves"] = lista
	if not String(p.get("nave", "")) in lista:
		p["nave"] = "vector"
	# También pinturas, pilotos y fichas de galería (lo desbloqueado no se vuelve a bloquear).
	if p.get("pinturas") is Array:
		var pinturas: Array = p["pinturas"]
		for id: StringName in DatosNaves.PINTURAS_ORDEN:
			if not String(id) in pinturas and cumple(p, (DatosNaves.PINTURAS[id] as Dictionary)["desbloqueo"]):
				pinturas.append(String(id))
		if not String(p.get("pintura", "")) in pinturas:
			p["pintura"] = "estandar"
	if p.get("pilotos") is Array:
		var pilotos: Array = p["pilotos"]
		for pid: StringName in DatosPilotos.ORDEN:
			if not String(pid) in pilotos and cumple(p, DatosPilotos.ficha(pid)["desbloqueo"] as Dictionary):
				pilotos.append(String(pid))
		if not String(p.get("piloto", "")) in pilotos:
			p["piloto"] = "mateo"
	# Armas que se encuentran jugando (jefe derrotado, desafíos, Medallas de As, Asalto completo; fase 9C).
	if p.get("armas") is Array:
		for aid: StringName in DatosRareza.ORDEN:
			var cond_a: Dictionary = DatosRareza.desbloqueo(aid)
			if not cond_a.is_empty() and cumple(p, cond_a):
				desbloquear_arma(p, aid)
	if p.get("galeria") is Array and p.get("derrotados") is Array:
		var fichas: Array = p["galeria"]
		for id: StringName in DatosGaleria.ORDEN:
			if not String(id) in fichas and cumple(p, DatosGaleria.desbloqueo(id)):
				fichas.append(String(id))


# --- Pinturas y galería (GDD §10.3) --------------------------------------------------------------------------

static func pinturas_desbloqueadas(p: Dictionary) -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: StringName in DatosNaves.PINTURAS_ORDEN:
		if String(id) in (p.get("pinturas", ["estandar"]) as Array):
			lista.append(id)
	return lista


## Pintura equipada (la usa arte para el recolor de las 3 naves; colores en DatosNaves.PINTURAS).
static func pintura_equipada(p: Dictionary) -> StringName:
	var id: StringName = StringName(String(p.get("pintura", "estandar")))
	return id if DatosNaves.PINTURAS.has(id) else &"estandar"


static func equipar_pintura(p: Dictionary, id: StringName) -> bool:
	if not String(id) in (p.get("pinturas", []) as Array):
		return false
	p["pintura"] = String(id)
	return true


static func ficha_galeria_desbloqueada(p: Dictionary, id: StringName) -> bool:
	return String(id) in (p.get("galeria", []) as Array)


static func cinematica_vista(p: Dictionary, id: StringName) -> bool:
	return String(id) in (p.get("cinematicas_vistas", []) as Array)


static func marcar_cinematica_vista(p: Dictionary, id: StringName) -> bool:
	if id == &"":
		return false
	if not p.get("cinematicas_vistas") is Array:
		p["cinematicas_vistas"] = []
	var lista: Array = p["cinematicas_vistas"] as Array
	var clave: String = String(id)
	if clave in lista:
		return false
	lista.append(clave)
	return true


# --- Historia: final, poscréditos, fragmentos de archivo -----------------------------------------------------

## ¿Ya se vio el final de campaña? A partir de ahí algunas líneas tienen variante ("tras_final").
static func tras_final(p: Dictionary) -> bool:
	return cinematica_vista(p, &"final")


## Núcleos de Datos de la campaña recogidos (solo M1-M6, de 30).
static func nucleos_campana(p: Dictionary) -> int:
	var total: int = 0
	if not p.get("misiones") is Dictionary:
		return 0
	var misiones: Dictionary = p["misiones"]
	for id: StringName in DatosArchivo.MISIONES:
		if not misiones.has(String(id)) or not misiones[String(id)] is Dictionary:
			continue
		var lista: Variant = (misiones[String(id)] as Dictionary).get("nucleos", [])
		if lista is Array:
			for tomado: Variant in (lista as Array):
				if _verdadero(tomado):
					total += 1
	return total


## ¿Tiene los 30 Núcleos? Entonces la escena poscréditos se ve en su versión ampliada.
static func final_verdadero_disponible(p: Dictionary) -> bool:
	return nucleos_campana(p) >= DatosArchivo.TOTAL


static func final_verdadero_visto(p: Dictionary) -> bool:
	return bool(p.get("final_verdadero_visto", false))


static func marcar_final_verdadero_visto(p: Dictionary) -> bool:
	if final_verdadero_visto(p):
		return false
	p["final_verdadero_visto"] = true
	return true


## ¿El Núcleo de ese fragmento ya se recogió alguna vez? (solo entonces se puede leer en la Galería).
static func fragmento_disponible(p: Dictionary, id: StringName) -> bool:
	var partes: Dictionary = DatosArchivo.partir(id)
	if partes.is_empty() or not p.get("misiones") is Dictionary:
		return false
	var misiones: Dictionary = p["misiones"]
	var clave: String = String(partes["mision"])
	if not misiones.has(clave) or not misiones[clave] is Dictionary:
		return false
	var lista: Variant = (misiones[clave] as Dictionary).get("nucleos", [])
	var indice: int = int(partes["indice"])
	return lista is Array and (lista as Array).size() >= indice and _verdadero((lista as Array)[indice - 1])


static func fragmento_leido(p: Dictionary, id: StringName) -> bool:
	return String(id) in (p.get("fragmentos_leidos", []) as Array)


static func marcar_fragmento_leido(p: Dictionary, id: StringName) -> bool:
	if not DatosArchivo.existe(id):
		return false
	if not p.get("fragmentos_leidos") is Array:
		p["fragmentos_leidos"] = []
	var lista: Array = p["fragmentos_leidos"] as Array
	if String(id) in lista:
		return false
	lista.append(String(id))
	return true


## Fragmentos con Núcleo recogido que aún no se han leído.
static func fragmentos_sin_leer(p: Dictionary) -> int:
	var total: int = 0
	for id: StringName in DatosArchivo.ids():
		if fragmento_disponible(p, id) and not fragmento_leido(p, id):
			total += 1
	return total


static func cinematicas_vistas(p: Dictionary) -> Array[StringName]:
	var salida: Array[StringName] = []
	for item: Variant in (p.get("cinematicas_vistas", []) as Array):
		salida.append(StringName(String(item)))
	return salida


# --- Iniciales del récord arcade (3 letras o cifras, GDD §10.1) ---------------------------------------------

## Pasa a mayúsculas y deja solo A-Z y 0-9; devuelve "" si no quedan exactamente 3.
static func limpiar_iniciales(texto: String) -> String:
	var limpio: String = ""
	for letra: String in texto.to_upper():
		if (letra >= "A" and letra <= "Z") or (letra >= "0" and letra <= "9"):
			limpio += letra
	return limpio if limpio.length() == 3 else ""


static func iniciales_validas(texto: String) -> bool:
	return not texto.is_empty() and limpiar_iniciales(texto) == texto


## Cambia las iniciales de un récord ya insertado (posición que devolvió registrar_record) y las recuerda para la
## próxima vez. Devuelve false si no son válidas o la posición no existe.
static func poner_iniciales(p: Dictionary, dificultad: StringName, posicion: int, texto: String) -> bool:
	var iniciales: String = limpiar_iniciales(texto)
	var lista: Array = records(p, dificultad)
	if iniciales.is_empty() or posicion < 0 or posicion >= lista.size():
		return false
	(lista[posicion] as Dictionary)["iniciales"] = iniciales
	p["iniciales"] = iniciales
	return true


static func elegir_nave(p: Dictionary, id: StringName) -> bool:
	if not String(id) in (p["naves"] as Array):
		return false
	p["nave"] = String(id)
	return true


## Pesadilla: completar M6 en Difícil (GDD §9).
static func dificultad_disponible(p: Dictionary, dificultad: StringName) -> bool:
	if not DatosDificultad.DESBLOQUEO.has(dificultad):
		return false
	var condicion: Dictionary = DatosDificultad.DESBLOQUEO[dificultad]
	if condicion.is_empty():
		return true
	return completada(p, StringName(String(condicion["mision"])), StringName(String(condicion["dificultad"])))


static func dificultades(p: Dictionary) -> Array[StringName]:
	var lista: Array[StringName] = []
	for dificultad: StringName in DatosDificultad.ORDEN:
		if dificultad_disponible(p, dificultad):
			lista.append(dificultad)
	return lista


## Vuelo libre de una misión: cuando está completada en campaña (GDD §10.2) y tiene zona abierta.
static func vuelo_libre_disponible(p: Dictionary, id: StringName) -> bool:
	return DatosCampana.tiene_nivel(id) and id != &"prueba" and completada(p, id)


# --- Récords arcade (top 10 por dificultad) -------------------------------------------------------------------

static func records(p: Dictionary, dificultad: StringName) -> Array:
	var tabla: Dictionary = p["arcade"]
	return tabla.get(String(dificultad), [])


## Inserta la entrada en su tabla (orden de mayor a menor; a igual puntaje, la más antigua primero) y devuelve su
## posición 0..9, o -1 si no entra en el top.
static func registrar_record(p: Dictionary, entrada: Dictionary) -> int:
	# MODO PRUEBA: sin récords, sin Cromo Solar ni créditos (la corrida arcade marcada lo trae en `prueba`).
	if bool(entrada.get("prueba", false)) or ModoPrueba.bloquea_registro(p):
		return -1
	# Corrida arcade completa (hasta la última misión): desbloquea Cromo Solar aunque no entre en el top.
	if bool(entrada.get("completa", false)):
		p["arcade_completo"] = true
	# v1.2: la corrida arcade paga créditos al terminar (antes no daba ninguno). Solo las entradas de una corrida real
	# (Arcade.entrada_record, marcadas con "paga") cobran; un diccionario suelto no toca los créditos.
	if bool(entrada.get("paga", false)):
		var pago_a: int = pago_arcade(entrada)
		entrada["creditos"] = pago_a
		p["creditos"] = int(p.get("creditos", 0)) + pago_a
	actualizar_naves(p)
	var clave: String = String(entrada.get("dificultad", "normal"))
	var tabla: Dictionary = p["arcade"]
	var lista: Array = tabla.get(clave, [])
	var puntaje: int = int(entrada.get("puntaje", 0))
	var posicion: int = lista.size()
	for i: int in range(lista.size()):
		if puntaje > int((lista[i] as Dictionary).get("puntaje", 0)):
			posicion = i
			break
	var maximo: int = int(DatosCampana.ARCADE["records_max"])
	if posicion >= maximo:
		return -1
	lista.insert(posicion, entrada)
	while lista.size() > maximo:
		lista.pop_back()
	tabla[clave] = lista
	return posicion


## Créditos de una corrida arcade terminada (DatosCampana.ECONOMIA["arcade"]): 1 por cada `puntos_por_credito` puntos con tope,
## más el bono de corrida completa, por el factor de dificultad.
static func pago_arcade(entrada: Dictionary) -> int:
	var eco: Dictionary = DatosCampana.ECONOMIA["arcade"] as Dictionary
	var base: int = mini(int(eco["tope"]), floori(float(int(entrada.get("puntaje", 0))) / float(eco["puntos_por_credito"])))
	if bool(entrada.get("completa", false)):
		base += int(eco["bono_completa"])
	var factor: float = float(DatosDificultad.nivel(StringName(String(entrada.get("dificultad", "normal"))))["creditos"])
	return roundi(float(base) * factor)


# --- Armas por rareza, pilotos, pinturas comprables y récords extra (fase 9C) --------------------------------

static func armas_desbloqueadas(p: Dictionary) -> Array[StringName]:
	var lista: Array[StringName] = []
	var guardadas: Array = p.get("armas", []) as Array
	for id: StringName in DatosRareza.ORDEN:
		if String(id) in guardadas:
			lista.append(id)
	return lista


static func arma_equipada(p: Dictionary, ranura: StringName = &"primaria") -> StringName:
	var clave: String = "arma_secundaria" if ranura == &"secundaria" else "arma_primaria"
	var defecto: StringName = &"misil_estandar" if ranura == &"secundaria" else &"laser_estandar"
	var id: StringName = StringName(String(p.get(clave, String(defecto))))
	if not DatosRareza.existe(id):
		return defecto
	if StringName(DatosRareza.arma(id).get("ranura", &"primaria")) != ranura:
		return defecto
	if not String(id) in (p.get("armas", []) as Array):
		return defecto
	return id


static func desbloquear_arma(p: Dictionary, id: StringName) -> bool:
	if not DatosRareza.existe(id):
		return false
	if not p.get("armas") is Array:
		p["armas"] = ["laser_estandar", "misil_estandar"]
	var lista: Array = p["armas"] as Array
	if String(id) in lista:
		return false
	lista.append(String(id))
	return true


static func equipar_arma(p: Dictionary, id: StringName) -> bool:
	if not DatosRareza.existe(id) or not String(id) in (p.get("armas", []) as Array):
		return false
	var ranura: StringName = StringName(DatosRareza.arma(id).get("ranura", &"primaria"))
	var clave: String = "arma_secundaria" if ranura == &"secundaria" else "arma_primaria"
	p[clave] = String(id)
	return true


static func comprar_arma(p: Dictionary, id: StringName, equipar_al_comprar: bool = true) -> bool:
	if not DatosRareza.existe(id):
		return false
	var def: Dictionary = DatosRareza.arma(id)
	var precio: int = int(def.get("precio", 0))
	var lista: Array = p.get("armas", []) as Array
	if String(id) in lista or precio <= 0 or int(p.get("creditos", 0)) < precio:
		return false
	p["creditos"] = int(p["creditos"]) - precio
	desbloquear_arma(p, id)
	if equipar_al_comprar:
		equipar_arma(p, id)
	return true


static func comprar_pintura(p: Dictionary, id: StringName, equipar_al_comprar: bool = true) -> bool:
	if not DatosNaves.PINTURAS.has(id):
		return false
	var def: Dictionary = DatosNaves.pintura(id)
	var precio: int = int(def.get("precio", 0))
	var lista: Array = p.get("pinturas", []) as Array
	if String(id) in lista or precio <= 0 or int(p.get("creditos", 0)) < precio:
		return false
	p["creditos"] = int(p["creditos"]) - precio
	lista.append(String(id))
	if equipar_al_comprar:
		equipar_pintura(p, id)
	return true


static func pilotos_desbloqueados(p: Dictionary) -> Array[StringName]:
	var lista: Array[StringName] = []
	var guardados: Array = p.get("pilotos", ["mateo"]) as Array
	for id: StringName in DatosPilotos.ORDEN:
		if String(id) in guardados:
			lista.append(id)
	return lista


static func piloto_equipado(p: Dictionary) -> StringName:
	var id: StringName = StringName(String(p.get("piloto", "mateo")))
	if DatosPilotos.existe(id) and String(id) in (p.get("pilotos", ["mateo"]) as Array):
		return id
	return &"mateo"


static func desbloquear_piloto(p: Dictionary, id: StringName) -> bool:
	if not DatosPilotos.existe(id):
		return false
	if not p.get("pilotos") is Array:
		p["pilotos"] = ["mateo"]
	var lista: Array = p["pilotos"] as Array
	if String(id) in lista:
		return false
	lista.append(String(id))
	return true


static func equipar_piloto(p: Dictionary, id: StringName) -> bool:
	if not DatosPilotos.existe(id) or not String(id) in (p.get("pilotos", []) as Array):
		return false
	p["piloto"] = String(id)
	return true


static func comprar_piloto(p: Dictionary, id: StringName, equipar_al_comprar: bool = true) -> bool:
	if not DatosPilotos.existe(id):
		return false
	var def: Dictionary = DatosPilotos.ficha(id)
	var precio: int = int(def.get("precio", 0))
	var lista: Array = p.get("pilotos", []) as Array
	if String(id) in lista or precio <= 0 or int(p.get("creditos", 0)) < precio:
		return false
	p["creditos"] = int(p["creditos"]) - precio
	desbloquear_piloto(p, id)
	if equipar_al_comprar:
		equipar_piloto(p, id)
	return true


static func _clave_tabla(modo_tabla: StringName) -> String:
	match modo_tabla:
		&"infinito":
			return "records_infinito"
		&"asalto":
			return "records_asalto"
		_:
			return "arcade"


static func records_modo(p: Dictionary, modo_tabla: StringName, dificultad: StringName) -> Array:
	var clave: String = _clave_tabla(modo_tabla)
	if not p.get(clave) is Dictionary:
		return []
	return (p[clave] as Dictionary).get(String(dificultad), [])


static func registrar_record_modo(p: Dictionary, modo_tabla: StringName, entrada: Dictionary) -> int:
	if modo_tabla == &"arcade":
		return registrar_record(p, entrada)
	if bool(entrada.get("prueba", false)) or ModoPrueba.bloquea_registro(p):
		return -1
	if modo_tabla == &"asalto" and bool(entrada.get("completa", false)):
		p["asalto_completo"] = true
		actualizar_naves(p)
	var clave_tabla: String = _clave_tabla(modo_tabla)
	if not p.get(clave_tabla) is Dictionary:
		p[clave_tabla] = {}
	var clave_dif: String = String(entrada.get("dificultad", "normal"))
	var tabla: Dictionary = p[clave_tabla] as Dictionary
	var lista: Array = tabla.get(clave_dif, [])
	var puntaje: int = int(entrada.get("puntaje", 0))
	var posicion: int = lista.size()
	for i: int in range(lista.size()):
		if puntaje > int((lista[i] as Dictionary).get("puntaje", 0)):
			posicion = i
			break
	var maximo: int = int(DatosCampana.ARCADE["records_max"])
	if posicion >= maximo:
		return -1
	lista.insert(posicion, entrada)
	while lista.size() > maximo:
		lista.pop_back()
	tabla[clave_dif] = lista
	return posicion


static func poner_iniciales_modo(p: Dictionary, modo_tabla: StringName, dificultad: StringName, posicion: int, texto: String) -> bool:
	if modo_tabla == &"arcade":
		return poner_iniciales(p, dificultad, posicion, texto)
	var iniciales: String = limpiar_iniciales(texto)
	var lista: Array = records_modo(p, modo_tabla, dificultad)
	if iniciales.is_empty() or posicion < 0 or posicion >= lista.size():
		return false
	(lista[posicion] as Dictionary)["iniciales"] = iniciales
	p["iniciales"] = iniciales
	return true
