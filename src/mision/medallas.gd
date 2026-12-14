class_name Medallas
extends RefCounted
## Puntaje final, medalla e insignias (GDD §8). Puro: recibe el resultado de la misión y devuelve el desglose.
##   Total = (P_combate + P_jefe + P_tiempo + P_salud + P_exploración) × M_dificultad
## Insignias: as (0 daño al casco y sin reinicios), archivista (5/5 núcleos), relampago (bajo el tiempo objetivo),
## heroe (opcional + rescate en la misma partida). Sin misión completada no hay medalla ni insignias.
##
## Claves que lee de `r`: completada, puntaje_combate, puntaje_jefe, tiempo, casco, casco_max, dano_casco, reinicios,
## nucleos (Array o int), secretos (Array o int), opcionales (Array o int), rescates (Array o int).


static func _cuenta(valor: Variant) -> int:
	if valor is Array:
		return (valor as Array).size()
	if valor is int or valor is float:
		return int(valor)
	return 0


static func puntos_tiempo(tiempo: float, objetivo: float) -> int:
	if tiempo <= objetivo:
		return DatosPuntaje.TIEMPO
	return maxi(0, DatosPuntaje.TIEMPO - DatosPuntaje.TIEMPO_DECAE * ceili(tiempo - objetivo))


static func calcular(r: Dictionary, id_mision: StringName, dificultad: StringName) -> Dictionary:
	var ficha: Dictionary = DatosCampana.ficha(id_mision)
	var completada: bool = bool(r.get("completada", false))
	var tiempo: float = float(r.get("tiempo", 0.0))
	var objetivo: float = float(ficha["tiempo_objetivo"])
	var combate: int = int(r.get("puntaje_combate", 0))
	var jefe: int = int(r.get("puntaje_jefe", 0))
	var p_tiempo: int = puntos_tiempo(tiempo, objetivo) if completada else 0
	var casco_max: float = maxf(float(r.get("casco_max", 1.0)), 1.0)
	var sin_dano: bool = float(r.get("dano_casco", 0.0)) <= 0.0
	var p_salud: int = 0
	if completada:
		p_salud = roundi(float(DatosPuntaje.SALUD) * clampf(float(r.get("casco", 0.0)) / casco_max, 0.0, 1.0))
		if sin_dano:
			p_salud += DatosPuntaje.SIN_DANO
	var nucleos: int = _cuenta(r.get("nucleos", 0))
	var secretos: int = _cuenta(r.get("secretos", 0))
	var opcionales: int = _cuenta(r.get("opcionales", 0))
	var rescates: int = _cuenta(r.get("rescates", 0))
	var exploracion: int = mini(nucleos * DatosPuntaje.NUCLEO, DatosPuntaje.NUCLEO_MAX) \
		+ mini(secretos * DatosPuntaje.SECRETO, DatosPuntaje.SECRETO_MAX) \
		+ opcionales * DatosPuntaje.OPCIONAL + rescates * DatosPuntaje.RESCATE
	var multiplicador: float = float(DatosDificultad.nivel(dificultad)["puntaje"])
	var total: int = roundi(float(combate + jefe + p_tiempo + p_salud + exploracion) * multiplicador)
	# v1.4 (DatosVidas, solo campaña): las naves perdidas restan una fracción del total y, con él, la medalla.
	var penalizacion: int = roundi(float(total) * clampf(float(r.get("penalizacion_puntaje", 0.0)), 0.0, 1.0))
	total -= penalizacion
	var medalla: StringName = &""
	var insignias: Array[StringName] = []
	if completada:
		for rango: StringName in DatosCampana.RANGOS:
			if total >= int(ficha[String(rango)]):
				medalla = rango
		# Haber seguido tras una derrota limita la medalla.
		var tope: int = DatosCampana.RANGOS.find(StringName(String(r.get("medalla_tope", ""))))
		if tope >= 0 and DatosCampana.RANGOS.find(medalla) > tope:
			medalla = DatosCampana.RANGOS[tope]
		if sin_dano and int(r.get("reinicios", 0)) == 0:
			insignias.append(&"as")
		if nucleos >= DatosCampana.NUCLEOS_POR_MISION:
			insignias.append(&"archivista")
		if tiempo <= objetivo:
			insignias.append(&"relampago")
		if opcionales > 0 and rescates > 0:
			insignias.append(&"heroe")
	return {
		"combate": combate, "jefe": jefe, "tiempo": p_tiempo, "salud": p_salud, "exploracion": exploracion,
		"multiplicador": multiplicador, "penalizacion": penalizacion, "total": total, "medalla": medalla, "insignias": insignias,
	}
