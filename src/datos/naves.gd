class_name DatosNaves
extends RefCounted
## Números de vuelo y defensa por nave (GDD §2.2 y §4). "vector" = VZ-01 Albatros (base completa); Cernícalo y Bastión
## se definen como DIFERENCIAS sobre ella. Velocidades en m/s, giros en rad/s, tiempos en s, barras 0..1.

const NAVES: Dictionary = {
	&"vector": {
		# Arena / vuelo libre (GDD: crucero 52, turbo 95, freno 18).
		"velocidad_base": 52.0,
		"velocidad_turbo": 95.0,
		"velocidad_freno": 18.0,
		# Aceleraciones no fijadas por el GDD: altas para que el turbo "pegue" (0 -> tope en ~0,3 s).
		"aceleracion": 150.0,
		"desaceleracion": 110.0,
		# Giro 95°/s en cabeceo y guiñada. Respuesta 10/s = inercia de 0,1 s: preciso, sin sensación de barco.
		"giro_guinada": 1.6580628,
		"giro_cabeceo": 1.6580628,
		"respuesta_giro": 10.0,
		# Frenar cierra el giro y el turbo lo abre (no fijado por el GDD).
		"factor_giro_freno": 1.35,
		"factor_giro_turbo": 0.8,
		# Auto-nivelación del horizonte: ~98 % en 1,8 s.
		"nivelado": 2.2,
		# Corredor (GDD: ±18 x ±11 m, carril 48 m/s; turbo y freno cambian la velocidad del carril en datos/misiones).
		"rail_ancho": 18.0,
		"rail_alto": 11.0,
		"rail_borde": 3.5,
		"rail_velocidad_lateral": 30.0,
		"rail_respuesta": 9.0,
		"rail_adelanto_turbo": 8.0,
		"rail_retraso_freno": -6.0,
		"rail_respuesta_z": 3.0,
		# Turbo (GDD: 2,4 s seguidos = 41,7 %/s, espera 0,8 s, recarga 22 %/s; el freno gasta 30 %/s).
		"turbo_gasto": 0.417,
		"freno_gasto": 0.30,
		"turbo_recarga": 0.22,
		"turbo_espera": 0.8,
		"turbo_minimo": 0.2,
		# Barrel roll (GDD: 0,48 s, 6,5 m laterales, enfriamiento 0,65 s, i-frames 0,36 s, desvío perfecto 0,16 s).
		"barrel_duracion": 0.48,
		"barrel_enfriamiento": 0.65,
		"barrel_desplazamiento": 6.5,
		"barrel_iframes": 0.36,
		"barrel_desvio": 0.16,
		# Rasgo de la Albatros: el desvío perfecto devuelve el 75 % del daño.
		"desvio_dano": 0.75,
		# Vuelta en U (Immelmann: medio rizo + medio tonel; GDD: 0,85 s, 35 % de turbo, enfriamiento 1,8 s, 0,30 s de i-frames).
		"vuelta_duracion": 0.85,
		"vuelta_enfriamiento": 1.8,
		"vuelta_turbo": 0.35,
		"vuelta_iframes": 0.30,
		# Alabeo visual (GDD: hasta 38° lateral; 24° de cabeceo en el corredor).
		"alabeo_max": 0.6632251,
		"cabeceo_rail_max": 0.418879,
		"alabeo_respuesta": 8.0,
		# Alabeo manual (ControlFuente.alabeo); el GDD no le asigna tecla: lo usa el bot / se remapea más adelante.
		"alabeo_manual": 1.2,
		# Defensa (GDD: casco 100, escudo 100 que recarga 14/s tras 3,5 s).
		"vida": 100.0,
		"escudo": 100.0,
		"escudo_espera": 3.5,
		"escudo_recarga": 14.0,
		"radio_colision": 1.4,
		# Choques: raspado + rebote (no fijado por el GDD).
		"dano_raspado": 6.0,
		"raspado_espera": 0.35,
		"rebote": 0.55,
		# Fracción de velocidad que queda tras un choque en libre y empuje lateral (m/s) para salir de una roca en raíl.
		"choque_velocidad": 0.7,
		"choque_empuje_rail": 30.0,
		# Invulnerabilidad al reaparecer (s).
		"revivir_iframes": 2.0,
		# Armas (GDD §4): láser 14 x 2 a 6,5/s; 4 blancos / 6 misiles.
		"laser_dano": 14.0,
		"laser_cadencia": 6.5,
		"blancos_max": 4,
		"misiles_cargador": 6,
		"emp_max": 3,
		# Rasgos (0 = sin rasgo): segundos extra de ventana de combo y factor del intervalo de fijación.
		"combo_extra": 0.0,
		"fijacion_factor": 1.0,
		# Onda del barrel roll de la Bastión (radio m, daño); 0 = sin onda (Nave._onda_barrel).
		"onda_radio": 0.0,
		"onda_dano": 0.0,
	},
}

