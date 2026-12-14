class_name DatosHistoria
extends RefCounted
## v1.3 · Orden de la historia en campaña y lista única de TODAS las líneas habladas (para el generador de voces).
##
## Flujo de campaña: [intro] → briefing mN → misión → resultados → escenas tras la misión (solo la primera vez que se
## completa) → hangar → briefing m(N+1)... La M6 termina con la cinemática "final", créditos y la escena poscréditos.

## Escenas que siguen a los resultados la primera vez que se completa cada misión en campaña (las ya vistas se omiten).
const TRAS_MISION: Dictionary = {
	&"m1": [&"cierre_m1", &"hangar_m1"],
	&"m2": [&"cierre_m2", &"hangar_m2"],
	&"m3": [&"cierre_m3", &"entreactos", &"hangar_m3"],
	&"m4": [&"cierre_m4", &"hangar_m4"],
	&"m5": [&"cierre_m5", &"hangar_m5"],
	&"m6": [&"final"],
}


## Escenas pendientes tras completar `mision` en campaña (en orden, sin las ya vistas).
static func escenas_tras_mision(p: Dictionary, mision: StringName) -> Array[StringName]:
	var salida: Array[StringName] = []
	for item: Variant in (TRAS_MISION.get(mision, []) as Array):
		var id: StringName = StringName(item)
		if DatosCinematicas.existe(id) and not Progreso.cinematica_vista(p, id):
			salida.append(id)
	return salida


## Todas las líneas habladas del juego: [{"id", "personaje", "clave", "origen"}]. "origen" = radio | radio_variante |
## radio_vesper | cine:<id> | presa. Las claves están en i18n/textos.csv (es y en). Los fragmentos de archivo (voz
## "registro") van aparte en DatosArchivo (ARCH_*).
static func lineas_habladas() -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	for entrada: Dictionary in DatosRadioGuion.todas_las_lineas():
		salida.append({"id": StringName(entrada["id"]), "personaje": StringName(entrada["personaje"]), "clave": String(entrada["clave"]),
			"origen": "radio"})
	for id_v: Variant in DatosRadioGuion.VARIANTES_TRAS_FINAL:
		var base: Dictionary = DatosRadioGuion.buscar_por_id(StringName(id_v))
		var variante: Dictionary = DatosRadioGuion.VARIANTES_TRAS_FINAL[id_v] as Dictionary
		salida.append({"id": StringName(String(id_v) + "_v"), "personaje": StringName(variante.get("personaje", base.get("personaje", &"mendez"))),
			"clave": String(variante["clave"]), "origen": "radio_variante"})
	for entrada_v: Dictionary in DatosRadioGuion.VESPER:
		salida.append({"id": StringName(entrada_v["id"]), "personaje": StringName(entrada_v["personaje"]), "clave": String(entrada_v["clave"]),
			"origen": "radio_vesper"})
	for cine_id: StringName in DatosCinematicas.ORDEN_TODAS:
		var vistas: Dictionary = {}
		var versiones: Array[Dictionary] = [DatosCinematicas.obtener(cine_id)]
		if cine_id == &"poscreditos":
			versiones.append(DatosCinematicas.obtener(cine_id, true))
		var n: int = 0
		for datos: Dictionary in versiones:
			for plano: Dictionary in (datos.get("planos", []) as Array):
				for sub: Dictionary in (plano.get("subtitulos", []) as Array):
					var personaje: StringName = StringName(sub.get("personaje", &"mateo"))
					if personaje == &"narrador":
						continue
					for campo: String in ["clave", "clave_tras_final"]:
						var clave: String = String(sub.get(campo, ""))
						if clave.is_empty() or vistas.has(clave):
							continue
						vistas[clave] = true
						n += 1
						salida.append({"id": StringName("%s_%02d" % [String(cine_id), n]), "personaje": personaje, "clave": clave,
							"origen": "cine:" + String(cine_id)})
	for nivel: String in ["NOVATO", "MEDIO", "AS", "ESCAPO", "DERRIBADA"]:
		salida.append({"id": StringName("presa_" + nivel.to_lower()), "personaje": &"clara", "clave": "RADIO_PRESA_" + nivel,
			"origen": "presa"})
	return salida
