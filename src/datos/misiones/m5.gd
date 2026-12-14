class_name DatosMisionM5
extends RefCounted
## Misión 5 · Vientre de Hierro (GDD §7, §12.2): interior de la nave nodriza La Fragua.
## Usa el catálogo completo de 10 enemigos y prepara el duelo contra Damián Krane.

const ENTORNO: Dictionary = {
	# GDD §12.2: techo mecánico (#12141A), ambiental oscuro (#262A36), luz de hornos (#FF8C42), humo industrial.
	"cielo_arriba": Color(0.071, 0.078, 0.102),
	"cielo_horizonte": Color(0.149, 0.165, 0.212),
	"suelo": Color(0.14, 0.05, 0.02),
	"luz_color": Color(1.0, 0.549, 0.259),
	"luz_energia": 1.4,
	"luz_rotacion": Vector3(-25.0, 95.0, 0.0),
	"niebla_color": Color(0.26, 0.16, 0.12),
	"niebla_densidad": 0.0010,
	"glow_intensidad": 1.2,
	# Fase 4A: interior de la nodriza: techo mecánico, sin estrellas; luz de hornos sin sombras (los techos la taparían).
	"mundo": &"nodriza",
	"semilla_mundo": 505,
	"luz_sombras": false,
	"ambiente_energia": 0.55,
	"bloom": 0.3,
	"niebla_volumetrica": 0.008,
	"relleno_color": Color(0.15, 0.16, 0.21),
	"relleno_energia": 0.5,
	"roca_color": Color(0.20, 0.21, 0.25),
	"contraste": 1.08,
	"cielo": {"estrellas": 0.0, "nebulosa_a": Color(0.30, 0.05, 0.05), "nebulosa_b": Color(0.10, 0.10, 0.14), "nebulosa": 0.2,
		"sol_fuerza": 0.0},
}

## Tramo 1 · Brecha en el casco y carrera por la línea de ensamblaje.
const LINEA_ENSAMBLAJE: Dictionary = {
	"tipo": &"rail",
	"nombre": "M5_TRAMO_ENSAMBLAJE",
	# Fase 7: alargado hacia los 2,5 min del GDD (antes terminaba en -3600 m, ~68 s).
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -500), Vector3(115, 25, -1040), Vector3(85, -35, -1600),
		Vector3(-95, 15, -2160), Vector3(-60, 40, -2720), Vector3(40, -20, -3250), Vector3(110, 20, -3800),
		Vector3(30, 35, -4350), Vector3(-70, -10, -4900), Vector3(0, 0, -5350), Vector3(0, 0, -5600)],
	"velocidad": 54.0,
	# v1.4 · CORREDOR: biomas por distancia (ver datos/corredor.gd).
	"biomas": [{"desde": 0.0, "bioma": &"nodriza_casco"}, {"desde": 1900.0, "bioma": &"nodriza_talleres"},
		{"desde": 3900.0, "bioma": &"nodriza_conductos"}],
	# Fase 7: punto(s) de control intermedio(s) (m del tronco): reaparecer no vuelve al inicio del raíl.
	"checkpoints": [2800.0],
	"factor_turbo": 1.708,
	"factor_freno": 0.5,
	"asteroides_fuera": 0,
	"asteroides_dentro": 30,
	"radio_fuera": Vector2(8.0, 32.0),
	"radio_dentro": Vector2(2.5, 5.0),
	"distancia_fuera": Vector2(45.0, 160.0),
	"inicio_obstaculos": 260.0,
	"adelanto": 300.0,
	"retirar_atras": 140.0,
	"oleadas": [
		{"d": 150.0, "grupos": [{"tipo": &"caza", "cantidad": 4}]},
		{"d": 500.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}, {"tipo": &"enjambre", "cantidad": 6}]},
		{"d": 860.0, "grupos": [{"tipo": &"interceptor", "cantidad": 3}]},
		{"d": 1220.0, "grupos": [{"tipo": &"minador", "cantidad": 2}, {"tipo": &"kamikaze", "cantidad": 3}]},
		{"d": 1580.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"canonera", "cantidad": 1}]},
		{"d": 1940.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 2300.0, "grupos": [{"tipo": &"fragata", "cantidad": 1}]},
		{"d": 2660.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"interceptor", "cantidad": 2}]},
		{"d": 2980.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}, {"tipo": &"kamikaze", "cantidad": 4}]},
		{"d": 3240.0, "grupos": [{"tipo": &"canonera", "cantidad": 2}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 3600.0, "grupos": [{"tipo": &"interceptor", "cantidad": 3}, {"tipo": &"enjambre", "cantidad": 5}]},
		{"d": 4000.0, "grupos": [{"tipo": &"minador", "cantidad": 2}, {"tipo": &"caza", "cantidad": 3}]},
		{"d": 4400.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"kamikaze", "cantidad": 4}]},
		{"d": 4800.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}, {"tipo": &"interceptor", "cantidad": 2}]},
		{"d": 5200.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"enjambre", "cantidad": 6}]},
	],
}

