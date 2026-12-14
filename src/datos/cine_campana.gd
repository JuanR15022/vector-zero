class_name DatosCineCampana
extends RefCounted
## v1.3 · La historia contada en calma (pedido de Juan: "no entendí la historia"): briefing animado ANTES de cada misión,
## cierre DESPUÉS de cada misión y escenas cortas en el hangar del CIS Faro entre misiones. Todo es saltable (Cinematica).
## Cada línea hablada vive en ESCENAS con su "personaje" y su "clave" de i18n/textos.csv (el generador de voces las recorre
## con DatosHistoria.lineas_habladas()). "dur" = segundos en pantalla. Los planos se arman aquí con el mismo formato que
## DatosCinematicas (cámara con >= 2 puntos, actores, luces, eventos y subtítulos).

const MISIONES: Array[StringName] = [&"m1", &"m2", &"m3", &"m4", &"m5", &"m6"]
## Cierres (la M6 cierra con la cinemática "final") y escenas de hangar (tras la M6 vienen los créditos).
const ORDEN_CIERRES: Array[StringName] = [&"cierre_m1", &"cierre_m2", &"cierre_m3", &"cierre_m4", &"cierre_m5"]
const ORDEN_HANGAR: Array[StringName] = [&"hangar_m1", &"hangar_m2", &"hangar_m3", &"hangar_m4", &"hangar_m5"]

## Margen de cada plano tras su última línea y separación entre líneas (s).
const MARGEN_PLANO: float = 0.7
const ENTRE_LINEAS: float = 0.15

const COLOR_SECTOR: Dictionary = {
	&"m1": Color(1.0, 0.56, 0.22), &"m2": Color(0.95, 0.44, 0.20), &"m3": Color(0.35, 0.78, 1.0),
	&"m4": Color(0.85, 0.62, 0.18), &"m5": Color(1.0, 0.22, 0.28), &"m6": Color(1.0, 0.80, 0.30),
}
## v1.5: radio horizontal (m, a escala 1) de la caja del modelo de cada jefe: lo que barre al girar en el holograma del
## briefing. Si cambia un modelo, tests/test_cine_continuidad.gd avisa (el Albatros volvería a atravesarlo).
const RADIO_JEFE: Dictionary = {&"m1": 38.3, &"m2": 29.7, &"m3": 33.9, &"m4": 54.7, &"m5": 12.7, &"m6": 49.5}
const HOLO_JEFE_ESCALA: float = 0.38
const HOLO_JEFE_RADIO: float = 13.0

const JEFE_DE: Dictionary = {
	&"m1": &"jefe_j1", &"m2": &"jefe_j2", &"m3": &"jefe_j3", &"m4": &"jefe_j4", &"m5": &"jefe_j5", &"m6": &"jefe_j6",
}
const VIOLETA_VESPER: Color = Color(0.72, 0.46, 1.0)

