class_name DatosCinePoscreditos
extends RefCounted
## Escena poscréditos (se ve tras los créditos al completar la campaña). Abre la secuela (una segunda señal responde al
## pulso de apagado) y deja caer la precuela (los Fundadores, el Consejo, VECTOR-0). Con los 30 Núcleos de Datos
## (`completa`) añade dos planos que revelan qué decía el archivo VECTOR-0. Mismo formato de planos que DatosCinematicas.


static func obtener(completa: bool) -> Dictionary:
	var planos: Array = [_hangar(), _consola(), _senal()]
	if completa:
		planos.append(_inventario())
		planos.append(_firma())
	planos.append(_puente(completa))
	planos.append(_cierre(completa))
	return {
		"id": &"poscreditos",
		"tipo": &"historia",
		"titulo": "CINE_POS_TIT",
		"subtitulo": "CINE_POS_SUB",
		"requisito": "CINE_REQ_POS",
		"musica": &"cine_entreactos",
		"creditos_al_final": false,
		"planos": planos,
	}


static func _hangar() -> Dictionary:
	return {
		"duracion": 8.0,
		"entorno": &"hangar",
		"escenario": &"hangar_faro",
		"semilla": 4401,
		"rotulo": "CINE_POS_ROT",
		"fundido_entrada": 1.0,
		"fundido_salida": 0.2,
		"camara": {
			# v1.5 (B-058): el acercamiento termina fuera del casco del Albatros (antes la cámara acababa dentro de su caja).
			"pos": [Vector3(-9.0, 1.8, 8.0), Vector3(-5.0, 1.6, 6.0), Vector3(-3.0, 1.4, 4.6)],
			"mirar": [Vector3(0.0, 0.7, 0.0), Vector3(0.0, 0.6, 0.0)],
			"fov": [54.0, 44.0],
			"temblor": 0.0,
		},
		"actores": [
			{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(0.0, 0.5, 0.0), Vector3(0.0, 0.5, 0.0)]},
		],
		"luces": [
			{"pos": Vector3(0.0, 1.6, 1.2), "color": Paleta.CIAN_PULSO, "energia": 3.6, "alcance": 14.0, "parpadeo_hz": 0.45},
			{"pos": Vector3(-8.0, 7.0, 2.0), "color": Color(0.62, 0.78, 1.0), "energia": 2.2, "alcance": 30.0},
		],
		"eventos": [
			{"t": 2.4, "tipo": &"onda", "pos": Vector3(0.0, 0.5, 0.0), "normal": Vector3.UP, "r0": 0.6, "r1": 7.0, "duracion": 1.3, "color": Paleta.CIAN_PULSO},
			{"t": 2.4, "tipo": &"sonido", "id": &"radio_beep_abaco"},
			{"t": 5.6, "tipo": &"onda", "pos": Vector3(0.0, 0.5, 0.0), "normal": Vector3.UP, "r0": 0.6, "r1": 7.0, "duracion": 1.3, "color": Paleta.CIAN_PULSO},
			{"t": 5.6, "tipo": &"sonido", "id": &"radio_beep_abaco"},
		],
		"subtitulos": [
			{"t0": 0.9, "t1": 4.6, "personaje": &"mateo", "clave": "CINE_POS_01"},
			{"t0": 4.9, "t1": 7.7, "personaje": &"clara", "clave": "CINE_POS_02"},
		],
	}