## Tramo 2 · Bifurcación: Línea de Fundición (portal izquierdo, paredes, Núcleo #1) vs Depósito de Ensamblaje (portal derecho).
const BIFURCACION: Dictionary = {
	"tipo": &"rail",
	"nombre": "M5_TRAMO_BIFURCACION",
	"puntos": [Vector3(0, 0, 0), Vector3(0, 0, -320)],
	"velocidad": 54.0,
	"biomas": [{"desde": 0.0, "bioma": &"nodriza_casco"}, {"desde": 1000.0, "bioma": &"nodriza_conductos"},
		{"desde": 2900.0, "bioma": &"nodriza_talleres"}],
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
		{"d": 60.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}]},
		{"tras_union": 90.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"espectro", "cantidad": 2}]},
	],
	"bifurcacion": {
		"ramas": [
			{"id": &"fundicion", "lado": -1, "nombre": "M5_RUTA_FUNDICION",
				"puntos": [Vector3(-60, 45, -700), Vector3(-145, 105, -1120), Vector3(-120, 85, -1550), Vector3(-50, 35, -1930)],
				"paredes": true,
				"oleadas": [
					{"d": 180.0, "grupos": [{"tipo": &"torreta", "cantidad": 3}]},
					{"d": 560.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}]},
					{"d": 1000.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"caza", "cantidad": 3}]},
				],
				"coleccionables": [{"indice": 1, "d": 700.0, "x": 4.0, "y": -3.0}]},
			{"id": &"deposito", "lado": 1, "nombre": "M5_RUTA_DEPOSITO",
				"puntos": [Vector3(60, -45, -700), Vector3(145, -105, -1120), Vector3(120, -85, -1550), Vector3(50, -35, -1930)],
				"paredes": false,
				"oleadas": [
					{"d": 140.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"interceptor", "cantidad": 2}]},
					{"d": 520.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"minador", "cantidad": 2}]},
					{"d": 920.0, "grupos": [{"tipo": &"fragata", "cantidad": 1}]},
					{"d": 1280.0, "grupos": [{"tipo": &"enjambre", "cantidad": 8}]},
				],
				"coleccionables": []},
		],
		"despues": [Vector3(0, 0, -2320), Vector3(0, 0, -2650)],
	},
}