## Líneas habladas de cada escena (en orden).
const ESCENAS: Dictionary = {
	&"brief_m1": [
		{"personaje": &"mendez", "clave": "BRIEF_M1_01", "dur": 7.5},
		{"personaje": &"mendez", "clave": "BRIEF_M1_02", "dur": 6.7},
		{"personaje": &"clara", "clave": "BRIEF_M1_03", "dur": 6.3},
		{"personaje": &"mateo", "clave": "BRIEF_M1_04", "dur": 4.0},
		{"personaje": &"mendez", "clave": "BRIEF_M1_05", "dur": 6.3},
		{"personaje": &"mendez", "clave": "BRIEF_M1_06", "dur": 5.7},
	],
	&"brief_m2": [
		{"personaje": &"mendez", "clave": "BRIEF_M2_01", "dur": 5.5},
		{"personaje": &"mendez", "clave": "BRIEF_M2_02", "dur": 6.3},
		{"personaje": &"clara", "clave": "BRIEF_M2_03", "dur": 6.0},
		{"personaje": &"mendez", "clave": "BRIEF_M2_04", "dur": 5.4},
		{"personaje": &"mendez", "clave": "BRIEF_M2_05", "dur": 4.7},
		{"personaje": &"mateo", "clave": "BRIEF_M2_06", "dur": 5.4},
	],
	&"brief_m3": [
		{"personaje": &"mendez", "clave": "BRIEF_M3_01", "dur": 5.4},
		{"personaje": &"mendez", "clave": "BRIEF_M3_02", "dur": 6.7},
		{"personaje": &"clara", "clave": "BRIEF_M3_03", "dur": 6.2},
		{"personaje": &"mateo", "clave": "BRIEF_M3_04", "dur": 5.3},
		{"personaje": &"mendez", "clave": "BRIEF_M3_05", "dur": 6.3},
		{"personaje": &"mateo", "clave": "BRIEF_M3_06", "dur": 4.2},
	],
	&"brief_m4": [
		{"personaje": &"mendez", "clave": "BRIEF_M4_01", "dur": 6.4},
		{"personaje": &"mendez", "clave": "BRIEF_M4_02", "dur": 6.7},
		{"personaje": &"clara", "clave": "BRIEF_M4_03", "dur": 5.3},
		{"personaje": &"mateo", "clave": "BRIEF_M4_04", "dur": 4.9},
		{"personaje": &"mendez", "clave": "BRIEF_M4_05", "dur": 5.9},
		{"personaje": &"clara", "clave": "BRIEF_M4_06", "dur": 4.7},
	],
	&"brief_m5": [
		{"personaje": &"mendez", "clave": "BRIEF_M5_01", "dur": 6.5},
		{"personaje": &"mendez", "clave": "BRIEF_M5_02", "dur": 6.9},
		{"personaje": &"clara", "clave": "BRIEF_M5_03", "dur": 4.4},
		{"personaje": &"mateo", "clave": "BRIEF_M5_04", "dur": 4.7},
		{"personaje": &"mendez", "clave": "BRIEF_M5_05", "dur": 5.0},
		{"personaje": &"krane", "clave": "BRIEF_M5_06", "dur": 4.3},
	],
	&"brief_m6": [
		{"personaje": &"mendez", "clave": "BRIEF_M6_01", "dur": 6.7},
		{"personaje": &"mendez", "clave": "BRIEF_M6_02", "dur": 7.5},
		{"personaje": &"krane", "clave": "BRIEF_M6_03", "dur": 5.3},
		{"personaje": &"clara", "clave": "BRIEF_M6_04", "dur": 5.7},
		{"personaje": &"mateo", "clave": "BRIEF_M6_05", "dur": 5.0},
		{"personaje": &"mendez", "clave": "BRIEF_M6_06", "dur": 5.4},
	],
	&"cierre_m1": [
		{"personaje": &"clara", "clave": "CIERRE_M1_01", "dur": 5.0},
		{"personaje": &"mateo", "clave": "CIERRE_M1_02", "dur": 5.7},
		{"personaje": &"abaco", "clave": "CIERRE_M1_03", "dur": 3.8},
		{"personaje": &"clara", "clave": "CIERRE_M1_04", "dur": 4.1},
		{"personaje": &"mendez", "clave": "CIERRE_M1_05", "dur": 4.7},
	],
	&"cierre_m2": [
		{"personaje": &"clara", "clave": "CIERRE_M2_01", "dur": 4.6},
		{"personaje": &"krane", "clave": "CIERRE_M2_02", "dur": 5.2},
		{"personaje": &"mateo", "clave": "CIERRE_M2_03", "dur": 3.5},
		{"personaje": &"mendez", "clave": "CIERRE_M2_04", "dur": 5.0},
		{"personaje": &"mateo", "clave": "CIERRE_M2_05", "dur": 3.0},
	],
	&"cierre_m3": [
		{"personaje": &"clara", "clave": "CIERRE_M3_01", "dur": 4.5},
		{"personaje": &"vesper", "clave": "CIERRE_M3_02", "dur": 4.8},
		{"personaje": &"mateo", "clave": "CIERRE_M3_03", "dur": 3.0},
		{"personaje": &"vesper", "clave": "CIERRE_M3_04", "dur": 4.2},
	],
	&"cierre_m4": [
		{"personaje": &"mateo", "clave": "CIERRE_M4_01", "dur": 4.5},
		{"personaje": &"abaco", "clave": "CIERRE_M4_02", "dur": 4.8},
		{"personaje": &"mateo", "clave": "CIERRE_M4_03", "dur": 5.1},
		{"personaje": &"mendez", "clave": "CIERRE_M4_04", "dur": 5.2},
	],
	&"cierre_m5": [
		{"personaje": &"krane", "clave": "CIERRE_M5_01", "dur": 6.4},
		{"personaje": &"krane", "clave": "CIERRE_M5_02", "dur": 6.7},
		{"personaje": &"mendez", "clave": "CIERRE_M5_03", "dur": 5.3},
		{"personaje": &"mateo", "clave": "CIERRE_M5_04", "dur": 5.1},
		{"personaje": &"abaco", "clave": "CIERRE_M5_05", "dur": 5.2},
		{"personaje": &"krane", "clave": "CIERRE_M5_06", "dur": 5.1},
	],
	&"hangar_m1": [
		{"personaje": &"clara", "clave": "HANGAR_M1_01", "dur": 4.5},
		{"personaje": &"mateo", "clave": "HANGAR_M1_02", "dur": 3.9},
		{"personaje": &"clara", "clave": "HANGAR_M1_03", "dur": 5.5},
		{"personaje": &"mateo", "clave": "HANGAR_M1_04", "dur": 3.3},
	],
	&"hangar_m2": [
		{"personaje": &"mateo", "clave": "HANGAR_M2_01", "dur": 6.0},
		{"personaje": &"clara", "clave": "HANGAR_M2_02", "dur": 4.9},
		{"personaje": &"mendez", "clave": "HANGAR_M2_03", "dur": 4.5},
		{"personaje": &"clara", "clave": "HANGAR_M2_04", "dur": 3.8},
	],
	&"hangar_m3": [
		{"personaje": &"clara", "clave": "HANGAR_M3_01", "dur": 5.0},
		{"personaje": &"mateo", "clave": "HANGAR_M3_02", "dur": 3.9},
		{"personaje": &"clara", "clave": "HANGAR_M3_03", "dur": 3.0},
		{"personaje": &"mendez", "clave": "HANGAR_M3_04", "dur": 3.6},
	],
	&"hangar_m4": [
		{"personaje": &"mendez", "clave": "HANGAR_M4_01", "dur": 4.9},
		{"personaje": &"mateo", "clave": "HANGAR_M4_02", "dur": 3.0},
		{"personaje": &"mendez", "clave": "HANGAR_M4_03", "dur": 5.4},
		{"personaje": &"clara", "clave": "HANGAR_M4_04", "dur": 4.1},
	],
	&"hangar_m5": [
		{"personaje": &"krane", "clave": "HANGAR_M5_01", "dur": 5.3},
		{"personaje": &"mendez", "clave": "HANGAR_M5_02", "dur": 3.0},
		{"personaje": &"krane", "clave": "HANGAR_M5_03", "dur": 5.0},
		{"personaje": &"clara", "clave": "HANGAR_M5_04", "dur": 4.7},
		{"personaje": &"mateo", "clave": "HANGAR_M5_05", "dur": 3.0},
	],
}

