class_name DatosMisionM6
extends RefCounted
## Misión 6 · Horizonte Cero (GDD §7, §12.2): corona solar de Helión y núcleo de ÁBACO-0.
## Orden de tramos (GDD §7): Guiado -> Bifurcación -> Zona Abierta -> Jefe Final -> Escape final sobre raíl.

const ENTORNO: Dictionary = {
	# GDD §12.2: corona blanca (#FFF1C1) -> naranja (#FF7B1C), luz solar intensa (#FFF6DC, 2.0), plasma dorado.
	"cielo_arriba": Color(1.0, 0.945, 0.757),
	"cielo_horizonte": Color(1.0, 0.482, 0.110),
	"suelo": Color(0.45, 0.16, 0.04),
	"luz_color": Color(1.0, 0.965, 0.863),
	"luz_energia": 2.0,
	"luz_rotacion": Vector3(-40.0, 140.0, 0.0),
	"niebla_color": Color(0.85, 0.58, 0.28),
	"niebla_densidad": 0.0005,
	"glow_intensidad": 1.35,
	# Fase 4A: corona solar: el sol Helión ocupa medio cielo; plasma dorado.
	"mundo": &"final",
	"semilla_mundo": 606,
	"ambiente_energia": 0.35,
	"bloom": 0.32,
	"exposicion": 0.85,
	"niebla_volumetrica": 0.002,
	"relleno_color": Color(1.0, 0.45, 0.15),
	"relleno_energia": 0.5,
	"roca_color": Color(0.07, 0.065, 0.07),
	"cielo": {"estrellas": 0.0, "nebulosa_a": Color(1.0, 0.55, 0.15), "nebulosa_b": Color(1.0, 0.85, 0.5), "nebulosa": 0.3,
		"cuerpo_dir": Vector3(0.6, 0.3, -1.0), "cuerpo_grados": 24.0, "cuerpo_color": Color(1.0, 0.92, 0.65),
		"cuerpo_color_b": Color(1.0, 0.45, 0.10), "cuerpo_emision": 3.0, "cuerpo_atmosfera": Color(1.0, 0.55, 0.15), "giro": 0.003,
		"sol_grados": 3.0},
}

## Tramo 1 · Aproximación a la esfera soberana junto a Clara y Krane.
const APROXIMACION_SOLAR: Dictionary = {
	"tipo": &"rail",
	"nombre": "M6_TRAMO_APROXIMACION",
	# Fase 7: alargado hacia los 2,5 min del GDD (antes terminaba en -3600 m, ~66 s).
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -500), Vector3(-110, 35, -1040), Vector3(90, 45, -1600),
		Vector3(120, -25, -2160), Vector3(-80, -15, -2720), Vector3(40, 20, -3250), Vector3(110, 40, -3800),
		Vector3(30, -10, -4350), Vector3(-60, 15, -4900), Vector3(0, 0, -5350), Vector3(0, 0, -5600)],
	"velocidad": 56.0,
	# v1.4 · CORREDOR: biomas por distancia (ver datos/corredor.gd).
	"biomas": [{"desde": 0.0, "bioma": &"final_umbral"}, {"desde": 1900.0, "bioma": &"final_corona"},
		{"desde": 3900.0, "bioma": &"final_abismo"}],
	# Fase 7: punto(s) de control intermedio(s) (m del tronco): reaparecer no vuelve al inicio del raíl.
	"checkpoints": [1900.0, 3800.0],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 60,
	"asteroides_dentro": 28,
	"radio_fuera": Vector2(8.0, 32.0),
	"radio_dentro": Vector2(2.5, 5.0),
	"distancia_fuera": Vector2(45.0, 160.0),
	"inicio_obstaculos": 260.0,
	"adelanto": 300.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 150.0, "grupos": [{"tipo": &"espectro", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 500.0, "grupos": [{"tipo": &"enjambre", "cantidad": 8}, {"tipo": &"torreta", "cantidad": 2}]},
		{"d": 860.0, "grupos": [{"tipo": &"interceptor", "cantidad": 3}, {"tipo": &"kamikaze", "cantidad": 2}]},
		{"d": 1220.0, "grupos": [{"tipo": &"canonera", "cantidad": 2}]},
		{"d": 1580.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"espectro", "cantidad": 1}]},
		{"d": 1940.0, "grupos": [{"tipo": &"minador", "cantidad": 2}, {"tipo": &"interceptor", "cantidad": 3}]},
		{"d": 2300.0, "grupos": [{"tipo": &"fragata", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 2660.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}]},
		{"d": 2980.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"kamikaze", "cantidad": 3}]},
		{"d": 3240.0, "grupos": [{"tipo": &"espectro", "cantidad": 1}, {"tipo": &"enjambre", "cantidad": 6}]},
		{"d": 3600.0, "grupos": [{"tipo": &"interceptor", "cantidad": 3}, {"tipo": &"caza", "cantidad": 2}]},
		{"d": 4000.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}, {"tipo": &"enjambre", "cantidad": 6}]},
		{"d": 4400.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"kamikaze", "cantidad": 2}]},
		{"d": 4800.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 5200.0, "grupos": [{"tipo": &"minador", "cantidad": 2}, {"tipo": &"interceptor", "cantidad": 2}]},
	],
}