## Tramo 3 · Zona Abierta Grande: Gran Hangar de Ensamblaje (1400 × 450 × 1200 m).
const GRAN_HANGAR: Dictionary = {
	"tipo": &"arena",
	"nombre": "M5_TRAMO_HANGAR",
	"zona_abierta": true,
	"distancia_entrada": 450.0,
	"forma": &"caja",
	"tamano": Vector3(1400.0, 450.0, 1200.0),
	"aviso_limite": 0.85,
	"limite_duro": 1.3,
	"asteroides": 16,
	"radio_asteroide": Vector2(6.0, 24.0),
	"hueco_centro": 70.0,
	"rocas_fuera": 0.95,
	"gigantes": [Vector4(-380, -20, -140, 105), Vector4(380, -20, -140, 105), Vector4(0, -10, -270, 95), Vector4(340, 20, 250, 85)],
	"fin": &"salida",
	"salida": {"en": Vector3(260, 10, -450), "dir": Vector3(0, 0, -1), "radio": 32.0},
	"blancos": [
		{"id": &"cerrojo_1", "tipo": &"baliza", "en": Vector3(-180, 40, -220), "vida": 200.0, "tamano": 8.5},
		{"id": &"cerrojo_2", "tipo": &"baliza", "en": Vector3(180, 40, -220), "vida": 200.0, "tamano": 8.5},
		{"id": &"cerrojo_3", "tipo": &"baliza", "en": Vector3(-170, -50, 60), "vida": 200.0, "tamano": 8.5},
		{"id": &"cerrojo_4", "tipo": &"baliza", "en": Vector3(170, -50, 60), "vida": 200.0, "tamano": 8.5},
		{"id": &"linea_1", "tipo": &"extractor", "en": Vector3(-240, 70, 260), "vida": 140.0, "tamano": 8.0},
		{"id": &"linea_2", "tipo": &"extractor", "en": Vector3(0, 95, 160), "vida": 140.0, "tamano": 8.0},
		{"id": &"linea_3", "tipo": &"extractor", "en": Vector3(180, 80, 240), "vida": 140.0, "tamano": 8.0},
	],
	"objetivos": [
		{"id": &"cerrojos", "texto": "M5_OBJ_CERROJOS", "blancos": [&"cerrojo_1", &"cerrojo_2", &"cerrojo_3", &"cerrojo_4"], "opcional": false},
		{"id": &"lineas", "texto": "M5_OBJ_LINEAS", "blancos": [&"linea_1", &"linea_2", &"linea_3"], "opcional": true},
		# v1.2 · Opcional de cacería: un mensajero (as) sale huyendo; si lo derribas antes de que escape, bono y créditos.
		{"id": &"caceria", "texto": "OBJ_CACERIA_AS", "blancos": [&"presa"], "opcional": true,
			"presa": {"nivel": &"as", "aparece": 80.0}},
	],
	"oleadas": [
		{"cuando": &"inicio", "retraso": 3.0, "grupos": [{"tipo": &"vesper", "cantidad": 1, "en": Vector3(0, 20, -40), "dispersion": 120.0}, {"tipo": &"espectro", "cantidad": 1, "en": Vector3(0, 20, -40), "dispersion": 120.0}, {"tipo": &"caza", "cantidad": 4, "en": Vector3(0, 0, 40), "dispersion": 130.0}]},
		{"cuando": &"tiempo", "t": 45.0, "grupos": [{"tipo": &"minador", "cantidad": 2}, {"tipo": &"enjambre", "cantidad": 7}]},
		{"cuando": &"evento", "evento": &"cerrojo_1", "retraso": 1.0, "grupos": [{"tipo": &"fragata", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		# v1.2 · VESPER (oleada de entrada, con un Espectro de escolta) vuelve y esta vez se le derriba de verdad;
		# combinaciones de los nuevos.
		{"cuando": &"evento", "evento": &"cerrojo_2", "retraso": 1.0, "grupos": [{"tipo": &"francotirador", "cantidad": 1}, {"tipo": &"canonera", "cantidad": 1}, {"tipo": &"portador", "cantidad": 1}]},
		{"cuando": &"evento", "evento": &"cerrojo_3", "retraso": 1.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"kamikaze", "cantidad": 3}]},
		{"cuando": &"tiempo", "t": 130.0, "grupos": [{"tipo": &"ariete", "cantidad": 1}, {"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"enjambre", "cantidad": 4}]},
	],
	"patrullas": [
		{"cuando": &"inicio", "retraso": 4.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}]},
		{"cuando": &"despejada", "retraso": 25.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"caza", "cantidad": 3}]},
		{"cuando": &"despejada", "retraso": 25.0, "grupos": [{"tipo": &"canonera", "cantidad": 1}, {"tipo": &"kamikaze", "cantidad": 3}]},
	],
	"secretos": [
		# (1) Túnel de mantenimiento tras la grúa norte hacia sala de prototipos (Núcleo #3).
		{"id": &"tunel_prototipos", "tipo": &"tunel", "en": Vector3(-250, 60, -390), "dir": Vector3(1, 0, 0),
			"ancho": 48.0, "alto": 40.0, "largo": 140.0, "compuerta": 150.0, "recompensa": {"recogible": &"sobrecarga"}},
		# (2) Interior hueco de la fragata en construcción central (entrada por popa: EMP + 350 cr).
		{"id": &"popa_fragata", "tipo": &"cueva", "en": Vector3(0, -110, -20), "dir": Vector3(0, 0, -1),
			"ancho": 50.0, "alto": 42.0, "largo": 110.0, "recompensa": {"recogible": &"emp", "creditos": 350}},
		# (3) Bóveda de archivos con registro de Vector Zero.
		{"id": &"boveda_archivos", "tipo": &"contenedor", "en": Vector3(480, 70, -360), "golpes": 4, "tamano": 7.5,
			"recompensa": {"creditos": 300}},
	],
	"coleccionables": [
		{"indice": 2, "en": Vector3(0, 150, -120)},
		{"indice": 3, "en": Vector3(-250, 60, -390)},
		{"indice": 4, "en": Vector3(450, 70, -340)},
		{"indice": 5, "en": Vector3(240, 20, -380)},
	],
	# Piloto Cero-4 (Hélice) retenido en la galería oeste.
	"rescate": {"id": &"cero_4", "en": Vector3(-430, -30, 280), "vida_jaula": 110.0,
		"guardias": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"torreta", "cantidad": 2}], "dispersion": 40.0},
	"ruta_bot": {
		"normal": [
			{"p": Vector3(0, 0, 250)},
			{"disparar": &"cerrojo_4"},
			{"disparar": &"cerrojo_3"},
			{"disparar": &"cerrojo_1"},
			{"disparar": &"cerrojo_2"},
			{"p": Vector3(130, 30, -400)},
			{"p": Vector3(260, 10, -450)},
		],
		"explorar": [
			{"p": Vector3(0, 30, 260)},
			{"disparar": &"linea_2"},
			{"disparar": &"linea_3"},
			{"disparar": &"cerrojo_4"},
			{"disparar": &"linea_1"},
			{"disparar": &"cero_4"},
			{"disparar": &"cerrojo_3"},
			{"p": Vector3(0, -110, 100)},
			{"p": Vector3(0, -110, -20)},
			{"p": Vector3(0, -110, -135)},
			{"coleccionable": 2},
			{"disparar": &"cerrojo_1"},
			{"p": Vector3(-440, 60, -390)},
			{"disparar": &"tunel_prototipos"},
			{"coleccionable": 3},
			{"p": Vector3(-110, 60, -390)},
			{"disparar": &"cerrojo_2"},
			{"coleccionable": 4},
			{"disparar": &"boveda_archivos"},
			{"coleccionable": 5},
			{"p": Vector3(260, 10, -450)},
		],
	},
}

