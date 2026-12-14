class_name DatosCinematicas
extends RefCounted
## Guiones dirigidos por datos de las 4 cinemáticas de historia (v1.3: más briefings, cierres y escenas de hangar en DatosCineCampana) (intro, entreactos, final y la escena poscréditos) y los 6 briefings animados (GDD §11.3, GUION.md §2 y §4.1).
## Cada plano define: duracion, entorno, escenario, camara {pos, mirar, fov, temblor}, actores, luces, eventos, subtitulos,
## fundido_entrada/salida y rotulo opcional. Todos los planos tienen >= 2 puntos de cámara para movimiento continuo.

const ORDEN_HISTORIA: Array[StringName] = [&"intro", &"entreactos", &"final", &"poscreditos"]
const ORDEN_BRIEFINGS: Array[StringName] = [
	&"brief_m1", &"brief_m2", &"brief_m3", &"brief_m4", &"brief_m5", &"brief_m6"
]
## v1.3: cierres de misión y escenas de hangar (DatosCineCampana), en el orden de la campaña.
const ORDEN_ESCENAS: Array[StringName] = [
	&"cierre_m1", &"hangar_m1", &"cierre_m2", &"hangar_m2", &"cierre_m3", &"hangar_m3",
	&"cierre_m4", &"hangar_m4", &"cierre_m5", &"hangar_m5"
]
const ORDEN_TODAS: Array[StringName] = [
	&"intro", &"entreactos", &"final", &"poscreditos",
	&"brief_m1", &"brief_m2", &"brief_m3", &"brief_m4", &"brief_m5", &"brief_m6",
	&"cierre_m1", &"hangar_m1", &"cierre_m2", &"hangar_m2", &"cierre_m3", &"hangar_m3",
	&"cierre_m4", &"hangar_m4", &"cierre_m5", &"hangar_m5"
]

const DURACION_SALTAR: float = 0.8
const PROPORCION_CINE: float = 2.39

const METADATOS: Dictionary = {
	&"intro": {
		"titulo": "CINE_INTRO_TIT",
		"subtitulo": "CINE_INTRO_SUB",
		"requisito": "CINE_REQ_INTRO",
		"tipo": &"historia",
	},
	&"entreactos": {
		"titulo": "CINE_ACTO_TIT",
		"subtitulo": "CINE_ACTO_SUB",
		"requisito": "CINE_REQ_ENTREACTOS",
		"tipo": &"historia",
	},
	&"final": {
		"titulo": "CINE_FIN_TIT",
		"subtitulo": "CINE_FIN_SUB",
		"requisito": "CINE_REQ_FINAL",
		"tipo": &"historia",
	},
	&"poscreditos": {
		"titulo": "CINE_POS_TIT",
		"subtitulo": "CINE_POS_SUB",
		"requisito": "CINE_REQ_POS",
		"tipo": &"historia",
	},
	&"brief_m1": {"titulo": "MISION_M1", "subtitulo": "CINE_BRIEFING_CAB", "requisito": "CINE_REQ_BRIEF", "tipo": &"briefing"},
	&"brief_m2": {"titulo": "MISION_M2", "subtitulo": "CINE_BRIEFING_CAB", "requisito": "CINE_REQ_BRIEF", "tipo": &"briefing"},
	&"brief_m3": {"titulo": "MISION_M3", "subtitulo": "CINE_BRIEFING_CAB", "requisito": "CINE_REQ_BRIEF", "tipo": &"briefing"},
	&"brief_m4": {"titulo": "MISION_M4", "subtitulo": "CINE_BRIEFING_CAB", "requisito": "CINE_REQ_BRIEF", "tipo": &"briefing"},
	&"brief_m5": {"titulo": "MISION_M5", "subtitulo": "CINE_BRIEFING_CAB", "requisito": "CINE_REQ_BRIEF", "tipo": &"briefing"},
	&"brief_m6": {"titulo": "MISION_M6", "subtitulo": "CINE_BRIEFING_CAB", "requisito": "CINE_REQ_BRIEF", "tipo": &"briefing"},
}


static func existe(id: StringName) -> bool:
	return id in ORDEN_TODAS


static func es_briefing(id: StringName) -> bool:
	return id in ORDEN_BRIEFINGS


static func briefing_de_mision(mision_id: StringName) -> StringName:
	var candidato: StringName = StringName("brief_" + String(mision_id))
	return candidato if candidato in ORDEN_BRIEFINGS else &""


static func ficha(id: StringName) -> Dictionary:
	if METADATOS.has(id):
		return METADATOS[id] as Dictionary
	return DatosCineCampana.ficha(id)


## `completa`: versión ampliada de la escena poscréditos (30 Núcleos de Datos); las demás cinemáticas la ignoran.
static func obtener(id: StringName, completa: bool = false) -> Dictionary:
	match id:
		&"intro":
			return _intro()
		&"entreactos":
			return _entreactos()
		&"final":
			return _final()
		&"poscreditos":
			return DatosCinePoscreditos.obtener(completa)
		&"brief_m1", &"brief_m2", &"brief_m3", &"brief_m4", &"brief_m5", &"brief_m6":
			# v1.3: briefing contado por personajes (DatosCineCampana); el texto largo brief_mN queda para el selector.
			return DatosCineCampana.obtener(id)
	if DatosCineCampana.existe(id):
		return DatosCineCampana.obtener(id)
	return {}


static func duracion_total(id: StringName, completa: bool = false) -> float:
	var datos: Dictionary = obtener(id, completa)
	if datos.is_empty():
		return 0.0
	var total: float = 0.0
	for plano: Dictionary in (datos.get("planos", []) as Array):
		total += float(plano.get("duracion", 0.0))
	return total


static func claves_texto(id: StringName) -> Array[String]:
	var salida: Array[String] = []
	var datos: Dictionary = obtener(id)
	if datos.is_empty():
		return salida
	_agregar_claves(salida, datos)
	if id == &"poscreditos":
		_agregar_claves(salida, obtener(id, true))
	return salida


static func _agregar_claves(salida: Array[String], datos: Dictionary) -> void:
	for clave_meta: String in ["titulo", "subtitulo", "requisito"]:
		var txt: String = String(datos.get(clave_meta, ""))
		if not txt.is_empty() and not txt in salida:
			salida.append(txt)
	for plano: Dictionary in (datos.get("planos", []) as Array):
		var rotulo: String = String(plano.get("rotulo", ""))
		if not rotulo.is_empty() and not rotulo in salida:
			salida.append(rotulo)
		for sub: Dictionary in (plano.get("subtitulos", []) as Array):
			for campo: String in ["clave", "clave_tras_final"]:
				var clave_sub: String = String(sub.get(campo, ""))
				if not clave_sub.is_empty() and not clave_sub in salida:
					salida.append(clave_sub)