## Diferencias respecto a la Albatros (GDD §4). Lo no listado (freno, aceleraciones, raíl, maniobras) se hereda.
## v1.2 (naves con créditos): Colibrí, Cóndor y Fénix. Cada una tiene perfil de manejo propio y UN rasgo propio expresado solo con
## campos de datos que el juego ya lee (maniobras de Vuelo, onda de la Bastión, misiles, fijación, combos, bengalas, i-frames).
const DIFERENCIAS: Dictionary = {
	# VZ-02 Cernícalo: interceptor veloz de combos.
	&"cernicalo": {
		"velocidad_base": 62.0, "velocidad_turbo": 114.0,
		"giro_guinada": 2.2340214, "giro_cabeceo": 2.2340214,
		"vida": 75.0, "escudo": 80.0, "escudo_espera": 2.4, "escudo_recarga": 20.0,
		"laser_dano": 12.0, "laser_cadencia": 8.0, "blancos_max": 6, "misiles_cargador": 8, "emp_max": 2,
		# El desvío perfecto devuelve el 75 % solo en la Albatros (GDD); las demás, 50 % (no fijado por el GDD).
		"desvio_dano": 0.5,
		"combo_extra": 1.2, "fijacion_factor": 0.75,
	},
	# VZ-03 Bastión: caza pesado de asalto.
	&"bastion": {
		"velocidad_base": 44.0, "velocidad_turbo": 80.0,
		"giro_guinada": 1.2915436, "giro_cabeceo": 1.2915436,
		"vida": 145.0, "escudo": 150.0, "escudo_espera": 4.2, "escudo_recarga": 12.0,
		"laser_dano": 20.0, "laser_cadencia": 5.5, "blancos_max": 8, "misiles_cargador": 10, "emp_max": 4,
		"desvio_dano": 0.5,
		"onda_radio": 12.0, "onda_dano": 25.0,
	},
	# VZ-04 Colibrí: acrobática de contraataque. Frágil pero casi intocable: barrel roll muy corto y largo en i-frames, el desvío
	# perfecto lo devuelve TODO, 6 bengalas y vuelta en U rápida. Láser fino y muy rápido.
	&"colibri": {
		"velocidad_base": 57.0, "velocidad_turbo": 104.0,
		"giro_guinada": 2.0507, "giro_cabeceo": 2.0507, "respuesta_giro": 12.0,
		"vida": 70.0, "escudo": 95.0, "escudo_espera": 2.8, "escudo_recarga": 18.0,
		"laser_dano": 10.0, "laser_cadencia": 9.5, "blancos_max": 5, "misiles_cargador": 7, "emp_max": 3, "bengalas_max": 6,
		"barrel_duracion": 0.42, "barrel_enfriamiento": 0.38, "barrel_desplazamiento": 8.0, "barrel_iframes": 0.5,
		"barrel_desvio": 0.26, "desvio_dano": 1.0,
		"vuelta_enfriamiento": 1.1, "vuelta_iframes": 0.4,
	},
	# VZ-05 Cóndor: artillería pesada de misiles. Lento y de giro cerrado, pero fija casi al instante, lleva 14 misiles que pegan
	# un 35 % más y se recargan un 30 % antes; láser lento de gran impacto y 10 blancos.
	&"condor": {
		"velocidad_base": 46.0, "velocidad_turbo": 84.0,
		"giro_guinada": 1.3439, "giro_cabeceo": 1.3439, "respuesta_giro": 8.0,
		"vida": 95.0, "escudo": 130.0, "escudo_espera": 3.8, "escudo_recarga": 13.0,
		"laser_dano": 30.0, "laser_cadencia": 3.4, "blancos_max": 10, "misiles_cargador": 14, "emp_max": 3,
		"misil_factor": 1.35, "misil_recarga_factor": 0.7, "fijacion_factor": 0.6,
		"barrel_enfriamiento": 0.9, "desvio_dano": 0.5,
	},
	# VZ-06 Fénix: legendaria. Renace de sus cenizas: 5 s de invulnerabilidad al reaparecer, el escudo vuelve casi al instante, el
	# barrel roll libera una onda de plasma y los combos duran 2 s más.
	&"fenix": {
		"velocidad_base": 56.0, "velocidad_turbo": 106.0,
		"giro_guinada": 1.9548, "giro_cabeceo": 1.9548,
		"vida": 110.0, "escudo": 140.0, "escudo_espera": 2.2, "escudo_recarga": 24.0,
		"laser_dano": 17.0, "laser_cadencia": 7.2, "blancos_max": 7, "misiles_cargador": 9, "emp_max": 4,
		"desvio_dano": 0.9, "barrel_enfriamiento": 0.55,
		"combo_extra": 2.0, "fijacion_factor": 0.8,
		"revivir_iframes": 5.0, "onda_radio": 10.0, "onda_dano": 30.0,
	},
}

