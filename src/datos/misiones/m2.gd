class_name DatosMisionM2
extends RefCounted
## Misión 2 · Garganta de Ocre (GDD §7, §12.2): cañones profundos del planeta árido Kaelor.
## Introduce: Enjambre Chispa (&"enjambre"), Interceptor Lanza (&"interceptor") y Portador Égida (&"portador").

const ENTORNO: Dictionary = {
	# GDD §12.2: cielo crepuscular violeta (#4A2545) -> cobre (#D96B38), luz alta (#FFD29D), polvo ocre.
	"cielo_arriba": Color(0.290, 0.145, 0.271),
	"cielo_horizonte": Color(0.851, 0.420, 0.220),
	"suelo": Color(0.18, 0.09, 0.06),
	"luz_color": Color(1.0, 0.824, 0.616),
	"luz_energia": 1.5,
	"luz_rotacion": Vector3(-52.0, 135.0, 0.0),
	"niebla_color": Color(0.62, 0.36, 0.22),
	"niebla_densidad": 0.0008,
	"glow_intensidad": 0.95,
	# Fase 4A: cañones, luna pálida en el crepúsculo, polvo ocre bajo en el cañón.
	"mundo": &"canon",
	"semilla_mundo": 202,
	"ambiente_energia": 0.9,
	"bloom": 0.22,
	"niebla_volumetrica": 0.007,
	"niebla_altura": -20.0,
	"niebla_altura_densidad": 0.004,
	"perspectiva_aerea": 0.35,
	"relleno_color": Color(0.45, 0.30, 0.55),
	"relleno_energia": 0.3,
	"roca_color": Color(0.36, 0.17, 0.11),
	"cielo": {"estrellas": 0.35, "nebulosa_a": Color(0.45, 0.20, 0.35), "nebulosa_b": Color(0.20, 0.12, 0.30), "nebulosa": 0.12,
		"cuerpo_dir": Vector3(0.55, 0.42, -1.0), "cuerpo_grados": 8.0, "cuerpo_color": Color(0.92, 0.84, 0.78),
		"cuerpo_color_b": Color(0.62, 0.52, 0.50), "cuerpo_atmosfera": Color(1.0, 0.7, 0.55), "giro": 0.003, "sol_grados": 2.4},
}

## Tramo 1 · Vuelo rasante por el cañón principal entre puentes y torretas (GDD 2,5 min; en gris ~68 s).
const CANON_PRINCIPAL: Dictionary = {
	"tipo": &"rail",
	"nombre": "M2_TRAMO_CANON",
	# Fase 7: alargado hacia los 2,5 min del GDD (antes terminaba en -3400 m, ~70 s).
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -480), Vector3(-110, 20, -980), Vector3(85, -15, -1480),
		Vector3(120, 35, -1980), Vector3(-70, 10, -2520), Vector3(40, -10, -3050), Vector3(120, 20, -3600),
		Vector3(60, -20, -4150), Vector3(-90, 10, -4700), Vector3(0, 0, -5250), Vector3(0, 0, -5600)],
	"velocidad": 50.0,
	# v1.4 · CORREDOR: biomas por distancia (ver datos/corredor.gd).
	"biomas": [{"desde": 0.0, "bioma": &"canon_abierto"}, {"desde": 1900.0, "bioma": &"canon_garganta"},
		{"desde": 3800.0, "bioma": &"canon_ruinas"}],
	# Fase 7: punto(s) de control intermedio(s) (m del tronco): reaparecer no vuelve al inicio del raíl.
	"checkpoints": [2800.0],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 0,
	"asteroides_dentro": 28,
	"radio_fuera": Vector2(8.0, 32.0),
	"radio_dentro": Vector2(2.5, 5.0),
	"distancia_fuera": Vector2(45.0, 160.0),
	"inicio_obstaculos": 260.0,
	"adelanto": 300.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 150.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"d": 500.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}]},
		{"d": 880.0, "grupos": [{"tipo": &"enjambre", "cantidad": 6}]},
		{"d": 1240.0, "grupos": [{"tipo": &"caza", "cantidad": 3}, {"tipo": &"torreta", "cantidad": 2}]},
		{"d": 1600.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}]},
		{"d": 1950.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}, {"tipo": &"enjambre", "cantidad": 5}]},
		{"d": 2300.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 2650.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"torreta", "cantidad": 2}]},
		{"d": 2950.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"d": 3300.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"caza", "cantidad": 2}]},
		{"d": 3700.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}, {"tipo": &"enjambre", "cantidad": 5}]},
		{"d": 4100.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 4500.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}]},
		{"d": 4900.0, "grupos": [{"tipo": &"caza", "cantidad": 4}, {"tipo": &"torreta", "cantidad": 2}]},
		{"d": 5300.0, "grupos": [{"tipo": &"enjambre", "cantidad": 6}]},
	],
}