static func entorno_especial(id: StringName) -> Dictionary:
	match id:
		&"m1":
			return DatosMisionM1.ENTORNO.duplicate(true)
		&"m2":
			return DatosMisionM2.ENTORNO.duplicate(true)
		&"m3":
			return DatosMisionM3.ENTORNO.duplicate(true)
		&"m4":
			return DatosMisionM4.ENTORNO.duplicate(true)
		&"m5":
			return DatosMisionM5.ENTORNO.duplicate(true)
		&"m6":
			return DatosMisionM6.ENTORNO.duplicate(true)
		&"hangar":
			return {
				"cielo_arriba": Color(0.03, 0.04, 0.07),
				"cielo_horizonte": Color(0.08, 0.11, 0.17),
				"suelo": Color(0.02, 0.03, 0.05),
				"luz_color": Color(0.78, 0.90, 1.0),
				"luz_energia": 0.95,
				"luz_rotacion": Vector3(-55.0, 35.0, 0.0),
				"niebla_color": Color(0.10, 0.16, 0.24),
				"niebla_densidad": 0.0012,
				"glow_intensidad": 1.15,
				"ambiente_energia": 0.45,
				"bloom": 0.26,
				"relleno_color": Color(0.0, 0.85, 1.0),
				"relleno_energia": 0.45,
				"roca_color": Color(0.22, 0.25, 0.30),
				"cielo": {"estrellas": 0.0, "nebulosa": 0.0, "sol_fuerza": 0.0},
			}
		&"puente":
			return {
				"cielo_arriba": Color(0.02, 0.04, 0.08),
				"cielo_horizonte": Color(0.05, 0.10, 0.18),
				"suelo": Color(0.02, 0.03, 0.06),
				"luz_color": Color(0.65, 0.88, 1.0),
				"luz_energia": 1.0,
				"luz_rotacion": Vector3(-42.0, 145.0, 0.0),
				"niebla_color": Color(0.07, 0.14, 0.25),
				"niebla_densidad": 0.0008,
				"glow_intensidad": 1.2,
				"ambiente_energia": 0.55,
				"bloom": 0.28,
				"relleno_color": Color(0.0, 0.72, 0.95),
				"relleno_energia": 0.5,
				"roca_color": Color(0.24, 0.28, 0.34),
				"cielo": {"estrellas": 0.4, "nebulosa_a": Color(0.08, 0.22, 0.42), "nebulosa_b": Color(0.18, 0.12, 0.30), "nebulosa": 0.2, "sol_fuerza": 0.2},
			}
		&"calma":
			return {
				"cielo_arriba": Color(0.05, 0.10, 0.22),
				"cielo_horizonte": Color(0.45, 0.28, 0.18),
				"suelo": Color(0.04, 0.07, 0.14),
				"luz_color": Color(1.0, 0.84, 0.60),
				"luz_energia": 1.5,
				"luz_rotacion": Vector3(-22.0, 130.0, 0.0),
				"niebla_color": Color(0.45, 0.38, 0.28),
				"niebla_densidad": 0.00025,
				"glow_intensidad": 1.1,
				"ambiente_energia": 0.85,
				"bloom": 0.22,
				"relleno_color": Color(0.4, 0.65, 1.0),
				"relleno_energia": 0.4,
				"roca_color": Color(0.35, 0.36, 0.40),
				"cielo": {
					"estrellas": 1.1,
					"nebulosa_a": Color(0.38, 0.24, 0.12),
					"nebulosa_b": Color(0.10, 0.24, 0.48),
					"nebulosa": 0.28,
					"cuerpo_dir": Vector3(0.45, 0.22, -1.0),
					"cuerpo_grados": 14.0,
					"cuerpo_color": Color(1.0, 0.82, 0.48),
					"cuerpo_color_b": Color(0.95, 0.48, 0.18),
					"cuerpo_emision": 2.2,
					"cuerpo_atmosfera": Color(1.0, 0.65, 0.28),
					"giro": 0.002,
					"sol_grados": 2.4,
				},
			}
	return DatosMisionM1.ENTORNO.duplicate(true)


## v1.4 · Cinemática inicial ("ENCENDIDO CERO"): prólogo que presenta el mundo, a Mateo y su nave, y la amenaza
## (planos 1-4, con la música del menú, que ya viene sonando) y el despegue de alerta de siempre (planos 5-9, con su
## pista "cine_intro", que entra con la alarma). No nombra a ÁBACO ni adelanta ningún giro: deja abiertas las preguntas
## (quién manda a la Forja, qué busca, qué es ese motor). Cada línea trae "dur" = lo que dura su voz + cola; los
## subtítulos y la duración de cada plano salen de ahí (_hablar), así lo que se ve en headless dura lo mismo que con audio.
const INTRO_ENTRE_LINEAS: float = 0.35
const INTRO_MARGEN: float = 0.9
## El despegue va más apretado: sus cinco planos tienen que caber en la pista "cine_intro" (INTRO_PISTA_ALARMA s).
const INTRO_MARGEN_DESPEGUE: float = 0.6
const INTRO_PISTA_ALARMA: float = 45.0
## Plano (índice) en el que entra la alarma y cambia la música.
const INTRO_PLANO_ALARMA: int = 4


## Subtítulos seguidos a partir de `t_inicio`: cada línea dura su "dur" y deja INTRO_ENTRE_LINEAS antes de la siguiente.
static func _hablar(lineas: Array, t_inicio: float) -> Array:
	var salida: Array = []
	var t: float = t_inicio
	for linea: Dictionary in lineas:
		var sub: Dictionary = linea.duplicate()
		sub.erase("dur")
		sub["t0"] = t
		sub["t1"] = t + float(linea["dur"])
		t = float(sub["t1"]) + INTRO_ENTRE_LINEAS
		salida.append(sub)
	return salida


## Duración de un plano: la que pide su acción o, si las líneas son más largas, hasta que acaban más un margen.
static func _duracion_plano(minima: float, subs: Array, margen: float = INTRO_MARGEN) -> float:
	if subs.is_empty():
		return minima
	return maxf(minima, float((subs[subs.size() - 1] as Dictionary)["t1"]) + margen)


static func _intro() -> Dictionary:
	var planos: Array = _intro_prologo()
	planos.append_array(_intro_despegue())
	return {
		"id": &"intro",
		"tipo": &"historia",
		"titulo": "CINE_INTRO_TIT",
		"subtitulo": "CINE_INTRO_SUB",
		"requisito": "CINE_REQ_INTRO",
		"musica": &"menu",
		"creditos_al_final": false,
		"planos": planos,
	}


