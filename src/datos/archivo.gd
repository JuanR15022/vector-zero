class_name DatosArchivo
extends RefCounted
## Archivo de los Núcleos de Datos: cada uno de los 30 (5 por misión) guarda un fragmento corto de registro. Se lee por
## radio al recogerlo y se puede releer en la Galería (sección Archivo). Entre todos cuentan en clave el origen de
## Vector Zero y apuntan a la secuela. Con los 30 se desbloquea la versión ampliada de la escena poscréditos.
## Ids de fragmento: "m3_2" (misión, número de Núcleo). El archivo final se llama `ID_FINAL`.

const MISIONES: Array[StringName] = [&"m1", &"m2", &"m3", &"m4", &"m5", &"m6"]
const POR_MISION: int = 5
const TOTAL: int = 30
const ID_FINAL: StringName = &"vector0"

## Lectura por radio: duración según la longitud del texto (3 s de base + lectura).
const RADIO_BASE: float = 2.4
const RADIO_POR_CARACTER: float = 0.042
const RADIO_MAX: float = 8.0


static func id_fragmento(mision: StringName, indice: int) -> StringName:
	return StringName("%s_%d" % [String(mision), indice])


## Todos los ids en orden de misión y número.
static func ids() -> Array[StringName]:
	var salida: Array[StringName] = []
	for mision: StringName in MISIONES:
		for indice: int in range(1, POR_MISION + 1):
			salida.append(id_fragmento(mision, indice))
	return salida


static func existe(id: StringName) -> bool:
	var partes: Dictionary = partir(id)
	return not partes.is_empty()


## {"mision": StringName, "indice": int} o {} si el id no es un fragmento válido.
static func partir(id: StringName) -> Dictionary:
	var texto: String = String(id)
	var corte: int = texto.find("_")
	if corte <= 0:
		return {}
	var mision: StringName = StringName(texto.substr(0, corte))
	var cola: String = texto.substr(corte + 1)
	if not mision in MISIONES or not cola.is_valid_int():
		return {}
	var indice: int = cola.to_int()
	if indice < 1 or indice > POR_MISION:
		return {}
	return {"mision": mision, "indice": indice}


static func clave_texto(id: StringName) -> String:
	return "ARCH_" + String(id).to_upper()


## Duración en pantalla del fragmento cuando suena por radio.
static func duracion_radio(texto: String) -> float:
	return clampf(RADIO_BASE + float(texto.length()) * RADIO_POR_CARACTER, RADIO_BASE, RADIO_MAX)
