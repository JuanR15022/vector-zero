class_name DatosPasajes
extends RefCounted
## v1.1 · Pasajes estrechos OPCIONALES de las zonas de vuelo libre (cañones, túneles, techos bajos, arcos). Los pone el
## generador de mundo (GeneradorMundo._generar_pasajes) lejos de las rutas obligatorias, con su propio azar (no cambia el
## resto del mundo), y sirven para quitarse de encima a los perseguidores (DatosPilotaje). Cada mundo tiene sus formas.

## Formas por mundo, en orden (las zonas pequeñas solo ponen las primeras: ver MAX_ZONA_CHICA).
const POR_MUNDO: Dictionary = {
	&"asteroides": [&"desfiladero", &"tunel", &"arco"],
	&"canon": [&"desfiladero", &"arco", &"desfiladero"],
	&"estacion": [&"tunel", &"techo", &"arco"],
	&"tormenta": [&"arco", &"desfiladero", &"techo"],
	&"nodriza": [&"tunel", &"techo", &"desfiladero"],
	&"final": [&"desfiladero", &"tunel", &"arco"],
}
## Medidas (m). ancho × alto: hueco libre por dentro; largo: del paso; grosor: de las paredes.
## desfiladero: dos paredes altas (abierto arriba y abajo: se rodea por encima). tunel: cerrado por los cuatro lados.
## techo: losa arriba y abajo (abierto a los lados). arco: tres pórticos seguidos (pilares + dintel; abierto por abajo).
const FORMAS: Dictionary = {
	&"desfiladero": {"ancho": 34.0, "alto": 96.0, "largo": 190.0, "grosor": 26.0},
	&"tunel": {"ancho": 36.0, "alto": 28.0, "largo": 170.0, "grosor": 14.0},
	&"techo": {"ancho": 110.0, "alto": 27.0, "largo": 150.0, "grosor": 14.0},
	&"arco": {"ancho": 42.0, "alto": 34.0, "largo": 150.0, "grosor": 16.0, "porticos": 3, "largo_portico": 26.0},
}
## Intentos de colocación por pasaje y fracción del medio tamaño de la zona donde pueden caer (vertical: aparte).
const INTENTOS: int = 400
const FRACCION_ZONA: float = 0.6
const FRACCION_VERTICAL: float = 0.45
## Distancia mínima entre centros de dos pasajes y de un pasaje al centro de la zona (m).
const SEPARACION: float = 240.0
const LEJOS_DEL_CENTRO: float = 110.0
## Tramo libre delante de cada boca (m) y fracción máxima del límite de la zona en la que puede quedar una boca.
const BOCA_LIBRE: float = 70.0
const LIMITE_MAX: float = 0.82
## Zonas de radio menor que esto (m) solo llevan MAX_ZONA_CHICA pasajes.
const ZONA_CHICA: float = 460.0
const MAX_ZONA_CHICA: int = 2
## Marcas de luz de las bocas (material emisivo del mundo) y cada cuántos metros va una guía por dentro.
const MATERIAL_MARCA: StringName = &"latido_frio"
const PASO_GUIA: float = 40.0
