class_name DatosVidas
extends RefCounted
## v1.4 · MORIR PESA (campaña). Antes había reintentos sin límite desde el inicio de cada tramo; ahora:
##   · Naves contadas por misión según la dificultad (`vidas`: con la última perdida, la misión FALLA).
##   · Puntos de control solo en momentos clave, declarados en cada misión ("puntos_control": índices de tramo; el
##     inicio siempre cuenta): caer devuelve al último alcanzado. Llegar a uno nuevo devuelve `vida_por_control` naves
##     (sin pasar del máximo): el respiro es llegar, no morir.
##   · Cada nave perdida quita `puntaje_muerte` del puntaje final (y con él, medalla) y `creditos_muerte` de la paga de
##     la misión (base + puntaje; nunca de lo ya ganado antes ni de Núcleos, secretos o medallas).
##   · Sin naves: derrota con tres salidas. Seguir desde el punto de control cuesta `creditos_derrota` de la paga y
##     limita la medalla (MEDALLA_TOPE); empezar la misión de cero no cuesta nada; o volver al hangar.
## Solo campaña (misiones de DatosCampana.ORDEN): arcade, Infinito, Asalto y vuelo libre siguen con sus reglas.
## Números medidos con el bot en Normal y la nave base sin mejoras (docs/BALANCE.md §v1.4): con 4 naves, m6 acababa en
## derrota en 4 de 8 partidas (todas se terminaron al seguir desde el punto de control) y m5 en 0 de 5; con 5 queda el
## margen pedido: m1-m4 casi nunca agotan las naves y m5-m6 aprietan sin cerrar el paso.

const POR_DIFICULTAD: Dictionary = {
	&"facil": {"vidas": 7, "vida_por_control": 1, "puntaje_muerte": 0.03, "creditos_muerte": 0.05, "creditos_derrota": 0.15},
	&"normal": {"vidas": 5, "vida_por_control": 1, "puntaje_muerte": 0.05, "creditos_muerte": 0.10, "creditos_derrota": 0.25},
	&"dificil": {"vidas": 4, "vida_por_control": 1, "puntaje_muerte": 0.06, "creditos_muerte": 0.12, "creditos_derrota": 0.30},
	&"pesadilla": {"vidas": 3, "vida_por_control": 0, "puntaje_muerte": 0.08, "creditos_muerte": 0.15, "creditos_derrota": 0.35},
}
## Lo máximo que se puede perder por muy mal que vaya (siempre queda algo que cobrar por terminar).
const TOPE_PUNTAJE: float = 0.40
const TOPE_CREDITOS: float = 0.60
## Medalla máxima según las veces que se siguió tras una derrota: 0 → sin límite, 1 → plata, 2 o más → bronce.
const MEDALLA_TOPE: Array[StringName] = [&"", &"plata", &"bronce"]

## Pantalla de derrota: cámara lenta y cámara que se aleja de los restos; los botones tardan en aparecer (que pese).
const DERROTA: Dictionary = {
	"camara_lenta": 0.3,
	"camara_lenta_duracion": 2.4,
	"camara_duracion": 5.0,
	"alejar": 60.0,
	"subir": 22.0,
	"espera_botones": 1.8,
	"tono_explosion": 0.5,
}
## Quién habla por radio en la derrota (DatosRadio.PERSONAJES) y qué dice en cada misión.
const RADIO_PERSONAJE: StringName = &"mendez"
const RADIO: Dictionary = {
	&"m1": "DERROTA_RADIO_M1", &"m2": "DERROTA_RADIO_M2", &"m3": "DERROTA_RADIO_M3",
	&"m4": "DERROTA_RADIO_M4", &"m5": "DERROTA_RADIO_M5", &"m6": "DERROTA_RADIO_M6",
}


static func nivel(dificultad: StringName) -> Dictionary:
	return POR_DIFICULTAD.get(dificultad, POR_DIFICULTAD[&"normal"])


## ¿Esta misión se juega con naves contadas y derrota? Solo las misiones de campaña en modo campaña.
static func aplica(id_mision: StringName, modo: StringName) -> bool:
	return modo == &"campana" and id_mision in DatosCampana.ORDEN


static func vidas(dificultad: StringName) -> int:
	return int(nivel(dificultad)["vidas"])


## Fracción del puntaje final que se pierde por las naves perdidas.
static func penalizacion_puntaje(dificultad: StringName, perdidas: int) -> float:
	return minf(TOPE_PUNTAJE, float(nivel(dificultad)["puntaje_muerte"]) * float(maxi(0, perdidas)))


## Fracción de la paga de la misión (base + puntaje) que se pierde: naves perdidas + veces que se siguió tras una derrota.
static func penalizacion_creditos(dificultad: StringName, perdidas: int, continuaciones: int) -> float:
	var n: Dictionary = nivel(dificultad)
	return minf(TOPE_CREDITOS, float(n["creditos_muerte"]) * float(maxi(0, perdidas))
		+ float(n["creditos_derrota"]) * float(maxi(0, continuaciones)))


static func medalla_tope(continuaciones: int) -> StringName:
	return MEDALLA_TOPE[clampi(continuaciones, 0, MEDALLA_TOPE.size() - 1)]


## Índices de tramo que son punto de control en la definición de una misión (el 0 siempre lo es).
static func puntos_control(definicion: Dictionary) -> Array[int]:
	var lista: Array[int] = [0]
	for valor: Variant in definicion.get("puntos_control", []):
		if not int(valor) in lista:
			lista.append(int(valor))
	lista.sort()
	return lista