## Tramo 4 · Ascenso por el conducto de fibra cuántica hacia la cámara del trono mecánico.
const CONDUCTO_CUANTICO: Dictionary = {
	"tipo": &"rail",
	"nombre": "M5_TRAMO_CONDUCTO",
	# Fase 7: alargado hacia el minuto del GDD (antes 1450 m, ~27 s).
	"puntos": [Vector3(0, 0, 0), Vector3(0, 25, -360), Vector3(45, 70, -740), Vector3(-35, 45, -1120), Vector3(20, 75, -1500),
		Vector3(-25, 40, -1900), Vector3(0, 10, -2250), Vector3(0, 0, -2450)],
	"velocidad": 55.0,
	"biomas": [{"desde": 0.0, "bioma": &"nodriza_conductos"}, {"desde": 900.0, "bioma": &"nodriza_talleres"},
		{"desde": 1800.0, "bioma": &"nodriza_casco"}],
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
		{"d": 150.0, "grupos": [{"tipo": &"espectro", "cantidad": 2}, {"tipo": &"torreta", "cantidad": 2}]},
		{"d": 540.0, "grupos": [{"tipo": &"portador", "cantidad": 1}, {"tipo": &"kamikaze", "cantidad": 3}]},
		{"d": 940.0, "grupos": [{"tipo": &"espectro", "cantidad": 3}]},
		{"d": 1300.0, "grupos": [{"tipo": &"interceptor", "cantidad": 2}, {"tipo": &"caza", "cantidad": 2}]},
		{"d": 1700.0, "grupos": [{"tipo": &"kamikaze", "cantidad": 4}, {"tipo": &"torreta", "cantidad": 2}]},
		{"d": 2050.0, "grupos": [{"tipo": &"enjambre", "cantidad": 6}]},
	],
}

## Tramo 5 · Jefe 5: Ónix-V «Águila Negra» (Capitán Damián Krane).
const JEFE: Dictionary = {
	"tipo": &"arena",
	"nombre": "M5_TRAMO_JEFE",
	"distancia_entrada": 310.0,
	"forma": &"esfera",
	"radio": 440.0,
	"aviso_limite": 0.85,
	"limite_duro": 1.35,
	"asteroides": 0,
	"radio_asteroide": Vector2(8.0, 24.0),
	"hueco_centro": 240.0,
	"rocas_fuera": 1.2,
	"fin": &"jefe",
	"jefe": &"j5",
	"oleadas": [],
}

const DEFINICION: Dictionary = {
	"id": &"m5",
	"nombre": "MISION_M5",
	"entorno": ENTORNO,
	# v1.4 · TRAMOS: en vuelo libre el bot inmortal tarda ~5 min más (1800-1900 s medidos; antes 1190 s).
	"tiempo_max_bot": 2400.0,
	"tramos": [LINEA_ENSAMBLAJE, BIFURCACION, GRAN_HANGAR, CONDUCTO_CUANTICO, JEFE],
	# v1.4 (DatosVidas): puntos de control solo en momentos clave: la zona abierta (mitad de misión) y antes del jefe.
	"puntos_control": [2, 4],
}