static func _consola() -> Dictionary:
	return {
		"duracion": 9.0,
		"entorno": &"puente",
		"escenario": &"consola_expediente",
		"semilla": 4402,
		"fundido_entrada": 0.3,
		"fundido_salida": 0.2,
		"camara": {
			"pos": [Vector3(-10.0, 4.6, 19.0), Vector3(-2.0, 3.6, 14.5), Vector3(5.0, 2.8, 10.5)],
			"mirar": [Vector3(0.0, 1.5, 0.0), Vector3(0.0, 1.5, -1.0)],
			"fov": [54.0, 46.0],
			"temblor": 0.01,
		},
		"actores": [
			{"id": &"holo_esfera", "modelo": &"esfera", "escala": 2.0, "puntos": [Vector3(0.0, 1.6, 0.0), Vector3(0.0, 1.6, 0.0)], "rot_vel": Vector3(0.1, 0.6, 0.0)},
			{"id": &"holo_anillo", "modelo": &"holograma_marco", "puntos": [Vector3(0.0, 1.6, 0.0), Vector3(0.0, 1.6, 0.0)], "rot_vel": Vector3(0.0, -0.45, 0.2)},
		],
		"luces": [
			{"pos": Vector3(0.0, 3.0, 2.0), "color": Paleta.CIAN_PULSO, "energia": 3.5, "alcance": 22.0},
			{"pos": Vector3(0.0, 1.6, 4.0), "color": Paleta.ROJO_AMENAZA, "energia": 2.5, "alcance": 14.0, "parpadeo_hz": 1.2},
		],
		"eventos": [
			{"t": 0.5, "tipo": &"sonido", "id": &"radio_beep_abaco"},
			{"t": 0.5, "tipo": &"onda", "pos": Vector3(0.0, 1.6, 0.0), "normal": Vector3.UP, "r0": 1.5, "r1": 11.0, "duracion": 0.9, "color": Paleta.ROJO_AMENAZA},
			{"t": 7.0, "tipo": &"destello", "color": Paleta.ROJO_AMENAZA, "intensidad": 0.18, "duracion": 0.3},
		],
		"subtitulos": [
			{"t0": 0.6, "t1": 3.7, "personaje": &"abaco", "clave": "CINE_POS_03"},
			{"t0": 3.9, "t1": 6.8, "personaje": &"mendez", "clave": "CINE_POS_04"},
			{"t0": 7.0, "t1": 8.9, "personaje": &"abaco", "clave": "CINE_POS_05"},
		],
	}


static func _senal() -> Dictionary:
	return {
		"duracion": 9.0,
		"entorno": &"calma",
		"escenario": &"sistema_calma",
		"semilla": 4403,
		"fundido_entrada": 0.5,
		"fundido_salida": 0.4,
		"camara": {
			"pos": [Vector3(-6.0, 6.0, 26.0), Vector3(2.0, 9.0, 42.0), Vector3(10.0, 13.0, 66.0)],
			"mirar": [Vector3(0.0, 3.0, -70.0), Vector3(0.0, 4.0, -110.0)],
			"fov": [62.0, 70.0],
			"temblor": 0.0,
		},
		"actores": [
			{"id": &"origen_senal", "modelo": &"esfera", "escala": 2.6, "puntos": [Vector3(0.0, 4.0, -132.0), Vector3(0.0, 4.0, -132.0)], "rot_vel": Vector3(0.05, 0.3, 0.0)},
		],
		"luces": [
			{"pos": Vector3(0.0, 4.0, -118.0), "color": Paleta.ROJO_AMENAZA, "energia": 7.0, "alcance": 130.0, "parpadeo_hz": 0.5},
		],
		"eventos": [
			{"t": 0.9, "tipo": &"sonido", "id": &"radio_beep_abaco"},
			{"t": 0.9, "tipo": &"onda", "pos": Vector3(0.0, 4.0, -132.0), "normal": Vector3.BACK, "r0": 4.0, "r1": 120.0, "duracion": 2.2, "color": Paleta.ROJO_AMENAZA},
			{"t": 4.6, "tipo": &"sonido", "id": &"radio_beep_abaco"},
			{"t": 4.6, "tipo": &"onda", "pos": Vector3(0.0, 4.0, -132.0), "normal": Vector3.BACK, "r0": 4.0, "r1": 120.0, "duracion": 2.2, "color": Paleta.ROJO_AMENAZA},
		],
		"subtitulos": [
			{"t0": 1.0, "t1": 4.3, "personaje": &"narrador", "clave": "CINE_POS_06"},
			{"t0": 4.8, "t1": 8.6, "personaje": &"narrador", "clave": "CINE_POS_07"},
		],
	}