## Qué líneas van en cada plano (índices de ESCENAS[id]).
const REPARTO_BRIEFING: Array = [[0, 1], [2, 3], [4, 5]]


static func existe(id: StringName) -> bool:
	return ESCENAS.has(id)


static func es_cierre(id: StringName) -> bool:
	return id in ORDEN_CIERRES


static func es_hangar(id: StringName) -> bool:
	return id in ORDEN_HANGAR


static func mision_de(id: StringName) -> StringName:
	var texto: String = String(id)
	return StringName(texto.substr(texto.rfind("_") + 1))


static func lineas(id: StringName) -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	for item: Variant in (ESCENAS.get(id, []) as Array):
		salida.append(item as Dictionary)
	return salida


## Ficha para el selector de cinemáticas (DatosCinematicas.METADATOS para briefings; aquí cierres y hangar).
static func ficha(id: StringName) -> Dictionary:
	var m: String = String(mision_de(id)).to_upper()
	if es_cierre(id):
		return {"titulo": "CINE_CIERRE_%s_TIT" % m, "subtitulo": "CINE_CIERRE_SUB", "requisito": "CINE_REQ_CIERRE", "tipo": &"cierre"}
	if es_hangar(id):
		return {"titulo": "CINE_HANGAR_%s_TIT" % m, "subtitulo": "CINE_HANGAR_SUB", "requisito": "CINE_REQ_CIERRE", "tipo": &"hangar"}
	return {}


