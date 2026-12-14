class_name DatosRadioGuion
extends RefCounted
## Guion completo de radio (GUION.md §1, M1-M6) y configuración de hablantes (GDD §11.4).
## v1.3: las líneas de combate son CORTAS (máx. PALABRAS_MAX_COMBATE palabras); la historia se cuenta en calma (DatosCineCampana,
## DatosDiario). Todas las líneas habladas del juego se recorren con DatosHistoria.lineas_habladas().
## Cada línea define: {"id", "personaje", "clave", "evento", "duracion"} más metadatos de disparo
## ("tramo", "retraso", "fase", "param", "prioridad").

const PRIO_AMBIENTE: int = 0
const PRIO_HISTORIA: int = 1
const PRIO_JEFE: int = 2

const PERSONAJES: Dictionary = {
	&"mateo": {
		"nombre": "RADIO_NOMBRE_MATEO",
		"color": Color(0.0, 0.898, 1.0),
		"retrato": "res://assets/retratos/mateo.png",
		"retrato_habla": "res://assets/retratos/mateo_habla.png",
		"frecuencia": 520.0,
		"frecuencia_extra": 0.0,
		"sfx": &"radio_beep_mateo",
	},
	&"clara": {
		"nombre": "RADIO_NOMBRE_CLARA",
		"color": Color(1.0, 0.663, 0.157),
		"retrato": "res://assets/retratos/clara.png",
		"retrato_habla": "res://assets/retratos/clara_habla.png",
		"frecuencia": 740.0,
		"frecuencia_extra": 0.0,
		"sfx": &"radio_beep_clara",
	},
	&"krane": {
		"nombre": "RADIO_NOMBRE_KRANE",
		"color": Color(1.0, 0.180, 0.231),
		"retrato": "res://assets/retratos/krane.png",
		"retrato_habla": "res://assets/retratos/krane_habla.png",
		"frecuencia": 380.0,
		"frecuencia_extra": 0.0,
		"sfx": &"radio_beep_krane",
	},
	&"mendez": {
		"nombre": "RADIO_NOMBRE_MENDEZ",
		"color": Color(0.122, 0.545, 1.0),
		"retrato": "res://assets/retratos/mendez.png",
		"retrato_habla": "res://assets/retratos/mendez_habla.png",
		"frecuencia": 460.0,
		"frecuencia_extra": 0.0,
		"sfx": &"radio_beep_mendez",
	},
	&"abaco": {
		"nombre": "RADIO_NOMBRE_ABACO",
		"color": Color(1.0, 0.231, 0.306),
		"retrato": "res://assets/retratos/abaco.png",
		"retrato_habla": "res://assets/retratos/abaco_habla.png",
		"frecuencia": 290.0,
		"frecuencia_extra": 435.0,
		"sfx": &"radio_beep_abaco",
	},
	# Voz de los fragmentos de archivo de los Núcleos de Datos (ver DatosArchivo): memoria del núcleo, retrato de ÁBACO.
	&"registro": {
		"nombre": "RADIO_NOMBRE_REGISTRO",
		"color": Color(1.0, 0.82, 0.22),
		"retrato": "res://assets/retratos/abaco.png",
		"retrato_habla": "res://assets/retratos/abaco_habla.png",
		"frecuencia": 330.0,
		"frecuencia_extra": 495.0,
		"sfx": &"radio_beep_abaco",
	},
	# VESPER: caza prototipo de La Forja pilotado por una copia táctica de ÁBACO que estudia cómo vuela Mateo (rival con nombre).
	# Usa el retrato de ÁBACO con su propio color y su propio tono hasta que haya retrato propio.
	&"vesper": {
		"nombre": "RADIO_NOMBRE_VESPER",
		"color": Color(0.72, 0.46, 1.0),
		"retrato": "res://assets/retratos/abaco.png",
		"retrato_habla": "res://assets/retratos/abaco_habla.png",
		"frecuencia": 340.0,
		"frecuencia_extra": 510.0,
		"sfx": &"radio_beep_abaco",
	},
	&"piloto_rescatado": {
		"nombre": "RADIO_NOMBRE_PILOTO",
		"color": Color(0.180, 0.902, 0.545),
		"retrato": "res://assets/retratos/piloto_rescatado.png",
		"retrato_habla": "res://assets/retratos/piloto_rescatado_habla.png",
		"frecuencia": 600.0,
		"frecuencia_extra": 0.0,
		"sfx": &"",
	},
}

