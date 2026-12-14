class_name DatosPilotos
extends RefCounted
## Habilidades de Mateo: cada ficha combina un rasgo pasivo y una acción con enfriamiento.
## Los ids se conservan por compatibilidad con el progreso y las opciones del bot.

const NOMBRE_PILOTO: String = "RADIO_NOMBRE_MATEO"
const RETRATO_PILOTO: String = "res://assets/retratos/mateo.png"

const ORDEN: Array[StringName] = [&"mateo", &"clara", &"krane", &"valeria"]

const FICHAS: Dictionary = {
	&"mateo": {
		"rareza": &"comun",
		"estilo": "ESTILO_PILOTO_MATEO",
		"nombre": "PILOTO_MATEO",
		"rasgo": "PILOTO_RASGO_MATEO",
		"habilidad": "PILOTO_HAB_MATEO",
		"mentor": "PILOTO_MENTOR_MATEO",
		"retrato_mentor": RETRATO_PILOTO,
		"color": Color(0.0, 0.898, 1.0),
		"precio": 0,
		"desbloqueo": {},
		"enfriamiento": 20.0,
		"duracion": 5.0,
		"pasivo": {"combo_extra": 1.0, "fijacion_factor": 0.90},
		"activa": &"sobrecarga",
		# Sobrecarga: +35 % de cadencia y el láser sube un escalón.
		"efecto": {"cadencia": 1.35, "laser_sube": 1},
	},
	&"clara": {
		"rareza": &"rara",
		"estilo": "ESTILO_PILOTO_CLARA",
		"nombre": "PILOTO_CLARA",
		"rasgo": "PILOTO_RASGO_CLARA",
		"habilidad": "PILOTO_HAB_CLARA",
		"mentor": "PILOTO_MENTOR_CLARA",
		"retrato_mentor": "res://assets/retratos/clara.png",
		"color": Color(0.18, 0.9, 0.55),
		"precio": 900,
		"desbloqueo": {"mision": "m2"},
		"enfriamiento": 24.0,
		"duracion": 2.0,
		"pasivo": {"escudo_recarga_factor": 1.25, "escudo_espera_factor": 0.85, "emp_max_extra": 1},
		"activa": &"reparacion",
		# Reparación de campo: 25 % del casco y escudo lleno al instante.
		"efecto": {"casco": 0.25, "escudo": 1.0},
	},
	&"krane": {
		"rareza": &"epica",
		"estilo": "ESTILO_PILOTO_KRANE",
		"nombre": "PILOTO_KRANE",
		"rasgo": "PILOTO_RASGO_KRANE",
		"habilidad": "PILOTO_HAB_KRANE",
		"mentor": "PILOTO_MENTOR_KRANE",
		"retrato_mentor": "res://assets/retratos/krane.png",
		"color": Color(1.0, 0.45, 0.12),
		"precio": 1600,
		"desbloqueo": {"mision": "m5"},
		"enfriamiento": 18.0,
		"duracion": 6.0,
		"pasivo": {"velocidad_factor": 1.10, "giro_factor": 1.12, "laser_dano_factor": 1.10},
		"activa": &"frenesi",
		# Frenesí: +45 % de cadencia y barra de turbo llena.
		"efecto": {"cadencia": 1.45, "turbo": 1.0},
	},
	&"valeria": {
		"rareza": &"legendaria",
		"estilo": "ESTILO_PILOTO_VALERIA",
		"nombre": "PILOTO_VALERIA",
		"rasgo": "PILOTO_RASGO_VALERIA",
		"habilidad": "PILOTO_HAB_VALERIA",
		"mentor": "PILOTO_MENTOR_VALERIA",
		"retrato_mentor": "res://assets/retratos/mendez.png",
		"color": Color(1.0, 0.82, 0.25),
		"precio": 2100,
		"desbloqueo": {"platas": 6},
		"enfriamiento": 22.0,
		"duracion": 4.0,
		"pasivo": {"escudo_factor": 1.18, "creditos_factor": 1.15, "bengalas_extra": 1},
		"activa": &"barrido",
		# Barrido táctico: borra las balas enemigas a 140 m, suelta bengalas si hay misil a menos de 160 m, +25 % cadencia.
		"efecto": {"cadencia": 1.25, "radio_barrido": 140.0, "bengalas_misil": 160.0},
	},
}


## Activación automática del bot: casco bajo (Reparación), misil cerca o escudo agotado (Barrido), o combo alto
## (Sobrecarga y Frenesí). El jugador usa su botón de habilidad.
const AUTO: Dictionary = {"casco_reparacion": 0.45, "misil_barrido": 120.0, "combo": 8}


static func existe(id: StringName) -> bool:
	return FICHAS.has(id)


static func ficha(id: StringName) -> Dictionary:
	return FICHAS.get(id, FICHAS[&"mateo"]) as Dictionary


static func aplicar_pasivo(datos_nave: Dictionary, id: StringName) -> Dictionary:
	var salida: Dictionary = datos_nave.duplicate()
	var f: Dictionary = ficha(id)
	var p: Dictionary = f.get("pasivo", {}) as Dictionary
	salida["combo_extra"] = float(salida.get("combo_extra", 0.0)) + float(p.get("combo_extra", 0.0))
	salida["fijacion_factor"] = float(salida.get("fijacion_factor", 1.0)) * float(p.get("fijacion_factor", 1.0))
	salida["escudo_recarga"] = float(salida.get("escudo_recarga", 14.0)) * float(p.get("escudo_recarga_factor", 1.0))
	salida["escudo_espera"] = float(salida.get("escudo_espera", 3.5)) * float(p.get("escudo_espera_factor", 1.0))
	salida["emp_max"] = int(salida.get("emp_max", 3)) + int(p.get("emp_max_extra", 0))
	var v_factor: float = float(p.get("velocidad_factor", 1.0))
	salida["velocidad_base"] = float(salida.get("velocidad_base", 52.0)) * v_factor
	salida["velocidad_turbo"] = float(salida.get("velocidad_turbo", 95.0)) * v_factor
	var g_factor: float = float(p.get("giro_factor", 1.0))
	salida["giro_guinada"] = float(salida.get("giro_guinada", 1.65)) * g_factor
	salida["giro_cabeceo"] = float(salida.get("giro_cabeceo", 1.65)) * g_factor
	salida["laser_dano"] = float(salida.get("laser_dano", 14.0)) * float(p.get("laser_dano_factor", 1.0))
	salida["escudo"] = float(salida.get("escudo", 100.0)) * float(p.get("escudo_factor", 1.0))
	salida["bengalas_max"] = int(salida.get("bengalas_max", int(DatosArmas.CONTRAMEDIDAS["cargas_max"]))) + int(p.get("bengalas_extra", 0))
	return salida


static func bono_creditos(id: StringName) -> float:
	var p: Dictionary = ficha(id).get("pasivo", {}) as Dictionary
	return float(p.get("creditos_factor", 1.0))