## Tramo 2 · Bifurcación: Cresta Alta (portal izquierdo, interceptores) vs Lecho Seco (portal derecho, paredes y Núcleo #1).
const BIFURCACION: Dictionary = {
	"tipo": &"rail",
	"nombre": "M2_TRAMO_BIFURCACION",
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -320)],
	"velocidad": 50.0,
	"biomas": [{"desde": 0.0, "bioma": &"canon_abierto"}, {"desde": 800.0, "bioma": &"canon_ruinas"},
		{"desde": 2700.0, "bioma": &"canon_garganta"}],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 0,
	"asteroides_dentro": 12,
	"radio_fuera": Vector2(8.0, 28.0),
	"radio_dentro": Vector2(2.5, 4.5),
	"distancia_fuera": Vector2(45.0, 145.0),
	"inicio_obstaculos": 120.0,
	"adelanto": 280.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 60.0, "grupos": [{"tipo": &"caza", "cantidad": 3}]},
		{"tras_union": 90.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"caza", "cantidad": 2}]},
		{"tras_union": 450.0, "grupos": [{"tipo": &"enjambre", "cantidad": 6}]},
		{"tras_union": 800.0, "grupos": [{"tipo": &"torreta", "cantidad": 2}, {"tipo": &"caza", "cantidad": 3}]},
	],
	"bifurcacion": {
		"ramas": [
			{"id": &"cresta_alta", "lado": -1, "nombre": "M2_RUTA_CRESTA",
				"puntos": [Vector3(-55, 45, -680), Vector3(-135, 105, -1090), Vector3(-115, 90, -1500), Vector3(-45, 35, -1860)],
				"paredes": false,
				"oleadas": [
					{"d": 120.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"caza", "cantidad": 2}]},
					{"d": 440.0, "grupos": [{"tipo": &"enjambre", "cantidad": 7}]},
					{"d": 780.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
					{"d": 1120.0, "grupos": [{"tipo": &"interceptor", "cantidad": 3}]},
				],
				"coleccionables": []},
			{"id": &"lecho_seco", "lado": 1, "nombre": "M2_RUTA_LECHO",
				"puntos": [Vector3(55, -40, -680), Vector3(135, -95, -1090), Vector3(115, -80, -1500), Vector3(45, -35, -1860)],
				"paredes": true,
				"oleadas": [
					{"d": 280.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}]},
					{"d": 680.0, "grupos": [{"tipo": &"enjambre", "cantidad": 6}]},
					{"d": 1020.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}]},
				],
				"coleccionables": [{"indice": 1, "d": 620.0, "x": 0.0, "y": -3.0}]},
		],
		# Fase 7: tramo común tras la reunión más largo (hacia los 1,5 min del GDD).
		"despues": [Vector3(0, 0, -2220), Vector3(40, 15, -2650), Vector3(-20, 5, -3050), Vector3(0, 0, -3400), Vector3(0, 0, -3650)],
	},
}