## Orden del hangar, nombre (clave tr) y condición de desbloqueo (GDD §4 y §10.3): basta con cumplir UNA.
## mision: completada en cualquier dificultad · mision_normal: completada en Normal o superior ·
## platas: misiones con medalla de Plata o mejor · nucleos: Núcleos de Datos totales.
const ORDEN: Array[StringName] = [&"vector", &"cernicalo", &"colibri", &"bastion", &"condor", &"fenix"]
## Campos de presentación (v1.2): `rareza` (común a legendaria, coherente con lo que cuesta desbloquearla) y `estilo`
## (clave tr de la etiqueta de estilo de juego). No afectan a ningún número de vuelo.
## `precio` (créditos, hangar): TODAS las naves menos la Albatros se compran, además de su condición de desbloqueo alternativa
## (basta UNA). Ritmo pensado para la campaña en Normal con ~1.900-2.100 cr por misión (docs/BALANCE.md): Cernícalo tras la
## 1.ª misión, Colibrí tras la 2.ª, Bastión tras la 3.ª-4.ª, Cóndor tras la 5.ª-6.ª, y el Fénix pide rejugar, los modos Infinito,
## Asalto o Arcade, o Pesadilla (más que toda la campaña). Orden: la rareza nunca baja (Albatros común → Fénix legendaria).
const FICHAS: Dictionary = {
	&"vector": {"nombre": "NAVE_ALBATROS", "desbloqueo": {}, "rareza": &"comun", "estilo": "ESTILO_NAVE_VECTOR"},
	&"cernicalo": {"nombre": "NAVE_CERNICALO", "desbloqueo": {"mision": "m3", "platas": 3}, "rareza": &"rara",
		"estilo": "ESTILO_NAVE_CERNICALO", "precio": 1700},
	&"colibri": {"nombre": "NAVE_COLIBRI", "desbloqueo": {"desafios": 8, "arcade_completo": true}, "rareza": &"rara",
		"estilo": "ESTILO_NAVE_COLIBRI", "precio": 3200},
	&"bastion": {"nombre": "NAVE_BASTION", "desbloqueo": {"mision_normal": "m6", "nucleos": 18}, "rareza": &"epica",
		"estilo": "ESTILO_NAVE_BASTION", "precio": 5500},
	&"condor": {"nombre": "NAVE_CONDOR", "desbloqueo": {"ases": 3}, "rareza": &"epica",
		"estilo": "ESTILO_NAVE_CONDOR", "precio": 7500},
	&"fenix": {"nombre": "NAVE_FENIX", "desbloqueo": {"mision_pesadilla": "m6"}, "rareza": &"legendaria",
		"estilo": "ESTILO_NAVE_FENIX", "precio": 14000},
}

## Silueta propia por nave (v1.2, solo visual: la caja de colisión y los números de vuelo no cambian). `escala` deforma
## el modelo base (x ancho, y alto, z largo); `piezas` = true añade las piezas de Mallas.piezas_nave sobre él.
const SILUETAS: Dictionary = {
	&"vector": {},
	&"cernicalo": {"escala": Vector3(0.86, 0.84, 1.1), "piezas": true},
	&"bastion": {"escala": Vector3(1.12, 1.18, 0.96), "piezas": true},
	&"colibri": {"escala": Vector3(0.8, 0.78, 0.9), "piezas": true},
	&"condor": {"escala": Vector3(0.98, 1.0, 1.3), "piezas": true},
	&"fenix": {"escala": Vector3(1.16, 0.92, 1.04), "piezas": true},
}

## Topes de las barras del hangar (casco, escudo, velocidad de turbo m/s, giro °/s, DPS) y de la comparación.
const TOPES_STATS: Dictionary = {"vida": 200.0, "escudo": 300.0, "velocidad": 160.0, "giro": 160.0, "laser": 420.0}