static func obtener(id: StringName) -> Dictionary:
	if not existe(id):
		return {}
	var mision: StringName = mision_de(id)
	var ficha_id: Dictionary = ficha(id)
	var planos: Array = []
	var musica: StringName = &"hangar"
	if String(id).begins_with("brief_"):
		planos = _planos_briefing(id, mision)
		ficha_id = {"titulo": "MISION_" + String(mision).to_upper(), "subtitulo": "CINE_BRIEFING_CAB", "requisito": "CINE_REQ_BRIEF",
			"tipo": &"briefing"}
	elif es_cierre(id):
		planos = _planos_cierre(id, mision)
		musica = &"cine_entreactos" if mision == &"m5" else &"hangar"
	else:
		planos = _planos_hangar(id, mision)
	return {
		"id": id,
		"tipo": ficha_id.get("tipo", &"historia"),
		"titulo": ficha_id.get("titulo", ""),
		"subtitulo": ficha_id.get("subtitulo", ""),
		"requisito": ficha_id.get("requisito", ""),
		"musica": musica,
		"creditos_al_final": false,
		"planos": planos,
	}


# --- Subtítulos -----------------------------------------------------------------------------------------------------

## Subtítulos de las líneas `indices` de la escena, una tras otra desde t = 0,3 s. Devuelve [subtitulos, duracion_del_plano].
static func _subtitulos(id: StringName, indices: Array) -> Array:
	var todas: Array[Dictionary] = lineas(id)
	var subs: Array = []
	var t: float = 0.3
	for indice: Variant in indices:
		var i: int = int(indice)
		if i < 0 or i >= todas.size():
			continue
		var linea: Dictionary = todas[i]
		var d: float = float(linea.get("dur", 4.0))
		subs.append({"t0": t, "t1": t + d, "personaje": StringName(linea["personaje"]), "clave": String(linea["clave"])})
		t += d + ENTRE_LINEAS
	return [subs, t + MARGEN_PLANO]


static func _plano(id: StringName, indices: Array, entorno: StringName, escenario: StringName, semilla: int, camara: Dictionary,
		actores: Array, luces: Array, eventos: Array, rotulo: String = "", color_sector: Color = Color(0.0, 0.898, 1.0)) -> Dictionary:
	var s: Array = _subtitulos(id, indices)
	var plano: Dictionary = {
		"duracion": float(s[1]),
		"entorno": entorno,
		"escenario": escenario,
		"color_sector": color_sector,
		"semilla": semilla,
		"fundido_entrada": 0.35,
		"fundido_salida": 0.25,
		"camara": camara,
		"actores": actores,
		"luces": luces,
		"eventos": eventos,
		"subtitulos": s[0],
	}
	if not rotulo.is_empty():
		plano["rotulo"] = rotulo
	return plano


static func _caza(id_actor: StringName, pintura: StringName, desde: Vector3, hasta: Vector3, alabeo: Array = [0.0, 0.0],
		estela: Color = Paleta.CIAN_PULSO) -> Dictionary:
	var actor: Dictionary = {"id": id_actor, "modelo": &"nave", "puntos": [desde, hasta], "alabeo": alabeo, "estela": true,
		"color_estela": estela}
	if pintura != &"":
		actor["pintura"] = pintura
	return actor


# --- Briefing (antes de cada misión) --------------------------------------------------------------------------------