## Tramo 2 · Bifurcación: Anillo de Enfriamiento (portal izquierdo, paredes) vs Cresta Solar (portal derecho, Núcleo #1).
const BIFURCACION: Dictionary = {
	"tipo": &"rail",
	"nombre": "M6_TRAMO_BIFURCACION",
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -320)],
	"velocidad": 56.0,
	"biomas": [{"desde": 0.0, "bioma": &"final_umbral"}, {"desde": 1000.0, "bioma": &"final_abismo"},
		{"desde": 2900.0, "bioma": &"final_corona"}],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 40,
	"asteroides_dentro": 12,
	"radio_fuera": Vector2(8.0, 28.0),
	"radio_dentro": Vector2(2.5, 4.5),
	"distancia_fuera": Vector2(45.0, 145.0),
	"inicio_obstaculos": 120.0,
	"adelanto": 280.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 60.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}]},
		{"tras_union": 90.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"espectro", "cantidad": 2}]},
	],
	"bifurcacion": {
		"ramas": [
			{"id": &"anillo_enfriamiento", "lado": -1, "nombre": "M6_RUTA_ENFRIAMIENTO",
				"puntos": [Vector3(-60, 45, -700), Vector3(-145, 105, -1120), Vector3(-120, 85, -1550), Vector3(-50, 35, -1930)],
				"paredes": true,
				"oleadas": [
					{"d": 180.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}, {"tipo": &"minador", "cantidad": 1}]},
					{"d": 620.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"canonera", "cantidad": 1}]},
					{"d": 1060.0, "grupos": [{"tipo": &"interceptor", "cantidad": 3}]},
				],
				"coleccionables": []},
			{"id": &"cresta_solar", "lado": 1, "nombre": "M6_RUTA_CRESTA",
				"puntos": [Vector3(60, -45, -700), Vector3(145, -105, -1120), Vector3(120, -85, -1550), Vector3(50, -35, -1930)],
				"paredes": false,
				"oleadas": [
					{"d": 140.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"kamikaze", "cantidad": 3}]},
					{"d": 540.0, "grupos": [{"tipo": &"fragata", "cantidad": 1}]},
					{"d": 940.0, "grupos": [{"tipo": &"espectro", "cantidad": 3}]},
					{"d": 1280.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}, {"tipo": &"caza", "cantidad": 3}]},
				],
				"coleccionables": [{"indice": 1, "d": 700.0, "x": 3.0, "y": 4.0}]},
		],
		"despues": [Vector3(0, 0, -2320), Vector3(0, 0, -2650)],
	},
}

