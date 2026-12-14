class_name DatosRareza
extends RefCounted
## Catálogo de armas por rareza (fase 9C): común, rara, épica y legendaria, tanto primarias como secundarias.
## Cada arma define su mecánica propia (ráfaga, perdigonada, rebote, perforante, cadena eléctrica, explosivo,
## crítico por combo, enjambre, iónico borra-balas, mina de gravedad) además de sus factores y sonido.

const RAREZAS_ORDEN: Array[StringName] = [&"comun", &"rara", &"epica", &"legendaria"]

const RAREZAS: Dictionary = {
	&"comun": {"nombre": "RAREZA_COMUN", "color": Color(0.68, 0.75, 0.84), "peso": 50, "orden": 0},
	&"rara": {"nombre": "RAREZA_RARA", "color": Color(0.18, 0.68, 1.0), "peso": 30, "orden": 1},
	&"epica": {"nombre": "RAREZA_EPICA", "color": Color(0.76, 0.36, 1.0), "peso": 15, "orden": 2},
	&"legendaria": {"nombre": "RAREZA_LEGENDARIA", "color": Color(1.0, 0.78, 0.16), "peso": 5, "orden": 3},
}

const ORDEN: Array[StringName] = [
	&"laser_estandar",
	&"canon_rafaga",
	&"escopeta_plasma",
	&"pulso_rebote",
	&"lanza_perforante",
	&"haz_arco",
	&"canon_nova",
	&"sable_cuantico",
	&"misil_estandar",
	&"misil_enjambre",
	&"torpedo_ion",
	&"mina_gravedad",
]

