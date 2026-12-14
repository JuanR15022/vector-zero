class_name DatosMisionM4
extends RefCounted
## Misión 4 · Ojo de Azufre (GDD §7, §12.2): tormenta de gas del gigante gaseoso Nébula-6.
## Introduce: Caza Espectro (&"espectro").

const ENTORNO: Dictionary = {
	# GDD §12.2: turquesa (#142634) + ámbar (#C48B28), niebla densa, luz cálida (#FFE0A3).
	"cielo_arriba": Color(0.078, 0.149, 0.204),
	"cielo_horizonte": Color(0.769, 0.545, 0.157),
	"suelo": Color(0.06, 0.10, 0.14),
	"luz_color": Color(1.0, 0.878, 0.639),
	"luz_energia": 1.1,
	"luz_rotacion": Vector3(-30.0, 150.0, 0.0),
	"niebla_color": Color(0.42, 0.36, 0.22),
	"niebla_densidad": 0.0012,
	"glow_intensidad": 1.15,
	# Fase 4A: tormenta de gas con relámpagos, luna violeta entre las nubes, niebla espesa.
	"mundo": &"tormenta",
	"semilla_mundo": 404,
	"relampagos": true,
	"ambiente_energia": 1.0,
	"bloom": 0.25,
	"niebla_volumetrica": 0.012,
	"perspectiva_aerea": 0.5,
	"relleno_color": Color(0.25, 0.55, 0.60),
	"relleno_energia": 0.35,
	"roca_color": Color(0.20, 0.24, 0.27),
	"cielo": {"estrellas": 0.15, "nebulosa_a": Color(0.55, 0.35, 0.12), "nebulosa_b": Color(0.10, 0.35, 0.40), "nebulosa": 0.55,
		"cuerpo_dir": Vector3(-0.4, 0.5, -1.0), "cuerpo_grados": 10.0, "cuerpo_color": Color(0.70, 0.60, 0.95),
		"cuerpo_color_b": Color(0.35, 0.30, 0.55), "cuerpo_bandas": 14.0, "cuerpo_atmosfera": Color(0.72, 0.55, 1.0), "giro": 0.005},
}

## Tramo 1 · Caída controlada por el embudo de nubes entre arcos eléctricos.
const EMBUDO_NUBES: Dictionary = {
	"tipo": &"rail",
	"nombre": "M4_TRAMO_EMBUDO",
	# Fase 7: alargado hacia los 2,5 min del GDD (antes terminaba en -3500 m, ~69 s).
	"puntos": [Vector3(0, 0, 0), Vector3(0, -15, -480), Vector3(-100, -45, -1000), Vector3(80, -30, -1550),
		Vector3(120, -60, -2100), Vector3(-70, -20, -2650), Vector3(40, -50, -3200), Vector3(110, -30, -3750),
		Vector3(20, -60, -4300), Vector3(0, 0, -4800), Vector3(0, 0, -5100)],
	"velocidad": 52.0,
	# v1.4 · CORREDOR: biomas por distancia (ver datos/corredor.gd).
	"biomas": [{"desde": 0.0, "bioma": &"tormenta_nubes"}, {"desde": 1700.0, "bioma": &"tormenta_ojo"},
		{"desde": 3400.0, "bioma": &"tormenta_rayos"}],
	# Fase 7: punto(s) de control intermedio(s) (m del tronco): reaparecer no vuelve al inicio del raíl.
	"checkpoints": [2550.0],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 40,
	"asteroides_dentro": 28,
	"radio_fuera": Vector2(8.0, 32.0),
	"radio_dentro": Vector2(2.5, 5.0),
	"distancia_fuera": Vector2(45.0, 160.0),
	"inicio_obstaculos": 260.0,
	"adelanto": 300.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 150.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"d": 520.0, "grupos": [{"tipo": &"enjambre", "cantidad": 8}]},
		{"d": 900.0, "grupos": [{"tipo": &"minador", "cantidad": 2}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 1280.0, "grupos": [{"tipo": &"interceptor", "cantidad": 3}]},
		{"d": 1660.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"portador", "cantidad": 1}]},
		{"d": 2040.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}]},
		{"d": 2400.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}, {"tipo": &"torreta", "cantidad": 2}]},
		{"d": 2760.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"interceptor", "cantidad": 2}]},
		{"d": 3060.0, "grupos": [{"tipo": &"caza", "cantidad": 4}, {"tipo": &"enjambre", "cantidad": 6}]},
		{"d": 3400.0, "grupos": [{"tipo": &"interceptor", "cantidad": 3}]},
		{"d": 3800.0, "grupos": [{"tipo": &"minador", "cantidad": 2}, {"tipo": &"enjambre", "cantidad": 6}]},
		{"d": 4200.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 4600.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"kamikaze", "cantidad": 3}]},
	],
}

