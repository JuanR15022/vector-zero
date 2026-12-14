class_name DatosMisionM1
extends RefCounted
## Misión 1 · Umbral de Ceniza (GDD §7) EN GRIS: estructura real con duraciones acortadas para el prototipo.
##
## Formato común de misión (lo lee mision.gd):
## - "tramos": lista encadenada; cada tramo empieza donde terminó el anterior (coordenadas LOCALES a su entrada, -Z = avance).
##   · rail: "puntos" del camino, velocidad, rocas, "oleadas" por distancia {"d", "grupos"}, "bifurcacion" opcional:
##     {"ramas": [{id, lado (-1 portal izquierdo / 1 derecho), nombre, puntos, oleadas (d desde la bifurcación),
##     coleccionables {indice, d, x, y}, paredes}], "despues": puntos tras la reunión (oleadas con "tras_union")}.
##   · arena: zona libre. "distancia_entrada" (centro por delante de la entrada), "forma" caja|esfera, rocas, "gigantes"
##     (x, y, z, r locales al centro), "blancos" (balizas/extractores destructibles), "objetivos" (principal y opcionales),
##     "oleadas" por tiempo/evento/despejada, "patrullas" (vuelo libre), "secretos" (cueva|tunel|contenedor),
##     "coleccionables", "rescate", "salida" (portal hacia el siguiente tramo), "fin" (salida|oleadas|jefe), "jefe",
##     "ruta_bot" {"normal": [...], "explorar": [...]} con waypoints {"p"} o {"disparar": id_blanco} o {"coleccionable": n}.
## - "zona_abierta": true marca la arena que se carga en Vuelo Libre.

const ENTORNO: Dictionary = {
	# GDD: espacio azul noche (#0B1324), sol naranja bajo (#FF9E44), polvo dorado.
	"cielo_arriba": Color(0.043, 0.075, 0.141),
	"cielo_horizonte": Color(0.2, 0.18, 0.2),
	"suelo": Color(0.02, 0.025, 0.04),
	"luz_color": Color(1.0, 0.62, 0.27),
	"luz_energia": 1.7,
	"luz_rotacion": Vector3(-18.0, 120.0, 0.0),
	"niebla_color": Color(0.45, 0.38, 0.26),
	"niebla_densidad": 0.0005,
	"glow_intensidad": 1.0,
	# Fase 4A: mundo, cielo (planeta anillado al fondo) y atmósfera.
	"mundo": &"asteroides",
	"semilla_mundo": 101,
	"ambiente_energia": 0.75,
	"bloom": 0.2,
	"niebla_volumetrica": 0.004,
	"relleno_color": Color(0.32, 0.42, 0.75),
	"relleno_energia": 0.35,
	"roca_color": Color(0.40, 0.36, 0.33),
	"contraste": 1.06,
	"cielo": {"estrellas": 1.0, "nebulosa_a": Color(0.40, 0.20, 0.08), "nebulosa_b": Color(0.10, 0.18, 0.42), "nebulosa": 0.35,
		"cuerpo_dir": Vector3(-0.7, 0.16, -1.0), "cuerpo_grados": 15.0, "cuerpo_color": Color(0.78, 0.56, 0.36),
		"cuerpo_color_b": Color(0.40, 0.28, 0.20), "cuerpo_bandas": 9.0, "cuerpo_atmosfera": Color(1.0, 0.62, 0.32),
		"cuerpo_anillo": 0.8, "giro": 0.004, "sol_grados": 1.6},
}

