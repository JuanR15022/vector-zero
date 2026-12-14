class_name DatosMisionM3
extends RefCounted
## Misión 3 · Anillo de Cristal (GDD §7, §12.2): estación orbital de comunicaciones Aether-1.
## Introduce: Minador Panal (&"minador"), Cañonera Rayo (&"canonera") y Fragata Yunque (&"fragata").

const ENTORNO: Dictionary = {
	# GDD §12.2: negro espacial + planeta (#1D6FD8), luz blanca dura (#F4F8FF), niebla azulada.
	"cielo_arriba": Color(0.015, 0.024, 0.050),
	"cielo_horizonte": Color(0.03, 0.06, 0.13),
	"suelo": Color(0.06, 0.20, 0.48),
	"luz_color": Color(0.957, 0.973, 1.0),
	"luz_energia": 1.6,
	"luz_rotacion": Vector3(-35.0, 110.0, 0.0),
	"niebla_color": Color(0.28, 0.44, 0.68),
	"niebla_densidad": 0.0004,
	"glow_intensidad": 1.1,
	# Fase 4A: estación orbital sobre el planeta azul (enorme, abajo).
	"mundo": &"estacion",
	"semilla_mundo": 303,
	"ambiente_energia": 0.45,
	"bloom": 0.25,
	"niebla_volumetrica": 0.003,
	"relleno_color": Color(0.45, 0.62, 0.95),
	"relleno_energia": 0.3,
	"roca_color": Color(0.34, 0.37, 0.42),
	"contraste": 1.1,
	"cielo": {"estrellas": 1.3, "nebulosa_a": Color(0.10, 0.20, 0.45), "nebulosa_b": Color(0.30, 0.10, 0.40), "nebulosa": 0.25,
		"cuerpo_dir": Vector3(0.25, -0.8, -0.55), "cuerpo_grados": 58.0, "cuerpo_color": Color(0.11, 0.44, 0.85),
		"cuerpo_color_b": Color(0.85, 0.92, 1.0), "cuerpo_atmosfera": Color(0.45, 0.75, 1.0), "giro": 0.002, "sol_grados": 1.4,
		"sol_fuerza": 1.3},
}

## Tramo 1 · Aproximación por el campo de restos y paneles solares en rotación.
const APROXIMACION: Dictionary = {
	"tipo": &"rail",
	"nombre": "M3_TRAMO_APROXIMACION",
	# Fase 7: alargado hacia los 2,5 min del GDD (antes terminaba en -3500 m, ~72 s).
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -480), Vector3(110, 30, -1000), Vector3(-70, 50, -1550),
		Vector3(-120, -20, -2100), Vector3(60, -15, -2650), Vector3(120, 25, -3200), Vector3(40, 50, -3750),
		Vector3(-90, 10, -4300), Vector3(-30, -20, -4850), Vector3(0, 0, -5350), Vector3(0, 0, -5700)],
	"velocidad": 50.0,
	# v1.4 · CORREDOR: biomas por distancia (ver datos/corredor.gd).
	"biomas": [{"desde": 0.0, "bioma": &"estacion_exterior"}, {"desde": 1950.0, "bioma": &"estacion_hangares"},
		{"desde": 4000.0, "bioma": &"estacion_nucleo"}],
	# Fase 7: punto(s) de control intermedio(s) (m del tronco): reaparecer no vuelve al inicio del raíl.
	"checkpoints": [2850.0],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 70,
	"asteroides_dentro": 28,
	"radio_fuera": Vector2(8.0, 30.0),
	"radio_dentro": Vector2(2.5, 5.0),
	"distancia_fuera": Vector2(45.0, 160.0),
	"inicio_obstaculos": 260.0,
	"adelanto": 300.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 150.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"d": 520.0, "grupos": [{"tipo": &"enjambre", "cantidad": 7}]},
		{"d": 900.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}, {"tipo": &"minador", "cantidad": 1}]},
		{"d": 1280.0, "grupos": [{"tipo": &"interceptor", "cantidad": 3}]},
		{"d": 1660.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 2040.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 2400.0, "grupos": [{"tipo": &"minador", "cantidad": 2}, {"tipo": &"kamikaze", "cantidad": 3}]},
		{"d": 2760.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"interceptor", "cantidad": 2}]},
		{"d": 3060.0, "grupos": [{"tipo": &"enjambre", "cantidad": 6}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 3400.0, "grupos": [{"tipo": &"interceptor", "cantidad": 3}]},
		{"d": 3800.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}, {"tipo": &"enjambre", "cantidad": 5}]},
		{"d": 4200.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 4600.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"kamikaze", "cantidad": 3}]},
		{"d": 5000.0, "grupos": [{"tipo": &"caza", "cantidad": 4}, {"tipo": &"minador", "cantidad": 1}]},
		{"d": 5400.0, "grupos": [{"tipo": &"enjambre", "cantidad": 6}]},
	],
}