## Tramo 2 · Bifurcación: Capa de Tormenta (portal izquierdo, Núcleo #1) vs Puentes de Cosecha (portal derecho, paredes).
const BIFURCACION: Dictionary = {
	"tipo": &"rail",
	"nombre": "M4_TRAMO_BIFURCACION",
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -320)],
	"velocidad": 54.0,
	"biomas": [{"desde": 0.0, "bioma": &"tormenta_nubes"}, {"desde": 1000.0, "bioma": &"tormenta_rayos"},
		{"desde": 2900.0, "bioma": &"tormenta_ojo"}],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 30,
	"asteroides_dentro": 12,
	"radio_fuera": Vector2(8.0, 28.0),
	"radio_dentro": Vector2(2.5, 4.5),
	"distancia_fuera": Vector2(45.0, 145.0),
	"inicio_obstaculos": 120.0,
	"adelanto": 280.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 60.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"caza", "cantidad": 2}]},
		{"tras_union": 90.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"kamikaze", "cantidad": 2}]},
	],
	"bifurcacion": {
		"ramas": [
			{"id": &"capa_tormenta", "lado": -1, "nombre": "M4_RUTA_TORMENTA",
				"puntos": [Vector3(-60, 50, -700), Vector3(-145, 110, -1120), Vector3(-120, 90, -1550), Vector3(-50, 35, -1930)],
				"paredes": false,
				"oleadas": [
					{"d": 140.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}]},
					{"d": 500.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}]},
					{"d": 900.0, "grupos": [{"tipo": &"interceptor", "cantidad": 3}]},
					{"d": 1260.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"enjambre", "cantidad": 6}]},
				],
				"coleccionables": [{"indice": 1, "d": 680.0, "x": -3.0, "y": 4.0}]},
			{"id": &"puentes_cosecha", "lado": 1, "nombre": "M4_RUTA_PUENTES",
				"puntos": [Vector3(60, -45, -700), Vector3(145, -100, -1120), Vector3(120, -85, -1550), Vector3(50, -35, -1930)],
				"paredes": true,
				"oleadas": [
					{"d": 260.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}, {"tipo": &"minador", "cantidad": 1}]},
					{"d": 720.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"canonera", "cantidad": 1}]},
					{"d": 1120.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
				],
				"coleccionables": []},
		],
		"despues": [Vector3(0, 0, -2320), Vector3(0, 0, -2650)],
	},
}

