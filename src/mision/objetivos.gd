class_name Objetivos
extends RefCounted
## Objetivos de una zona (principal y OPCIONALES): destruir una lista de blancos, con límite de tiempo opcional
## (contado desde la entrada a la zona). Emite `cumplido`/`fallado` y avisa en el bus de Eventos.

signal cumplido(id: StringName, opcional: bool)
signal fallado(id: StringName)

const ACTIVO: StringName = &"activo"
const CUMPLIDO: StringName = &"cumplido"
const FALLADO: StringName = &"fallado"

var lista: Array[Dictionary] = []
var tiempo: float = 0.0
## v1.2: misión y zona a las que está enlazado (solo los objetivos de cacería con "presa" las necesitan; ver `enlazar`).
var mision: Mision = null
var arena: TramoArena = null


func configurar(defs: Array) -> void:
	lista.clear()
	tiempo = 0.0
	for def: Dictionary in defs:
		var blancos: Array[StringName] = []
		for b: Variant in def.get("blancos", []):
			blancos.append(StringName(b))
		lista.append({"id": def["id"], "texto": String(def.get("texto", "")), "opcional": bool(def.get("opcional", false)),
			"limite": float(def.get("limite", 0.0)), "blancos": blancos, "total": blancos.size(), "estado": ACTIVO,
			"presa": (def.get("presa", {}) as Dictionary).duplicate(), "caceria": null, "reintento": 0.0})


func avanzar(delta: float) -> void:
	tiempo += delta
	for objetivo: Dictionary in lista:
		if objetivo["estado"] == ACTIVO and float(objetivo["limite"]) > 0.0 and tiempo > float(objetivo["limite"]):
			objetivo["estado"] = FALLADO
			fallado.emit(objetivo["id"])
		elif objetivo["estado"] == ACTIVO and objetivo["caceria"] != null:
			_avanzar_caceria(objetivo, delta)


## v1.2 · Cacerías de la campaña: crea la `Caceria` de cada objetivo que traiga "presa" ({"nivel", "aparece" (s desde que
## se entra a la zona), "tiempo", "puntos", "creditos"}). La llama Caceria.preparar (no con el bot ni en vuelo libre).
func enlazar(duenia: Mision, zona: TramoArena) -> void:
	mision = duenia
	arena = zona
	for objetivo: Dictionary in lista:
		var presa: Dictionary = objetivo["presa"]
		if presa.is_empty() or objetivo["caceria"] != null:
			continue
		var caceria: Caceria = Caceria.new()
		caceria.configurar(duenia, zona, StringName(presa.get("nivel", &"novato")), presa)
		objetivo["caceria"] = caceria
		# Se conectan por id (sin lambdas ni el diccionario capturados): así no hay ciclo de referencias Objetivos <-> Caceria.
		caceria.derribada.connect(_derribar_por_id.bind(objetivo["id"]))
		caceria.escapada.connect(_fallar_por_id.bind(objetivo["id"]))


## La presa cayó antes de escapar: cuenta como su único blanco.
func _derribar_por_id(_presa: EnemigoCaza, id: StringName) -> void:
	for objetivo: Dictionary in lista:
		var blancos: Array = objetivo["blancos"]
		if objetivo["id"] == id and not blancos.is_empty():
			blanco_destruido(StringName(blancos[0]))


func _fallar_por_id(_presa: EnemigoCaza, id: StringName) -> void:
	for objetivo: Dictionary in lista:
		if objetivo["id"] == id:
			_fallar(objetivo)


func _fallar(objetivo: Dictionary) -> void:
	if objetivo["estado"] != ACTIVO:
		return
	objetivo["estado"] = FALLADO
	fallado.emit(objetivo["id"])


## Hace salir a la presa a su hora, la cuenta y, si la retiraron (reaparición del jugador), la repone hasta
## DatosPresas.REINTENTOS_MAX veces.
func _avanzar_caceria(objetivo: Dictionary, delta: float) -> void:
	var caceria: Caceria = objetivo["caceria"]
	caceria.avanzar(delta)
	match caceria.estado:
		Caceria.ESPERA:
			if tiempo >= float((objetivo["presa"] as Dictionary).get("aparece", 60.0)):
				caceria.lanzar()
		Caceria.PERDIDA:
			objetivo["reintento"] = float(objetivo["reintento"]) + delta
			if float(objetivo["reintento"]) >= DatosPresas.REINTENTO_ESPERA:
				objetivo["reintento"] = 0.0
				if caceria.lanzamientos > DatosPresas.REINTENTOS_MAX:
					_fallar(objetivo)
				elif caceria.puede_lanzarse():
					caceria.lanzar()


## Un blanco destruido: descuenta en los objetivos activos que lo piden.
func blanco_destruido(id_blanco: StringName) -> void:
	for objetivo: Dictionary in lista:
		var blancos: Array[StringName] = objetivo["blancos"]
		if objetivo["estado"] != ACTIVO or not id_blanco in blancos:
			continue
		blancos.erase(id_blanco)
		if blancos.is_empty():
			objetivo["estado"] = CUMPLIDO
			cumplido.emit(objetivo["id"], bool(objetivo["opcional"]))
			Eventos.objetivo_cumplido.emit(objetivo["id"])


func principal_cumplido() -> bool:
	for objetivo: Dictionary in lista:
		if not bool(objetivo["opcional"]) and objetivo["estado"] != CUMPLIDO:
			return false
	return true


func cumplidos(opcionales: bool) -> Array[StringName]:
	var ids: Array[StringName] = []
	for objetivo: Dictionary in lista:
		if bool(objetivo["opcional"]) == opcionales and objetivo["estado"] == CUMPLIDO:
			ids.append(objetivo["id"])
	return ids


func restantes(objetivo: Dictionary) -> int:
	return (objetivo["blancos"] as Array).size()


## Línea de HUD: el primer objetivo principal activo con su cuenta, y el opcional activo con su tiempo.
func texto() -> String:
	var partes: PackedStringArray = []
	for objetivo: Dictionary in lista:
		if objetivo["estado"] != ACTIVO:
			continue
		var caceria: Caceria = objetivo["caceria"]
		if (caceria != null and not caceria.activa()) or (caceria == null and not (objetivo["presa"] as Dictionary).is_empty()):
			# Cacería: no se anuncia hasta que la presa sale (y mientras la reponen); sin enlazar (bot, arcade) no existe.
			continue
		var hechos: int = int(objetivo["total"]) - restantes(objetivo)
		var linea: String = "%s %d/%d" % [TranslationServer.translate(String(objetivo["texto"])), hechos, int(objetivo["total"])]
		if caceria != null:
			linea += " (%d s)" % ceili(caceria.restante())
		elif float(objetivo["limite"]) > 0.0:
			linea += " (%d s)" % ceili(maxf(0.0, float(objetivo["limite"]) - tiempo))
		partes.append(linea)
	return "  ·  ".join(partes)