## Tramo 2 · Bifurcación: Anillo Exterior (fragata) vs Galería de Hangares (túnel interior con Núcleo #1).
const BIFURCACION: Dictionary = {
	"tipo": &"rail",
	"nombre": "M3_TRAMO_BIFURCACION",
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -320)],
	"velocidad": 50.0,
	"biomas": [{"desde": 0.0, "bioma": &"estacion_exterior"}, {"desde": 900.0, "bioma": &"estacion_nucleo"},
		{"desde": 2800.0, "bioma": &"estacion_hangares"}],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 40,
	"asteroides_dentro": 12,
	"radio_fuera": Vector2(8.0, 26.0),
	"radio_dentro": Vector2(2.5, 4.5),
	"distancia_fuera": Vector2(45.0, 145.0),
	"inicio_obstaculos": 120.0,
	"adelanto": 280.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 60.0, "grupos": [{"tipo": &"caza", "cantidad": 3}]},
		{"tras_union": 90.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"interceptor", "cantidad": 2}]},
	],
	"bifurcacion": {
		"ramas": [
			{"id": &"anillo_exterior", "lado": -1, "nombre": "M3_RUTA_EXTERIOR",
				"puntos": [Vector3(-60, 45, -700), Vector3(-145, 105, -1120), Vector3(-120, 85, -1550), Vector3(-50, 35, -1930)],
				"paredes": false,
				"oleadas": [
					{"d": 120.0, "grupos": [{"tipo": &"interceptor", "cantidad": 3}]},
					{"d": 460.0, "grupos": [{"tipo": &"fragata", "cantidad": 1}]},
					{"d": 840.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
					{"d": 1200.0, "grupos": [{"tipo": &"minador", "cantidad": 2}]},
				],
				"coleccionables": []},
			{"id": &"hangares", "lado": 1, "nombre": "M3_RUTA_HANGARES",
				"puntos": [Vector3(60, -45, -700), Vector3(145, -105, -1120), Vector3(120, -85, -1550), Vector3(50, -35, -1930)],
				"paredes": true,
				"oleadas": [
					{"d": 280.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}]},
					{"d": 720.0, "grupos": [{"tipo": &"enjambre", "cantidad": 7}]},
					{"d": 1100.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}]},
				],
				"coleccionables": [{"indice": 1, "d": 650.0, "x": 0.0, "y": 2.0}]},
		],
		"despues": [Vector3(0, 0, -2320), Vector3(0, 0, -2650)],
	},
}