## Tramo 3 · Zona Abierta Grande: Archipiélago del Vórtice (1500 × 550 × 1500 m).
const ARCHIPIELAGO: Dictionary = {
	"tipo": &"arena",
	"nombre": "M4_TRAMO_ARCHIPIELAGO",
	"zona_abierta": true,
	"distancia_entrada": 560.0,
	"forma": &"caja",
	"tamano": Vector3(1500.0, 550.0, 1500.0),
	"aviso_limite": 0.85,
	# Fase 4A lo subió a 1,5 porque el bot que peleaba arriba se pasaba del límite duro en y; fase 7: el bot ahora
	# anticipa el límite (como un piloto con el aviso del HUD) y vuelve al valor común 1,3.
	"limite_duro": 1.3,
	"asteroides": 30,
	"radio_asteroide": Vector2(6.0, 26.0),
	"hueco_centro": 75.0,
	"rocas_fuera": 0.95,
	"gigantes": [Vector4(0, 20, -310, 100), Vector4(-450, 30, -260, 100), Vector4(440, 30, -240, 100),
		Vector4(-410, -30, 230, 95), Vector4(410, -20, 250, 95)],
	"fin": &"salida",
	"salida": {"en": Vector3(260, 20, -560), "dir": Vector3(0, 0, -1), "radio": 32.0},
	"blancos": [
		{"id": &"torre_1", "tipo": &"extractor", "en": Vector3(0, 60, -150), "vida": 190.0, "tamano": 9.0},
		{"id": &"torre_2", "tipo": &"extractor", "en": Vector3(-230, 30, -90), "vida": 190.0, "tamano": 9.0},
		{"id": &"torre_3", "tipo": &"extractor", "en": Vector3(230, 40, -70), "vida": 190.0, "tamano": 9.0},
		{"id": &"recolectora_1", "tipo": &"baliza", "en": Vector3(-160, 80, 310), "vida": 180.0, "tamano": 11.0},
		{"id": &"recolectora_2", "tipo": &"baliza", "en": Vector3(170, 90, 290), "vida": 180.0, "tamano": 11.0},
	],
	"objetivos": [
		{"id": &"torres", "texto": "M4_OBJ_TORRES", "blancos": [&"torre_1", &"torre_2", &"torre_3"], "opcional": false},
		{"id": &"recolectoras", "texto": "M4_OBJ_RECOLECTORAS", "blancos": [&"recolectora_1", &"recolectora_2"],
			"opcional": true, "limite": 120.0},
		# v1.2 · Opcional de cacería: un mensajero (as) sale huyendo; si lo derribas antes de que escape, bono y créditos.
		{"id": &"caceria", "texto": "OBJ_CACERIA_AS", "blancos": [&"presa"], "opcional": true,
			"presa": {"nivel": &"as", "aparece": 70.0}},
	],
	"oleadas": [
		{"cuando": &"inicio", "retraso": 3.0, "grupos": [{"tipo": &"vesper", "cantidad": 1, "en": Vector3(0, 30, -40), "dispersion": 130.0}, {"tipo": &"espectro", "cantidad": 1, "en": Vector3(0, 30, -40), "dispersion": 130.0}, {"tipo": &"caza", "cantidad": 3, "en": Vector3(0, 0, 20), "dispersion": 140.0}]},
		# v1.2 · VESPER vuelve en la oleada de entrada en lugar de un Espectro (se retira otra vez); presenta al Bloqueador.
		{"cuando": &"tiempo", "t": 45.0, "grupos": [{"tipo": &"bloqueador", "cantidad": 1}, {"tipo": &"minador", "cantidad": 1}, {"tipo": &"enjambre", "cantidad": 5}]},
		{"cuando": &"evento", "evento": &"torre_1", "retraso": 1.0, "grupos": [{"tipo": &"fragata", "cantidad": 1}]},
		{"cuando": &"evento", "evento": &"torre_2", "retraso": 1.0, "grupos": [{"tipo": &"espectro", "cantidad": 1}, {"tipo": &"caza", "cantidad": 2}, {"tipo": &"portador", "cantidad": 1}]},
		# Balance fase 3D: m4 presenta al Espectro; aquí sale uno solo (antes una pareja) para no pasar de 3 muertes.
		{"cuando": &"tiempo", "t": 125.0, "grupos": [{"tipo": &"francotirador", "cantidad": 1}, {"tipo": &"canonera", "cantidad": 1}, {"tipo": &"kamikaze", "cantidad": 3}]},
	],
	"patrullas": [
		{"cuando": &"inicio", "retraso": 4.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}]},
		{"cuando": &"despejada", "retraso": 25.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"enjambre", "cantidad": 5}]},
		{"cuando": &"despejada", "retraso": 25.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
	],
	"secretos": [
		# (1) Caverna interior de la turbina principal con compuerta y Núcleo #3.
		{"id": &"caverna_turbina", "tipo": &"tunel", "en": Vector3(-230, -50, -380), "dir": Vector3(0, 0, -1),
			"ancho": 50.0, "alto": 42.0, "largo": 140.0, "compuerta": 140.0, "recompensa": {"recogible": &"emp"}},
		# (2) Plataforma fantasma en la niebla noroeste (+350 cr y reparación).
		{"id": &"plataforma_fantasma", "tipo": &"contenedor", "en": Vector3(-520, 120, -470), "golpes": 4, "tamano": 7.0,
			"recompensa": {"creditos": 350, "recogible": &"reparacion"}},
		# (3) Conducto de gas bajo la isla central con alijo de Hiperplasma.
		{"id": &"conducto_gas", "tipo": &"cueva", "en": Vector3(0, -140, -100), "dir": Vector3(0, 0, -1),
			"ancho": 54.0, "alto": 44.0, "largo": 120.0, "recompensa": {"recogible": &"hiperplasma"}},
	],
	"coleccionables": [
		{"indice": 2, "en": Vector3(0, -100, 370)},
		{"indice": 3, "en": Vector3(-230, -50, -380)},
		{"indice": 4, "en": Vector3(-480, 120, -440)},
		{"indice": 5, "en": Vector3(240, 40, -470)},
	],
	# Sonda Brújula-2 atrapada al este.
	"rescate": {"id": &"brujula_2", "en": Vector3(360, -20, 20), "vida_jaula": 100.0,
		"guardias": [{"tipo": &"torreta", "cantidad": 2}, {"tipo": &"espectro", "cantidad": 1}], "dispersion": 45.0},
	"ruta_bot": {
		"normal": [
			{"p": Vector3(0, 20, 320)},
			{"disparar": &"torre_3"},
			{"disparar": &"torre_1"},
			{"disparar": &"torre_2"},
			{"p": Vector3(130, 40, -490)},
			{"p": Vector3(260, 20, -560)},
		],
		"explorar": [
			{"p": Vector3(0, 50, 360)},
			{"disparar": &"recolectora_1"},
			{"disparar": &"recolectora_2"},
			{"coleccionable": 2},
			{"p": Vector3(0, -140, 30)},
			{"p": Vector3(0, -140, -100)},
			{"p": Vector3(0, -140, -220)},
			{"disparar": &"brujula_2"},
			{"disparar": &"torre_3"},
			{"disparar": &"torre_1"},
			{"disparar": &"torre_2"},
			{"p": Vector3(-230, -50, -230)},
			{"disparar": &"caverna_turbina"},
			{"coleccionable": 3},
			{"p": Vector3(-230, -50, -510)},
			{"coleccionable": 4},
			{"disparar": &"plataforma_fantasma"},
			{"p": Vector3(-120, 60, -520)},
			{"coleccionable": 5},
			{"p": Vector3(260, 20, -560)},
		],
	},
}