## Tramo 1 · Lanzamiento desde el CIS Faro (GDD 2,5 min; en gris ~70 s).
const LANZAMIENTO: Dictionary = {
	"tipo": &"rail",
	"nombre": "M1_TRAMO_LANZAMIENTO",
	# Fase 7: alargado hacia los 2,5 min del GDD (antes terminaba en -3300 m, ~70 s).
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -500), Vector3(90, 25, -1000), Vector3(60, 40, -1500),
		Vector3(-60, 10, -2000), Vector3(-40, -10, -2500), Vector3(50, 20, -3000), Vector3(110, 45, -3550),
		Vector3(40, 10, -4100), Vector3(-80, -15, -4650), Vector3(-30, 0, -5200), Vector3(60, 25, -5750), Vector3(100, 10, -6300),
		Vector3(20, -10, -6850), Vector3(0, 0, -7250), Vector3(0, 0, -7500)],
	"velocidad": 48.0,
	# v1.4 · CORREDOR: biomas por distancia (rocas, niebla y enemigos propios; ver datos/corredor.gd).
	"biomas": [{"desde": 0.0, "bioma": &"cinturon"}, {"desde": 2200.0, "bioma": &"polvo_dorado"},
		{"desde": 4300.0, "bioma": &"escombros_mineros"}, {"desde": 6400.0, "bioma": &"cinturon"}],
	# Fase 7: punto(s) de control intermedio(s) (m del tronco): reaparecer no vuelve al inicio del raíl.
	"checkpoints": [2600.0, 5100.0],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 190,
	"asteroides_dentro": 26,
	"radio_fuera": Vector2(8.0, 30.0),
	"radio_dentro": Vector2(2.5, 5.0),
	"distancia_fuera": Vector2(45.0, 160.0),
	"inicio_obstaculos": 260.0,
	"adelanto": 300.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 150.0, "grupos": [{"tipo": &"caza", "cantidad": 3}]},
		{"d": 550.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"d": 950.0, "grupos": [{"tipo": &"torreta", "cantidad": 2}]},
		{"d": 1350.0, "grupos": [{"tipo": &"caza", "cantidad": 5}]},
		{"d": 1750.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}]},
		{"d": 2150.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"d": 2550.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}]},
		{"d": 2850.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"d": 3250.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}, {"tipo": &"caza", "cantidad": 2}]},
		{"d": 3650.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}]},
		{"d": 4050.0, "grupos": [{"tipo": &"caza", "cantidad": 5}]},
		{"d": 4450.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}]},
		{"d": 4850.0, "grupos": [{"tipo": &"caza", "cantidad": 3}, {"tipo": &"torreta", "cantidad": 2}]},
		{"d": 5300.0, "grupos": [{"tipo": &"caza", "cantidad": 5}]},
		{"d": 5700.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}, {"tipo": &"torreta", "cantidad": 2}]},
		{"d": 6100.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"d": 6500.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}, {"tipo": &"kamikaze", "cantidad": 2}]},
		{"d": 6900.0, "grupos": [{"tipo": &"caza", "cantidad": 5}]},
	],
}