## Tramo 3 · Zona Abierta Grande: Sector Orbital Anillo-B (1400 × 500 × 1400 m).
const ANILLO_B: Dictionary = {
	"tipo": &"arena",
	"nombre": "M3_TRAMO_ANILLO_B",
	"zona_abierta": true,
	"distancia_entrada": 520.0,
	"forma": &"caja",
	"tamano": Vector3(1400.0, 500.0, 1400.0),
	"aviso_limite": 0.85,
	"limite_duro": 1.3,
	"asteroides": 40,
	"radio_asteroide": Vector2(6.0, 24.0),
	"hueco_centro": 70.0,
	"rocas_fuera": 0.95,
	"gigantes": [Vector4(0, 0, -340, 115), Vector4(-380, -30, 60, 110), Vector4(380, 30, 80, 110)],
	"fin": &"salida",
	"salida": {"en": Vector3(280, 0, -520), "dir": Vector3(0, 0, -1), "radio": 32.0},
	"blancos": [
		{"id": &"anclaje_1", "tipo": &"baliza", "en": Vector3(0, 60, -160), "vida": 175.0, "tamano": 8.5},
		{"id": &"anclaje_2", "tipo": &"baliza", "en": Vector3(-210, 20, -60), "vida": 175.0, "tamano": 8.5},
		{"id": &"anclaje_3", "tipo": &"baliza", "en": Vector3(210, 40, -40), "vida": 175.0, "tamano": 8.5},
		{"id": &"anclaje_4", "tipo": &"baliza", "en": Vector3(0, -90, 140), "vida": 175.0, "tamano": 8.5},
		{"id": &"saboteador_1", "tipo": &"extractor", "en": Vector3(-150, 50, 280), "vida": 110.0, "tamano": 7.5},
		{"id": &"saboteador_2", "tipo": &"extractor", "en": Vector3(160, 40, 260), "vida": 110.0, "tamano": 7.5},
		{"id": &"saboteador_3", "tipo": &"extractor", "en": Vector3(0, 110, 160), "vida": 110.0, "tamano": 7.5},
		# Fase 7: generadores de escudo en los extremos del sector (objetivo principal 2), con torretas de guardia.
		{"id": &"generador_1", "tipo": &"baliza", "en": Vector3(-450, 80, 330), "vida": 175.0, "tamano": 8.5},
		{"id": &"generador_2", "tipo": &"baliza", "en": Vector3(500, 60, -60), "vida": 175.0, "tamano": 8.5},
		{"id": &"generador_3", "tipo": &"baliza", "en": Vector3(-200, 120, -480), "vida": 175.0, "tamano": 8.5},
	],
	"objetivos": [
		{"id": &"anclajes", "texto": "M3_OBJ_ANCLAJES", "blancos": [&"anclaje_1", &"anclaje_2", &"anclaje_3", &"anclaje_4"], "opcional": false},
		{"id": &"generadores", "texto": "M3_OBJ_GENERADORES", "blancos": [&"generador_1", &"generador_2", &"generador_3"], "opcional": false},
		{"id": &"estabilizadores", "texto": "M3_OBJ_ESTABILIZADORES", "blancos": [&"saboteador_1", &"saboteador_2", &"saboteador_3"],
			"opcional": true, "limite": 140.0},
		# v1.2 · Opcional de cacería: un mensajero (medio) sale huyendo; si lo derribas antes de que escape, bono y créditos.
		{"id": &"caceria", "texto": "OBJ_CACERIA_MEDIO", "blancos": [&"presa"], "opcional": true,
			"presa": {"nivel": &"medio", "aparece": 70.0}},
	],
	"oleadas": [
		{"cuando": &"inicio", "retraso": 3.0, "grupos": [{"tipo": &"caza", "cantidad": 4, "en": Vector3(0, 0, 0), "dispersion": 140.0}, {"tipo": &"canonera", "cantidad": 1, "en": Vector3(0, 30, -100), "dispersion": 90.0}]},
		{"cuando": &"tiempo", "t": 45.0, "grupos": [{"tipo": &"minador", "cantidad": 2}, {"tipo": &"enjambre", "cantidad": 6}]},
		{"cuando": &"evento", "evento": &"anclaje_1", "retraso": 1.0, "grupos": [{"tipo": &"fragata", "cantidad": 1}]},
		{"cuando": &"evento", "evento": &"anclaje_3", "retraso": 1.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"interceptor", "cantidad": 2}]},
		{"cuando": &"tiempo", "t": 120.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"kamikaze", "cantidad": 3}]},
		# Fase 7: guardias fijas de los generadores y contraataques al caer cada uno.
		{"cuando": &"inicio", "retraso": 2.0, "grupos": [{"tipo": &"torreta", "cantidad": 2, "en": Vector3(-450, 80, 330), "dispersion": 35.0},
			{"tipo": &"torreta", "cantidad": 2, "en": Vector3(500, 60, -60), "dispersion": 35.0},
			{"tipo": &"torreta", "cantidad": 2, "en": Vector3(-200, 120, -480), "dispersion": 35.0}]},
		# v1.2 · Presenta al Francotirador Aguja y repasa Hidra y Ariete.
		{"cuando": &"evento", "evento": &"generador_1", "retraso": 1.5, "grupos": [{"tipo": &"francotirador", "cantidad": 1}, {"tipo": &"caza", "cantidad": 2}]},
		{"cuando": &"tiempo", "t": 190.0, "grupos": [{"tipo": &"ariete", "cantidad": 1}, {"tipo": &"enjambre", "cantidad": 5}]},
		{"cuando": &"evento", "evento": &"generador_2", "retraso": 1.5, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"kamikaze", "cantidad": 3}]},
		{"cuando": &"evento", "evento": &"generador_3", "retraso": 1.5, "grupos": [{"tipo": &"minador", "cantidad": 2}, {"tipo": &"caza", "cantidad": 3}]},
		{"cuando": &"tiempo", "t": 260.0, "grupos": [{"tipo": &"divisor", "cantidad": 1}, {"tipo": &"caza", "cantidad": 2}]},
	],
	"patrullas": [
		{"cuando": &"inicio", "retraso": 4.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"caza", "cantidad": 2}]},
		{"cuando": &"despejada", "retraso": 25.0, "grupos": [{"tipo": &"minador", "cantidad": 1}, {"tipo": &"enjambre", "cantidad": 5}]},
		{"cuando": &"despejada", "retraso": 25.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
	],
	"secretos": [
		# (1) Ducto de refrigeración en Módulo 2 con compuerta y Núcleo #3.
		{"id": &"ducto_refrigeracion", "tipo": &"tunel", "en": Vector3(-480, -30, -240), "dir": Vector3(0, 0, -1),
			"ancho": 48.0, "alto": 40.0, "largo": 150.0, "compuerta": 130.0, "recompensa": {"recogible": &"sobrecarga"}},
		# (2) Bahía de carga exterior con cierres sincronizados (EMP + 300 cr).
		{"id": &"bahia_carga", "tipo": &"contenedor", "en": Vector3(480, -40, -220), "golpes": 3, "tamano": 7.0,
			"recompensa": {"recogible": &"emp", "creditos": 300}},
		# (3) Antena oculta bajo la matriz solar sur con Núcleo #4 y archivo sobre Ábaco.
		{"id": &"antena_solar_sur", "tipo": &"cueva", "en": Vector3(-220, -110, 380), "dir": Vector3(1, 0, 0),
			"ancho": 52.0, "alto": 42.0, "largo": 100.0, "recompensa": {"creditos": 200}},
	],
	"coleccionables": [
		{"indice": 2, "en": Vector3(0, 165, -340)},
		{"indice": 3, "en": Vector3(-480, -30, -240)},
		{"indice": 4, "en": Vector3(-220, -110, 380)},
		{"indice": 5, "en": Vector3(240, 30, -440)},
	],
	# Escolta Vanguardia-11 junto al muelle 3 bajo fuego de 1 Cañonera Rayo y 3 cazas.
	"rescate": {"id": &"vanguardia_11", "en": Vector3(340, -60, 340), "vida_jaula": 100.0,
		"guardias": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}], "dispersion": 45.0},
	"ruta_bot": {
		"normal": [
			{"p": Vector3(0, 0, 300)},
			{"disparar": &"generador_1"},
			{"disparar": &"anclaje_4"},
			{"disparar": &"anclaje_3"},
			{"disparar": &"generador_2"},
			{"disparar": &"anclaje_1"},
			{"disparar": &"anclaje_2"},
			{"disparar": &"generador_3"},
			{"p": Vector3(120, 40, -450)},
			{"p": Vector3(280, 0, -520)},
		],
		"explorar": [
			{"p": Vector3(60, 40, 360)},
			{"disparar": &"saboteador_2"},
			{"disparar": &"saboteador_1"},
			{"disparar": &"saboteador_3"},
			{"disparar": &"anclaje_4"},
			{"p": Vector3(-340, -110, 380)},
			{"coleccionable": 4},
			{"p": Vector3(-100, -110, 380)},
			{"disparar": &"vanguardia_11"},
			{"disparar": &"anclaje_3"},
			{"disparar": &"bahia_carga"},
			{"disparar": &"anclaje_1"},
			{"coleccionable": 2},
			{"disparar": &"anclaje_2"},
			{"p": Vector3(-480, -30, -90)},
			{"disparar": &"ducto_refrigeracion"},
			{"coleccionable": 3},
			{"p": Vector3(-480, -30, -400)},
			{"p": Vector3(-220, 40, -490)},
			{"p": Vector3(140, 40, -480)},
			{"coleccionable": 5},
			{"p": Vector3(280, 0, -520)},
		],
	},
}