## Tramo 4 · Entrada al ojo despejado del huracán entre muros de nubes verticales.
const OJO_HURACAN: Dictionary = {
	"tipo": &"rail",
	"nombre": "M4_TRAMO_OJO",
	# Fase 7: alargado hacia el minuto del GDD (antes 1400 m, ~26 s).
	"puntos": [Vector3(0, 0, 0), Vector3(0, 15, -350), Vector3(-60, 35, -720), Vector3(40, 15, -1080), Vector3(-30, 25, -1450),
		Vector3(20, 10, -1850), Vector3(0, 0, -2150), Vector3(0, 0, -2400)],
	"velocidad": 54.0,
	"biomas": [{"desde": 0.0, "bioma": &"tormenta_rayos"}, {"desde": 800.0, "bioma": &"tormenta_ojo"},
		{"desde": 1700.0, "bioma": &"tormenta_nubes"}],
	# Fase 7: punto(s) de control intermedio(s) (m del tronco): reaparecer no vuelve al inicio del raíl.
	"checkpoints": [1200.0],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 20,
	"asteroides_dentro": 24,
	"radio_fuera": Vector2(5.0, 20.0),
	"radio_dentro": Vector2(2.0, 4.0),
	"distancia_fuera": Vector2(36.0, 115.0),
	"inicio_obstaculos": 220.0,
	"adelanto": 290.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 150.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"caza", "cantidad": 2}]},
		{"d": 540.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"kamikaze", "cantidad": 3}]},
		{"d": 920.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"enjambre", "cantidad": 6}]},
		{"d": 1250.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"caza", "cantidad": 2}]},
		{"d": 1650.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}]},
		{"d": 2000.0, "grupos": [{"tipo": &"torreta", "cantidad": 2}, {"tipo": &"enjambre", "cantidad": 5}]},
	],
}

## Tramo 5 · Jefe 4: Leviatán Atmosférico «Tempestad-04».
const JEFE: Dictionary = {
	"tipo": &"arena",
	"nombre": "M4_TRAMO_JEFE",
	"distancia_entrada": 360.0,
	"forma": &"esfera",
	"radio": 500.0,
	"aviso_limite": 0.85,
	"limite_duro": 1.35,
	"asteroides": 16,
	"radio_asteroide": Vector2(8.0, 26.0),
	"hueco_centro": 260.0,
	"rocas_fuera": 1.2,
	"fin": &"jefe",
	"jefe": &"j4",
	"oleadas": [],
}

const DEFINICION: Dictionary = {
	"id": &"m4",
	"nombre": "MISION_M4",
	"entorno": ENTORNO,
	"tiempo_max_bot": 1800.0,
	"tramos": [EMBUDO_NUBES, BIFURCACION, ARCHIPIELAGO, OJO_HURACAN, JEFE],
	# v1.4 (DatosVidas): puntos de control solo en momentos clave: la zona abierta (mitad de misión) y antes del jefe.
	"puntos_control": [2, 4],
}