const ARMAS: Dictionary = {
	# --- Primarias (8) ---
	&"laser_estandar": {
		"nombre": "ARMA_LASER_ESTANDAR",
		"desc": "ARMA_DESC_LASER_ESTANDAR",
		"rareza": &"comun",
		"ranura": &"primaria",
		"precio": 0,
		"mecanica": &"estandar",
		"papel": &"fuego_frontal",
		"dano_factor": 1.0,
		"cadencia_factor": 1.0,
		"velocidad_factor": 1.0,
		"sonido": &"laser",
		"desbloqueo": {},
	},
	&"canon_rafaga": {
		"nombre": "ARMA_CANON_RAFAGA",
		"desc": "ARMA_DESC_CANON_RAFAGA",
		"rareza": &"comun",
		"ranura": &"primaria",
		"precio": 420,
		"mecanica": &"rafaga",
		"papel": &"fuego_frontal",
		# 3 pulsos por disparo a 0,42 de cadencia: ~1,16× el DPS del láser de serie (docs/BALANCE.md).
		"dano_factor": 0.92,
		"cadencia_factor": 0.42,
		"velocidad_factor": 1.20,
		"pulsos_rafaga": 3,
		"intervalo_rafaga": 0.055,
		"sonido": &"laser_2",
		"desbloqueo": {"derrotado": "j1"},
	},
	&"escopeta_plasma": {
		"nombre": "ARMA_ESCOPETA_PLASMA",
		"desc": "ARMA_DESC_ESCOPETA_PLASMA",
		"rareza": &"rara",
		"ranura": &"primaria",
		"precio": 850,
		"mecanica": &"perdigon",
		"papel": &"quemarropa",
		# 5 perdigones × 0,7 × cadencia 0,62 ≈ 1,09× el láser si entran todos (a quemarropa).
		"dano_factor": 0.7,
		"cadencia_factor": 0.62,
		"velocidad_factor": 0.95,
		"alcance": 145.0,
		"perdigones": 5,
		"dispersion": 0.11,
		"sonido": &"laser_3",
		"desbloqueo": {"tienda": true},
	},
	&"pulso_rebote": {
		"nombre": "ARMA_PULSO_REBOTE",
		"desc": "ARMA_DESC_PULSO_REBOTE",
		"rareza": &"rara",
		"ranura": &"primaria",
		"precio": 920,
		"mecanica": &"rebote",
		"papel": &"fuego_frontal",
		"dano_factor": 1.20,
		"cadencia_factor": 0.95,
		"velocidad_factor": 1.05,
		"rebotes": 2,
		"radio_rebote": 110.0,
		"sonido": &"laser_2",
		"desbloqueo": {"tienda": true},
	},
	&"lanza_perforante": {
		"nombre": "ARMA_LANZA_PERFORANTE",
		"desc": "ARMA_DESC_LANZA_PERFORANTE",
		"rareza": &"epica",
		"ranura": &"primaria",
		"precio": 1550,
		"mecanica": &"perforante",
		"papel": &"fuego_frontal",
		"dano_factor": 1.53,
		"cadencia_factor": 0.72,
		"velocidad_factor": 1.28,
		"perforaciones": 2,
		"sonido": &"rayo_perforante",
		"desbloqueo": {"derrotado": "j3"},
	},
	&"haz_arco": {
		"nombre": "ARMA_HAZ_ARCO",
		"desc": "ARMA_DESC_HAZ_ARCO",
		"rareza": &"legendaria",
		"ranura": &"primaria",
		"precio": 2600,
		"mecanica": &"cadena",
		"papel": &"fuego_frontal",
		"dano_factor": 1.26,
		"cadencia_factor": 0.95,
		"velocidad_factor": 1.12,
		"cadena_saltos": 2,
		"cadena_radio": 55.0,
		"cadena_factor": 0.55,
		"sonido": &"laser_cargado",
		"desbloqueo": {"desafios": 6},
	},
	&"canon_nova": {
		"nombre": "ARMA_CANON_NOVA",
		"desc": "ARMA_DESC_CANON_NOVA",
		"rareza": &"legendaria",
		"ranura": &"primaria",
		"precio": 2850,
		"mecanica": &"explosivo",
		"papel": &"fuego_frontal",
		"dano_factor": 1.60,
		"cadencia_factor": 0.76,
		"velocidad_factor": 0.96,
		"radio_area": 14.0,
		"dano_area_factor": 0.45,
		"sonido": &"laser_3",
		"desbloqueo": {"derrotado": "j6"},
	},
	&"sable_cuantico": {
		"nombre": "ARMA_SABLE_CUANTICO",
		"desc": "ARMA_DESC_SABLE_CUANTICO",
		"rareza": &"legendaria",
		"ranura": &"primaria",
		"precio": 3100,
		"mecanica": &"critico_combo",
		"papel": &"fuego_frontal",
		"dano_factor": 1.02,
		"cadencia_factor": 1.06,
		"velocidad_factor": 1.18,
		"critico_base": 0.15,
		"critico_por_combo": 0.015,
		"critico_max": 0.45,
		"escudo_por_critico": 2.5,
		"sonido": &"rayo_perforante",
		"desbloqueo": {"ases": 3},
	},
	# --- Secundarias (4) ---
	&"misil_estandar": {
		"nombre": "ARMA_MISIL_ESTANDAR",
		"desc": "ARMA_DESC_MISIL_ESTANDAR",
		"rareza": &"comun",
		"ranura": &"secundaria",
		"precio": 0,
		"mecanica": &"estandar",
		"papel": &"salva_guiada",
		"dano_factor": 1.0,
		"giro_factor": 1.0,
		"vel_factor": 1.0,
		"radio_explosion": 9.0,
		"sonido": &"misil_lanzamiento",
		"desbloqueo": {},
	},
	&"misil_enjambre": {
		"nombre": "ARMA_MISIL_ENJAMBRE",
		"desc": "ARMA_DESC_MISIL_ENJAMBRE",
		"rareza": &"rara",
		"ranura": &"secundaria",
		"precio": 980,
		"mecanica": &"enjambre",
		"papel": &"salva_guiada",
		"dano_factor": 0.62,
		"giro_factor": 1.35,
		"vel_factor": 1.15,
		"proyectiles_por_blanco": 2,
		"radio_explosion": 7.0,
		"sonido": &"misil_lanzamiento",
		"desbloqueo": {"derrotado": "j2"},
	},
	&"torpedo_ion": {
		"nombre": "ARMA_TORPEDO_ION",
		"desc": "ARMA_DESC_TORPEDO_ION",
		"rareza": &"epica",
		"ranura": &"secundaria",
		"precio": 1680,
		"mecanica": &"ion",
		"papel": &"salva_guiada",
		"dano_factor": 1.19,
		"giro_factor": 0.90,
		"vel_factor": 0.88,
		"radio_explosion": 16.0,
		"perforante": true,
		"borra_balas": true,
		# Las balas enemigas se borran hasta radio_explosion × este factor (antes 1.6 escrito en mision.gd).
		"borra_balas_factor": 1.6,
		"sonido": &"emp_carga",
		"desbloqueo": {"derrotado": "j4"},
	},
	&"mina_gravedad": {
		"nombre": "ARMA_MINA_GRAVEDAD",
		"desc": "ARMA_DESC_MINA_GRAVEDAD",
		"rareza": &"legendaria",
		"ranura": &"secundaria",
		"precio": 2950,
		"mecanica": &"gravedad",
		"papel": &"salva_guiada",
		"dano_factor": 1.08,
		"giro_factor": 0.95,
		"vel_factor": 0.92,
		"radio_explosion": 14.0,
		"radio_gravedad": 34.0,
		"dano_implosion": 30.0,
		# Fracción del camino al centro que se arrastra a los enemigos de radio <= radio_ligero (m).
		"arrastre": 0.6,
		"radio_ligero": 8.0,
		"sonido": &"emp_detonacion",
		"desbloqueo": {"asalto_completo": true},
	},
}