static func _planos_briefing(id: StringName, mision: StringName) -> Array:
	var color: Color = COLOR_SECTOR.get(mision, Paleta.CIAN_PULSO) as Color
	var base: int = 7000 + MISIONES.find(mision) * 10
	var holo: Dictionary = {"id": &"holo_anillo", "modelo": &"holograma_marco", "puntos": [Vector3(0.0, 1.5, 0.0), Vector3(0.0, 1.5, 0.0)],
		"rot_vel": Vector3(0.0, 0.55, 0.0)}
	var p1: Dictionary = _plano(id, REPARTO_BRIEFING[0], &"puente", &"holograma_mision", base + 1, {
			"pos": [Vector3(-18.0, 12.0, 22.0), Vector3(0.0, 14.0, 26.0), Vector3(18.0, 11.0, 20.0)],
			"mirar": [Vector3(0.0, 2.0, 0.0), Vector3(0.0, 2.5, 0.0)],
			"fov": [56.0, 52.0], "temblor": 0.0,
		}, [
			_caza(&"albatros", &"", Vector3(-6.0, 2.2, 4.0), Vector3(4.0, 2.6, -4.0), [-12.0, 8.0]),
			holo,
		], [{"pos": Vector3(0.0, 6.0, 0.0), "color": color, "energia": 5.0, "alcance": 36.0}],
		[{"t": 0.3, "tipo": &"onda", "pos": Vector3(0.0, 1.5, 0.0), "normal": Vector3.UP, "r0": 2.0, "r1": 16.0, "duracion": 0.9, "color": color}],
		"", color)
	var p2: Dictionary = _plano(id, REPARTO_BRIEFING[1], &"puente", &"holograma_mision", base + 2, {
			"pos": [Vector3(10.0, 4.5, 12.0), Vector3(2.0, 3.5, 9.0), Vector3(-7.0, 4.0, 10.5)],
			"mirar": [Vector3(0.0, 1.6, 0.0), Vector3(0.0, 1.8, 0.0)],
			"fov": [50.0, 46.0], "temblor": 0.0,
		}, [
			# v1.5 (B-058): más separadas; con las naves anchas las alas se cruzaban al final del plano.
			_caza(&"albatros", &"", Vector3(-3.4, 1.8, 2.0), Vector3(-2.9, 2.0, -1.0), [-8.0, 4.0]),
			_caza(&"alondra", &"ambar", Vector3(3.4, 1.6, 2.5), Vector3(3.0, 1.9, -0.5), [8.0, -4.0]),
			holo,
		], [{"pos": Vector3(0.0, 4.0, 2.0), "color": color, "energia": 4.0, "alcance": 26.0}], [], "", color)
	# El holograma del jefe se ajusta para que su giro quepa en HOLO_JEFE_RADIO m (los jefes grandes se ven más pequeños).
	var escala_jefe: float = minf(HOLO_JEFE_ESCALA, HOLO_JEFE_RADIO / float(RADIO_JEFE.get(mision, 30.0)))
	var radio_holo: float = float(RADIO_JEFE.get(mision, 30.0)) * escala_jefe
	var p3: Dictionary = _plano(id, REPARTO_BRIEFING[2], mision, &"holograma_jefe", base + 3, {
			"pos": [Vector3(24.0, 10.0, 26.0), Vector3(6.0, 7.0, 20.0), Vector3(-16.0, 8.0, 22.0)],
			"mirar": [Vector3(0.0, 1.0, -4.0), Vector3(0.0, 1.5, -6.0)],
			"fov": [58.0, 50.0], "temblor": 0.01,
		}, [
			{"id": &"jefe", "modelo": JEFE_DE.get(mision, &"jefe_j1"), "escala": escala_jefe, "puntos": [Vector3(0.0, 1.5, -6.0), Vector3(0.0, 1.5, -6.0)],
				"rot_vel": Vector3(0.0, 0.42, 0.0)},
			# v1.5 (B-058): el Albatros rodea el holograma por fuera; antes cruzaba en línea recta por dentro del jefe.
			{"id": &"albatros", "modelo": &"nave", "estela": true, "color_estela": Paleta.CIAN_PULSO, "alabeo": [-16.0, -4.0, 6.0],
				"puntos": [Vector3(-(radio_holo + 6.0), 2.0, 6.0), Vector3(-(radio_holo + 3.5), 2.8, -6.0),
					Vector3(-(radio_holo + 5.0), 3.5, -20.0)]},
		], [{"pos": Vector3(0.0, 5.0, -4.0), "color": color, "energia": 5.5, "alcance": 45.0}],
		[{"t": 0.5, "tipo": &"sonido", "id": &"jefe_aviso"}], "", color)
	p3["fundido_salida"] = 0.5
	return [p1, p2, p3]


