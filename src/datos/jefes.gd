class_name DatosJefes
extends RefCounted
## Los 6 jefes (GDD §7) para jefes/jefe.gd. Vida de las partes según el GDD; el resto (tiempos, velocidades, daños de
## los patrones) es ajuste propio. Todo ataque lleva "aviso" >= 0,4 s. Coordenadas ("en", "puntos") en metros, locales
## a la arena (centro y rumbo de llegada; el jugador entra por +Z).
##
## Claves de un jefe:
##   nombre, nombres_fase (opcional: claves tr del HUD), visual (Modelos), anillos (radios decorativos del rotor),
##   fases [umbral F2, umbral F3] por fracción de vida total, nucleo_desde_fase, exposicion (por fase: {ciclo, abierto}),
##   fase_por_partes {grupo, cantidad, fase}, movimiento (por fase: modo orbitar|anclado|duelo + parámetros),
##   giro_rotor / apertura_rotor (por fase), giro_cuerpo (rad/s hacia el jugador), regreso (1/s), limite_embestida (m),
##   puntos (destinos de salto), esquiva_sin_fijar (fases con barrel roll defensivo), partes, pausa (s entre ataques
##   por fase, ÷ cadencia de la dificultad), patrones (ataques posibles por fase), ataques.
##
## Partes: id, grupo, vida, radio, en, visual, nucleo, rotor (cuelga del rotor), suelta_en_fase.
## Ataques (tipo): abanico (tiros, apertura, velocidad, dano, salvas, intervalo, vertical) · radial (tiros, velocidad,
##   dano, salvas, intervalo, desfase, plano) · misiles (cantidad, dano, velocidad, giro, vida) · interceptables
##   (enemigo, cantidad, dispersion) · invocar (enemigo, cantidad, maximo) · rayo (modo seguir|girar|barrer, cantidad,
##   duracion, dps, alcance, ancho, giro, arco) · onda (salvas, intervalo, velocidad, radio_max, dano, grosor, alto,
##   tiron) · embestida (velocidad, duracion, dano, radio, sobrecalentado) · salto (viaje, luego).
##   Todos: aviso (s), desde (grupo de partes | cuerpo | nucleo), sonido (opcional).

## v1.5 · Avisos legibles: sonido propio de cada tipo de ataque (si el ataque no trae "sonido") y texto de la alerta del
## HUD (clave tr). El copiloto dice los de DatosCopiloto.JEFE_ATAQUES.
const SONIDO_AVISO: Dictionary = {&"rayo": &"aviso_francotirador", &"embestida": &"aviso_ariete", &"misiles": &"alerta_misil",
	&"invocar": &"aviso_divisor", &"interceptables": &"aviso_interferencia"}
const TEXTO_AVISO: Dictionary = {&"abanico": "JEFE_ATQ_ABANICO", &"radial": "JEFE_ATQ_RADIAL", &"misiles": "JEFE_ATQ_MISILES",
	&"interceptables": "JEFE_ATQ_INTERCEPTABLES", &"invocar": "JEFE_ATQ_INVOCAR", &"rayo": "JEFE_ATQ_RAYO", &"onda": "JEFE_ATQ_ONDA",
	&"embestida": "JEFE_ATQ_EMBESTIDA", &"salto": "JEFE_ATQ_SALTO", &"nucleo": "JEFE_ATQ_NUCLEO"}
## Tipos peligrosos: su alerta sale en rojo (los demás, en naranja).
const AVISO_GRAVE: Array[StringName] = [&"embestida", &"rayo", &"onda", &"salto"]