## Tramo 4 · Ascenso por el foso del reactor central hacia la corona norte.
const FOSO_REACTOR: Dictionary = {
	"tipo": &"rail",
	# Fase 4A: conducto cerrado de principio a fin. v1.4 · TRAMOS: por ser cerrado se vuela guiado (TramoRail.es_corredor).
	"estilo": &"cerrado",
	"nombre": "M3_TRAMO_FOSO",
	# Fase 7: alargado hacia el minuto del GDD (antes 1400 m, ~27 s).
	"puntos": [Vector3(0, 0, 0), Vector3(0, 30, -350), Vector3(-40, 75, -720), Vector3(30, 45, -1080), Vector3(-20, 80, -1450),
		Vector3(25, 40, -1850), Vector3(0, 10, -2200), Vector3(0, 0, -2450)],
	"velocidad": 52.0,
	"biomas": [{"desde": 0.0, "bioma": &"estacion_nucleo"}, {"desde": 900.0, "bioma": &"estacion_hangares"},
		{"desde": 1800.0, "bioma": &"estacion_exterior"}],
	# Fase 7: punto(s) de control intermedio(s) (m del tronco): reaparecer no vuelve al inicio del raíl.
	"checkpoints": [1250.0],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 0,
	"asteroides_dentro": 24,
	"radio_fuera": Vector2(5.0, 18.0),
	"radio_dentro": Vector2(2.0, 4.0),
	"distancia_fuera": Vector2(36.0, 115.0),
	"inicio_obstaculos": 220.0,
	"adelanto": 290.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 150.0, "grupos": [{"tipo": &"enjambre", "cantidad": 6}, {"tipo": &"torreta", "cantidad": 2}]},
		{"d": 540.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 920.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}]},
		{"d": 1250.0, "grupos": [{"tipo": &"torreta", "cantidad": 2}, {"tipo": &"caza", "cantidad": 2}]},
		{"d": 1650.0, "grupos": [{"tipo": &"enjambre", "cantidad": 6}]},
		{"d": 2000.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"kamikaze", "cantidad": 2}]},
	],
}

## Tramo 5 · Jefe 3: Bastión Orbital «Corona-IX».
const JEFE: Dictionary = {
	"tipo": &"arena",
	"nombre": "M3_TRAMO_JEFE",
	"distancia_entrada": 330.0,
	"forma": &"esfera",
	"radio": 460.0,
	"aviso_limite": 0.85,
	"limite_duro": 1.35,
	"asteroides": 20,
	"radio_asteroide": Vector2(8.0, 26.0),
	"hueco_centro": 250.0,
	"rocas_fuera": 1.2,
	"fin": &"jefe",
	"jefe": &"j3",
	"oleadas": [],
}

const DEFINICION: Dictionary = {
	"id": &"m3",
	"nombre": "MISION_M3",
	"entorno": ENTORNO,
	"tiempo_max_bot": 1650.0,
	"tramos": [APROXIMACION, BIFURCACION, ANILLO_B, FOSO_REACTOR, JEFE],
	# v1.4 (DatosVidas): puntos de control solo en momentos clave: la zona abierta (mitad de misión) y antes del jefe.
	"puntos_control": [2, 4],
}