# --- Cierre (después de cada misión) --------------------------------------------------------------------------------

## Plano de vuelo sobre el escenario de la misión con Albatros y Alondra (y un tercero opcional).
static func _plano_vuelo(id: StringName, indices: Array, mision: StringName, escenario: StringName, semilla: int,
		extra: Array = [], rotulo: String = "") -> Dictionary:
	var actores: Array = [
		_caza(&"albatros", &"", Vector3(0.0, 0.5, 6.0), Vector3(0.0, 1.5, -70.0), [-10.0, 6.0]),
		_caza(&"alondra", &"ambar", Vector3(9.0, 1.5, 10.0), Vector3(8.0, 2.5, -66.0), [12.0, -4.0]),
	]
	actores.append_array(extra)
	return _plano(id, indices, mision, escenario, semilla, {
			"pos": [Vector3(-10.0, 6.0, 22.0), Vector3(-4.0, 4.0, -6.0), Vector3(3.0, 5.0, -38.0)],
			"mirar": [Vector3(0.0, 1.0, -10.0), Vector3(2.0, 2.0, -60.0)],
			"fov": [62.0, 70.0], "temblor": 0.02,
		}, actores, [{"pos": Vector3(0.0, 6.0, -20.0), "color": COLOR_SECTOR.get(mision, Paleta.CIAN_PULSO), "energia": 4.0,
			"alcance": 50.0}], [], rotulo)


## Plano en el puente del Faro (holograma o expediente) para las líneas de la comandante o de la voz enemiga.
static func _plano_puente(id: StringName, indices: Array, escenario: StringName, semilla: int, color: Color) -> Dictionary:
	return _plano(id, indices, &"puente", escenario, semilla, {
			"pos": [Vector3(-10.0, 4.6, 19.0), Vector3(-2.0, 3.6, 14.5), Vector3(5.0, 2.8, 10.5)],
			"mirar": [Vector3(0.0, 1.5, 0.0), Vector3(0.0, 1.5, -1.0)],
			"fov": [54.0, 46.0], "temblor": 0.01,
		}, [
			{"id": &"holo_esfera", "modelo": &"esfera", "escala": 2.0, "puntos": [Vector3(0.0, 1.6, 0.0), Vector3(0.0, 1.6, 0.0)],
				"rot_vel": Vector3(0.1, 0.6, 0.0)},
			{"id": &"holo_anillo", "modelo": &"holograma_marco", "puntos": [Vector3(0.0, 1.6, 0.0), Vector3(0.0, 1.6, 0.0)],
				"rot_vel": Vector3(0.0, -0.45, 0.2)},
		], [
			{"pos": Vector3(0.0, 3.0, 2.0), "color": color, "energia": 3.5, "alcance": 22.0},
			{"pos": Vector3(0.0, 1.6, 4.0), "color": Paleta.ROJO_AMENAZA, "energia": 2.0, "alcance": 14.0, "parpadeo_hz": 1.2},
		], [{"t": 0.4, "tipo": &"sonido", "id": &"radio_beep_abaco"}], "", color)


