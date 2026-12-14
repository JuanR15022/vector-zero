class_name DatosCampana
extends RefCounted
## Campaña, medallas y economía (GDD §5.2, §8.2, §10.1). Las misiones con datos de nivel se registran en `definicion()`.

const ORDEN: Array[StringName] = [&"m1", &"m2", &"m3", &"m4", &"m5", &"m6"]
const NUCLEOS_POR_MISION: int = 5

## Umbrales de medalla en Normal, tiempo objetivo (Relámpago, s) y pago base (créditos).
const MISIONES: Dictionary = {
	&"m1": {"nombre": "MISION_M1", "bronce": 12000, "plata": 18500, "oro": 26000, "tiempo_objetivo": 630.0, "pago": 450},
	&"m2": {"nombre": "MISION_M2", "bronce": 14000, "plata": 21000, "oro": 29500, "tiempo_objetivo": 690.0, "pago": 550},
	&"m3": {"nombre": "MISION_M3", "bronce": 16000, "plata": 24000, "oro": 33500, "tiempo_objetivo": 750.0, "pago": 650},
	&"m4": {"nombre": "MISION_M4", "bronce": 17500, "plata": 26500, "oro": 36500, "tiempo_objetivo": 780.0, "pago": 750},
	&"m5": {"nombre": "MISION_M5", "bronce": 19000, "plata": 29000, "oro": 40000, "tiempo_objetivo": 810.0, "pago": 900},
	&"m6": {"nombre": "MISION_M6", "bronce": 21000, "plata": 32000, "oro": 44000, "tiempo_objetivo": 810.0, "pago": 1100},
	# Escena de prueba de la fase 1 (no da progreso ni créditos; umbrales a escala de su duración).
	&"prueba": {"nombre": "MISION_PRUEBA", "bronce": 6000, "plata": 9000, "oro": 12000, "tiempo_objetivo": 180.0, "pago": 0},
	# v1.1: pista de persecución del bot de QA (no da progreso).
	&"persecucion": {"nombre": "MISION_PERSECUCION", "bronce": 6000, "plata": 9000, "oro": 12000, "tiempo_objetivo": 210.0, "pago": 0},
	&"infinito": {"nombre": "MODO_INFINITO", "bronce": 15000, "plata": 28000, "oro": 45000, "tiempo_objetivo": 600.0, "pago": 0},
	&"asalto": {"nombre": "MODO_ASALTO", "bronce": 14000, "plata": 24000, "oro": 36000, "tiempo_objetivo": 900.0, "pago": 0},
	&"relevo": {"nombre": "MENU_RELEVO", "bronce": 4000, "plata": 8000, "oro": 12000, "tiempo_objetivo": 60.0, "pago": 0},
}

## Medallas de rango de menor a mayor.
const RANGOS: Array[StringName] = [&"bronce", &"plata", &"oro"]

const ECONOMIA: Dictionary = {
	# 1 crédito por cada 100 puntos finales. GDD §5.2 decía 40 con ~22.000 pts por misión; con las misiones de 9-15 min
	# (fase 7) el bot hace ~40.000-50.000 y la campaña en Normal pagaba ~84 % de las mejoras: con 100 queda en ~60 %
	# (docs/BALANCE.md, economía).
	"puntos_por_credito": 100,
	# Primera recogida de cada Núcleo de Datos.
	"nucleo": 100,
	"opcional": 220,
	"rescate": 180,
	# Repeticiones de opcional/rescate pagan este factor.
	"repeticion": 0.5,
	# Bono único la primera vez por rango (se pagan todos los rangos alcanzados que no se hubieran pagado).
	"medallas": {"bronce": 120, "plata": 250, "oro": 450, "as": 350},
	# v1.2: la corrida Arcade paga al terminar (al perder las vidas o al acabar la última misión): 1 cr por cada
	# `puntos_por_credito` puntos (tope) + bono si se completa, por el factor de dificultad. Arcade usa la nave base sin mejoras:
	# paga menos que la campaña (una corrida completa de ~240.000 pts da ~3.000 cr en Normal).
	"arcade": {"puntos_por_credito": 120, "tope": 3000, "bono_completa": 1000},
}

## Bot de QA: segundos de reloj real que puede durar una partida (`--tiempo-real-max=S` lo cambia; 0 = sin límite). Al
## pasarse, el propio Godot corta la corrida, la deja marcada como fallo en el informe y sale con BOT_CODIGO_RELOJ. El
## reloj es el del sistema: sigue contando si el PC se suspende (una corrida congelada también se corta al despertar).
const BOT_TIEMPO_REAL_MAX: float = 900.0
const BOT_CODIGO_RELOJ: int = 124
const BOT_PORTADOR_LADO: float = 65.0
const BOT_KAMIKAZE_AVISO: float = 125.0
const BOT_KAMIKAZE_MARGEN: float = 12.0
const BOT_KAMIKAZE_ANTICIPO: float = 1.6
const BOT_KAMIKAZE_EVASION: float = 0.45

const ARCADE: Dictionary = {
	"vidas": 3,
	# Vida extra al alcanzar estos puntajes acumulados.
	"vidas_extra": [150000, 350000],
	"records_max": 10,
	"iniciales": "VZ0",
}


static func ficha(id: StringName) -> Dictionary:
	return MISIONES.get(id, MISIONES[&"prueba"])


static func tiene_nivel(id: StringName) -> bool:
	return id in ORDEN or id == &"prueba" or id in DatosModoExtra.MODOS or id == DatosRelevo.MODO \
		or DatosMisionArenaJefe.es_arena(id) or id == DatosMisionPersecucion.ID


## Definición del nivel (datos/misiones/*.gd).
static func definicion(id: StringName) -> Dictionary:
	match id:
		&"m1":
			return DatosMisionM1.DEFINICION
		&"m2":
			return DatosMisionM2.DEFINICION
		&"m3":
			return DatosMisionM3.DEFINICION
		&"m4":
			return DatosMisionM4.DEFINICION
		&"m5":
			return DatosMisionM5.DEFINICION
		&"m6":
			return DatosMisionM6.DEFINICION
		&"infinito", &"asalto":
			return DatosModoExtra.definicion_mision(id)
		&"relevo":
			return DatosRelevo.definicion_mision(Juego.relevo_mundo)
		&"persecucion":
			return DatosMisionPersecucion.definicion()
		_:
			if DatosMisionArenaJefe.es_arena(id):
				return DatosMisionArenaJefe.definicion(id)
			return DatosMisionPrueba.DEFINICION


## Siguiente misión de campaña con nivel jugable (o &"" si no hay).
static func siguiente(id: StringName) -> StringName:
	var i: int = ORDEN.find(id)
	if i < 0 or i + 1 >= ORDEN.size():
		return &""
	var sig: StringName = ORDEN[i + 1]
	return sig if tiene_nivel(sig) else &""