## Pinturas (GDD §10.3): 10 esquemas (6 por logro y 4 comprables) para todas las naves. `casco` = color principal, `acento` = líneas/emisivo,
## `oscuro` = paneles. El recolor lo aplica arte (Modelos) con Progreso.pintura_equipada(). Desbloqueo (basta UNA):
## nucleos · desafios (de vuelo libre superados) · mision (completada) · mision_dificil (completada en Difícil o más)
## · arcade_completo (corrida arcade hasta el final) · ases (misiones con Medalla de As) · mision_pesadilla
## · asalto_completo (fase 9C). Con "precio" > 0 también se compran (hangar o comerciante); "tienda" = solo comprándola.
const PINTURAS_ORDEN: Array[StringName] = [
	&"estandar", &"ambar", &"artico", &"obsidiana", &"cromo", &"dorado",
	&"carmesi", &"nebulosa", &"esmeralda", &"espectro_real",
]
const PINTURAS: Dictionary = {
	&"estandar": {"nombre": "PINTURA_ESTANDAR", "casco": Color(0.922, 0.949, 0.969), "acento": Color(0.0, 0.898, 1.0),
		"oscuro": Color(0.1, 0.13, 0.17), "desbloqueo": {}},
	&"ambar": {"nombre": "PINTURA_AMBAR", "casco": Color(0.769, 0.545, 0.157), "acento": Color(1.0, 0.72, 0.3),
		"oscuro": Color(0.17, 0.17, 0.18), "desbloqueo": {"nucleos": 10}},
	&"artico": {"nombre": "PINTURA_ARTICO", "casco": Color(0.95, 0.97, 1.0), "acento": Color(0.55, 0.8, 1.0),
		"oscuro": Color(0.32, 0.45, 0.6), "desbloqueo": {"desafios": 6}},
	&"obsidiana": {"nombre": "PINTURA_OBSIDIANA", "casco": Color(0.07, 0.07, 0.08), "acento": Color(1.0, 0.45, 0.08),
		"oscuro": Color(0.03, 0.03, 0.035), "desbloqueo": {"mision": "m5"}},
	&"cromo": {"nombre": "PINTURA_CROMO", "casco": Color(0.78, 0.8, 0.84), "acento": Color(1.0, 0.8, 0.25),
		"oscuro": Color(0.4, 0.42, 0.46), "desbloqueo": {"mision_dificil": "m6", "arcade_completo": true}},
	&"dorado": {"nombre": "PINTURA_DORADO", "casco": Color(0.85, 0.68, 0.3), "acento": Color(1.0, 1.0, 1.0),
		"oscuro": Color(0.45, 0.35, 0.15), "desbloqueo": {"ases": 6, "mision_pesadilla": "m6"}},
	&"carmesi": {"nombre": "PINTURA_CARMESI", "casco": Color(0.62, 0.10, 0.16), "acento": Color(1.0, 0.42, 0.28),
		"oscuro": Color(0.12, 0.04, 0.06), "precio": 600, "desbloqueo": {"tienda": true}},
	&"nebulosa": {"nombre": "PINTURA_NEBULOSA", "casco": Color(0.24, 0.16, 0.44), "acento": Color(0.76, 0.45, 1.0),
		"oscuro": Color(0.08, 0.06, 0.16), "precio": 850, "desbloqueo": {"tienda": true}},
	&"esmeralda": {"nombre": "PINTURA_ESMERALDA", "casco": Color(0.10, 0.45, 0.32), "acento": Color(0.28, 1.0, 0.65),
		"oscuro": Color(0.04, 0.14, 0.10), "precio": 1100, "desbloqueo": {"tienda": true}},
	&"espectro_real": {"nombre": "PINTURA_ESPECTRO_REAL", "casco": Color(0.08, 0.09, 0.14), "acento": Color(1.0, 0.84, 0.24),
		"oscuro": Color(0.03, 0.03, 0.06), "precio": 1800, "desbloqueo": {"asalto_completo": true}},
}


static func pintura(id: StringName) -> Dictionary:
	return PINTURAS.get(id, PINTURAS[&"estandar"])


static func nave(id: StringName) -> Dictionary:
	var base: Dictionary = NAVES[&"vector"]
	if not DIFERENCIAS.has(id):
		return base
	var datos: Dictionary = base.duplicate()
	datos.merge(DIFERENCIAS[id], true)
	return datos