## Planos 1-4: Helión en paz, quién es Mateo, el Albatros y su motor, y la llegada de la Forja.
static func _intro_prologo() -> Array:
	var subs_paz: Array = _hablar([
		{"personaje": &"mateo", "clave": "PROL_01", "dur": 3.55},
		{"personaje": &"mateo", "clave": "PROL_02", "dur": 5.2},
	], 2.2)
	var subs_faro: Array = _hablar([
		{"personaje": &"mateo", "clave": "PROL_03", "dur": 4.05},
		{"personaje": &"mateo", "clave": "PROL_04", "dur": 5.4},
	], 1.0)
	var subs_hangar: Array = _hablar([
		{"personaje": &"clara", "clave": "PROL_05", "dur": 6.15},
		{"personaje": &"mateo", "clave": "PROL_06", "dur": 3.8},
	], 0.9)
	var subs_forja: Array = _hablar([
		{"personaje": &"mateo", "clave": "PROL_07", "dur": 4.95},
		{"personaje": &"mateo", "clave": "PROL_08", "dur": 5.5},
	], 1.6)
	return [
		# 1 · Helión en calma: las dos naves del escuadrón Cero cruzan delante del gigante dorado. Título.
		{
			"duracion": _duracion_plano(12.0, subs_paz),
			"entorno": &"calma",
			"escenario": &"sistema_calma",
			"semilla": 1091,
			"rotulo": "CINE_INTRO_TIT",
			"fundido_entrada": 1.4,
			"fundido_salida": 0.35,
			"camara": {
				"pos": [Vector3(-34.0, 13.0, 46.0), Vector3(-12.0, 9.0, 34.0), Vector3(14.0, 6.5, 24.0)],
				"mirar": [Vector3(0.0, 4.0, -30.0), Vector3(6.0, 5.0, -60.0)],
				"fov": [60.0, 54.0],
				"temblor": 0.0,
			},
			"actores": [
				{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(-26.0, 2.0, 6.0), Vector3(0.0, 3.5, -22.0), Vector3(22.0, 6.0, -64.0)], "alabeo": [14.0, 4.0, -10.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
				{"id": &"alondra", "modelo": &"nave", "pintura": &"ambar", "puntos": [Vector3(-36.0, 4.5, 14.0), Vector3(-9.0, 5.5, -16.0), Vector3(13.0, 8.0, -58.0)], "alabeo": [16.0, 6.0, -8.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
			],
			"luces": [],
			"eventos": [],
			"subtitulos": subs_paz,
		},
		# 2 · El CIS Faro por fuera: el Albatros pasa rasante bajo el casco del portaaviones.
		{
			"duracion": _duracion_plano(12.0, subs_faro),
			"entorno": &"calma",
			"escenario": &"faro_exterior",
			"semilla": 1092,
			"fundido_entrada": 0.35,
			"fundido_salida": 0.3,
			"camara": {
				"pos": [Vector3(-78.0, -20.0, 92.0), Vector3(-52.0, -13.0, 46.0), Vector3(-30.0, -8.0, 8.0)],
				"mirar": [Vector3(0.0, 8.0, -20.0), Vector3(4.0, 4.0, -40.0)],
				"fov": [62.0, 54.0],
				"temblor": 0.01,
			},
			"actores": [
				{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(-10.0, -7.0, 96.0), Vector3(-6.0, -4.0, 20.0), Vector3(8.0, 0.0, -92.0)], "alabeo": [0.0, -25.0, 360.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
			],
			"luces": [
				{"pos": Vector3(0.0, 4.0, -34.0), "color": Paleta.CIAN_PULSO, "energia": 4.5, "alcance": 70.0},
			],
			"eventos": [
				{"t": 6.4, "tipo": &"sonido", "id": &"barrel_roll"},
			],
			"subtitulos": subs_faro,
		},
		# 3 · Hangar en calma: el prototipo y su motor, que nadie entiende. Un pulso del núcleo cierra la escena.
		{
			"duracion": _duracion_plano(11.0, subs_hangar),
			"entorno": &"hangar",
			"escenario": &"hangar_faro",
			"semilla": 1093,
			"fundido_entrada": 0.3,
			"fundido_salida": 0.3,
			"camara": {
				"pos": [Vector3(8.2, 1.2, -5.5), Vector3(5.4, 1.5, 3.4), Vector3(-1.6, 2.1, 8.0)],
				"mirar": [Vector3(0.0, 0.7, -1.2), Vector3(0.0, 0.5, 2.4)],
				"fov": [54.0, 46.0],
				"temblor": 0.0,
			},
			"actores": [
				{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(0.0, 0.5, 0.0), Vector3(0.0, 0.5, 0.0)]},
			],
			"luces": [
				{"pos": Vector3(-7.0, 6.0, 2.0), "color": Color(0.85, 0.93, 1.0), "energia": 3.6, "alcance": 26.0},
				{"pos": Vector3(0.0, 1.0, 3.6), "color": Paleta.CIAN_PULSO, "energia": 2.4, "alcance": 12.0, "parpadeo_hz": 0.45},
			],
			"eventos": [
				{"t": 10.9, "tipo": &"onda", "pos": Vector3(0.0, 0.6, 2.8), "normal": Vector3.BACK, "r0": 0.3, "r1": 3.4, "duracion": 0.9, "color": Paleta.CIAN_PULSO},
				{"t": 10.9, "tipo": &"sonido", "id": &"emp_carga"},
			],
			"subtitulos": subs_hangar,
		},
		# 4 · Llegan: la flota de la Forja sale de la oscuridad del cinturón. Preguntas abiertas.
		{
			"duracion": _duracion_plano(12.5, subs_forja),
			"entorno": &"m1",
			"escenario": &"cinturon_vesta",
			"semilla": 1094,
			"fundido_entrada": 0.5,
			"fundido_salida": 0.25,
			"camara": {
				"pos": [Vector3(24.0, 11.0, 46.0), Vector3(14.0, 7.5, 26.0), Vector3(6.0, 5.0, 10.0)],
				"mirar": [Vector3(0.0, 4.0, -80.0), Vector3(0.0, 3.0, -60.0)],
				"fov": [58.0, 48.0],
				"temblor": 0.03,
			},
			"actores": [
				{"id": &"fragata_a", "modelo": &"fragata", "puntos": [Vector3(-14.0, 8.0, -240.0), Vector3(-10.0, 5.0, -78.0)], "estela": true, "color_estela": Paleta.ROJO_AMENAZA},
				{"id": &"fragata_b", "modelo": &"fragata", "puntos": [Vector3(22.0, 0.0, -270.0), Vector3(16.0, 2.0, -104.0)], "estela": true, "color_estela": Paleta.ROJO_AMENAZA},
				{"id": &"caza1", "modelo": &"caza", "puntos": [Vector3(-34.0, 14.0, -210.0), Vector3(-22.0, 8.0, -52.0)], "alabeo": [-10.0, 6.0], "estela": true, "color_estela": Paleta.NARANJA_AVISO},
				{"id": &"caza2", "modelo": &"caza", "puntos": [Vector3(34.0, 12.0, -220.0), Vector3(24.0, 6.0, -58.0)], "alabeo": [12.0, -6.0], "estela": true, "color_estela": Paleta.NARANJA_AVISO},
				{"id": &"caza3", "modelo": &"caza", "puntos": [Vector3(-6.0, -6.0, -200.0), Vector3(-4.0, 0.0, -44.0)], "estela": true, "color_estela": Paleta.NARANJA_AVISO},
				{"id": &"caza4", "modelo": &"caza", "puntos": [Vector3(8.0, 16.0, -230.0), Vector3(4.0, 10.0, -66.0)], "estela": true, "color_estela": Paleta.NARANJA_AVISO},
				{"id": &"caza5", "modelo": &"caza", "puntos": [Vector3(-48.0, 2.0, -250.0), Vector3(-34.0, 2.0, -84.0)], "estela": true, "color_estela": Paleta.NARANJA_AVISO},
				{"id": &"caza6", "modelo": &"caza", "puntos": [Vector3(50.0, -4.0, -260.0), Vector3(36.0, 0.0, -90.0)], "estela": true, "color_estela": Paleta.NARANJA_AVISO},
			],
			"luces": [
				{"pos": Vector3(0.0, 6.0, -80.0), "color": Paleta.ROJO_AMENAZA, "energia": 6.0, "alcance": 110.0, "parpadeo_hz": 0.8},
			],
			"eventos": [
				{"t": 0.7, "tipo": &"sonido", "id": &"jefe_aviso"},
				{"t": 0.8, "tipo": &"destello", "color": Paleta.ROJO_AMENAZA, "intensidad": 0.22, "duracion": 0.6},
				{"t": 7.0, "tipo": &"sonido", "id": &"aviso_bocina"},
			],
			"subtitulos": subs_forja,
		},
	]


## Planos 5-9: la alarma en el Faro y el despegue del escuadrón Cero.
static func _intro_despegue() -> Array:
	var subs_alarma: Array = _hablar([
		{"personaje": &"mendez", "clave": "CINE_INTRO_01", "clave_tras_final": "CINE_INTRO_01_V", "dur": 4.55},
		{"personaje": &"mendez", "clave": "CINE_INTRO_02", "dur": 4.55},
	], 1.0)
	var subs_listo: Array = _hablar([
		{"personaje": &"clara", "clave": "CINE_INTRO_03", "dur": 4.35},
		{"personaje": &"mateo", "clave": "CINE_INTRO_04", "dur": 3.3},
	], 0.8)
	var subs_compuerta: Array = _hablar([
		{"personaje": &"clara", "clave": "CINE_INTRO_05", "dur": 3.3},
		{"personaje": &"mateo", "clave": "CINE_INTRO_06", "dur": 2.25},
	], 1.2)
	var subs_catapulta: Array = _hablar([
		{"personaje": &"mendez", "clave": "CINE_INTRO_07", "dur": 3.65},
	], 1.5)
	var subs_vuelo: Array = _hablar([
		{"personaje": &"mateo", "clave": "CINE_INTRO_08", "dur": 3.85},
	], 1.0)
	return [
			{
				"duracion": _duracion_plano(9.0, subs_alarma, INTRO_MARGEN_DESPEGUE),
				"entorno": &"m1",
				"escenario": &"cinturon_vesta",
				"semilla": 1101,
				"fundido_entrada": 0.25,
				"fundido_salida": 0.2,
				"camara": {
					"pos": [Vector3(-18.0, 14.0, 88.0), Vector3(-6.0, 9.0, 44.0), Vector3(10.0, 5.0, -4.0)],
					"mirar": [Vector3(0.0, 2.0, -30.0), Vector3(0.0, 1.0, -42.0)],
					"fov": [68.0, 62.0],
					"temblor": 0.04,
				},
				"actores": [
					{"id": &"fragata", "modelo": &"fragata", "puntos": [Vector3(0.0, 6.0, -95.0), Vector3(0.0, 4.0, -32.0)], "estela": true, "color_estela": Paleta.ROJO_AMENAZA},
					{"id": &"caza1", "modelo": &"caza", "puntos": [Vector3(-28.0, 12.0, -85.0), Vector3(-16.0, 4.0, -18.0)], "alabeo": [-18.0, 8.0], "estela": true, "color_estela": Paleta.NARANJA_AVISO},
					{"id": &"caza2", "modelo": &"caza", "puntos": [Vector3(26.0, 10.0, -80.0), Vector3(14.0, 3.0, -14.0)], "alabeo": [16.0, -10.0], "estela": true, "color_estela": Paleta.NARANJA_AVISO},
					{"id": &"caza3", "modelo": &"caza", "puntos": [Vector3(-12.0, -4.0, -90.0), Vector3(-6.0, -1.0, -8.0)], "estela": true, "color_estela": Paleta.NARANJA_AVISO},
					{"id": &"caza4", "modelo": &"caza", "puntos": [Vector3(16.0, -6.0, -92.0), Vector3(8.0, 0.0, -10.0)], "estela": true, "color_estela": Paleta.NARANJA_AVISO},
				],
				"luces": [
					{"pos": Vector3(0.0, 6.0, -30.0), "color": Paleta.ROJO_AMENAZA, "energia": 5.0, "alcance": 65.0},
				],
				"eventos": [
					{"t": 0.0, "tipo": &"musica", "id": &"cine_intro"},
					{"t": 0.4, "tipo": &"sonido", "id": &"jefe_aviso"},
					{"t": 5.8, "tipo": &"explosion", "pos": Vector3(12.0, 2.0, -24.0), "tamano": 9.0},
					{"t": 5.8, "tipo": &"trauma", "cantidad": 0.35},
				],
				"subtitulos": subs_alarma,
			},
			{
				"duracion": _duracion_plano(9.0, subs_listo, INTRO_MARGEN_DESPEGUE),
				"entorno": &"hangar",
				"escenario": &"hangar_faro",
				"semilla": 1102,
				"fundido_entrada": 0.2,
				"fundido_salida": 0.2,
				"camara": {
					"pos": [Vector3(-9.5, 1.4, -4.0), Vector3(-6.2, 1.6, 4.0), Vector3(0.0, 2.2, 8.6)],
					"mirar": [Vector3(0.0, 0.6, -1.5), Vector3(0.0, 0.4, 2.6)],
					"fov": [58.0, 52.0],
					"temblor": 0.02,
				},
				"actores": [
					{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(0.0, 0.5, 0.0), Vector3(0.0, 0.5, 0.0)], "estela": true, "color_estela": Paleta.CIAN_PULSO},
				],
				"luces": [
					{"pos": Vector3(-8.0, 6.0, 0.0), "color": Paleta.ROJO_AMENAZA, "energia": 5.5, "alcance": 28.0, "parpadeo_hz": 2.4},
					{"pos": Vector3(8.0, 6.0, 0.0), "color": Paleta.ROJO_AMENAZA, "energia": 5.5, "alcance": 28.0, "parpadeo_hz": 2.4},
					{"pos": Vector3(0.0, 1.2, 4.5), "color": Paleta.CIAN_PULSO, "energia": 4.2, "alcance": 18.0},
				],
				"eventos": [
					{"t": 1.0, "tipo": &"sonido", "id": &"alarma_nave"},
					{"t": 3.4, "tipo": &"chispas", "pos": Vector3(0.0, 0.5, 3.2), "cantidad": 18, "color": Paleta.CIAN_PULSO},
					{"t": 3.6, "tipo": &"onda", "pos": Vector3(0.0, 0.5, 3.2), "normal": Vector3.BACK, "r0": 0.6, "r1": 5.5, "duracion": 0.6, "color": Paleta.CIAN_PULSO},
					{"t": 3.6, "tipo": &"sonido", "id": &"turbo_inicio"},
				],
				"subtitulos": subs_listo,
			},
			{
				"duracion": _duracion_plano(9.0, subs_compuerta, INTRO_MARGEN_DESPEGUE),
				"entorno": &"m1",
				"escenario": &"compuerta_faro",
				"semilla": 1113,
				"fundido_entrada": 0.2,
				"fundido_salida": 0.2,
				"camara": {
					"pos": [Vector3(3.0, 3.0, 4.0), Vector3(8.0, 4.0, 0.0), Vector3(14.0, 5.5, -6.0)],
					"mirar": [Vector3(0.0, 3.0, -16.0), Vector3(4.0, 3.0, -34.0)],
					"fov": [64.0, 72.0],
					"temblor": 0.05,
				},
				"actores": [
					{"id": &"alondra", "modelo": &"nave", "pintura": &"ambar", "puntos": [Vector3(-12.0, 1.5, 16.0), Vector3(-2.0, 2.0, -16.0), Vector3(14.0, 4.5, -68.0)], "alabeo": [0.0, 180.0, 360.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
					{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(0.0, 0.5, 12.0), Vector3(0.0, 0.5, 4.0)], "estela": true, "color_estela": Paleta.CIAN_PULSO},
				],
				"luces": [
					{"pos": Vector3(0.0, 5.0, -10.0), "color": Paleta.NARANJA_AVISO, "energia": 6.0, "alcance": 45.0},
				],
				"eventos": [
					{"t": 0.6, "tipo": &"sonido", "id": &"contenedor_abre"},
					{"t": 3.5, "tipo": &"sonido", "id": &"barrel_roll"},
					{"t": 4.2, "tipo": &"onda", "pos": Vector3(1.0, 2.2, -22.0), "normal": Vector3.FORWARD, "r0": 1.2, "r1": 7.5, "duracion": 0.5, "color": Paleta.CIAN_PULSO},
				],
				"subtitulos": subs_compuerta,
			},
			{
				"duracion": _duracion_plano(8.0, subs_catapulta, INTRO_MARGEN_DESPEGUE),
				"entorno": &"m1",
				"escenario": &"catapulta_faro",
				"semilla": 1104,
				"fundido_entrada": 0.2,
				"fundido_salida": 0.2,
				"camara": {
					"pos": [Vector3(0.8, 1.8, 7.5), Vector3(0.0, 2.0, -24.0), Vector3(-1.5, 2.6, -138.0)],
					"mirar": [Vector3(0.0, 0.8, -14.0), Vector3(0.0, 1.2, -62.0), Vector3(0.0, 1.8, -190.0)],
					"fov": [65.0, 84.0],
					"temblor": 0.14,
				},
				"actores": [
					{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(0.0, 0.8, 0.0), Vector3(0.0, 1.0, -32.0), Vector3(0.0, 1.8, -155.0)], "alabeo": [0.0, -8.0, 0.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
				],
				"luces": [
					{"pos": Vector3(0.0, 1.5, -18.0), "color": Paleta.CIAN_PULSO, "energia": 5.5, "alcance": 32.0},
				],
				"eventos": [
					{"t": 1.8, "tipo": &"sonido", "id": &"turbo_inicio"},
					{"t": 2.0, "tipo": &"destello", "color": Paleta.CIAN_PULSO, "intensidad": 0.42, "duracion": 0.30},
					{"t": 2.0, "tipo": &"trauma", "cantidad": 0.50},
					{"t": 2.1, "tipo": &"onda", "pos": Vector3(0.0, 1.0, -10.0), "normal": Vector3.FORWARD, "r0": 1.5, "r1": 12.0, "duracion": 0.45, "color": Paleta.CIAN_PULSO},
				],
				"subtitulos": subs_catapulta,
			},
			{
				"duracion": _duracion_plano(7.0, subs_vuelo, INTRO_MARGEN_DESPEGUE),
				"entorno": &"m1",
				"escenario": &"cinturon_vesta",
				"semilla": 1105,
				"fundido_entrada": 0.2,
				"fundido_salida": 0.6,
				"camara": {
					"pos": [Vector3(6.0, 14.0, 28.0), Vector3(2.0, 6.0, -28.0), Vector3(0.0, 2.4, -76.5)],
					"mirar": [Vector3(0.0, 1.0, -36.0), Vector3(0.0, 0.5, -125.0)],
					"fov": [72.0, 68.0],
					"temblor": 0.03,
				},
				"actores": [
					{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(0.0, 0.5, 4.0), Vector3(0.0, 0.0, -86.0)], "alabeo": [-12.0, 0.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
					{"id": &"alondra", "modelo": &"nave", "pintura": &"ambar", "puntos": [Vector3(11.0, 2.0, 0.0), Vector3(9.0, 1.5, -90.0)], "alabeo": [10.0, 0.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
					{"id": &"caza_a", "modelo": &"caza", "puntos": [Vector3(-18.0, 5.0, -145.0), Vector3(-10.0, 2.0, -110.0)], "estela": true, "color_estela": Paleta.ROJO_AMENAZA},
					{"id": &"caza_b", "modelo": &"caza", "puntos": [Vector3(20.0, -2.0, -148.0), Vector3(12.0, 1.0, -112.0)], "estela": true, "color_estela": Paleta.ROJO_AMENAZA},
				],
				"luces": [],
				"eventos": [
					{"t": 3.5, "tipo": &"chispas", "pos": Vector3(-8.0, 2.0, -115.0), "cantidad": 16, "color": Paleta.NARANJA_AVISO},
				],
				"subtitulos": subs_vuelo,
			},
	]


static func _entreactos() -> Dictionary:
	return {
		"id": &"entreactos",
		"tipo": &"historia",
		"titulo": "CINE_ACTO_TIT",
		"subtitulo": "CINE_ACTO_SUB",
		"requisito": "CINE_REQ_ENTREACTOS",
		"musica": &"cine_entreactos",
		"creditos_al_final": false,
		"planos": [
			{
				"duracion": 10.0,
				"entorno": &"m3",
				"escenario": &"orbita_aether",
				"semilla": 2201,
				"rotulo": "CINE_ACTO_TIT",
				"fundido_entrada": 0.7,
				"fundido_salida": 0.2,
				"camara": {
					"pos": [Vector3(-42.0, 20.0, 38.0), Vector3(0.0, 24.0, 54.0), Vector3(42.0, 18.0, 34.0)],
					"mirar": [Vector3(0.0, 0.0, -12.0), Vector3(4.0, -1.0, -16.0)],
					"fov": [64.0, 62.0],
					"temblor": 0.02,
				},
				"actores": [
					{"id": &"restos_corona", "modelo": &"jefe_j3", "puntos": [Vector3(18.0, -8.0, -24.0), Vector3(19.0, -9.0, -25.0)], "rot_vel": Vector3(0.05, 0.18, 0.03)},
					{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(-28.0, 4.0, 14.0), Vector3(24.0, 6.0, -18.0)], "alabeo": [-10.0, -6.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
					{"id": &"alondra", "modelo": &"nave", "pintura": &"ambar", "puntos": [Vector3(-20.0, 7.0, 20.0), Vector3(32.0, 8.0, -12.0)], "alabeo": [-8.0, -4.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
				],
				"luces": [
					{"pos": Vector3(18.0, -8.0, -24.0), "color": Paleta.NARANJA_AVISO, "energia": 5.0, "alcance": 50.0, "parpadeo_hz": 1.6},
				],
				"eventos": [
					{"t": 2.4, "tipo": &"chispas", "pos": Vector3(18.0, -8.0, -24.0), "cantidad": 20, "color": Paleta.NARANJA_AVISO},
				],
				"subtitulos": [
					{"t0": 1.5, "t1": 5.5, "personaje": &"clara", "clave": "CINE_ACTO_01"},
					{"t0": 6.0, "t1": 9.4, "personaje": &"mateo", "clave": "CINE_ACTO_02"},
				],
			},
			{
				"duracion": 10.0,
				"entorno": &"puente",
				"escenario": &"puente_holograma",
				"semilla": 2202,
				"fundido_entrada": 0.2,
				"fundido_salida": 0.2,
				"camara": {
					"pos": [Vector3(-14.0, 5.0, 22.0), Vector3(0.0, 6.0, 25.0), Vector3(14.0, 5.2, 21.0)],
					"mirar": [Vector3(0.0, 1.5, 0.0), Vector3(0.0, 1.8, -4.0)],
					"fov": [56.0, 52.0],
					"temblor": 0.03,
				},
				"actores": [
					{"id": &"onix", "modelo": &"jefe_j5", "puntos": [Vector3(-12.0, 2.0, 2.0), Vector3(14.0, 3.0, -8.0)], "alabeo": [-16.0, 12.0], "estela": true, "color_estela": Paleta.ROJO_AMENAZA},
					{"id": &"holo_anillo", "modelo": &"holograma_marco", "puntos": [Vector3(0.0, 1.0, 0.0), Vector3(0.0, 1.0, 0.0)], "rot_vel": Vector3(0.0, 0.45, 0.0)},
				],
				"luces": [
					{"pos": Vector3(0.0, 3.5, 0.0), "color": Paleta.ROJO_AMENAZA, "energia": 5.0, "alcance": 30.0, "parpadeo_hz": 3.5},
				],
				"eventos": [
					{"t": 0.8, "tipo": &"sonido", "id": &"relampago"},
					{"t": 0.8, "tipo": &"destello", "color": Paleta.ROJO_AMENAZA, "intensidad": 0.25, "duracion": 0.22},
					{"t": 5.2, "tipo": &"onda", "pos": Vector3(0.0, 1.5, 0.0), "normal": Vector3.UP, "r0": 2.0, "r1": 16.0, "duracion": 0.7, "color": Paleta.ROJO_AMENAZA},
				],
				"subtitulos": [
					{"t0": 1.0, "t1": 5.4, "personaje": &"krane", "clave": "CINE_ACTO_03"},
					{"t0": 5.8, "t1": 9.4, "personaje": &"krane", "clave": "CINE_ACTO_04"},
				],
			},
			{
				"duracion": 11.0,
				"entorno": &"m4",
				"escenario": &"nubes_fragua",
				"semilla": 2203,
				"fundido_entrada": 0.2,
				"fundido_salida": 0.2,
				"camara": {
					"pos": [Vector3(-16.0, -14.0, 36.0), Vector3(-4.0, -16.0, 74.0), Vector3(12.0, -12.0, 128.0)],
					"mirar": [Vector3(0.0, 8.0, -40.0), Vector3(0.0, 12.0, -70.0)],
					"fov": [58.0, 76.0],
					"temblor": 0.08,
				},
				"actores": [
					{"id": &"fragua_proa", "modelo": &"jefe_j1", "escala": 2.2, "puntos": [Vector3(0.0, 12.0, -85.0), Vector3(0.0, 10.0, -42.0)], "estela": true, "color_estela": Paleta.ROJO_AMENAZA},
					{"id": &"enj1", "modelo": &"enjambre", "puntos": [Vector3(-22.0, 4.0, -48.0), Vector3(-10.0, 2.0, 12.0)], "estela": true, "color_estela": Paleta.NARANJA_AVISO},
					{"id": &"enj2", "modelo": &"enjambre", "puntos": [Vector3(24.0, 6.0, -52.0), Vector3(12.0, 3.0, 10.0)], "estela": true, "color_estela": Paleta.NARANJA_AVISO},
				],
				"luces": [
					{"pos": Vector3(0.0, 10.0, -45.0), "color": Paleta.ROJO_AMENAZA, "energia": 8.0, "alcance": 120.0},
				],
				"eventos": [
					{"t": 0.5, "tipo": &"sonido", "id": &"jefe_aviso"},
					{"t": 1.2, "tipo": &"trauma", "cantidad": 0.42},
					{"t": 4.8, "tipo": &"destello", "color": Color(0.85, 0.78, 1.0), "intensidad": 0.35, "duracion": 0.18},
					{"t": 4.8, "tipo": &"sonido", "id": &"relampago"},
				],
				"subtitulos": [
					{"t0": 1.8, "t1": 6.0, "personaje": &"abaco", "clave": "CINE_ACTO_05"},
					{"t0": 6.6, "t1": 10.2, "personaje": &"clara", "clave": "CINE_ACTO_06"},
				],
			},
			{
				"duracion": 8.0,
				"entorno": &"puente",
				"escenario": &"consola_expediente",
				"semilla": 2204,
				"fundido_entrada": 0.2,
				"fundido_salida": 0.2,
				"camara": {
					"pos": [Vector3(11.0, 5.5, 21.0), Vector3(3.0, 4.0, 16.0), Vector3(-5.5, 3.2, 12.5)],
					"mirar": [Vector3(0.0, 1.5, 0.0), Vector3(0.0, 1.4, -2.0)],
					"fov": [54.0, 46.0],
					"temblor": 0.02,
				},
				"actores": [
					{"id": &"holo_esfera", "modelo": &"esfera", "escala": 2.4, "puntos": [Vector3(0.0, 1.6, 0.0), Vector3(0.0, 1.6, 0.0)], "rot_vel": Vector3(0.1, 0.7, 0.0)},
					{"id": &"holo_anillo", "modelo": &"holograma_marco", "puntos": [Vector3(0.0, 1.6, 0.0), Vector3(0.0, 1.6, 0.0)], "rot_vel": Vector3(0.0, -0.5, 0.2)},
				],
				"luces": [
					{"pos": Vector3(0.0, 3.0, 2.0), "color": Paleta.ROJO_AMENAZA, "energia": 4.5, "alcance": 22.0},
				],
				"eventos": [
					{"t": 2.2, "tipo": &"sonido", "id": &"ui_error"},
					{"t": 2.2, "tipo": &"destello", "color": Paleta.ROJO_AMENAZA, "intensidad": 0.22, "duracion": 0.20},
					{"t": 4.2, "tipo": &"onda", "pos": Vector3(0.0, 1.6, 0.0), "normal": Vector3.UP, "r0": 1.5, "r1": 12.0, "duracion": 0.65, "color": Paleta.AMBAR_CONTENEDOR},
				],
				"subtitulos": [
					{"t0": 1.0, "t1": 4.8, "personaje": &"mendez", "clave": "CINE_ACTO_07", "clave_tras_final": "CINE_ACTO_07_V"},
					{"t0": 5.2, "t1": 7.6, "personaje": &"mendez", "clave": "CINE_ACTO_08"},
				],
			},
			{
				"duracion": 6.0,
				"entorno": &"m4",
				"escenario": &"rumbo_nebula",
				"semilla": 2205,
				"fundido_entrada": 0.2,
				"fundido_salida": 0.8,
				"camara": {
					"pos": [Vector3(16.0, 4.0, 12.0), Vector3(12.0, 3.5, -30.0), Vector3(8.0, 3.0, -76.0)],
					"mirar": [Vector3(0.0, 1.0, -10.0), Vector3(0.0, 0.0, -90.0)],
					"fov": [68.0, 82.0],
					"temblor": 0.06,
				},
				"actores": [
					{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(0.0, 0.0, 8.0), Vector3(0.0, 0.0, -98.0)], "alabeo": [0.0, -24.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
					{"id": &"alondra", "modelo": &"nave", "pintura": &"ambar", "puntos": [Vector3(-10.0, 2.0, 10.0), Vector3(-9.0, 1.0, -96.0)], "alabeo": [0.0, -20.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
				],
				"luces": [],
				"eventos": [
					{"t": 1.4, "tipo": &"sonido", "id": &"turbo_inicio"},
					{"t": 1.5, "tipo": &"onda", "pos": Vector3(0.0, 0.0, -20.0), "normal": Vector3.FORWARD, "r0": 2.0, "r1": 14.0, "duracion": 0.45, "color": Paleta.CIAN_PULSO},
				],
				"subtitulos": [
					{"t0": 1.0, "t1": 5.0, "personaje": &"mateo", "clave": "CINE_ACTO_09"},
				],
			},
		],
	}


static func _final() -> Dictionary:
	return {
		"id": &"final",
		"tipo": &"historia",
		"titulo": "CINE_FIN_TIT",
		"subtitulo": "CINE_FIN_SUB",
		"requisito": "CINE_REQ_FINAL",
		"musica": &"cine_final",
		"creditos_al_final": true,
		"planos": [
			{
				"duracion": 11.0,
				"entorno": &"m6",
				"escenario": &"compuerta_solar",
				"semilla": 3301,
				"fundido_entrada": 0.6,
				"fundido_salida": 0.2,
				"camara": {
					"pos": [Vector3(0.0, 3.0, 22.0), Vector3(4.0, 4.5, 48.0), Vector3(10.0, 7.0, 86.0)],
					"mirar": [Vector3(0.0, 1.5, -35.0), Vector3(0.0, 2.0, -55.0)],
					"fov": [68.0, 80.0],
					"temblor": 0.12,
				},
				"actores": [
					{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(-4.0, 1.0, -28.0), Vector3(-6.0, 2.5, 36.0)], "alabeo": [0.0, -18.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
					{"id": &"alondra", "modelo": &"nave", "pintura": &"ambar", "puntos": [Vector3(5.0, 2.0, -32.0), Vector3(8.0, 3.2, 34.0)], "alabeo": [0.0, 16.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
					{"id": &"onix", "modelo": &"jefe_j5", "puntos": [Vector3(0.0, 1.5, -42.0), Vector3(0.0, 1.5, -44.0)], "estela": true, "color_estela": Paleta.NARANJA_AVISO},
					{"id": &"abaco", "modelo": &"jefe_j6", "puntos": [Vector3(0.0, 4.0, -115.0), Vector3(0.0, 4.0, -115.0)], "rot_vel": Vector3(0.08, 0.35, 0.04)},
				],
				"luces": [
					{"pos": Vector3(0.0, 4.0, -60.0), "color": Color(1.0, 0.94, 0.76), "energia": 8.0, "alcance": 140.0},
				],
				"eventos": [
					{"t": 5.0, "tipo": &"sonido", "id": &"explosion_jefe"},
					{"t": 5.0, "tipo": &"explosion", "pos": Vector3(0.0, 3.0, -90.0), "tamano": 24.0},
					{"t": 5.0, "tipo": &"destello", "color": Color.WHITE, "intensidad": 0.78, "duracion": 0.75},
					{"t": 5.0, "tipo": &"trauma", "cantidad": 0.72},
					{"t": 5.2, "tipo": &"onda", "pos": Vector3(0.0, 3.0, -75.0), "normal": Vector3.BACK, "r0": 6.0, "r1": 85.0, "duracion": 1.2, "color": Color(1.0, 0.92, 0.65)},
				],
				"subtitulos": [
					{"t0": 1.0, "t1": 4.8, "personaje": &"krane", "clave": "CINE_FIN_01"},
					{"t0": 5.4, "t1": 9.5, "personaje": &"clara", "clave": "CINE_FIN_02"},
				],
			},
			{
				"duracion": 10.0,
				"entorno": &"m3",
				"escenario": &"flota_inerte",
				"semilla": 3302,
				"fundido_entrada": 0.25,
				"fundido_salida": 0.2,
				"camara": {
					"pos": [Vector3(-48.0, 26.0, 56.0), Vector3(0.0, 30.0, 62.0), Vector3(52.0, 22.0, 46.0)],
					"mirar": [Vector3(0.0, 0.0, -18.0), Vector3(8.0, 0.0, -24.0)],
					"fov": [68.0, 66.0],
					"temblor": 0.02,
				},
				"actores": [
					{"id": &"fragata_a", "modelo": &"fragata", "puntos": [Vector3(-24.0, 2.0, -16.0), Vector3(-24.0, 0.0, -16.0)], "rot_vel": Vector3(0.04, 0.02, 0.06)},
					{"id": &"fragata_b", "modelo": &"fragata", "puntos": [Vector3(26.0, -4.0, -28.0), Vector3(26.0, -6.0, -28.0)], "rot_vel": Vector3(-0.03, 0.03, -0.04)},
					{"id": &"caza_a", "modelo": &"caza", "puntos": [Vector3(4.0, 8.0, -10.0), Vector3(5.0, 6.0, -10.0)], "rot_vel": Vector3(0.12, 0.1, 0.18)},
				],
				"luces": [
					{"pos": Vector3(0.0, 6.0, -20.0), "color": Paleta.CIAN_PULSO, "energia": 6.0, "alcance": 130.0},
				],
				"eventos": [
					{"t": 0.8, "tipo": &"sonido", "id": &"emp_detonacion"},
					{"t": 0.8, "tipo": &"onda", "pos": Vector3(0.0, 0.0, -22.0), "normal": Vector3.UP, "r0": 8.0, "r1": 135.0, "duracion": 2.4, "color": Paleta.CIAN_PULSO},
					{"t": 1.1, "tipo": &"onda", "pos": Vector3(0.0, 0.0, -22.0), "normal": Vector3.FORWARD, "r0": 6.0, "r1": 110.0, "duracion": 2.1, "color": Paleta.AMARILLO_BALIZA},
				],
				"subtitulos": [
					{"t0": 1.2, "t1": 6.0, "personaje": &"abaco", "clave": "CINE_FIN_03"},
					{"t0": 6.3, "t1": 9.7, "personaje": &"mendez", "clave": "CINE_FIN_04"},
				],
			},
			{
				"duracion": 11.0,
				"entorno": &"m6",
				"escenario": &"corona_calma",
				"semilla": 3303,
				"fundido_entrada": 0.2,
				"fundido_salida": 0.2,
				"camara": {
					"pos": [Vector3(-11.0, 3.2, 6.0), Vector3(0.0, 2.8, 11.5), Vector3(11.0, 3.4, 5.5)],
					"mirar": [Vector3(0.0, 0.5, 0.0), Vector3(3.0, 0.8, -4.0)],
					"fov": [56.0, 54.0],
					"temblor": 0.01,
				},
				"actores": [
					{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(0.0, 0.5, 0.0), Vector3(0.0, 0.5, -18.0)], "estela": true, "color_estela": Paleta.CIAN_PULSO},
					{"id": &"alondra", "modelo": &"nave", "pintura": &"ambar", "puntos": [Vector3(16.0, 2.5, 14.0), Vector3(8.5, 1.0, -18.0)], "alabeo": [-16.0, 0.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
				],
				"luces": [
					{"pos": Vector3(0.0, 3.0, 4.0), "color": Color(1.0, 0.92, 0.72), "energia": 3.5, "alcance": 28.0},
				],
				"eventos": [
					{"t": 1.5, "tipo": &"chispas", "pos": Vector3(-1.2, 0.6, 1.0), "cantidad": 8, "color": Paleta.NARANJA_AVISO},
				],
				"subtitulos": [
					{"t0": 1.5, "t1": 5.4, "personaje": &"clara", "clave": "CINE_FIN_05"},
					{"t0": 6.0, "t1": 9.8, "personaje": &"mateo", "clave": "CINE_FIN_06"},
				],
			},
			{
				"duracion": 10.0,
				"entorno": &"m6",
				"escenario": &"baliza_krane",
				"semilla": 3304,
				"fundido_entrada": 0.2,
				"fundido_salida": 0.2,
				"camara": {
					"pos": [Vector3(-22.0, 6.0, 18.0), Vector3(-7.0, 2.8, 8.5), Vector3(-2.5, 1.8, 5.2)],
					"mirar": [Vector3(0.0, 0.6, 0.0), Vector3(0.0, 0.6, 0.0)],
					"fov": [64.0, 50.0],
					"temblor": 0.01,
				},
				"actores": [
					{"id": &"capsula_krane", "modelo": &"capsula", "puntos": [Vector3(0.0, 0.6, 0.0), Vector3(0.0, 0.8, 0.0)], "rot_vel": Vector3(0.15, 0.55, 0.1)},
					{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(-24.0, 4.0, -18.0), Vector3(-9.0, 2.0, -8.0)], "alabeo": [-12.0, 0.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
					{"id": &"alondra", "modelo": &"nave", "pintura": &"ambar", "puntos": [Vector3(24.0, 5.0, -20.0), Vector3(10.0, 2.5, -10.0)], "alabeo": [14.0, 0.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
				],
				"luces": [
					{"pos": Vector3(0.0, 1.0, 0.0), "color": Paleta.VERDE_VITAL, "energia": 5.0, "alcance": 26.0, "parpadeo_hz": 1.8},
				],
				"eventos": [
					{"t": 1.0, "tipo": &"onda", "pos": Vector3(0.0, 0.6, 0.0), "normal": Vector3.UP, "r0": 1.0, "r1": 14.0, "duracion": 1.1, "color": Paleta.VERDE_VITAL},
					{"t": 1.0, "tipo": &"sonido", "id": &"radio_beep_krane"},
					{"t": 4.8, "tipo": &"onda", "pos": Vector3(0.0, 0.6, 0.0), "normal": Vector3.UP, "r0": 1.0, "r1": 14.0, "duracion": 1.1, "color": Paleta.VERDE_VITAL},
					{"t": 4.8, "tipo": &"sonido", "id": &"radio_beep_krane"},
				],
				"subtitulos": [
					{"t0": 1.2, "t1": 5.4, "personaje": &"clara", "clave": "CINE_FIN_07"},
					{"t0": 5.8, "t1": 9.4, "personaje": &"krane", "clave": "CINE_FIN_08"},
				],
			},
			{
				"duracion": 8.0,
				"entorno": &"m2",
				"escenario": &"regreso_faro",
				"semilla": 3305,
				"fundido_entrada": 0.2,
				"fundido_salida": 0.2,
				"camara": {
					"pos": [Vector3(-12.0, -7.0, 32.0), Vector3(0.0, -5.0, 18.0), Vector3(14.0, -3.5, 6.0)],
					"mirar": [Vector3(0.0, 4.0, -30.0), Vector3(0.0, 3.0, -45.0)],
					"fov": [66.0, 62.0],
					"temblor": 0.02,
				},
				"actores": [
					{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(-4.0, -2.0, 14.0), Vector3(-2.0, 0.5, -24.0)], "estela": true, "color_estela": Paleta.TITANIO},
					{"id": &"alondra", "modelo": &"nave", "pintura": &"ambar", "puntos": [Vector3(5.0, -1.5, 16.0), Vector3(4.0, 1.0, -22.0)], "estela": true, "color_estela": Paleta.TITANIO},
				],
				"luces": [
					{"pos": Vector3(0.0, 2.0, -25.0), "color": Paleta.CIAN_PULSO, "energia": 5.5, "alcance": 65.0},
				],
				"eventos": [
					{"t": 2.0, "tipo": &"rescate", "pos": Vector3(0.0, 1.0, -28.0)},
				],
				"subtitulos": [
					{"t0": 0.9, "t1": 4.7, "personaje": &"mendez", "clave": "CINE_FIN_09"},
					{"t0": 4.9, "t1": 7.8, "personaje": &"mateo", "clave": "CINE_FIN_10"},
				],
			},
			{
				"duracion": 5.0,
				"entorno": &"calma",
				"escenario": &"sistema_calma",
				"semilla": 3306,
				"rotulo": "CINE_FIN_TIT",
				"fundido_entrada": 0.2,
				"fundido_salida": 1.1,
				"camara": {
					"pos": [Vector3(0.0, 8.0, 24.0), Vector3(8.0, 14.0, 52.0), Vector3(16.0, 20.0, 86.0)],
					"mirar": [Vector3(0.0, 3.0, -40.0), Vector3(0.0, 4.0, -60.0)],
					"fov": [66.0, 72.0],
					"temblor": 0.0,
				},
				"actores": [
					{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(-3.0, 1.0, 0.0), Vector3(-2.0, 2.0, -56.0)], "estela": true, "color_estela": Paleta.TITANIO},
					{"id": &"alondra", "modelo": &"nave", "pintura": &"ambar", "puntos": [Vector3(4.0, 1.5, 2.0), Vector3(4.0, 2.5, -52.0)], "estela": true, "color_estela": Paleta.TITANIO},
				],
				"luces": [],
				"eventos": [],
				"subtitulos": [
					{"t0": 1.0, "t1": 4.5, "personaje": &"narrador", "clave": "CINE_FIN_11"},
				],
			},
		],
	}


static func _briefing(id: StringName, mision_id: StringName, modelo_jefe: StringName, color_sector: Color, semilla: int) -> Dictionary:
	var clave_titulo: String = "MISION_" + String(mision_id).to_upper()
	return {
		"id": id,
		"tipo": &"briefing",
		"titulo": clave_titulo,
		"subtitulo": "CINE_BRIEFING_CAB",
		"requisito": "CINE_REQ_BRIEF",
		"musica": &"hangar",
		"creditos_al_final": false,
		"planos": [
			{
				"duracion": 6.0,
				"entorno": &"puente",
				"escenario": &"holograma_mision",
				"color_sector": color_sector,
				"semilla": semilla,
				"fundido_entrada": 0.35,
				"fundido_salida": 0.15,
				"camara": {
					"pos": [Vector3(-18.0, 12.0, 22.0), Vector3(0.0, 14.0, 26.0), Vector3(18.0, 11.0, 20.0)],
					"mirar": [Vector3(0.0, 2.0, 0.0), Vector3(0.0, 2.5, 0.0)],
					"fov": [56.0, 52.0],
					"temblor": 0.0,
				},
				"actores": [
					{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(-6.0, 2.2, 4.0), Vector3(4.0, 2.6, -4.0)], "alabeo": [-12.0, 8.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
					{"id": &"holo_anillo", "modelo": &"holograma_marco", "puntos": [Vector3(0.0, 1.5, 0.0), Vector3(0.0, 1.5, 0.0)], "rot_vel": Vector3(0.0, 0.55, 0.0)},
				],
				"luces": [
					{"pos": Vector3(0.0, 6.0, 0.0), "color": color_sector, "energia": 5.0, "alcance": 36.0},
				],
				"eventos": [
					{"t": 0.3, "tipo": &"onda", "pos": Vector3(0.0, 1.5, 0.0), "normal": Vector3.UP, "r0": 2.0, "r1": 16.0, "duracion": 0.9, "color": color_sector},
				],
				"subtitulos": [
					{"t0": 0.4, "t1": 6.0, "personaje": &"mendez", "clave": String(id)},
				],
			},
			{
				"duracion": 6.0,
				"entorno": mision_id,
				"escenario": &"holograma_jefe",
				"color_sector": color_sector,
				"semilla": semilla + 10,
				"fundido_entrada": 0.15,
				"fundido_salida": 0.45,
				"camara": {
					"pos": [Vector3(24.0, 10.0, 26.0), Vector3(6.0, 7.0, 20.0), Vector3(-16.0, 8.0, 22.0)],
					"mirar": [Vector3(0.0, 1.0, -4.0), Vector3(0.0, 1.5, -6.0)],
					"fov": [58.0, 50.0],
					"temblor": 0.01,
				},
				"actores": [
					{"id": &"jefe", "modelo": modelo_jefe, "escala": 0.38, "puntos": [Vector3(0.0, 1.5, -6.0), Vector3(0.0, 1.5, -6.0)], "rot_vel": Vector3(0.0, 0.42, 0.0)},
					{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(-12.0, 2.0, 8.0), Vector3(-6.0, 3.5, -14.0)], "alabeo": [-16.0, 6.0], "estela": true, "color_estela": Paleta.CIAN_PULSO},
				],
				"luces": [
					{"pos": Vector3(0.0, 5.0, -4.0), "color": color_sector, "energia": 5.5, "alcance": 45.0},
				],
				"eventos": [
					{"t": 0.5, "tipo": &"sonido", "id": &"jefe_aviso"},
				],
				"subtitulos": [
					{"t0": 0.0, "t1": 5.6, "personaje": &"mendez", "clave": String(id)},
				],
			},
		],
	}