## Versión ampliada: el inventario de VECTOR-0 (siete cunas, un solo límite extraído).
static func _inventario() -> Dictionary:
	var actores: Array = [
		{"id": &"cuna_0", "modelo": &"esfera", "escala": 1.5, "puntos": [Vector3(-10.5, 1.6, 0.0), Vector3(-10.5, 1.6, 0.0)], "rot_vel": Vector3(0.1, 0.5, 0.0)},
	]
	for i: int in range(1, 7):
		var x: float = -10.5 + 3.5 * float(i)
		var z: float = -1.6 * absf(float(i) - 3.0)
		actores.append({"id": StringName("cuna_%d" % i), "modelo": &"esfera", "escala": 0.9,
			"puntos": [Vector3(x, 1.6, z), Vector3(x, 1.6, z)], "rot_vel": Vector3(0.04, 0.2, 0.0)})
	return {
		"duracion": 10.0,
		"entorno": &"puente",
		"escenario": &"consola_expediente",
		"semilla": 4404,
		"fundido_entrada": 0.3,
		"fundido_salida": 0.2,
		"camara": {
			"pos": [Vector3(-16.0, 3.4, 15.0), Vector3(-4.0, 3.8, 18.0), Vector3(9.0, 3.2, 15.5)],
			"mirar": [Vector3(-4.0, 1.5, 0.0), Vector3(0.0, 1.5, -1.0)],
			"fov": [58.0, 52.0],
			"temblor": 0.01,
		},
		"actores": actores,
		"luces": [
			{"pos": Vector3(-10.5, 3.0, 3.0), "color": Paleta.CIAN_PULSO, "energia": 5.0, "alcance": 16.0},
			{"pos": Vector3(3.0, 3.5, 3.0), "color": Paleta.AMBAR_CONTENEDOR, "energia": 2.4, "alcance": 24.0},
		],
		"eventos": [
			{"t": 0.7, "tipo": &"sonido", "id": &"ui_error"},
			{"t": 5.0, "tipo": &"onda", "pos": Vector3(-10.5, 1.6, 0.0), "normal": Vector3.UP, "r0": 1.0, "r1": 9.0, "duracion": 0.9, "color": Paleta.CIAN_PULSO},
			{"t": 5.0, "tipo": &"destello", "color": Paleta.AMBAR_CONTENEDOR, "intensidad": 0.16, "duracion": 0.3},
		],
		"subtitulos": [
			{"t0": 0.6, "t1": 4.6, "personaje": &"mendez", "clave": "CINE_POS_E1"},
			{"t0": 5.0, "t1": 9.5, "personaje": &"mendez", "clave": "CINE_POS_E2"},
		],
	}


## Versión ampliada: la firma al pie de la orden de extracción.
static func _firma() -> Dictionary:
	return {
		"duracion": 9.0,
		"entorno": &"puente",
		"escenario": &"puente_holograma",
		"semilla": 4405,
		"fundido_entrada": 0.2,
		"fundido_salida": 0.2,
		"camara": {
			"pos": [Vector3(12.0, 3.0, 16.0), Vector3(5.0, 2.6, 12.5), Vector3(-1.5, 2.2, 9.0)],
			"mirar": [Vector3(0.0, 1.4, 0.0), Vector3(0.0, 1.5, 0.0)],
			"fov": [52.0, 42.0],
			"temblor": 0.0,
		},
		"actores": [
			{"id": &"holo_anillo", "modelo": &"holograma_marco", "puntos": [Vector3(0.0, 1.5, 0.0), Vector3(0.0, 1.5, 0.0)], "rot_vel": Vector3(0.0, 0.3, 0.0)},
		],
		"luces": [
			{"pos": Vector3(0.0, 3.5, 2.0), "color": Paleta.CIAN_PULSO, "energia": 3.8, "alcance": 22.0},
		],
		"eventos": [
			{"t": 4.3, "tipo": &"onda", "pos": Vector3(0.0, 1.5, 0.0), "normal": Vector3.UP, "r0": 1.5, "r1": 12.0, "duracion": 0.8, "color": Paleta.CIAN_PULSO},
		],
		"subtitulos": [
			{"t0": 0.6, "t1": 4.4, "personaje": &"mendez", "clave": "CINE_POS_E3"},
			{"t0": 4.9, "t1": 8.6, "personaje": &"mateo", "clave": "CINE_POS_E4"},
		],
	}