## Tramo 2 · Bifurcación: Ruta Alta (más enemigos, portal izquierdo) vs Ruta Baja (grieta estrecha con el Núcleo #1).
const BIFURCACION: Dictionary = {
	"tipo": &"rail",
	"nombre": "M1_TRAMO_BIFURCACION",
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -320)],
	"velocidad": 48.0,
	"biomas": [{"desde": 0.0, "bioma": &"cinturon"}, {"desde": 700.0, "bioma": &"polvo_dorado"},
		{"desde": 2600.0, "bioma": &"escombros_mineros"}, {"desde": 3800.0, "bioma": &"cinturon"}],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 150,
	"asteroides_dentro": 10,
	"radio_fuera": Vector2(8.0, 26.0),
	"radio_dentro": Vector2(2.5, 4.5),
	"distancia_fuera": Vector2(45.0, 140.0),
	"inicio_obstaculos": 120.0,
	"adelanto": 280.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 60.0, "grupos": [{"tipo": &"caza", "cantidad": 3}]},
		{"tras_union": 80.0, "grupos": [{"tipo": &"caza", "cantidad": 3}]},
		{"tras_union": 450.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"tras_union": 850.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}, {"tipo": &"torreta", "cantidad": 2}]},
	],
	"bifurcacion": {
		"ramas": [
			{"id": &"alta", "lado": -1, "nombre": "M1_RUTA_ALTA",
				"puntos": [Vector3(-50, 40, -680), Vector3(-130, 100, -1080), Vector3(-110, 85, -1480), Vector3(-45, 35, -1830)],
				"paredes": false,
				"oleadas": [
					{"d": 120.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
					{"d": 420.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}]},
					{"d": 760.0, "grupos": [{"tipo": &"caza", "cantidad": 5}]},
					{"d": 1100.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}]},
				],
				"coleccionables": []},
			{"id": &"baja", "lado": 1, "nombre": "M1_RUTA_BAJA",
				"puntos": [Vector3(50, -40, -680), Vector3(130, -100, -1080), Vector3(110, -85, -1480), Vector3(45, -35, -1830)],
				# Grieta: rocas a los lados del corredor.
				"paredes": true,
				"oleadas": [
					{"d": 300.0, "grupos": [{"tipo": &"torreta", "cantidad": 2}]},
					{"d": 850.0, "grupos": [{"tipo": &"caza", "cantidad": 3}]},
				],
				"coleccionables": [{"indice": 1, "d": 600.0, "x": 0.0, "y": -4.0}]},
		],
		# Fase 7: tramo común tras la reunión más largo (hacia los 1,5 min del GDD).
		"despues": [Vector3(0, 0, -2180), Vector3(40, 15, -2600), Vector3(-20, 5, -3000), Vector3(0, 0, -3400), Vector3(0, 0, -3700)],
	},
}