## Tramo 3 · Zona Abierta Grande: Corona del Reactor (1600 × 600 × 1600 m).
const CORONA_REACTOR: Dictionary = {
	"tipo": &"arena",
	"nombre": "M6_TRAMO_CORONA",
	"zona_abierta": true,
	"distancia_entrada": 600.0,
	"forma": &"caja",
	# Fase 4A: 760 m de alto (GDD: 600) porque las peleas largas sobre el centro sacaban al bot del volumen. Fase 7: con
	# el bot que anticipa el límite ya no sale, pero con 600 m la Corona pasaba de ~4 a ~10 muertes de media (menos
	# espacio para esquivar a los Espectros): se quedan los 760 m.
	"tamano": Vector3(1600.0, 760.0, 1600.0),
	"aviso_limite": 0.85,
	"limite_duro": 1.3,
	"asteroides": 25,
	"radio_asteroide": Vector2(6.0, 26.0),
	"hueco_centro": 80.0,
	"rocas_fuera": 0.95,
	"gigantes": [Vector4(0, 20, -340, 115), Vector4(-460, 0, -40, 110), Vector4(460, 0, -40, 110), Vector4(-320, -60, 320, 100)],
	"fin": &"salida",
	"salida": {"en": Vector3(280, 0, -600), "dir": Vector3(0, 0, -1), "radio": 34.0},
	"blancos": [
		{"id": &"sello_1", "tipo": &"baliza", "en": Vector3(0, 65, -160), "vida": 220.0, "tamano": 9.0},
		{"id": &"sello_2", "tipo": &"baliza", "en": Vector3(-230, 20, -120), "vida": 220.0, "tamano": 9.0},
		{"id": &"sello_3", "tipo": &"baliza", "en": Vector3(230, 20, -120), "vida": 220.0, "tamano": 9.0},
		{"id": &"amplificador_1", "tipo": &"extractor", "en": Vector3(-220, 120, 280), "vida": 150.0, "tamano": 8.5},
		{"id": &"amplificador_2", "tipo": &"extractor", "en": Vector3(220, 120, 280), "vida": 150.0, "tamano": 8.5},
		{"id": &"amplificador_3", "tipo": &"extractor", "en": Vector3(-340, 130, -340), "vida": 150.0, "tamano": 8.5},
		{"id": &"amplificador_4", "tipo": &"extractor", "en": Vector3(340, 130, -340), "vida": 150.0, "tamano": 8.5},
	],
	"objetivos": [
		{"id": &"sellos", "texto": "M6_OBJ_SELLOS", "blancos": [&"sello_1", &"sello_2", &"sello_3"], "opcional": false},
		{"id": &"amplificadores", "texto": "M6_OBJ_AMPLIFICADORES",
			"blancos": [&"amplificador_1", &"amplificador_2", &"amplificador_3", &"amplificador_4"], "opcional": true},
		# v1.2 · Opcional de cacería: un mensajero (as) sale huyendo; si lo derribas antes de que escape, bono y créditos.
		{"id": &"caceria", "texto": "OBJ_CACERIA_AS", "blancos": [&"presa"], "opcional": true,
			"presa": {"nivel": &"as", "aparece": 80.0}},
	],
	"oleadas": [
		{"cuando": &"inicio", "retraso": 3.0, "grupos": [{"tipo": &"espectro", "cantidad": 1, "en": Vector3(0, 20, -60), "dispersion": 140.0}, {"tipo": &"interceptor", "cantidad": 3, "en": Vector3(0, 0, 40), "dispersion": 150.0}]},
		# Balance fase 3D: la oleada inicial trae 1 Espectro (antes 2); las parejas llegan con los sellos y a los 135 s.
		{"cuando": &"tiempo", "t": 45.0, "grupos": [{"tipo": &"minador", "cantidad": 2}, {"tipo": &"enjambre", "cantidad": 8}]},
		{"cuando": &"evento", "evento": &"sello_1", "retraso": 1.0, "grupos": [{"tipo": &"fragata", "cantidad": 1}, {"tipo": &"espectro", "cantidad": 1}]},
		{"cuando": &"evento", "evento": &"sello_2", "retraso": 1.0, "grupos": [{"tipo": &"francotirador", "cantidad": 1}, {"tipo": &"canonera", "cantidad": 1}, {"tipo": &"portador", "cantidad": 1}]},
		# v1.2 · Repaso de los nuevos (Francotirador en el sello 2 y Ariete en el sello 3; sin VESPER: cayó en m5).
		{"cuando": &"evento", "evento": &"sello_3", "retraso": 1.0, "grupos": [{"tipo": &"ariete", "cantidad": 1}, {"tipo": &"kamikaze", "cantidad": 3}, {"tipo": &"caza", "cantidad": 1}]},
		{"cuando": &"tiempo", "t": 135.0, "grupos": [{"tipo": &"espectro", "cantidad": 1}, {"tipo": &"canonera", "cantidad": 1}]},
		# Balance fase 3D: 3 -> 2 Espectros (con las reapariciones, la Corona encadenaba muertes). Fase 7: sello_1 y t=135 s
		# traen 1 Espectro (antes 2) y el raíl de aproximación 5 en vez de 9: con la misión más larga la Corona pasaba de 6.
	],
	"patrullas": [
		{"cuando": &"inicio", "retraso": 4.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}]},
		{"cuando": &"despejada", "retraso": 25.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"cuando": &"despejada", "retraso": 25.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"enjambre", "cantidad": 6}]},
	],
	"secretos": [
		# (1) Cámara de calibración dentro de la Torre Colectora Norte (Núcleo #3).
		{"id": &"camara_calibracion", "tipo": &"tunel", "en": Vector3(-240, 30, -500), "dir": Vector3(1, 0, 0),
			"ancho": 50.0, "alto": 42.0, "largo": 140.0, "compuerta": 160.0, "recompensa": {"recogible": &"sobrecarga"}},
		# (2) Conducto magnético bajo el puente de plasma sur (Hiperplasma).
		{"id": &"conducto_magnetico", "tipo": &"cueva", "en": Vector3(0, -150, 180), "dir": Vector3(0, 0, -1),
			"ancho": 54.0, "alto": 44.0, "largo": 120.0, "recompensa": {"recogible": &"hiperplasma"}},
		# (3) Observatorio de los Fundadores en el polo inferior de la esfera (EMP + 400 cr).
		{"id": &"observatorio_fundadores", "tipo": &"contenedor", "en": Vector3(140, -195, -240), "golpes": 4, "tamano": 8.0,
			"recompensa": {"recogible": &"emp", "creditos": 400}},
	],
	"coleccionables": [
		{"indice": 2, "en": Vector3(-460, -165, -40)},
		{"indice": 3, "en": Vector3(-240, 30, -500)},
		{"indice": 4, "en": Vector3(100, -195, -220)},
		{"indice": 5, "en": Vector3(240, 20, -510)},
	],
	# Clara Ríos (Cero-2) interceptada junto a la Torre Este por 2 Espectro y 1 Fragata Yunque.
	"rescate": {"id": &"clara_rios", "en": Vector3(440, -30, 300), "vida_jaula": 120.0,
		"guardias": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"fragata", "cantidad": 1}], "dispersion": 55.0},
	"ruta_bot": {
		"normal": [
			{"p": Vector3(0, 0, 340)},
			{"disparar": &"sello_3"},
			{"disparar": &"sello_1"},
			{"disparar": &"sello_2"},
			{"p": Vector3(120, 30, -520)},
			{"p": Vector3(280, 0, -600)},
		],
		"explorar": [
			{"p": Vector3(0, 40, 360)},
			{"disparar": &"amplificador_2"},
			{"disparar": &"clara_rios"},
			{"disparar": &"amplificador_1"},
			{"p": Vector3(0, -150, 310)},
			{"p": Vector3(0, -150, 180)},
			{"p": Vector3(0, -150, 50)},
			{"coleccionable": 4},
			{"disparar": &"observatorio_fundadores"},
			{"disparar": &"sello_3"},
			{"disparar": &"sello_1"},
			{"disparar": &"sello_2"},
			{"coleccionable": 2},
			{"disparar": &"amplificador_3"},
			{"p": Vector3(-440, 30, -500)},
			{"disparar": &"camara_calibracion"},
			{"coleccionable": 3},
			{"p": Vector3(-100, 30, -500)},
			{"disparar": &"amplificador_4"},
			{"coleccionable": 5},
			{"p": Vector3(280, 0, -600)},
		],
	},
}