## Tramo 3 · Zona Abierta Grande: Cuenca de los Monolitos (1300 × 400 × 1100 m).
const CUENCA: Dictionary = {
	"tipo": &"arena",
	"nombre": "M2_TRAMO_CUENCA",
	"zona_abierta": true,
	"distancia_entrada": 410.0,
	"forma": &"caja",
	"tamano": Vector3(1300.0, 400.0, 1100.0),
	"aviso_limite": 0.85,
	"limite_duro": 1.3,
	"asteroides": 12,
	"radio_asteroide": Vector2(6.0, 24.0),
	"hueco_centro": 65.0,
	"rocas_fuera": 0.95,
	"gigantes": [Vector4(0, 15, -240, 95), Vector4(-370, -20, 40, 100), Vector4(370, 10, 60, 95), Vector4(-220, -50, 290, 80)],
	"fin": &"salida",
	"salida": {"en": Vector3(260, 0, -410), "dir": Vector3(0, 0, -1), "radio": 30.0},
	"blancos": [
		{"id": &"radar_1", "tipo": &"baliza", "en": Vector3(0, 50, -90), "vida": 165.0, "tamano": 8.5},
		{"id": &"radar_2", "tipo": &"baliza", "en": Vector3(-200, 10, -120), "vida": 165.0, "tamano": 8.5},
		{"id": &"radar_3", "tipo": &"baliza", "en": Vector3(210, 25, -40), "vida": 165.0, "tamano": 8.5},
		{"id": &"antena_1", "tipo": &"extractor", "en": Vector3(0, 138, -110), "vida": 100.0, "tamano": 7.0},
		{"id": &"antena_2", "tipo": &"extractor", "en": Vector3(-210, 110, 110), "vida": 100.0, "tamano": 7.0},
		{"id": &"antena_3", "tipo": &"extractor", "en": Vector3(220, 115, 130), "vida": 100.0, "tamano": 7.0},
		# Fase 7: baterías antiaéreas en los bordes de la cuenca (objetivo principal 2), con torretas de guardia.
		{"id": &"bateria_1", "tipo": &"baliza", "en": Vector3(420, -30, 300), "vida": 165.0, "tamano": 8.5},
		{"id": &"bateria_2", "tipo": &"baliza", "en": Vector3(-470, 60, -60), "vida": 165.0, "tamano": 8.5},
		{"id": &"bateria_3", "tipo": &"baliza", "en": Vector3(120, -60, -400), "vida": 165.0, "tamano": 8.5},
	],
	"objetivos": [
		{"id": &"radares", "texto": "M2_OBJ_RADARES", "blancos": [&"radar_1", &"radar_2", &"radar_3"], "opcional": false},
		{"id": &"baterias", "texto": "M2_OBJ_BATERIAS", "blancos": [&"bateria_1", &"bateria_2", &"bateria_3"], "opcional": false},
		{"id": &"antenas", "texto": "M2_OBJ_ANTENAS", "blancos": [&"antena_1", &"antena_2", &"antena_3"], "opcional": true},
		# v1.2 · Opcional de cacería: un mensajero (medio) sale huyendo; si lo derribas antes de que escape, bono y créditos.
		{"id": &"caceria", "texto": "OBJ_CACERIA_MEDIO", "blancos": [&"presa"], "opcional": true,
			"presa": {"nivel": &"medio", "aparece": 60.0}},
	],
	"oleadas": [
		{"cuando": &"inicio", "retraso": 3.0, "grupos": [{"tipo": &"caza", "cantidad": 4, "en": Vector3(0, 0, 0), "dispersion": 130.0}]},
		{"cuando": &"tiempo", "t": 45.0, "grupos": [{"tipo": &"enjambre", "cantidad": 6}, {"tipo": &"interceptor", "cantidad": 2}]},
		{"cuando": &"evento", "evento": &"radar_1", "retraso": 1.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"cuando": &"evento", "evento": &"radar_2", "retraso": 1.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}, {"tipo": &"interceptor", "cantidad": 2}]},
		# v1.2 · Presenta al Ariete Bisonte; VESPER se deja ver por primera vez al caer la batería 2 (se retira dañado).
		{"cuando": &"tiempo", "t": 115.0, "grupos": [{"tipo": &"ariete", "cantidad": 1}, {"tipo": &"enjambre", "cantidad": 3}]},
		# Fase 7: guardias fijas de las baterías y contraataques al caer cada una.
		{"cuando": &"inicio", "retraso": 2.0, "grupos": [{"tipo": &"torreta", "cantidad": 2, "en": Vector3(420, -30, 300), "dispersion": 35.0},
			{"tipo": &"torreta", "cantidad": 2, "en": Vector3(-470, 60, -60), "dispersion": 35.0},
			{"tipo": &"torreta", "cantidad": 2, "en": Vector3(120, -60, -400), "dispersion": 35.0}]},
		{"cuando": &"evento", "evento": &"bateria_1", "retraso": 1.5, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"caza", "cantidad": 2}]},
		{"cuando": &"evento", "evento": &"radar_3", "retraso": 1.0, "grupos": [{"tipo": &"enjambre", "cantidad": 5}]},
		{"cuando": &"tiempo", "t": 180.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"cuando": &"evento", "evento": &"bateria_2", "retraso": 1.5, "grupos": [{"tipo": &"vesper", "cantidad": 1}, {"tipo": &"enjambre", "cantidad": 2}]},
		{"cuando": &"tiempo", "t": 250.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"enjambre", "cantidad": 4}]},
		{"cuando": &"evento", "evento": &"bateria_3", "retraso": 1.5, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}, {"tipo": &"caza", "cantidad": 3}]},
	],
	"patrullas": [
		{"cuando": &"inicio", "retraso": 4.0, "grupos": [{"tipo": &"caza", "cantidad": 3}]},
		{"cuando": &"despejada", "retraso": 25.0, "grupos": [{"tipo": &"enjambre", "cantidad": 5}]},
		{"cuando": &"despejada", "retraso": 25.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"caza", "cantidad": 2}]},
	],
	"secretos": [
		# (1) Gruta oculta tras la cascada de arena oeste: Núcleo #3 y Sobrecarga.
		{"id": &"gruta_arena", "tipo": &"cueva", "en": Vector3(-430, -20, -210), "dir": Vector3(0, 0, -1),
			"ancho": 52.0, "alto": 42.0, "largo": 90.0, "recompensa": {"recogible": &"sobrecarga"}},
		# (2) Hangar excavado en el acantilado este con portón destruible (+300 cr y reparación).
		{"id": &"hangar_este", "tipo": &"contenedor", "en": Vector3(460, 20, -140), "golpes": 4, "tamano": 7.0,
			"recompensa": {"creditos": 300, "recogible": &"reparacion"}},
		# (3) Túnel de viento norte con compuerta hacia el mirador del Núcleo #4.
		{"id": &"tunel_viento", "tipo": &"tunel", "en": Vector3(-200, 40, -395), "dir": Vector3(1, 0, 0),
			"ancho": 46.0, "alto": 38.0, "largo": 130.0, "compuerta": 130.0, "recompensa": {"recogible": &"emp"}},
	],
	"coleccionables": [
		{"indice": 2, "en": Vector3(0, 148, -240)},
		{"indice": 3, "en": Vector3(-430, -20, -210)},
		{"indice": 4, "en": Vector3(-70, 40, -395)},
		{"indice": 5, "en": Vector3(420, 40, -360)},
	],
	# Lanzadera médica Céfiro-3 acorralada por 2 Portadores Égida.
	"rescate": {"id": &"cefiro_3", "en": Vector3(180, -40, 310), "vida_jaula": 90.0,
		"guardias": [{"tipo": &"portador", "cantidad": 2}], "dispersion": 40.0},
	"ruta_bot": {
		"normal": [
			{"p": Vector3(0, 0, 240)},
			{"disparar": &"bateria_1"},
			{"p": Vector3(250, 0, 200)},
			{"disparar": &"radar_3"},
			{"disparar": &"radar_1"},
			{"disparar": &"radar_2"},
			{"disparar": &"bateria_2"},
			{"p": Vector3(-250, -60, -250)},
			{"disparar": &"bateria_3"},
			{"p": Vector3(260, 0, -410)},
		],
		"explorar": [
			{"p": Vector3(0, 20, 240)},
			{"disparar": &"antena_3"},
			{"disparar": &"cefiro_3"},
			{"disparar": &"antena_2"},
			{"disparar": &"radar_2"},
			{"disparar": &"antena_1"},
			{"disparar": &"radar_1"},
			{"coleccionable": 2},
			{"p": Vector3(-430, -20, -100)},
			{"coleccionable": 3},
			{"p": Vector3(-430, -20, -320)},
			{"p": Vector3(-360, 40, -395)},
			{"disparar": &"tunel_viento"},
			{"p": Vector3(-200, 40, -395)},
			{"coleccionable": 4},
			{"p": Vector3(180, 40, -390)},
			{"coleccionable": 5},
			{"disparar": &"hangar_este"},
			{"disparar": &"radar_3"},
			{"p": Vector3(260, 0, -250)},
			{"p": Vector3(260, 0, -410)},
		],
	},
}