## Cómo se encuentran (además de comprarlas): "desbloqueo" de cada arma (Progreso.cumple: jefe derrotado, desafíos,
## Medallas de As, Asalto completo; "tienda" = solo se compra o se halla) y botín de los secretos (contenedores) de cada
## misión: el primer secreto nuevo de la partida suelta esa arma; donde no hay una fija, una al azar por rareza.
const BOTIN_SECRETO: Dictionary = {
	&"m1": &"pulso_rebote",
	&"m2": &"escopeta_plasma",
}

## Armas que el bot del modo extra prefiere comprar (de más a menos).
const PREFERENCIA_BOT: Array[StringName] = [
	&"canon_nova", &"haz_arco", &"sable_cuantico", &"mina_gravedad", &"lanza_perforante", &"torpedo_ion",
	&"pulso_rebote", &"misil_enjambre", &"escopeta_plasma", &"canon_rafaga",
]


static func existe(id: StringName) -> bool:
	return ARMAS.has(id)


static func arma(id: StringName) -> Dictionary:
	if ARMAS.has(id):
		return ARMAS[id] as Dictionary
	return ARMAS[&"laser_estandar"] as Dictionary


static func rareza(id: StringName) -> Dictionary:
	return RAREZAS.get(id, RAREZAS[&"comun"]) as Dictionary


static func color_rareza(id: StringName) -> Color:
	return rareza(id).get("color", Color.WHITE) as Color


static func color_de_arma(id: StringName) -> Color:
	return color_rareza(StringName(arma(id).get("rareza", &"comun")))


static func sonido_de_arma(id: StringName) -> StringName:
	return StringName(arma(id).get("sonido", &"laser"))


static func orden_rareza(id: StringName) -> int:
	return int(rareza(StringName(arma(id).get("rareza", &"comun"))).get("orden", 0))


static func desbloqueo(id: StringName) -> Dictionary:
	return arma(id).get("desbloqueo", {}) as Dictionary


static func armas_de_ranura(ranura: StringName) -> Array[StringName]:
	var lista: Array[StringName] = []
	for id: StringName in ORDEN:
		var def: Dictionary = ARMAS[id] as Dictionary
		if StringName(def.get("ranura", &"primaria")) == ranura:
			lista.append(id)
	return lista


static func elegir_por_rareza(rng: RandomNumberGenerator, excluir: Array = [], min_rareza: StringName = &"comun") -> StringName:
	var min_orden: int = int(rareza(min_rareza).get("orden", 0))
	var candidatos: Array[StringName] = []
	var pesos: Array[int] = []
	var total: int = 0
	for id: StringName in ORDEN:
		if String(id) in excluir or id in excluir:
			continue
		var def: Dictionary = ARMAS[id] as Dictionary
		if int(def.get("precio", 0)) <= 0:
			continue
		var r_id: StringName = StringName(def.get("rareza", &"comun"))
		var r_def: Dictionary = rareza(r_id)
		if int(r_def.get("orden", 0)) < min_orden:
			continue
		var peso: int = maxi(1, int(r_def.get("peso", 10)))
		candidatos.append(id)
		pesos.append(peso)
		total += peso
	if candidatos.is_empty():
		return &""
	var tiro: int = rng.randi_range(0, total - 1)
	var acum: int = 0
	for i: int in range(candidatos.size()):
		acum += pesos[i]
		if tiro < acum:
			return candidatos[i]
	return candidatos[0]


## Banco de balance para la Albatros sana. Cuenta el daño esperado de lo lanzado en [0, 3) y [0, 30), contra un
## blanco ideal. Sin tiempo de vuelo, bonos temporales, piloto ni pérdida del escalón durante la ventana.
static func medir_arma(id: StringName, mejora: int, nivel_laser: int = 0, combo: int = 0, hz: int = 60) -> Dictionary:
	var def: Dictionary = arma(id)
	var nave: Dictionary = DatosMejoras.aplicar(DatosNaves.nave(&"vector"), {"armas": mejora})
	if def["ranura"] == &"secundaria":
		return _medir_secundaria(def, nave, hz)
	return _medir_primaria(def, nave, DatosArmas.LASER_NIVELES[nivel_laser], combo, hz)