static func _puente(completa: bool) -> Dictionary:
	return {
		"duracion": 8.0,
		"entorno": &"puente",
		"escenario": &"puente_holograma",
		"semilla": 4406,
		"fundido_entrada": 0.3,
		"fundido_salida": 0.3,
		"camara": {
			"pos": [Vector3(-12.0, 4.4, 20.0), Vector3(-3.0, 3.4, 16.0), Vector3(4.0, 3.0, 12.5)],
			"mirar": [Vector3(0.0, 1.6, 0.0), Vector3(0.0, 1.6, -2.0)],
			"fov": [54.0, 46.0],
			"temblor": 0.0,
		},
		"actores": [
			{"id": &"albatros", "modelo": &"nave", "puntos": [Vector3(-5.0, 2.2, 2.0), Vector3(-4.0, 2.4, 1.0)], "alabeo": [-8.0, -4.0]},
			{"id": &"alondra", "modelo": &"nave", "pintura": &"ambar", "puntos": [Vector3(5.0, 2.0, 2.0), Vector3(4.2, 2.2, 1.0)], "alabeo": [8.0, 4.0]},
			{"id": &"holo_anillo", "modelo": &"holograma_marco", "puntos": [Vector3(0.0, 1.5, -2.0), Vector3(0.0, 1.5, -2.0)], "rot_vel": Vector3(0.0, 0.4, 0.0)},
		],
		"luces": [
			{"pos": Vector3(0.0, 3.5, 2.0), "color": Paleta.CIAN_PULSO, "energia": 4.0, "alcance": 24.0},
		],
		"eventos": [],
		"subtitulos": [
			{"t0": 0.7, "t1": 3.5, "personaje": &"mateo", "clave": "CINE_POS_09" if completa else "CINE_POS_08"},
			{"t0": 3.9, "t1": 7.6, "personaje": &"mendez", "clave": "CINE_POS_10"},
		],
	}


static func _cierre(completa: bool) -> Dictionary:
	return {
		"duracion": 5.0,
		"entorno": &"calma",
		"escenario": &"sistema_calma",
		"semilla": 4407,
		"fundido_entrada": 0.6,
		"fundido_salida": 1.4,
		"camara": {
			"pos": [Vector3(0.0, 10.0, 30.0), Vector3(6.0, 15.0, 58.0), Vector3(12.0, 22.0, 96.0)],
			"mirar": [Vector3(0.0, 4.0, -60.0), Vector3(0.0, 5.0, -90.0)],
			"fov": [66.0, 74.0],
			"temblor": 0.0,
		},
		"actores": [],
		"luces": [
			{"pos": Vector3(0.0, 4.0, -118.0), "color": Paleta.ROJO_AMENAZA, "energia": 5.0, "alcance": 120.0, "parpadeo_hz": 0.5},
		],
		"eventos": [
			{"t": 0.8, "tipo": &"sonido", "id": &"radio_beep_abaco"},
		],
		"subtitulos": [
			{"t0": 0.9, "t1": 4.6, "personaje": &"narrador", "clave": "CINE_POS_FIN_E" if completa else "CINE_POS_FIN"},
		],
	}