## Tramo 4 · Descenso en picado hacia la presa hidroeléctrica.
const DESCENSO_PRESA: Dictionary = {
	"tipo": &"rail",
	"nombre": "M2_TRAMO_PRESA",
	# Fase 7: alargado hacia el minuto y medio del GDD (antes 1350 m, ~26 s).
	"puntos": [Vector3(0, 0, 0), Vector3(0, -20, -330), Vector3(50, -50, -700), Vector3(-20, -30, -1050), Vector3(-60, -60, -1450),
		Vector3(20, -40, -1850), Vector3(0, -15, -2200), Vector3(0, 0, -2450)],
	"velocidad": 52.0,
	"biomas": [{"desde": 0.0, "bioma": &"canon_garganta"}, {"desde": 900.0, "bioma": &"canon_ruinas"},
		{"desde": 1800.0, "bioma": &"canon_abierto"}],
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
		{"d": 150.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"kamikaze", "cantidad": 2}]},
		{"d": 520.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 880.0, "grupos": [{"tipo": &"enjambre", "cantidad": 6}]},
		{"d": 1200.0, "grupos": [{"tipo": &"torreta", "cantidad": 2}, {"tipo": &"interceptor", "cantidad": 2}]},
		{"d": 1600.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}]},
		{"d": 1950.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
	],
}

## Tramo 5 · Jefe 2: Arácnea-M4 «Centinela de Presa».
const JEFE: Dictionary = {
	"tipo": &"arena",
	"nombre": "M2_TRAMO_JEFE",
	"distancia_entrada": 300.0,
	"forma": &"esfera",
	"radio": 420.0,
	"aviso_limite": 0.85,
	"limite_duro": 1.35,
	"asteroides": 8,
	"radio_asteroide": Vector2(8.0, 24.0),
	"hueco_centro": 230.0,
	"rocas_fuera": 1.2,
	"fin": &"jefe",
	"jefe": &"j2",
	"oleadas": [],
}

const DEFINICION: Dictionary = {
	"id": &"m2",
	"nombre": "MISION_M2",
	"entorno": ENTORNO,
	"tiempo_max_bot": 1600.0,
	"tramos": [CANON_PRINCIPAL, BIFURCACION, CUENCA, DESCENSO_PRESA, JEFE],
	# v1.4 (DatosVidas): puntos de control solo en momentos clave: la zona abierta (mitad de misión) y antes del jefe.
	"puntos_control": [2, 4],
}