const JEFES: Dictionary = {
	# JEFE 1 · TALADRO-K7 «PERFORADOR»: excavadora acorazada que orbita el asteroide madre.
	# v1.5 (B-060): era el jefe más corto con diferencia (el bot lo tumbaba en 6 s de fuego) y no tenía nada propio. Ahora
	# cada fase tiene su firma: F1 EXCAVACIÓN (el rayo de taladro que barre desde los brazos), F2 BATERÍAS EN LÍNEA (se
	# entierra y reaparece en otro punto con anillos; el núcleo solo se abre a ratos) y F3 SOBRECARGA (embestida más
	# rápida, lluvia de esquirlas radial y dos haces que giran). Orbita más cerca y más deprisa en cada fase.
	&"j1": {
		"nombre": "JEFE_J1",
		"nombres_fase": ["JEFE_J1_F1", "JEFE_J1_F2", "JEFE_J1_F3"],
		"visual": &"jefe_j1",
		"fases": [0.66, 0.33],
		"nucleo_desde_fase": 3,
		"exposicion": [{}, {"ciclo": 9.0, "abierto": 4.0}, {}],
		"movimiento": [
			{"modo": &"orbitar", "radio": 108.0, "velocidad": 0.19, "altura": 26.0},
			{"modo": &"orbitar", "radio": 98.0, "velocidad": 0.25, "altura": 32.0},
			{"modo": &"orbitar", "radio": 88.0, "velocidad": 0.31, "altura": 22.0},
		],
		"giro_cuerpo": 0.9,
		"regreso": 1.4,
		"limite_embestida": 360.0,
		# Puntos donde reaparece tras enterrarse (F2), sobre su órbita.
		"puntos": [Vector3(0.0, 24.0, -98.0), Vector3(85.0, 10.0, 49.0), Vector3(-85.0, 10.0, 49.0)],
		"partes": [
			{"id": &"brazo_izq", "grupo": &"brazo", "vida": 300.0, "radio": 4.5, "en": Vector3(-9.0, 0.0, -18.0), "visual": &"parte_brazo"},
			{"id": &"brazo_der", "grupo": &"brazo", "vida": 300.0, "radio": 4.5, "en": Vector3(9.0, 0.0, -18.0), "visual": &"parte_brazo"},
			{"id": &"bateria_izq", "grupo": &"bateria", "vida": 240.0, "radio": 3.8, "en": Vector3(-5.0, 6.5, 6.0), "visual": &"parte_bateria"},
			{"id": &"bateria_der", "grupo": &"bateria", "vida": 240.0, "radio": 3.8, "en": Vector3(5.0, 6.5, 6.0), "visual": &"parte_bateria"},
			{"id": &"nucleo", "vida": 700.0, "radio": 5.0, "en": Vector3(0.0, 6.0, -4.0), "nucleo": true},
		],
		"pausa": [1.8, 1.5, 1.1],
		"patrones": [[&"plasma", &"rocas", &"taladro"], [&"misiles", &"anillos", &"drones", &"madriguera"],
			[&"embestida", &"esquirlas", &"haces_gemelos", &"rocas"]],
		"ataques": {
			# F1 · EXCAVACIÓN: ráfagas de plasma y rocas destruibles desde los brazos, y el rayo de taladro que barre en arco
			# (línea guía 1 s: se esquiva subiendo o bajando).
			&"plasma": {"tipo": &"abanico", "aviso": 0.6, "desde": &"brazo", "tiros": 5, "apertura": 0.1, "velocidad": 135.0,
				"dano": 12.0, "salvas": 3, "intervalo": 0.38},
			&"rocas": {"tipo": &"interceptables", "aviso": 0.6, "desde": &"brazo", "enemigo": &"roca_jefe", "cantidad": 3,
				"dispersion": 0.3},
			&"taladro": {"tipo": &"rayo", "aviso": 1.0, "desde": &"brazo", "modo": &"barrer", "arco": 1.3, "duracion": 2.0,
				"dps": 24.0, "alcance": 420.0, "ancho": 3.0},
			# F2 · BATERÍAS EN LÍNEA: misiles y Drones Aguijón desde las baterías, anillos expansivos, y se entierra para
			# reaparecer en otro punto de la órbita soltando anillos (la sombra marca dónde sale).
			&"misiles": {"tipo": &"misiles", "aviso": 0.8, "desde": &"bateria", "cantidad": 4, "dano": 18.0, "velocidad": 70.0,
				"giro": 1.4, "vida": 6.0},
			&"anillos": {"tipo": &"onda", "aviso": 0.7, "desde": &"nucleo", "salvas": 2, "intervalo": 0.9, "velocidad": 70.0,
				"radio_max": 320.0, "dano": 16.0, "grosor": 4.0, "alto": 7.0},
			&"drones": {"tipo": &"invocar", "aviso": 0.6, "desde": &"bateria", "enemigo": &"caza", "cantidad": 2, "maximo": 4},
			&"madriguera": {"tipo": &"salto", "aviso": 0.9, "viaje": 0.8, "profundidad": 45.0, "luego": &"anillos"},
			# F3 · SOBRECARGA: embestida (aviso rojo 1,1 s) con sobrecalentamiento, lluvia de esquirlas radial desde el núcleo
			# y dos haces que giran alrededor del casco.
			&"embestida": {"tipo": &"embestida", "aviso": 1.1, "velocidad": 58.0, "duracion": 2.0, "dano": 30.0, "radio": 16.0,
				"sobrecalentado": 3.0},
			&"esquirlas": {"tipo": &"radial", "aviso": 0.7, "desde": &"nucleo", "tiros": 12, "velocidad": 100.0, "dano": 10.0,
				"salvas": 3, "intervalo": 0.5, "desfase": 0.24},
			&"haces_gemelos": {"tipo": &"rayo", "aviso": 1.0, "desde": &"cuerpo", "modo": &"girar", "cantidad": 2, "duracion": 3.0,
				"giro": 0.5, "dps": 24.0, "alcance": 400.0, "ancho": 3.0},
		},
	},
	# JEFE 2 · ARÁCNEA-M4 «CENTINELA DE PRESA»: andador anclado a la presa, salta entre pilares y baja al puente.
	&"j2": {
		"nombre": "JEFE_J2",
		"visual": &"jefe_j2",
		"fases": [0.66, 0.33],
		"nucleo_desde_fase": 2,
		# Al caer 2 patas desciende al puente inferior (F3).
		"fase_por_partes": {"grupo": &"pata", "cantidad": 2, "fase": 3},
		"movimiento": [
			{"modo": &"anclado", "en": Vector3(0.0, 40.0, -150.0)},
			{"modo": &"anclado", "en": Vector3(-120.0, 30.0, -120.0)},
			{"modo": &"anclado", "en": Vector3(0.0, -50.0, -90.0)},
		],
		"puntos": [Vector3(-120.0, 30.0, -120.0), Vector3(0.0, 55.0, -170.0), Vector3(120.0, 30.0, -120.0)],
		"giro_cuerpo": 0.7,
		"regreso": 1.0,
		"partes": [
			{"id": &"pata_1", "grupo": &"pata", "vida": 130.0, "radio": 4.0, "en": Vector3(-16.0, -6.0, -12.0), "visual": &"parte_brazo"},
			{"id": &"pata_2", "grupo": &"pata", "vida": 130.0, "radio": 4.0, "en": Vector3(16.0, -6.0, -12.0), "visual": &"parte_brazo"},
			{"id": &"pata_3", "grupo": &"pata", "vida": 130.0, "radio": 4.0, "en": Vector3(-16.0, -6.0, 12.0), "visual": &"parte_brazo"},
			{"id": &"pata_4", "grupo": &"pata", "vida": 130.0, "radio": 4.0, "en": Vector3(16.0, -6.0, 12.0), "visual": &"parte_brazo"},
			{"id": &"visor", "grupo": &"visor", "vida": 200.0, "radio": 4.2, "en": Vector3(0.0, 6.0, -18.0), "visual": &"parte_canon"},
			{"id": &"nucleo", "vida": 480.0, "radio": 5.0, "en": Vector3(0.0, -2.0, 4.0), "nucleo": true},
		],
		"pausa": [2.4, 2.0, 1.5],
		"patrones": [[&"plasma", &"morteros"], [&"salto_termico", &"plasma"], [&"pulsos", &"kamikazes", &"plasma"]],
		"ataques": {
			&"plasma": {"tipo": &"abanico", "aviso": 0.6, "desde": &"visor", "tiros": 7, "apertura": 0.09, "velocidad": 135.0,
				"dano": 12.0, "salvas": 2, "intervalo": 0.45},
			# Morteros lentos (interceptables).
			&"morteros": {"tipo": &"interceptables", "aviso": 0.7, "desde": &"pata", "enemigo": &"roca_jefe", "cantidad": 4,
				"dispersion": 0.5},
			# F2: salta a otro pilar (destino marcado) y barre con el rayo térmico horizontal (guía naranja 1,0 s).
			&"salto_termico": {"tipo": &"salto", "aviso": 0.8, "viaje": 0.9, "luego": &"rayo_termico"},
			&"rayo_termico": {"tipo": &"rayo", "aviso": 1.0, "desde": &"visor", "modo": &"barrer", "arco": 1.4, "duracion": 1.6,
				"dps": 28.0, "alcance": 520.0, "ancho": 3.0},
			# F3: pulsos concéntricos rápidos y Kamikazes Brasa.
			&"pulsos": {"tipo": &"onda", "aviso": 0.6, "desde": &"nucleo", "salvas": 3, "intervalo": 0.5, "velocidad": 110.0,
				"radio_max": 300.0, "dano": 14.0, "grosor": 3.5, "alto": 8.0},
			&"kamikazes": {"tipo": &"invocar", "aviso": 0.6, "desde": &"cuerpo", "enemigo": &"kamikaze", "cantidad": 2, "maximo": 3},
		},
	},
	# JEFE 3 · BASTIÓN ORBITAL «CORONA-IX»: fortaleza de anillos contra-rotatorios en el centro de la arena.
	&"j3": {
		"nombre": "JEFE_J3",
		"visual": &"jefe_j3",
		"anillos": [44.0, 28.0],
		"fases": [0.66, 0.33],
		"nucleo_desde_fase": 3,
		"movimiento": [
			{"modo": &"anclado", "en": Vector3(0.0, 0.0, -40.0)},
			{"modo": &"anclado", "en": Vector3(0.0, 0.0, -40.0)},
			{"modo": &"anclado", "en": Vector3(0.0, 0.0, -40.0)},
		],
		"giro_rotor": [0.35, 0.2, 0.5],
		"giro_cuerpo": 0.4,
		"regreso": 1.0,
		"partes": [
			{"id": &"generador_1", "grupo": &"generador", "vida": 160.0, "radio": 5.0, "en": Vector3(44.0, 0.0, 0.0), "rotor": true, "visual": &"parte_generador"},
			{"id": &"generador_2", "grupo": &"generador", "vida": 160.0, "radio": 5.0, "en": Vector3(-22.0, 0.0, 38.1), "rotor": true, "visual": &"parte_generador"},
			{"id": &"generador_3", "grupo": &"generador", "vida": 160.0, "radio": 5.0, "en": Vector3(-22.0, 0.0, -38.1), "rotor": true, "visual": &"parte_generador"},
			{"id": &"canon_1", "grupo": &"canon", "vida": 150.0, "radio": 4.0, "en": Vector3(-28.0, 6.0, 0.0), "rotor": true, "visual": &"parte_canon"},
			{"id": &"canon_2", "grupo": &"canon", "vida": 150.0, "radio": 4.0, "en": Vector3(14.0, 6.0, -24.2), "rotor": true, "visual": &"parte_canon"},
			{"id": &"canon_3", "grupo": &"canon", "vida": 150.0, "radio": 4.0, "en": Vector3(14.0, 6.0, 24.2), "rotor": true, "visual": &"parte_canon"},
			{"id": &"nucleo", "vida": 560.0, "radio": 7.0, "en": Vector3(0.0, 2.0, 0.0), "nucleo": true},
		],
		"pausa": [2.4, 2.2, 1.8],
		"patrones": [[&"cortina", &"pulso_canones"], [&"cruz", &"canoneras", &"pulso_canones"], [&"gravedad", &"salva", &"cortina"]],
		"ataques": {
			# F1: cortinas rotatorias de láser desde el anillo exterior.
			&"cortina": {"tipo": &"radial", "aviso": 0.6, "desde": &"generador", "tiros": 14, "velocidad": 110.0, "dano": 10.0,
				"salvas": 3, "intervalo": 0.45, "desfase": 0.15},
			&"pulso_canones": {"tipo": &"abanico", "aviso": 0.6, "desde": &"canon", "tiros": 3, "apertura": 0.06,
				"velocidad": 150.0, "dano": 14.0, "salvas": 2, "intervalo": 0.4},
			# F2: rayos en cruz (aviso 0,9 s) y Cañoneras por las escotillas.
			&"cruz": {"tipo": &"rayo", "aviso": 0.9, "desde": &"cuerpo", "modo": &"girar", "cantidad": 4, "duracion": 3.5,
				"giro": 0.35, "dps": 26.0, "alcance": 420.0, "ancho": 3.0},
			&"canoneras": {"tipo": &"invocar", "aviso": 0.7, "desde": &"canon", "enemigo": &"canonera", "cantidad": 1, "maximo": 2},
			# F3: núcleo expuesto, ondas gravitatorias (tiran hacia adentro; el turbo las vence) y salvas de 6 misiles.
			&"gravedad": {"tipo": &"onda", "aviso": 0.8, "desde": &"nucleo", "salvas": 2, "intervalo": 1.2, "velocidad": 55.0,
				"radio_max": 360.0, "dano": 14.0, "grosor": 5.0, "alto": 0.0, "tiron": 9.0},
			&"salva": {"tipo": &"misiles", "aviso": 0.8, "desde": &"nucleo", "cantidad": 6, "dano": 16.0, "velocidad": 72.0,
				"giro": 1.4, "vida": 6.0},
		},
	},
	# JEFE 4 · LEVIATÁN ATMOSFÉRICO «TEMPESTAD-04»: serpiente que cruza el ojo, se sumerge y emerge, y cierra su órbita.
	&"j4": {
		"nombre": "JEFE_J4",
		"visual": &"jefe_j4",
		"fases": [0.66, 0.33],
		"nucleo_desde_fase": 2,
		"movimiento": [
			{"modo": &"orbitar", "radio": 170.0, "velocidad": 0.2, "altura": 40.0},
			{"modo": &"anclado", "en": Vector3(0.0, 0.0, -200.0)},
			{"modo": &"orbitar", "radio": 80.0, "velocidad": 0.45, "altura": 15.0},
		],
		"puntos": [Vector3(200.0, 20.0, -60.0), Vector3(-200.0, -20.0, -60.0), Vector3(0.0, 60.0, -220.0), Vector3(0.0, -50.0, 120.0)],
		"giro_cuerpo": 0.9,
		"regreso": 1.4,
		"limite_embestida": 360.0,
		"partes": [
			{"id": &"nodo_1", "grupo": &"nodo", "vida": 180.0, "radio": 4.0, "en": Vector3(0.0, 7.0, 18.0), "visual": &"parte_bateria"},
			{"id": &"nodo_2", "grupo": &"nodo", "vida": 180.0, "radio": 4.0, "en": Vector3(0.0, 7.0, 6.0), "visual": &"parte_bateria"},
			{"id": &"nodo_3", "grupo": &"nodo", "vida": 180.0, "radio": 4.0, "en": Vector3(0.0, 7.0, -6.0), "visual": &"parte_bateria"},
			{"id": &"nodo_4", "grupo": &"nodo", "vida": 180.0, "radio": 4.0, "en": Vector3(0.0, 7.0, -18.0), "visual": &"parte_bateria"},
			{"id": &"mandibula", "grupo": &"mandibula", "vida": 265.0, "radio": 5.0, "en": Vector3(0.0, -3.0, -34.0), "visual": &"parte_canon"},
			{"id": &"nucleo", "vida": 770.0, "radio": 6.0, "en": Vector3(0.0, 2.0, -26.0), "nucleo": true},
		],
		"pausa": [2.4, 2.0, 1.6],
		"patrones": [[&"espectros", &"chispas"], [&"emerger", &"chispas"], [&"esferas", &"embestida", &"chispas"]],
		"ataques": {
			# F1: suelta Cazas Espectro y ráfagas eléctricas desde los nodos.
			&"espectros": {"tipo": &"invocar", "aviso": 0.7, "desde": &"nodo", "enemigo": &"espectro", "cantidad": 2, "maximo": 2},
			&"chispas": {"tipo": &"abanico", "aviso": 0.6, "desde": &"nodo", "tiros": 3, "apertura": 0.08, "velocidad": 140.0,
				"dano": 11.0, "salvas": 2, "intervalo": 0.4},
			# F2: se sumerge en las nubes y emerge donde avisa el relámpago rojo (1,0 s) con un abanico eléctrico.
			&"emerger": {"tipo": &"salto", "aviso": 1.0, "viaje": 0.8, "luego": &"abanico_electrico"},
			&"abanico_electrico": {"tipo": &"abanico", "aviso": 0.5, "desde": &"mandibula", "tiros": 9, "apertura": 0.08,
				"velocidad": 140.0, "dano": 13.0, "salvas": 3, "intervalo": 0.35},
			# F3: órbita cerrada, esferas voltaicas destruibles y embestidas.
			&"esferas": {"tipo": &"interceptables", "aviso": 0.7, "desde": &"nucleo", "enemigo": &"esfera", "cantidad": 4,
				"dispersion": 0.6},
			&"embestida": {"tipo": &"embestida", "aviso": 1.0, "velocidad": 80.0, "duracion": 1.6, "dano": 32.0, "radio": 18.0,
				"sobrecalentado": 2.0},
		},
	},
	# JEFE 5 · ÓNIX-V «ÁGUILA NEGRA» (Capitán Damián Krane): duelo contra un caza rival con 2 Alas de Acero acoplables.
	&"j5": {
		"nombre": "JEFE_J5",
		"visual": &"jefe_j5",
		"fases": [0.66, 0.33],
		# El casco recibe daño desde el principio (duelo de precisión).
		"nucleo_desde_fase": 1,
		"movimiento": [
			{"modo": &"duelo", "distancia": 120.0, "velocidad": 70.0, "velocidad_angular": 0.6, "altura": 10.0, "limite": 330.0},
			{"modo": &"duelo", "distancia": 150.0, "velocidad": 60.0, "velocidad_angular": 0.5, "altura": 20.0, "limite": 330.0},
			{"modo": &"duelo", "distancia": 100.0, "velocidad": 85.0, "velocidad_angular": 0.9, "altura": 5.0, "limite": 330.0},
		],
		"giro_cuerpo": 1.6,
		"limite_embestida": 380.0,
		# F1: barrel roll si se le dispara sin fijarlo.
		"esquiva_sin_fijar": [1],
		"esquiva_enfriamiento": 2.5,
		"esquiva_impulso": 45.0,
		"flanqueo": 80.0,
		"velocidad_sueltas": 75.0,
		"partes": [
			{"id": &"ala_izq", "grupo": &"ala", "vida": 320.0, "radio": 3.5, "en": Vector3(-7.0, 0.0, 2.0), "visual": &"parte_ala", "suelta_en_fase": 2},
			{"id": &"ala_der", "grupo": &"ala", "vida": 320.0, "radio": 3.5, "en": Vector3(7.0, 0.0, 2.0), "visual": &"parte_ala", "suelta_en_fase": 2},
			{"id": &"casco", "vida": 960.0, "radio": 4.5, "en": Vector3(0.0, 0.0, 0.0), "nucleo": true, "visual": &"parte_nucleo"},
		],
		"pausa": [1.8, 1.8, 1.3],
		"patrones": [[&"rafaga"], [&"haces_cruzados", &"misiles_guiados", &"rafaga"], [&"carga", &"convergente"]],
		"ataques": {
			# F1: ráfagas cortas (aviso 0,55 s).
			&"rafaga": {"tipo": &"abanico", "aviso": 0.55, "desde": &"cuerpo", "tiros": 3, "apertura": 0.03, "velocidad": 170.0,
				"dano": 12.0, "salvas": 3, "intervalo": 0.2},
			# F2: las Alas de Acero flanquean con haces cruzados mientras él lanza misiles guiados.
			&"haces_cruzados": {"tipo": &"rayo", "aviso": 0.8, "desde": &"ala", "modo": &"seguir", "duracion": 1.4, "dps": 22.0,
				"giro": 0.5, "alcance": 360.0, "ancho": 2.0},
			&"misiles_guiados": {"tipo": &"misiles", "aviso": 0.7, "desde": &"cuerpo", "cantidad": 2, "dano": 18.0,
				"velocidad": 80.0, "giro": 1.8, "vida": 6.0},
			# F3: reactor sobrealimentado: cargas relámpago con estela guía (0,75 s) y ráfagas convergentes.
			&"carga": {"tipo": &"embestida", "aviso": 0.75, "velocidad": 140.0, "duracion": 1.2, "dano": 28.0, "radio": 12.0,
				"sobrecalentado": 0.0},
			&"convergente": {"tipo": &"abanico", "aviso": 0.55, "desde": &"cuerpo", "tiros": 7, "apertura": 0.05,
				"velocidad": 175.0, "dano": 12.0, "salvas": 2, "intervalo": 0.3},
		},
	},
	# JEFE 6 (FINAL) · ÁBACO-0 «NÚCLEO-SOBERANO»: poliedro con 4 pétalos que giran, se abre en flor y queda el corazón.
	# Fases con nombre propio (giro del acto final, GDD §11.2): Geometría Cerrada, Despliegue Orbital, Protocolo Cero.
	&"j6": {
		"nombre": "JEFE_J6",
		"nombres_fase": ["JEFE_J6_F1", "JEFE_J6_F2", "JEFE_J6_F3"],
		"visual": &"jefe_j6",
		"fases": [0.66, 0.33],
		"nucleo_desde_fase": 3,
		# F2: el corazón se abre a ratos (3,5 s de cada 9 s) entre los anillos.
		"exposicion": [{}, {"ciclo": 9.0, "abierto": 3.5}, {}],
		"movimiento": [
			{"modo": &"anclado", "en": Vector3(0.0, 0.0, -40.0)},
			{"modo": &"anclado", "en": Vector3(0.0, 10.0, -40.0)},
			{"modo": &"anclado", "en": Vector3(0.0, 0.0, -40.0)},
		],
		"giro_rotor": [0.5, 0.15, 0.3],
		# Los pétalos se despliegan en flor desde la F2.
		"apertura_rotor": [1.0, 1.7, 1.7],
		"giro_cuerpo": 0.4,
		"regreso": 1.0,
		"partes": [
			{"id": &"petalo_1", "grupo": &"petalo", "vida": 220.0, "radio": 6.0, "en": Vector3(30.0, 0.0, 0.0), "rotor": true, "visual": &"parte_petalo"},
			{"id": &"petalo_2", "grupo": &"petalo", "vida": 220.0, "radio": 6.0, "en": Vector3(-30.0, 0.0, 0.0), "rotor": true, "visual": &"parte_petalo"},
			{"id": &"petalo_3", "grupo": &"petalo", "vida": 220.0, "radio": 6.0, "en": Vector3(0.0, 0.0, 30.0), "rotor": true, "visual": &"parte_petalo"},
			{"id": &"petalo_4", "grupo": &"petalo", "vida": 220.0, "radio": 6.0, "en": Vector3(0.0, 0.0, -30.0), "rotor": true, "visual": &"parte_petalo"},
			{"id": &"proyector_izq", "grupo": &"proyector", "vida": 200.0, "radio": 4.5, "en": Vector3(-14.0, 18.0, 0.0), "visual": &"parte_canon"},
			{"id": &"proyector_der", "grupo": &"proyector", "vida": 200.0, "radio": 4.5, "en": Vector3(14.0, 18.0, 0.0), "visual": &"parte_canon"},
			{"id": &"corazon", "vida": 900.0, "radio": 8.0, "en": Vector3(0.0, 0.0, 0.0), "nucleo": true},
		],
		"pausa": [2.2, 2.0, 1.5],
		"patrones": [[&"cortina_geometrica", &"rayo_solar"], [&"anillos", &"espectros", &"rayo_solar"],
			[&"haces", &"esferas_guiadas", &"empuje"]],
		"ataques": {
			# F1 · Geometría Cerrada: cortinas geométricas de plasma y rayos solares (0,9 s).
			&"cortina_geometrica": {"tipo": &"radial", "aviso": 0.9, "desde": &"petalo", "tiros": 12, "velocidad": 115.0,
				"dano": 11.0, "salvas": 3, "intervalo": 0.5, "desfase": 0.26},
			&"rayo_solar": {"tipo": &"rayo", "aviso": 0.9, "desde": &"nucleo", "modo": &"seguir", "duracion": 1.6, "dps": 26.0,
				"giro": 0.35, "alcance": 520.0, "ancho": 3.0},
			# F2 · Despliegue Orbital: anillos expansivos desde los proyectores (vuelo 360°/barrel roll) y Cazas Espectro.
			&"anillos": {"tipo": &"onda", "aviso": 0.9, "desde": &"proyector", "salvas": 2, "intervalo": 1.0, "velocidad": 75.0,
				"radio_max": 340.0, "dano": 16.0, "grosor": 4.0, "alto": 8.0},
			# Fase 7: invoca 1 por vez (antes 2; el máximo sigue en 2): el jefe final encadenaba muertes en Difícil.
			&"espectros": {"tipo": &"invocar", "aviso": 0.8, "desde": &"cuerpo", "enemigo": &"espectro", "cantidad": 1, "maximo": 2},
			# F3 · Protocolo Cero: 3 haces giratorios, lluvia de esferas guiadas interceptables y pulsos de empuje.
			&"haces": {"tipo": &"rayo", "aviso": 0.9, "desde": &"nucleo", "modo": &"girar", "cantidad": 3, "duracion": 4.0,
				"giro": 0.4, "dps": 30.0, "alcance": 480.0, "ancho": 3.0},
			&"esferas_guiadas": {"tipo": &"interceptables", "aviso": 0.7, "desde": &"nucleo", "enemigo": &"esfera", "cantidad": 6,
				"dispersion": 0.7},
			&"empuje": {"tipo": &"onda", "aviso": 0.7, "desde": &"nucleo", "salvas": 3, "intervalo": 0.6, "velocidad": 120.0,
				"radio_max": 320.0, "dano": 12.0, "grosor": 4.0, "alto": 0.0, "tiron": -8.0},
		},
	},
}


static func jefe(id: StringName) -> Dictionary:
	return JEFES[id]


static func tiene(id: StringName) -> bool:
	return JEFES.has(id)