static func _medir_primaria(def: Dictionary, nave: Dictionary, nivel: Dictionary, combo: int, hz: int) -> Dictionary:
	var mecanica: StringName = def["mecanica"]
	var cadencia: float = maxf(0.5, float(nave["laser_cadencia"]) * float(def["cadencia_factor"]))
	var intervalo: float = 1.0 / cadencia
	var haces: int = int(nivel["haces"])
	var proyectiles: int = int(def["perdigones"]) + maxi(0, haces - 2) if mecanica == &"perdigon" else haces
	var velocidad: float = float(nivel["velocidad"]) * float(def["velocidad_factor"])
	# ArmasNave solo cambia la vida si la ficha equipada trae alcance. Lo demás dura lo que configuró Mision.
	var vida_pool: float = float(DatosArmas.LASER["alcance"]) / float(DatosArmas.LASER["velocidad"])
	var alcance: float = float(def.get("alcance", velocidad * vida_pool))
	var dano: float = float(nave["laser_dano"]) * float(nivel["dano"]) * float(def["dano_factor"])
	var critico: float = minf(float(def["critico_max"]), float(def["critico_base"]) + combo * float(def["critico_por_combo"])) if mecanica == &"critico_combo" else 0.0
	var dano_pulso: float = dano * proyectiles * (1.0 + critico)
	var pulsos: int = int(def["pulsos_rafaga"]) if mecanica == &"rafaga" else 1
	var separacion: float = float(def["intervalo_rafaga"]) if mecanica == &"rafaga" else 0.0
	var delta: float = 1.0 / float(hz)
	var enfriamiento: float = 0.0
	var reloj_rafaga: float = 0.0
	var pulsos_pendientes: int = 0
	var total: int = 0
	var primeros: int = 0
	for tick: int in range(30 * hz):
		enfriamiento = maxf(-0.05, enfriamiento - delta)
		if pulsos_pendientes > 0:
			reloj_rafaga -= delta
			if reloj_rafaga <= 0.0:
				total += 1
				pulsos_pendientes -= 1
				reloj_rafaga = separacion
		if enfriamiento <= 0.0:
			total += 1
			enfriamiento += intervalo
			pulsos_pendientes = pulsos - 1
			reloj_rafaga = separacion
		if tick == 3 * hz - 1:
			primeros = total
	return {
		"rafaga": primeros * dano_pulso / 3.0, "sostenido": total * dano_pulso / 30.0,
		"cadencia": cadencia, "intervalo": intervalo, "alcance": alcance, "velocidad": velocidad,
		"dano_proyectil": dano * (1.0 + critico), "proyectiles": proyectiles, "pulsos": pulsos,
	}


static func _medir_secundaria(def: Dictionary, nave: Dictionary, hz: int) -> Dictionary:
	var datos_misil: Dictionary = DatosArmas.MISIL
	var factor: float = float(nave["misil_factor"]) * float(def["dano_factor"])
	var implosion: float = float(def["dano_implosion"]) if def["mecanica"] == &"gravedad" else 0.0
	var dano: float = float(datos_misil["dano"]) * factor + implosion
	var dano_area: float = float(datos_misil["dano_area"]) * factor
	var proyectiles: int = int(def.get("proyectiles_por_blanco", 1))
	var capacidad: int = int(nave["misiles_cargador"])
	var recarga: float = float(datos_misil["recarga"]) * float(nave["misil_recarga_factor"])
	var intervalo: float = float(datos_misil["salida_entre"])
	var velocidad: float = float(datos_misil["velocidad"]) * float(def["vel_factor"])
	var velocidad_max: float = float(datos_misil["velocidad_max"]) * float(def["vel_factor"])
	var delta: float = 1.0 / float(hz)
	var cargas: int = capacidad
	var espera_recarga: float = recarga
	var espera_salva: float = 0.0
	var total: int = 0
	var primeros: int = 0
	# Un blanco fija en el tick de pulsación y se encola al soltar en el siguiente. La cola puede esperar enfriamiento.
	var en_cola: bool = false
	var fijado: bool = false
	for tick: int in range(30 * hz):
		if cargas < capacidad:
			espera_recarga -= delta
			if espera_recarga <= 0.0:
				cargas += 1
				espera_recarga = recarga
		else:
			espera_recarga = recarga
		if tick % 2 == 0:
			fijado = cargas > int(en_cola)
		else:
			en_cola = en_cola or fijado
		espera_salva -= delta
		if en_cola and espera_salva <= 0.0:
			en_cola = false
			espera_salva = intervalo
			cargas -= 1
			total += 1
		if tick == 3 * hz - 1:
			primeros = total
	return {
		"rafaga": primeros * proyectiles * dano / 3.0, "sostenido": total * proyectiles * dano / 30.0,
		"cadencia": 1.0 / intervalo, "intervalo": intervalo, "recarga": recarga, "capacidad": capacidad,
		"alcance": float(DatosArmas.FIJACION["alcance"]), "velocidad": velocidad, "velocidad_max": velocidad_max,
		"dano_proyectil": dano, "dano_area": dano_area, "implosion": implosion, "proyectiles": proyectiles,
		"cargas_3": primeros, "cargas_30": total,
	}