## Tramo 3 · Zona Abierta Grande: Cráter de la Mina Silente (1000 × 350 × 1000 m). Norte = -Z, este = +X.
const CRATER: Dictionary = {
	"tipo": &"arena",
	"nombre": "M1_TRAMO_CRATER",
	"zona_abierta": true,
	"distancia_entrada": 380.0,
	"forma": &"caja",
	"tamano": Vector3(1000.0, 350.0, 1000.0),
	"aviso_limite": 0.85,
	"limite_duro": 1.3,
	"asteroides": 140,
	"radio_asteroide": Vector2(6.0, 22.0),
	"hueco_centro": 60.0,
	"rocas_fuera": 0.95,
	# 4 asteroides gigantes (los túneles y arcos mineros definitivos llegan con el arte de la misión).
	"gigantes": [Vector4(0, 20, -330, 110), Vector4(-320, -30, -40, 100), Vector4(300, 10, 60, 90), Vector4(-200, -70, 260, 80)],
	"fin": &"salida",
	"salida": {"en": Vector3(250, 0, -380), "dir": Vector3(0, 0, -1), "radio": 30.0},
	"blancos": [
		{"id": &"baliza_1", "tipo": &"baliza", "en": Vector3(0, 40, -190), "vida": 150.0, "tamano": 8.0},
		{"id": &"baliza_2", "tipo": &"baliza", "en": Vector3(-190, 0, -40), "vida": 150.0, "tamano": 8.0},
		{"id": &"baliza_3", "tipo": &"baliza", "en": Vector3(180, 30, 40), "vida": 150.0, "tamano": 8.0},
		{"id": &"extractor_1", "tipo": &"extractor", "en": Vector3(0, -90, 0), "vida": 90.0, "tamano": 7.0},
		{"id": &"extractor_2", "tipo": &"extractor", "en": Vector3(-120, 60, -200), "vida": 90.0, "tamano": 7.0},
		{"id": &"extractor_3", "tipo": &"extractor", "en": Vector3(150, -40, -180), "vida": 90.0, "tamano": 7.0},
		# Fase 7: relés de señal en los bordes del cráter (objetivo principal 2), cada uno con torretas de guardia.
		{"id": &"rele_1", "tipo": &"baliza", "en": Vector3(250, -70, 380), "vida": 150.0, "tamano": 8.0},
		{"id": &"rele_2", "tipo": &"baliza", "en": Vector3(390, -50, -90), "vida": 150.0, "tamano": 8.0},
		{"id": &"rele_3", "tipo": &"baliza", "en": Vector3(-360, 60, -330), "vida": 150.0, "tamano": 8.0},
		{"id": &"rele_4", "tipo": &"baliza", "en": Vector3(120, -110, 180), "vida": 150.0, "tamano": 8.0},
	],
	"objetivos": [
		{"id": &"balizas", "texto": "M1_OBJ_BALIZAS", "blancos": [&"baliza_1", &"baliza_2", &"baliza_3"], "opcional": false},
		{"id": &"reles", "texto": "M1_OBJ_RELES", "blancos": [&"rele_1", &"rele_2", &"rele_3", &"rele_4"], "opcional": false},
		# Opcional: los 3 extractores antes de 90 s desde la entrada a la zona.
		{"id": &"extractores", "texto": "M1_OBJ_EXTRACTORES", "blancos": [&"extractor_1", &"extractor_2", &"extractor_3"],
			"opcional": true, "limite": 90.0},
		# v1.2 · Opcional de cacería: un mensajero (novato) sale huyendo; si lo derribas antes de que escape, bono y créditos.
		{"id": &"caceria", "texto": "OBJ_CACERIA_NOVATO", "blancos": [&"presa"], "opcional": true,
			"presa": {"nivel": &"novato", "aparece": 55.0}},
	],
	"oleadas": [
		{"cuando": &"inicio", "retraso": 3.0, "grupos": [{"tipo": &"caza", "cantidad": 4, "en": Vector3(0, 0, 0), "dispersion": 120.0}]},
		{"cuando": &"tiempo", "t": 45.0, "grupos": [{"tipo": &"caza", "cantidad": 3}, {"tipo": &"kamikaze", "cantidad": 2}]},
		{"cuando": &"evento", "evento": &"baliza_1", "retraso": 1.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"cuando": &"evento", "evento": &"baliza_2", "retraso": 1.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}, {"tipo": &"caza", "cantidad": 2}]},
		# v1.2 · Presenta al Dron Hidra (solo) y luego lo combina.
		{"cuando": &"tiempo", "t": 110.0, "grupos": [{"tipo": &"divisor", "cantidad": 1}]},
		# Fase 7: guardias fijas de los relés y contraataques al caer cada uno.
		{"cuando": &"inicio", "retraso": 2.0, "grupos": [{"tipo": &"torreta", "cantidad": 2, "en": Vector3(250, -70, 380), "dispersion": 35.0},
			{"tipo": &"torreta", "cantidad": 2, "en": Vector3(390, -50, -90), "dispersion": 35.0},
			{"tipo": &"torreta", "cantidad": 2, "en": Vector3(-360, 60, -330), "dispersion": 35.0},
			{"tipo": &"torreta", "cantidad": 2, "en": Vector3(120, -110, 180), "dispersion": 35.0}]},
		{"cuando": &"evento", "evento": &"rele_4", "retraso": 1.5, "grupos": [{"tipo": &"caza", "cantidad": 3}, {"tipo": &"kamikaze", "cantidad": 2}]},
		{"cuando": &"evento", "evento": &"rele_1", "retraso": 1.5, "grupos": [{"tipo": &"caza", "cantidad": 3}, {"tipo": &"kamikaze", "cantidad": 2}]},
		{"cuando": &"evento", "evento": &"rele_2", "retraso": 1.5, "grupos": [{"tipo": &"divisor", "cantidad": 1}, {"tipo": &"caza", "cantidad": 2}]},
		{"cuando": &"evento", "evento": &"baliza_3", "retraso": 1.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}]},
		{"cuando": &"tiempo", "t": 170.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"cuando": &"evento", "evento": &"rele_3", "retraso": 1.5, "grupos": [{"tipo": &"caza", "cantidad": 3}, {"tipo": &"kamikaze", "cantidad": 3}]},
		{"cuando": &"tiempo", "t": 240.0, "grupos": [{"tipo": &"caza", "cantidad": 3}, {"tipo": &"kamikaze", "cantidad": 2}]},
	],
	# Vuelo libre: patrullas ligeras (densidad baja).
	"patrullas": [
		{"cuando": &"inicio", "retraso": 4.0, "grupos": [{"tipo": &"caza", "cantidad": 3}]},
		{"cuando": &"despejada", "retraso": 25.0, "grupos": [{"tipo": &"caza", "cantidad": 3}]},
		{"cuando": &"despejada", "retraso": 25.0, "grupos": [{"tipo": &"caza", "cantidad": 2}, {"tipo": &"kamikaze", "cantidad": 2}]},
	],
	"secretos": [
		# (1) Cueva de cristal junto al asteroide mayor (norte), con contenedor de Bomba EMP y el Núcleo #2.
		{"id": &"cueva_cristal", "tipo": &"cueva", "en": Vector3(-150, 20, -330), "dir": Vector3(0, 0, -1),
			"ancho": 50.0, "alto": 40.0, "largo": 90.0, "recompensa": {"recogible": &"emp"}},
		# (2) Túnel oeste cerrado por una compuerta minera agrietada: atajo con 3 cajas de créditos (+250 cr).
		{"id": &"tunel_oeste", "tipo": &"tunel", "en": Vector3(-380, -60, 220), "dir": Vector3(0, 0, -1),
			"ancho": 44.0, "alto": 36.0, "largo": 160.0, "compuerta": 120.0, "recompensa": {"creditos": 250}},
		# (3) Baliza antigua al este: tras 3 impactos despliega una cápsula de Hiperplasma.
		{"id": &"baliza_antigua", "tipo": &"contenedor", "en": Vector3(360, 50, -200), "golpes": 3, "tamano": 6.0,
			"recompensa": {"recogible": &"hiperplasma"}},
	],
	"coleccionables": [
		{"indice": 2, "en": Vector3(-150, 20, -330)},
		{"indice": 3, "en": Vector3(0, -130, 0)},
		{"indice": 4, "en": Vector3(-200, -70, 355)},
		{"indice": 5, "en": Vector3(380, -20, 300)},
	],
	# Carguero Orión-9 al sur del cráter. Escoltas en gris: torretas (Enjambre y Minador llegan en la fase de enemigos).
	"rescate": {"id": &"orion_9", "en": Vector3(150, -30, 300), "vida_jaula": 80.0,
		"guardias": [{"tipo": &"torreta", "cantidad": 3}], "dispersion": 35.0},
	"ruta_bot": {
		"normal": [
			{"p": Vector3(0, 0, 220)},
			{"disparar": &"rele_4"},
			{"disparar": &"rele_1"},
			{"disparar": &"baliza_3"},
			{"p": Vector3(60, 40, -80)},
			{"disparar": &"baliza_1"},
			{"disparar": &"rele_2"},
			{"disparar": &"baliza_2"},
			{"disparar": &"rele_3"},
			{"p": Vector3(-40, 120, -200)},
			{"p": Vector3(250, 0, -250)},
			{"p": Vector3(250, 0, -380)},
		],
		"explorar": [
			{"p": Vector3(0, -40, 200)},
			{"disparar": &"extractor_1"},
			{"coleccionable": 3},
			{"disparar": &"extractor_3"},
			{"disparar": &"extractor_2"},
			{"disparar": &"baliza_1"},
			{"p": Vector3(-150, 20, -220)},
			{"coleccionable": 2},
			{"p": Vector3(-150, 20, -415)},
			{"p": Vector3(-260, 20, -380)},
			{"p": Vector3(-250, 0, -150)},
			{"disparar": &"baliza_2"},
			{"p": Vector3(-380, -60, 400)},
			{"disparar": &"tunel_oeste"},
			{"p": Vector3(-380, -60, 220)},
			{"p": Vector3(-380, -60, 90)},
			{"p": Vector3(-300, -60, 100)},
			{"p": Vector3(-310, -60, 330)},
			{"coleccionable": 4},
			{"disparar": &"orion_9"},
			{"coleccionable": 5},
			{"disparar": &"baliza_3"},
			{"disparar": &"baliza_antigua"},
			{"p": Vector3(250, 0, -250)},
			{"p": Vector3(250, 0, -380)},
		],
	},
}