## Tramo 4 · Jefe Final: ÁBACO-0 «Núcleo-Soberano».
const JEFE: Dictionary = {
	"tipo": &"arena",
	"nombre": "M6_TRAMO_JEFE",
	"distancia_entrada": 390.0,
	"forma": &"esfera",
	"radio": 540.0,
	"aviso_limite": 0.85,
	"limite_duro": 1.35,
	"asteroides": 20,
	"radio_asteroide": Vector2(8.0, 26.0),
	"hueco_centro": 280.0,
	"rocas_fuera": 1.2,
	"fin": &"jefe",
	"jefe": &"j6",
	"oleadas": [],
}

## Tramo 5 · Escape final sobre raíl a máxima velocidad por el conducto en derrumbe.
const ESCAPE_FINAL: Dictionary = {
	"tipo": &"rail",
	# Fase 4A: conducto cerrado de principio a fin.
	"estilo": &"cerrado",
	# v1.4 · TRAMOS: única parte guiada que sobrevive: el escape por un conducto que se derrumba es una secuencia corta
	# y cinematográfica (el carril da la sensación de túnel cerrado y velocidad fija; volarlo libre la rompería).
	"guiado": true,
	"nombre": "M6_TRAMO_ESCAPE",
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -450), Vector3(95, 25, -920), Vector3(-85, -20, -1420),
		Vector3(70, 30, -1950), Vector3(-50, 10, -2350), Vector3(0, 0, -2600), Vector3(0, 0, -2900)],
	"velocidad": 64.0,
	# Fase 7: punto(s) de control intermedio(s) (m del tronco): reaparecer no vuelve al inicio del raíl.
	"checkpoints": [1000.0, 2000.0],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 0,
	"asteroides_dentro": 24,
	"radio_fuera": Vector2(6.0, 22.0),
	"radio_dentro": Vector2(2.0, 4.0),
	"distancia_fuera": Vector2(36.0, 125.0),
	"inicio_obstaculos": 260.0,
	"adelanto": 300.0,
	"retirar_atras": 140.0,
	"oleadas": [
		# Fase 7: 13 -> 8 Kamikazes en el escape (en Pesadilla, a 64 m/s, eran 31 de 71 muertes del bot).
		{"d": 180.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}]},
		{"d": 560.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"enjambre", "cantidad": 6}]},
		{"d": 980.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}]},
		{"d": 1420.0, "grupos": [{"tipo": &"interceptor", "cantidad": 3}, {"tipo": &"kamikaze", "cantidad": 2}]},
		{"d": 1880.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"caza", "cantidad": 4}]},
		{"d": 2300.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}, {"tipo": &"caza", "cantidad": 2}]},
	],
}

const DEFINICION: Dictionary = {
	"id": &"m6",
	"nombre": "MISION_M6",
	"entorno": ENTORNO,
	# v1.4 · TRAMOS: en vuelo libre el bot inmortal tarda más (1720 s medidos; antes 1200 s).
	"tiempo_max_bot": 2400.0,
	"tramos": [APROXIMACION_SOLAR, BIFURCACION, CORONA_REACTOR, JEFE, ESCAPE_FINAL],
	# v1.4 (DatosVidas): puntos de control solo en momentos clave: la corona (mitad), antes del jefe y la huida (tras el jefe).
	"puntos_control": [2, 3, 4],
}