static func _planos_cierre(id: StringName, mision: StringName) -> Array:
	var base: int = 7500 + MISIONES.find(mision) * 10
	var color: Color = COLOR_SECTOR.get(mision, Paleta.CIAN_PULSO) as Color
	var rot: String = "CINE_CIERRE_ROT"
	match mision:
		&"m1":
			return [
				_plano_vuelo(id, [0, 1], mision, &"cinturon_vesta", base + 1, [], rot),
				_plano_puente(id, [2, 3], &"consola_expediente", base + 2, Paleta.ROJO_AMENAZA),
				_plano_puente(id, [4], &"holograma_mision", base + 3, color),
			]
		&"m2":
			var krane: Dictionary = {"id": &"onix", "modelo": &"jefe_j5", "escala": 0.3,
				"puntos": [Vector3(-30.0, 14.0, -40.0), Vector3(30.0, 18.0, -80.0)], "alabeo": [20.0, -20.0], "estela": true,
				"color_estela": Paleta.ROJO_AMENAZA}
			return [
				_plano_vuelo(id, [0, 1], mision, &"holograma_jefe", base + 1, [krane], rot),
				_plano_puente(id, [2, 3, 4], &"holograma_mision", base + 2, color),
			]
		&"m3":
			var vesper: Dictionary = {"id": &"vesper", "modelo": &"caza", "puntos": [Vector3(26.0, 18.0, -90.0), Vector3(-10.0, 10.0, -30.0)],
				"alabeo": [0.0, 360.0], "estela": true, "color_estela": VIOLETA_VESPER}
			return [
				_plano_vuelo(id, [0, 1], mision, &"orbita_aether", base + 1, [vesper], rot),
				_plano_vuelo(id, [2, 3], mision, &"orbita_aether", base + 2, [vesper]),
			]
		&"m4":
			return [
				_plano_vuelo(id, [0, 1], mision, &"nubes_fragua", base + 1, [], rot),
				_plano_puente(id, [2, 3], &"holograma_mision", base + 2, color),
			]
		_:
			return [
				_plano_puente(id, [0, 1], &"consola_expediente", base + 1, Paleta.ROJO_AMENAZA),
				_plano_puente(id, [2, 3], &"holograma_mision", base + 2, color),
				_plano_vuelo(id, [4, 5], &"m6", &"corona_calma", base + 3),
			]


# --- Escena de hangar (entre misiones) ------------------------------------------------------------------------------

static func _planos_hangar(id: StringName, mision: StringName) -> Array:
	var base: int = 7800 + MISIONES.find(mision) * 10
	var todas: int = lineas(id).size()
	var luces: Array = [
		{"pos": Vector3(-8.0, 7.0, 2.0), "color": Color(0.62, 0.78, 1.0), "energia": 2.4, "alcance": 30.0},
		{"pos": Vector3(0.0, 1.6, 1.2), "color": Paleta.CIAN_PULSO, "energia": 3.2, "alcance": 14.0, "parpadeo_hz": 0.4},
	]
	var naves: Array = [
		{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(0.0, 0.5, 0.0), Vector3(0.0, 0.5, 0.0)]},
		{"id": &"alondra", "modelo": &"nave", "pintura": &"ambar", "puntos": [Vector3(7.0, 0.5, -3.0), Vector3(7.0, 0.5, -3.0)]},
	]
	if mision == &"m5":
		naves.append({"id": &"onix", "modelo": &"jefe_j5", "escala": 0.22, "puntos": [Vector3(-7.0, 0.8, -3.0), Vector3(-7.0, 0.8, -3.0)]})
	var p1: Dictionary = _plano(id, [0, 1], &"hangar", &"hangar_faro", base + 1, {
			# v1.5 (B-058): el acercamiento acaba fuera del casco también con las naves grandes (con el Cóndor entraba).
			"pos": [Vector3(-9.0, 1.8, 8.0), Vector3(-5.2, 1.6, 6.2), Vector3(-3.4, 1.5, 5.2)],
			"mirar": [Vector3(0.0, 0.7, 0.0), Vector3(0.0, 0.6, 0.0)],
			"fov": [54.0, 46.0], "temblor": 0.0,
		}, naves, luces, [{"t": 0.6, "tipo": &"chispas", "pos": Vector3(1.2, 0.6, 0.8), "cantidad": 10, "color": Paleta.NARANJA_AVISO}],
		"CINE_HANGAR_ROT")
	var resto: Array = []
	for i: int in range(2, todas):
		resto.append(i)
	var p2: Dictionary = _plano(id, resto, &"hangar", &"hangar_faro", base + 2, {
			"pos": [Vector3(9.5, 2.6, 6.0), Vector3(5.0, 2.0, 7.5), Vector3(0.5, 1.8, 8.6)],
			"mirar": [Vector3(2.0, 0.8, -1.0), Vector3(0.0, 0.7, 0.0)],
			"fov": [50.0, 48.0], "temblor": 0.0,
		}, naves, luces, [])
	p2["fundido_salida"] = 0.6
	return [p1, p2]