## Tramo 4 · Guiado corto por el campo de escombros hacia el crucero excavador (GDD 1 min; en gris ~25 s).
const ESCOMBROS: Dictionary = {
	"tipo": &"rail",
	"nombre": "M1_TRAMO_ESCOMBROS",
	# Fase 7: alargado hacia el minuto del GDD (antes 1200 m, ~25 s).
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -300), Vector3(40, 10, -650), Vector3(0, 0, -1000), Vector3(-50, -15, -1400),
		Vector3(30, 5, -1850), Vector3(-20, 10, -2300), Vector3(0, 0, -2750), Vector3(0, 0, -3000)],
	"velocidad": 48.0,
	"biomas": [{"desde": 0.0, "bioma": &"escombros_mineros"}, {"desde": 1100.0, "bioma": &"cinturon"},
		{"desde": 2100.0, "bioma": &"polvo_dorado"}],
	# Fase 7: punto(s) de control intermedio(s) (m del tronco): reaparecer no vuelve al inicio del raíl.
	"checkpoints": [1500.0],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 120,
	"asteroides_dentro": 22,
	"radio_fuera": Vector2(4.0, 16.0),
	"radio_dentro": Vector2(2.0, 4.0),
	"distancia_fuera": Vector2(35.0, 110.0),
	"inicio_obstaculos": 220.0,
	"adelanto": 280.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 150.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}]},
		{"d": 550.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"d": 950.0, "grupos": [{"tipo": &"torreta", "cantidad": 2}, {"tipo": &"caza", "cantidad": 2}]},
		{"d": 1350.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"d": 1750.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}]},
		{"d": 2100.0, "grupos": [{"tipo": &"caza", "cantidad": 3}, {"tipo": &"torreta", "cantidad": 2}]},
		{"d": 2500.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 3}, {"tipo": &"caza", "cantidad": 2}]},
	],
}