const M1: Array[Dictionary] = [
	{"id": &"m1_001", "personaje": &"mendez", "clave": "RADIO_M1_001", "evento": &"inicio_mision", "tramo": 0, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m1_002", "personaje": &"clara", "clave": "RADIO_M1_002", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 5.0, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m1_003", "personaje": &"mateo", "clave": "RADIO_M1_003", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 10.5, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m1_004", "personaje": &"clara", "clave": "RADIO_M1_004", "evento": &"tramo_iniciado", "tramo": 1, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m1_005", "personaje": &"clara", "clave": "RADIO_M1_005", "evento": &"tramo_tiempo", "tramo": 1, "retraso": 5.2, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m1_006", "personaje": &"mateo", "clave": "RADIO_M1_006", "evento": &"tramo_tiempo", "tramo": 1, "retraso": 14.0, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m1_007", "personaje": &"clara", "clave": "RADIO_M1_007", "evento": &"tramo_tiempo", "tramo": 1, "retraso": 19.5, "prioridad": PRIO_HISTORIA, "duracion": 3.7},
	{"id": &"m1_008", "personaje": &"mendez", "clave": "RADIO_M1_008", "evento": &"tramo_iniciado", "tramo": 2, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m1_009", "personaje": &"clara", "clave": "RADIO_M1_009", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 5.5, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m1_010", "personaje": &"clara", "clave": "RADIO_M1_010", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 18.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m1_011", "personaje": &"mateo", "clave": "RADIO_M1_011", "evento": &"secreto_encontrado", "param": &"", "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m1_012", "personaje": &"piloto_rescatado", "clave": "RADIO_M1_012", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 30.0, "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m1_013", "personaje": &"clara", "clave": "RADIO_M1_013", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 35.5, "prioridad": PRIO_HISTORIA, "duracion": 4.6},
	{"id": &"m1_014", "personaje": &"piloto_rescatado", "clave": "RADIO_M1_014", "evento": &"rescate", "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m1_015", "personaje": &"clara", "clave": "RADIO_M1_015", "evento": &"coleccionable", "prioridad": PRIO_AMBIENTE, "duracion": 3.7},
	{"id": &"m1_016", "personaje": &"mendez", "clave": "RADIO_M1_016", "evento": &"objetivo_cumplido", "param": &"extractores", "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m1_017", "personaje": &"clara", "clave": "RADIO_M1_017", "evento": &"tramo_iniciado", "tramo": 3, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m1_018", "personaje": &"mateo", "clave": "RADIO_M1_018", "evento": &"tramo_iniciado", "tramo": 4, "prioridad": PRIO_JEFE, "duracion": 3.9},
	{"id": &"m1_019", "personaje": &"clara", "clave": "RADIO_M1_019", "evento": &"jefe_parte_destruida", "prioridad": PRIO_JEFE, "duracion": 3.9},
	{"id": &"m1_020", "personaje": &"clara", "clave": "RADIO_M1_020", "evento": &"jefe_fase", "fase": 2, "prioridad": PRIO_JEFE, "duracion": 4.1},
	{"id": &"m1_021", "personaje": &"mateo", "clave": "RADIO_M1_021", "evento": &"jefe_fase", "fase": 3, "prioridad": PRIO_JEFE, "duracion": 4.6},
	{"id": &"m1_022", "personaje": &"clara", "clave": "RADIO_M1_022", "evento": &"jefe_derrotado", "prioridad": PRIO_JEFE, "duracion": 4.1},
	{"id": &"m1_023", "personaje": &"mendez", "clave": "RADIO_M1_023", "evento": &"mision_terminada", "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m1_024", "personaje": &"clara", "clave": "RADIO_M1_024", "evento": &"jugador_golpeado", "param": &"escudo_bajo", "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m1_025", "personaje": &"clara", "clave": "RADIO_M1_025", "evento": &"jugador_golpeado", "param": &"misil", "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m1_026", "personaje": &"mateo", "clave": "RADIO_M1_026", "evento": &"combo_cambio", "prioridad": PRIO_AMBIENTE, "duracion": 4.1},
	{"id": &"m1_027", "personaje": &"clara", "clave": "RADIO_M1_027", "evento": &"jugador_muerto", "prioridad": PRIO_HISTORIA, "duracion": 3.7},
	{"id": &"m1_028", "personaje": &"mateo", "clave": "RADIO_M1_028", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 24.0, "prioridad": PRIO_AMBIENTE, "duracion": 3.7},
	{"id": &"m1_029", "personaje": &"clara", "clave": "RADIO_M1_029", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 42.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.1},
	{"id": &"m1_030", "personaje": &"mateo", "clave": "RADIO_M1_030", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 48.0, "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m1_031", "personaje": &"mendez", "clave": "RADIO_M1_031", "evento": &"tramo_tiempo", "tramo": 3, "retraso": 14.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m1_032", "personaje": &"mateo", "clave": "RADIO_M1_032", "evento": &"tramo_tiempo", "tramo": 3, "retraso": 24.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m1_033", "personaje": &"clara", "clave": "RADIO_M1_033", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 31.0, "tras_final": true, "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
]

const M2: Array[Dictionary] = [
	{"id": &"m2_001", "personaje": &"mendez", "clave": "RADIO_M2_001", "evento": &"inicio_mision", "tramo": 0, "prioridad": PRIO_HISTORIA, "duracion": 4.6},
	{"id": &"m2_002", "personaje": &"clara", "clave": "RADIO_M2_002", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 5.2, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m2_003", "personaje": &"mateo", "clave": "RADIO_M2_003", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 10.5, "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m2_004", "personaje": &"clara", "clave": "RADIO_M2_004", "evento": &"tramo_iniciado", "tramo": 1, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m2_005", "personaje": &"mateo", "clave": "RADIO_M2_005", "evento": &"tramo_tiempo", "tramo": 1, "retraso": 14.0, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m2_006", "personaje": &"clara", "clave": "RADIO_M2_006", "evento": &"tramo_tiempo", "tramo": 1, "retraso": 19.5, "prioridad": PRIO_HISTORIA, "duracion": 3.7},
	{"id": &"m2_007", "personaje": &"mendez", "clave": "RADIO_M2_007", "evento": &"tramo_iniciado", "tramo": 2, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m2_008", "personaje": &"clara", "clave": "RADIO_M2_008", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 5.5, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m2_009", "personaje": &"clara", "clave": "RADIO_M2_009", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 18.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.6},
	{"id": &"m2_010", "personaje": &"mateo", "clave": "RADIO_M2_010", "evento": &"secreto_encontrado", "param": &"gruta_arena", "prioridad": PRIO_HISTORIA, "duracion": 3.7},
	{"id": &"m2_011", "personaje": &"piloto_rescatado", "clave": "RADIO_M2_011", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 30.0, "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m2_012", "personaje": &"piloto_rescatado", "clave": "RADIO_M2_012", "evento": &"rescate", "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m2_013", "personaje": &"clara", "clave": "RADIO_M2_013", "evento": &"coleccionable", "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m2_014", "personaje": &"clara", "clave": "RADIO_M2_014", "evento": &"objetivo_cumplido", "param": &"antenas", "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m2_015", "personaje": &"krane", "clave": "RADIO_M2_015", "evento": &"tramo_iniciado", "tramo": 3, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m2_016", "personaje": &"mendez", "clave": "RADIO_M2_016", "evento": &"tramo_tiempo", "tramo": 3, "retraso": 5.2, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m2_017", "personaje": &"krane", "clave": "RADIO_M2_017", "evento": &"tramo_tiempo", "tramo": 3, "retraso": 10.5, "prioridad": PRIO_HISTORIA, "duracion": 4.6},
	{"id": &"m2_018", "personaje": &"abaco", "clave": "RADIO_M2_018", "evento": &"tramo_iniciado", "tramo": 4, "prioridad": PRIO_JEFE, "duracion": 3.7},
	{"id": &"m2_019", "personaje": &"mateo", "clave": "RADIO_M2_019", "evento": &"tramo_tiempo", "tramo": 4, "retraso": 4.8, "prioridad": PRIO_JEFE, "duracion": 4.6},
	{"id": &"m2_020", "personaje": &"clara", "clave": "RADIO_M2_020", "evento": &"jefe_parte_destruida", "prioridad": PRIO_JEFE, "duracion": 3.9},
	{"id": &"m2_021", "personaje": &"clara", "clave": "RADIO_M2_021", "evento": &"jefe_fase", "fase": 2, "prioridad": PRIO_JEFE, "duracion": 3.9},
	{"id": &"m2_022", "personaje": &"mateo", "clave": "RADIO_M2_022", "evento": &"jefe_fase", "fase": 3, "prioridad": PRIO_JEFE, "duracion": 4.3},
	{"id": &"m2_023", "personaje": &"clara", "clave": "RADIO_M2_023", "evento": &"jefe_derrotado", "prioridad": PRIO_JEFE, "duracion": 4.1},
	{"id": &"m2_024", "personaje": &"mateo", "clave": "RADIO_M2_024", "evento": &"mision_terminada", "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m2_025", "personaje": &"mendez", "clave": "RADIO_M2_025", "evento": &"mision_terminada_extra", "retraso": 4.6, "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m2_026", "personaje": &"clara", "clave": "RADIO_M2_026", "evento": &"jugador_golpeado", "param": &"escudo_bajo", "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m2_027", "personaje": &"clara", "clave": "RADIO_M2_027", "evento": &"jugador_golpeado", "param": &"misil", "prioridad": PRIO_HISTORIA, "duracion": 3.5},
	{"id": &"m2_028", "personaje": &"mateo", "clave": "RADIO_M2_028", "evento": &"combo_cambio", "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m2_029", "personaje": &"clara", "clave": "RADIO_M2_029", "evento": &"jugador_muerto", "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m2_030", "personaje": &"clara", "clave": "RADIO_M2_030", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 24.0, "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m2_031", "personaje": &"mateo", "clave": "RADIO_M2_031", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 46.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.1},
	{"id": &"m2_032", "personaje": &"clara", "clave": "RADIO_M2_032", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 42.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m2_033", "personaje": &"clara", "clave": "RADIO_M2_033", "evento": &"tramo_tiempo", "tramo": 3, "retraso": 17.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m2_034", "personaje": &"mateo", "clave": "RADIO_M2_034", "evento": &"coleccionable", "tras_final": true, "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
]

const M3: Array[Dictionary] = [
	{"id": &"m3_001", "personaje": &"mendez", "clave": "RADIO_M3_001", "evento": &"inicio_mision", "tramo": 0, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m3_002", "personaje": &"clara", "clave": "RADIO_M3_002", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 5.2, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m3_003", "personaje": &"mateo", "clave": "RADIO_M3_003", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 10.5, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m3_004", "personaje": &"clara", "clave": "RADIO_M3_004", "evento": &"tramo_iniciado", "tramo": 1, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m3_005", "personaje": &"clara", "clave": "RADIO_M3_005", "evento": &"tramo_tiempo", "tramo": 1, "retraso": 14.0, "prioridad": PRIO_HISTORIA, "duracion": 3.7},
	{"id": &"m3_006", "personaje": &"mateo", "clave": "RADIO_M3_006", "evento": &"tramo_tiempo", "tramo": 1, "retraso": 19.5, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m3_007", "personaje": &"mendez", "clave": "RADIO_M3_007", "evento": &"tramo_iniciado", "tramo": 2, "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m3_008", "personaje": &"clara", "clave": "RADIO_M3_008", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 5.5, "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m3_009", "personaje": &"clara", "clave": "RADIO_M3_009", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 18.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.1},
	{"id": &"m3_010", "personaje": &"clara", "clave": "RADIO_M3_010", "evento": &"secreto_encontrado", "param": &"antena_solar_sur", "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m3_011", "personaje": &"piloto_rescatado", "clave": "RADIO_M3_011", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 30.0, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m3_012", "personaje": &"mateo", "clave": "RADIO_M3_012", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 35.5, "prioridad": PRIO_HISTORIA, "duracion": 3.7},
	{"id": &"m3_013", "personaje": &"piloto_rescatado", "clave": "RADIO_M3_013", "evento": &"rescate", "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m3_014", "personaje": &"clara", "clave": "RADIO_M3_014", "evento": &"coleccionable", "prioridad": PRIO_AMBIENTE, "duracion": 4.6},
	{"id": &"m3_015", "personaje": &"mendez", "clave": "RADIO_M3_015", "evento": &"objetivo_cumplido", "param": &"estabilizadores", "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m3_016", "personaje": &"clara", "clave": "RADIO_M3_016", "evento": &"tramo_iniciado", "tramo": 3, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m3_017", "personaje": &"abaco", "clave": "RADIO_M3_017", "evento": &"tramo_iniciado", "tramo": 4, "prioridad": PRIO_JEFE, "duracion": 3.9},
	{"id": &"m3_018", "personaje": &"clara", "clave": "RADIO_M3_018", "evento": &"tramo_tiempo", "tramo": 4, "retraso": 5.0, "prioridad": PRIO_JEFE, "duracion": 4.1},
	{"id": &"m3_019", "personaje": &"mateo", "clave": "RADIO_M3_019", "evento": &"jefe_parte_destruida", "prioridad": PRIO_JEFE, "duracion": 3.9},
	{"id": &"m3_020", "personaje": &"clara", "clave": "RADIO_M3_020", "evento": &"jefe_fase", "fase": 2, "prioridad": PRIO_JEFE, "duracion": 3.9},
	{"id": &"m3_021", "personaje": &"mateo", "clave": "RADIO_M3_021", "evento": &"jefe_fase", "fase": 3, "prioridad": PRIO_JEFE, "duracion": 4.1},
	{"id": &"m3_022", "personaje": &"clara", "clave": "RADIO_M3_022", "evento": &"jefe_derrotado", "prioridad": PRIO_JEFE, "duracion": 4.3},
	{"id": &"m3_023", "personaje": &"clara", "clave": "RADIO_M3_023", "evento": &"mision_terminada", "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m3_024", "personaje": &"mendez", "clave": "RADIO_M3_024", "evento": &"mision_terminada_extra", "retraso": 4.8, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m3_025", "personaje": &"clara", "clave": "RADIO_M3_025", "evento": &"jugador_golpeado", "param": &"escudo_bajo", "prioridad": PRIO_AMBIENTE, "duracion": 4.1},
	{"id": &"m3_026", "personaje": &"clara", "clave": "RADIO_M3_026", "evento": &"jugador_golpeado", "param": &"misil", "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m3_027", "personaje": &"mateo", "clave": "RADIO_M3_027", "evento": &"combo_cambio", "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m3_028", "personaje": &"clara", "clave": "RADIO_M3_028", "evento": &"jugador_muerto", "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m3_029", "personaje": &"mateo", "clave": "RADIO_M3_029", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 24.0, "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m3_030", "personaje": &"clara", "clave": "RADIO_M3_030", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 42.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.1},
	{"id": &"m3_031", "personaje": &"mateo", "clave": "RADIO_M3_031", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 46.0, "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m3_032", "personaje": &"mendez", "clave": "RADIO_M3_032", "evento": &"tramo_tiempo", "tramo": 3, "retraso": 14.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.6},
	{"id": &"m3_033", "personaje": &"clara", "clave": "RADIO_M3_033", "evento": &"tramo_tiempo", "tramo": 1, "retraso": 26.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.6},
	{"id": &"m3_034", "personaje": &"vesper", "clave": "RADIO_M3_034", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 60.0, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
]

const M4: Array[Dictionary] = [
	{"id": &"m4_001", "personaje": &"mendez", "clave": "RADIO_M4_001", "evento": &"inicio_mision", "tramo": 0, "prioridad": PRIO_HISTORIA, "duracion": 4.6},
	{"id": &"m4_002", "personaje": &"clara", "clave": "RADIO_M4_002", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 5.2, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m4_003", "personaje": &"mateo", "clave": "RADIO_M4_003", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 10.5, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m4_004", "personaje": &"clara", "clave": "RADIO_M4_004", "evento": &"tramo_iniciado", "tramo": 1, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m4_005", "personaje": &"mendez", "clave": "RADIO_M4_005", "evento": &"tramo_iniciado", "tramo": 2, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m4_006", "personaje": &"mendez", "clave": "RADIO_M4_006", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 5.5, "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m4_007", "personaje": &"clara", "clave": "RADIO_M4_007", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 18.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.1},
	{"id": &"m4_008", "personaje": &"mateo", "clave": "RADIO_M4_008", "evento": &"secreto_encontrado", "param": &"plataforma_fantasma", "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m4_009", "personaje": &"piloto_rescatado", "clave": "RADIO_M4_009", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 30.0, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m4_010", "personaje": &"piloto_rescatado", "clave": "RADIO_M4_010", "evento": &"rescate", "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m4_011", "personaje": &"clara", "clave": "RADIO_M4_011", "evento": &"coleccionable", "prioridad": PRIO_AMBIENTE, "duracion": 4.6},
	{"id": &"m4_012", "personaje": &"clara", "clave": "RADIO_M4_012", "evento": &"objetivo_cumplido", "param": &"recolectoras", "prioridad": PRIO_HISTORIA, "duracion": 3.7},
	{"id": &"m4_013", "personaje": &"krane", "clave": "RADIO_M4_013", "evento": &"tramo_iniciado", "tramo": 3, "prioridad": PRIO_HISTORIA, "duracion": 4.6},
	{"id": &"m4_014", "personaje": &"mateo", "clave": "RADIO_M4_014", "evento": &"tramo_tiempo", "tramo": 3, "retraso": 5.2, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m4_015", "personaje": &"abaco", "clave": "RADIO_M4_015", "evento": &"tramo_iniciado", "tramo": 4, "prioridad": PRIO_JEFE, "duracion": 4.6},
	{"id": &"m4_016", "personaje": &"clara", "clave": "RADIO_M4_016", "evento": &"tramo_tiempo", "tramo": 4, "retraso": 5.0, "prioridad": PRIO_JEFE, "duracion": 3.7},
	{"id": &"m4_017", "personaje": &"mateo", "clave": "RADIO_M4_017", "evento": &"jefe_parte_destruida", "prioridad": PRIO_JEFE, "duracion": 3.2},
	{"id": &"m4_018", "personaje": &"clara", "clave": "RADIO_M4_018", "evento": &"jefe_fase", "fase": 2, "prioridad": PRIO_JEFE, "duracion": 3.9},
	{"id": &"m4_019", "personaje": &"clara", "clave": "RADIO_M4_019", "evento": &"jefe_fase", "fase": 3, "prioridad": PRIO_JEFE, "duracion": 4.1},
	{"id": &"m4_020", "personaje": &"mateo", "clave": "RADIO_M4_020", "evento": &"jefe_derrotado", "prioridad": PRIO_JEFE, "duracion": 4.3},
	{"id": &"m4_021", "personaje": &"mateo", "clave": "RADIO_M4_021", "evento": &"mision_terminada", "prioridad": PRIO_HISTORIA, "duracion": 4.6},
	{"id": &"m4_022", "personaje": &"mendez", "clave": "RADIO_M4_022", "evento": &"mision_terminada_extra", "retraso": 4.8, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m4_023", "personaje": &"clara", "clave": "RADIO_M4_023", "evento": &"jugador_golpeado", "param": &"escudo_bajo", "prioridad": PRIO_AMBIENTE, "duracion": 4.1},
	{"id": &"m4_024", "personaje": &"clara", "clave": "RADIO_M4_024", "evento": &"jugador_golpeado", "param": &"misil", "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m4_025", "personaje": &"mateo", "clave": "RADIO_M4_025", "evento": &"combo_cambio", "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m4_026", "personaje": &"clara", "clave": "RADIO_M4_026", "evento": &"jugador_muerto", "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m4_027", "personaje": &"clara", "clave": "RADIO_M4_027", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 46.0, "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m4_028", "personaje": &"mateo", "clave": "RADIO_M4_028", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 24.0, "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m4_029", "personaje": &"clara", "clave": "RADIO_M4_029", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 42.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.1},
	{"id": &"m4_030", "personaje": &"abaco", "clave": "RADIO_M4_030", "evento": &"tramo_tiempo", "tramo": 1, "retraso": 14.0, "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m4_031", "personaje": &"mateo", "clave": "RADIO_M4_031", "evento": &"tramo_tiempo", "tramo": 1, "retraso": 22.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.1},
	{"id": &"m4_032", "personaje": &"mendez", "clave": "RADIO_M4_032", "evento": &"tramo_tiempo", "tramo": 3, "retraso": 14.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.6},
	{"id": &"m4_033", "personaje": &"abaco", "clave": "RADIO_M4_033", "evento": &"tramo_tiempo", "tramo": 1, "retraso": 30.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.6},
	{"id": &"m4_034", "personaje": &"clara", "clave": "RADIO_M4_034", "evento": &"tramo_tiempo", "tramo": 3, "retraso": 22.0, "tras_final": true, "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m4_035", "personaje": &"vesper", "clave": "RADIO_M4_035", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 38.0, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
]

const M5: Array[Dictionary] = [
	{"id": &"m5_001", "personaje": &"clara", "clave": "RADIO_M5_001", "evento": &"inicio_mision", "tramo": 0, "prioridad": PRIO_HISTORIA, "duracion": 4.6},
	{"id": &"m5_002", "personaje": &"mateo", "clave": "RADIO_M5_002", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 5.2, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m5_003", "personaje": &"mendez", "clave": "RADIO_M5_003", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 10.5, "prioridad": PRIO_HISTORIA, "duracion": 4.6},
	{"id": &"m5_004", "personaje": &"clara", "clave": "RADIO_M5_004", "evento": &"tramo_iniciado", "tramo": 1, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m5_005", "personaje": &"clara", "clave": "RADIO_M5_005", "evento": &"tramo_iniciado", "tramo": 2, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m5_006", "personaje": &"mateo", "clave": "RADIO_M5_006", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 5.5, "prioridad": PRIO_HISTORIA, "duracion": 4.6},
	{"id": &"m5_007", "personaje": &"clara", "clave": "RADIO_M5_007", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 18.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m5_008", "personaje": &"clara", "clave": "RADIO_M5_008", "evento": &"secreto_encontrado", "param": &"boveda_archivos", "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m5_009", "personaje": &"piloto_rescatado", "clave": "RADIO_M5_009", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 30.0, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m5_010", "personaje": &"piloto_rescatado", "clave": "RADIO_M5_010", "evento": &"rescate", "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m5_011", "personaje": &"clara", "clave": "RADIO_M5_011", "evento": &"coleccionable", "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m5_012", "personaje": &"clara", "clave": "RADIO_M5_012", "evento": &"objetivo_cumplido", "param": &"lineas", "prioridad": PRIO_HISTORIA, "duracion": 3.7},
	{"id": &"m5_013", "personaje": &"mateo", "clave": "RADIO_M5_013", "evento": &"tramo_iniciado", "tramo": 3, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m5_014", "personaje": &"krane", "clave": "RADIO_M5_014", "evento": &"tramo_iniciado", "tramo": 4, "prioridad": PRIO_JEFE, "duracion": 4.6},
	{"id": &"m5_015", "personaje": &"mateo", "clave": "RADIO_M5_015", "evento": &"tramo_tiempo", "tramo": 4, "retraso": 5.0, "prioridad": PRIO_JEFE, "duracion": 3.9},
	{"id": &"m5_016", "personaje": &"krane", "clave": "RADIO_M5_016", "evento": &"jefe_parte_destruida", "prioridad": PRIO_JEFE, "duracion": 4.1},
	{"id": &"m5_017", "personaje": &"krane", "clave": "RADIO_M5_017", "evento": &"jefe_fase", "fase": 2, "prioridad": PRIO_JEFE, "duracion": 4.6},
	{"id": &"m5_018", "personaje": &"clara", "clave": "RADIO_M5_018", "evento": &"jefe_fase_extra", "fase": 2, "retraso": 5.0, "prioridad": PRIO_JEFE, "duracion": 4.3},
	{"id": &"m5_019", "personaje": &"krane", "clave": "RADIO_M5_019", "evento": &"jefe_fase", "fase": 3, "prioridad": PRIO_JEFE, "duracion": 4.6},
	{"id": &"m5_020", "personaje": &"mateo", "clave": "RADIO_M5_020", "evento": &"jefe_fase_extra", "fase": 3, "retraso": 5.0, "prioridad": PRIO_JEFE, "duracion": 3.9},
	{"id": &"m5_021", "personaje": &"krane", "clave": "RADIO_M5_021", "evento": &"jefe_derrotado", "prioridad": PRIO_JEFE, "duracion": 4.3},
	{"id": &"m5_022", "personaje": &"abaco", "clave": "RADIO_M5_022", "evento": &"jefe_derrotado_extra", "retraso": 4.8, "prioridad": PRIO_JEFE, "duracion": 4.6},
	{"id": &"m5_023", "personaje": &"krane", "clave": "RADIO_M5_023", "evento": &"jefe_derrotado_extra", "retraso": 9.6, "prioridad": PRIO_JEFE, "duracion": 4.3},
	{"id": &"m5_024", "personaje": &"mendez", "clave": "RADIO_M5_024", "evento": &"mision_terminada", "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m5_025", "personaje": &"mateo", "clave": "RADIO_M5_025", "evento": &"mision_terminada_extra", "retraso": 4.8, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m5_026", "personaje": &"krane", "clave": "RADIO_M5_026", "evento": &"mision_terminada_extra", "retraso": 9.6, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m5_027", "personaje": &"clara", "clave": "RADIO_M5_027", "evento": &"jugador_golpeado", "param": &"escudo_bajo", "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m5_028", "personaje": &"clara", "clave": "RADIO_M5_028", "evento": &"jugador_golpeado", "param": &"misil", "prioridad": PRIO_HISTORIA, "duracion": 3.7},
	{"id": &"m5_029", "personaje": &"mateo", "clave": "RADIO_M5_029", "evento": &"combo_cambio", "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m5_030", "personaje": &"krane", "clave": "RADIO_M5_030", "evento": &"jugador_muerto", "prioridad": PRIO_HISTORIA, "duracion": 3.7},
	{"id": &"m5_031", "personaje": &"clara", "clave": "RADIO_M5_031", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 24.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m5_032", "personaje": &"krane", "clave": "RADIO_M5_032", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 46.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m5_033", "personaje": &"mateo", "clave": "RADIO_M5_033", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 54.0, "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m5_034", "personaje": &"abaco", "clave": "RADIO_M5_034", "evento": &"tramo_tiempo", "tramo": 3, "retraso": 14.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.1},
	{"id": &"m5_035", "personaje": &"krane", "clave": "RADIO_M5_035", "evento": &"tramo_tiempo", "tramo": 3, "retraso": 22.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.1},
	{"id": &"m5_036", "personaje": &"vesper", "clave": "RADIO_M5_036", "evento": &"tramo_tiempo", "tramo": 3, "retraso": 30.0, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
]

const M6: Array[Dictionary] = [
	{"id": &"m6_001", "personaje": &"mateo", "clave": "RADIO_M6_001", "evento": &"inicio_mision", "tramo": 0, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m6_002", "personaje": &"krane", "clave": "RADIO_M6_002", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 5.2, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m6_003", "personaje": &"clara", "clave": "RADIO_M6_003", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 10.5, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m6_004", "personaje": &"mendez", "clave": "RADIO_M6_004", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 16.0, "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m6_005", "personaje": &"clara", "clave": "RADIO_M6_005", "evento": &"tramo_iniciado", "tramo": 1, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m6_006", "personaje": &"mateo", "clave": "RADIO_M6_006", "evento": &"tramo_iniciado", "tramo": 2, "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m6_007", "personaje": &"krane", "clave": "RADIO_M6_007", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 5.5, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m6_008", "personaje": &"clara", "clave": "RADIO_M6_008", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 18.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.3},
	{"id": &"m6_009", "personaje": &"clara", "clave": "RADIO_M6_009", "evento": &"secreto_encontrado", "param": &"observatorio_fundadores", "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m6_010", "personaje": &"clara", "clave": "RADIO_M6_010", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 30.0, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
	{"id": &"m6_011", "personaje": &"mateo", "clave": "RADIO_M6_011", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 35.5, "prioridad": PRIO_HISTORIA, "duracion": 3.7},
	{"id": &"m6_012", "personaje": &"clara", "clave": "RADIO_M6_012", "evento": &"rescate", "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m6_013", "personaje": &"clara", "clave": "RADIO_M6_013", "evento": &"coleccionable", "prioridad": PRIO_AMBIENTE, "duracion": 3.5},
	{"id": &"m6_014", "personaje": &"krane", "clave": "RADIO_M6_014", "evento": &"objetivo_cumplido", "param": &"amplificadores", "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m6_015", "personaje": &"abaco", "clave": "RADIO_M6_015", "evento": &"tramo_iniciado", "tramo": 3, "prioridad": PRIO_JEFE, "duracion": 3.9},
	{"id": &"m6_016", "personaje": &"mateo", "clave": "RADIO_M6_016", "evento": &"tramo_tiempo", "tramo": 3, "retraso": 5.0, "prioridad": PRIO_JEFE, "duracion": 4.3},
	{"id": &"m6_017", "personaje": &"clara", "clave": "RADIO_M6_017", "evento": &"jefe_parte_destruida", "prioridad": PRIO_JEFE, "duracion": 3.5},
	{"id": &"m6_018", "personaje": &"clara", "clave": "RADIO_M6_018", "evento": &"jefe_fase", "fase": 2, "prioridad": PRIO_JEFE, "duracion": 4.3},
	{"id": &"m6_019", "personaje": &"krane", "clave": "RADIO_M6_019", "evento": &"jefe_fase_extra", "fase": 2, "retraso": 5.0, "prioridad": PRIO_JEFE, "duracion": 3.5},
	{"id": &"m6_020", "personaje": &"abaco", "clave": "RADIO_M6_020", "evento": &"jefe_fase", "fase": 3, "prioridad": PRIO_JEFE, "duracion": 3.9},
	{"id": &"m6_021", "personaje": &"krane", "clave": "RADIO_M6_021", "evento": &"jefe_fase_extra", "fase": 3, "retraso": 5.0, "prioridad": PRIO_JEFE, "duracion": 4.3},
	{"id": &"m6_022", "personaje": &"abaco", "clave": "RADIO_M6_022", "evento": &"jefe_derrotado", "prioridad": PRIO_JEFE, "duracion": 4.6},
	{"id": &"m6_023", "personaje": &"clara", "clave": "RADIO_M6_023", "evento": &"tramo_iniciado", "tramo": 4, "prioridad": PRIO_JEFE, "duracion": 4.3},
	{"id": &"m6_024", "personaje": &"mateo", "clave": "RADIO_M6_024", "evento": &"tramo_tiempo", "tramo": 4, "retraso": 4.8, "prioridad": PRIO_JEFE, "duracion": 4.1},
	{"id": &"m6_025", "personaje": &"krane", "clave": "RADIO_M6_025", "evento": &"mision_terminada", "prioridad": PRIO_HISTORIA, "duracion": 4.1},
	{"id": &"m6_026", "personaje": &"mateo", "clave": "RADIO_M6_026", "evento": &"mision_terminada_extra", "retraso": 4.9, "prioridad": PRIO_HISTORIA, "duracion": 3.7},
	{"id": &"m6_027", "personaje": &"clara", "clave": "RADIO_M6_027", "evento": &"jugador_golpeado", "param": &"escudo_bajo", "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m6_028", "personaje": &"krane", "clave": "RADIO_M6_028", "evento": &"jugador_golpeado", "param": &"misil", "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m6_029", "personaje": &"mateo", "clave": "RADIO_M6_029", "evento": &"combo_cambio", "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m6_030", "personaje": &"clara", "clave": "RADIO_M6_030", "evento": &"jugador_muerto", "prioridad": PRIO_HISTORIA, "duracion": 3.9},
	{"id": &"m6_031", "personaje": &"krane", "clave": "RADIO_M6_031", "evento": &"tramo_tiempo", "tramo": 0, "retraso": 26.0, "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m6_032", "personaje": &"clara", "clave": "RADIO_M6_032", "evento": &"tramo_tiempo", "tramo": 1, "retraso": 14.0, "prioridad": PRIO_AMBIENTE, "duracion": 3.7},
	{"id": &"m6_033", "personaje": &"mateo", "clave": "RADIO_M6_033", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 46.0, "prioridad": PRIO_AMBIENTE, "duracion": 4.6},
	{"id": &"m6_034", "personaje": &"mendez", "clave": "RADIO_M6_034", "evento": &"tramo_tiempo", "tramo": 4, "retraso": 18.0, "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m6_035", "personaje": &"clara", "clave": "RADIO_M6_035", "evento": &"tramo_tiempo", "tramo": 1, "retraso": 22.0, "prioridad": PRIO_AMBIENTE, "duracion": 3.9},
	{"id": &"m6_036", "personaje": &"mateo", "clave": "RADIO_M6_036", "evento": &"tramo_tiempo", "tramo": 4, "retraso": 12.0, "tras_final": true, "prioridad": PRIO_AMBIENTE, "duracion": 4.6},
	{"id": &"m6_037", "personaje": &"vesper", "clave": "RADIO_M6_037", "evento": &"tramo_tiempo", "tramo": 2, "retraso": 56.0, "prioridad": PRIO_HISTORIA, "duracion": 4.6},
	{"id": &"m6_038", "personaje": &"vesper", "clave": "RADIO_M6_038", "evento": &"jefe_derrotado_extra", "retraso": 6.5, "prioridad": PRIO_HISTORIA, "duracion": 4.3},
]

## VESPER fuera del guion por misión: líneas para cablear desde el enemigo (lo crea otro paquete). Se disparan con
## `Eventos.radio.emit(&"vesper_aparece")` (al entrar en escena), `&"vesper_derribado"` (al caer) y `&"vesper_huye"` (si se retira).
const VESPER: Array[Dictionary] = [
	{"id": &"vesper_aparece", "personaje": &"vesper", "clave": "RADIO_VESPER_APARECE", "evento": &"directo", "prioridad": PRIO_JEFE, "duracion": 3.8},
	{"id": &"vesper_derribado", "personaje": &"vesper", "clave": "RADIO_VESPER_DERRIBADO", "evento": &"directo", "prioridad": PRIO_JEFE, "duracion": 3.8},
	{"id": &"vesper_huye", "personaje": &"vesper", "clave": "RADIO_VESPER_HUYE", "evento": &"directo", "prioridad": PRIO_HISTORIA, "duracion": 3.6},
]

## Líneas que suenan en combate: deben ser CORTAS (se locutan). Máximo de palabras por línea (es y en), lo comprueba
## tests/test_historia_campana.gd. Lo importante de la historia se cuenta en calma (briefings, cierres, hangar) y en el diario.
const PALABRAS_MAX_COMBATE: int = 8

## Segunda partida (el final de campaña ya se vio): la línea con ese id suena con esta clave (y personaje, si se indica).
## Las líneas con "tras_final": true solo suenan en ese caso.
const VARIANTES_TRAS_FINAL: Dictionary = {
	&"m1_001": {"clave": "RADIO_M1_001_V"},
	&"m2_025": {"clave": "RADIO_M2_025_V"},
	&"m3_024": {"clave": "RADIO_M3_024_V"},
	&"m4_013": {"clave": "RADIO_M4_013_V"},
	&"m5_014": {"clave": "RADIO_M5_014_V"},
}

const GUION: Dictionary = {
	&"m1": M1,
	&"m2": M2,
	&"m3": M3,
	&"m4": M4,
	&"m5": M5,
	&"m6": M6,
}


static func lineas_mision(mision_id: StringName) -> Array[Dictionary]:
	if not GUION.has(mision_id):
		return []
	var salida: Array[Dictionary] = []
	var lista: Array = GUION[mision_id] as Array
	for item: Variant in lista:
		salida.append(item as Dictionary)
	return salida


static func todas_las_lineas() -> Array[Dictionary]:
	var salida: Array[Dictionary] = []
	for mision_id: StringName in [&"m1", &"m2", &"m3", &"m4", &"m5", &"m6"]:
		salida.append_array(lineas_mision(mision_id))
	return salida


static func buscar_por_id(linea_id: StringName) -> Dictionary:
	for mision_id: Variant in GUION:
		var lista: Array = GUION[mision_id] as Array
		for item: Variant in lista:
			var entrada: Dictionary = item as Dictionary
			if StringName(entrada["id"]) == linea_id:
				return entrada
	for entrada_v: Dictionary in VESPER:
		if StringName(entrada_v["id"]) == linea_id:
			return entrada_v
	return {}


## Claves de las variantes de segunda partida (también se locutan).
static func claves_variantes() -> Array[String]:
	var salida: Array[String] = []
	for id: Variant in VARIANTES_TRAS_FINAL:
		salida.append(String((VARIANTES_TRAS_FINAL[id] as Dictionary)["clave"]))
	return salida


## Variante "tras_final" de una línea ({} si no tiene).
static func variante_tras_final(linea_id: StringName) -> Dictionary:
	return VARIANTES_TRAS_FINAL.get(linea_id, {}) as Dictionary


static func personaje(id: StringName) -> Dictionary:
	return PERSONAJES.get(id, PERSONAJES[&"mateo"]) as Dictionary


static func nombres_personajes() -> Array[StringName]:
	var salida: Array[StringName] = []
	for id: Variant in PERSONAJES:
		salida.append(StringName(id))
	return salida
