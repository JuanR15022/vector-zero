class_name DatosDiario
extends RefCounted
## v1.3 · Diario de misión (pedido de Juan): resumen claro de la historia que se va llenando al avanzar. Se lee desde la
## pausa y desde el menú principal (DiarioMision). Solo datos y reglas; el texto vive en i18n/textos.csv (DIARIO_*).
##
## Entradas, en orden: prólogo (siempre), quién es quién (siempre; crece con Krane, VESPER y la verdad de ÁBACO),
## M1..M6 (la siguiente por jugar se ve "en curso" con su objetivo; las completadas, con su resumen) y, al terminar la
## campaña, el epílogo y la escena poscréditos.

const ORDEN: Array[StringName] = [&"prologo", &"personajes", &"m1", &"m2", &"m3", &"m4", &"m5", &"m6", &"epilogo", &"secuela"]

const BLOQUEADA: StringName = &"bloqueada"
const EN_CURSO: StringName = &"en_curso"
const LEIDA: StringName = &"leida"

## Qué cinemática vista abre cada entrada de cierre.
const REQUISITO_CINE: Dictionary = {&"epilogo": &"final", &"secuela": &"poscreditos"}


static func es_mision(id: StringName) -> bool:
	return id in DatosCampana.ORDEN


static func estado(p: Dictionary, id: StringName) -> StringName:
	if id == &"prologo" or id == &"personajes":
		return LEIDA
	if es_mision(id):
		if Progreso.completada(p, id):
			return LEIDA
		return EN_CURSO if Progreso.mision_desbloqueada(p, id) else BLOQUEADA
	if REQUISITO_CINE.has(id):
		return LEIDA if Progreso.cinematica_vista(p, StringName(REQUISITO_CINE[id])) else BLOQUEADA
	return BLOQUEADA


static func clave_titulo(id: StringName) -> String:
	if es_mision(id):
		return String(DatosCampana.ficha(id)["nombre"])
	return "DIARIO_%s_TIT" % String(id).to_upper()


## Claves del cuerpo de la entrada según el progreso (se unen con una línea en blanco). [] si está bloqueada.
static func claves_texto(p: Dictionary, id: StringName) -> Array[String]:
	var salida: Array[String] = []
	match estado(p, id):
		BLOQUEADA:
			return salida
		EN_CURSO:
			salida.append("DIARIO_%s_OBJ" % String(id).to_upper())
			return salida
	if id == &"personajes":
		salida.append("DIARIO_PERSONAJES_TXT")
		if Progreso.completada(p, &"m2"):
			salida.append("DIARIO_PERSONAJES_KRANE")
		if Progreso.completada(p, &"m3"):
			salida.append("DIARIO_PERSONAJES_VESPER")
		if Progreso.completada(p, &"m5"):
			salida.append("DIARIO_PERSONAJES_VERDAD")
		return salida
	if es_mision(id):
		# La completada recuerda también qué había en juego.
		salida.append("DIARIO_%s_OBJ" % String(id).to_upper())
		salida.append("DIARIO_%s_TXT" % String(id).to_upper())
		return salida
	salida.append("DIARIO_%s_TXT" % String(id).to_upper())
	return salida


## Todas las claves que el diario puede mostrar (para comprobar el CSV).
static func todas_las_claves() -> Array[String]:
	var salida: Array[String] = ["DIARIO_TIT", "DIARIO_SUB", "DIARIO_BLOQUEADA", "DIARIO_EN_CURSO", "DIARIO_COMPLETADA",
		"DIARIO_PERSONAJES_TXT", "DIARIO_PERSONAJES_KRANE", "DIARIO_PERSONAJES_VESPER", "DIARIO_PERSONAJES_VERDAD"]
	for id: StringName in ORDEN:
		salida.append(clave_titulo(id))
		if es_mision(id):
			salida.append("DIARIO_%s_OBJ" % String(id).to_upper())
			salida.append("DIARIO_%s_TXT" % String(id).to_upper())
		elif id != &"personajes":
			salida.append("DIARIO_%s_TXT" % String(id).to_upper())
	return salida


## Entradas que ya tienen algo que leer.
static func disponibles(p: Dictionary) -> int:
	var total: int = 0
	for id: StringName in ORDEN:
		if estado(p, id) != BLOQUEADA:
			total += 1
	return total


## Entrada con la que se abre el diario: la misión en curso si la hay; si no, la última con texto.
static func entrada_inicial(p: Dictionary) -> StringName:
	var ultima: StringName = &"prologo"
	for id: StringName in ORDEN:
		var e: StringName = estado(p, id)
		if e == EN_CURSO:
			return id
		if e == LEIDA:
			ultima = id
	return ultima