## Tramo 5 · Jefe: arena despejada alrededor del asteroide madre (jefe provisional).
const JEFE: Dictionary = {
	"tipo": &"arena",
	"nombre": "M1_TRAMO_JEFE",
	"distancia_entrada": 280.0,
	"forma": &"esfera",
	"radio": 400.0,
	"aviso_limite": 0.85,
	"limite_duro": 1.35,
	"asteroides": 40,
	"radio_asteroide": Vector2(8.0, 24.0),
	"hueco_centro": 220.0,
	"rocas_fuera": 1.2,
	"fin": &"jefe",
	"jefe": &"j1",
	"oleadas": [],
}

const DEFINICION: Dictionary = {
	"id": &"m1",
	"nombre": "MISION_M1",
	"entorno": ENTORNO,
	# v1.5: 1500 → 1650. Taladro-K7 rediseñado dura ~20 s más (B-060); la partida informativa en Pesadilla llegaba al jefe
	# a los 1463 s igual que en la v1.4 y se cortaba a media pelea (B-068).
	"tiempo_max_bot": 1650.0,
	"tramos": [LANZAMIENTO, BIFURCACION, CRATER, ESCOMBROS, JEFE],
	# v1.4 (DatosVidas): puntos de control solo en momentos clave: la zona abierta (mitad de misión) y antes del jefe.
	"puntos_control": [2, 4],
}
