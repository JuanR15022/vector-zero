class_name DatosLogros
extends RefCounted
## Catálogo de logros (v1.2, Steam). `id` estable en MAYÚSCULAS_ASCII (es también el nombre de API del logro en Steamworks).
## Textos en i18n/textos.csv: LOGRO_<ID>_N (nombre) y LOGRO_<ID>_D (descripción). `oculto`: la pantalla muestra "???" hasta
## conseguirlo. `icono`: ruta res:// opcional (vacío = acento de la categoría).
##
## Condición (`cond`, una sola clave; todas se reducen a "actual >= objetivo", ver Logros.progreso_de):
##   mision: id completada · misiones: N completadas · mision_dif: [id, dificultad] · medalla_min: [rango, N misiones con ese
##   rango o mejor] · insignia: [id, N misiones] · nucleos / secretos / rescates / desafios: N en total · arcade_completo ·
##   asalto_completo · jefe: id derrotado · jefes: N derrotados · arma_rareza: [rareza, N armas] · pilotos: N habilidades desbloqueadas ·
##   galeria: N fichas · contador: [clave, N] (contadores propios de Logros, p. ej. derribos por MANIOBRA).

## Orden de las categorías en la pantalla y color de acento de cada una.
const CATEGORIAS: Array[StringName] = [&"campana", &"medallas", &"insignias", &"coleccion", &"vuelo_libre", &"modos", &"combate", &"flota"]

## Duración del aviso (toast) en segundos y su ancho en píxeles del lienzo 1080p.
const GENERAL: Dictionary = {"toast_segundos": 4.5, "toast_ancho": 460.0}

const LOGROS: Array[Dictionary] = [
	{"id": &"PRIMERA_MISION", "cat": &"campana", "cond": {"mision": "m1"}, "oculto": false, "icono": ""},
	{"id": &"CAMPANA_COMPLETA", "cat": &"campana", "cond": {"misiones": 6}, "oculto": false, "icono": ""},
	{"id": &"VETERANO_DIFICIL", "cat": &"campana", "cond": {"mision_dif": ["m6", "dificil"]}, "oculto": false, "icono": ""},
	{"id": &"PESADILLA_SUPERADA", "cat": &"campana", "cond": {"mision_dif": ["m6", "pesadilla"]}, "oculto": true, "icono": ""},
	{"id": &"PRIMERA_MEDALLA", "cat": &"medallas", "cond": {"medalla_min": ["bronce", 1]}, "oculto": false, "icono": ""},
	{"id": &"PRIMER_ORO", "cat": &"medallas", "cond": {"medalla_min": ["oro", 1]}, "oculto": false, "icono": ""},
	{"id": &"TODO_ORO", "cat": &"medallas", "cond": {"medalla_min": ["oro", 6]}, "oculto": false, "icono": ""},
	{"id": &"PRIMER_AS", "cat": &"insignias", "cond": {"insignia": ["as", 1]}, "oculto": false, "icono": ""},
	{"id": &"ESCUADRON_DE_ASES", "cat": &"insignias", "cond": {"insignia": ["as", 6]}, "oculto": false, "icono": ""},
	{"id": &"ARCHIVISTA", "cat": &"insignias", "cond": {"insignia": ["archivista", 1]}, "oculto": false, "icono": ""},
	{"id": &"RELAMPAGO", "cat": &"insignias", "cond": {"insignia": ["relampago", 1]}, "oculto": false, "icono": ""},
	{"id": &"HEROE", "cat": &"insignias", "cond": {"insignia": ["heroe", 1]}, "oculto": false, "icono": ""},
	{"id": &"NUCLEOS_10", "cat": &"coleccion", "cond": {"nucleos": 10}, "oculto": false, "icono": ""},
	{"id": &"NUCLEOS_30", "cat": &"coleccion", "cond": {"nucleos": 30}, "oculto": false, "icono": ""},
	{"id": &"PRIMER_SECRETO", "cat": &"coleccion", "cond": {"secretos": 1}, "oculto": false, "icono": ""},
	{"id": &"CAZASECRETOS", "cat": &"coleccion", "cond": {"secretos": 6}, "oculto": false, "icono": ""},
	{"id": &"PRIMER_RESCATE", "cat": &"coleccion", "cond": {"rescates": 1}, "oculto": false, "icono": ""},
	{"id": &"RESCATISTA", "cat": &"coleccion", "cond": {"rescates": 6}, "oculto": false, "icono": ""},
	{"id": &"DESAFIO_VUELO_LIBRE", "cat": &"vuelo_libre", "cond": {"desafios": 1}, "oculto": false, "icono": ""},
	{"id": &"MAESTRO_VUELO_LIBRE", "cat": &"vuelo_libre", "cond": {"desafios": 12}, "oculto": false, "icono": ""},
	{"id": &"ARCADE_COMPLETO", "cat": &"modos", "cond": {"arcade_completo": true}, "oculto": false, "icono": ""},
	{"id": &"ASALTO_COMPLETO", "cat": &"modos", "cond": {"asalto_completo": true}, "oculto": false, "icono": ""},
	{"id": &"PRIMER_JEFE", "cat": &"combate", "cond": {"jefe": "j1"}, "oculto": false, "icono": ""},
	{"id": &"CAZAJEFES", "cat": &"combate", "cond": {"jefes": 6}, "oculto": false, "icono": ""},
	{"id": &"MANIOBRA_1", "cat": &"combate", "cond": {"contador": ["maniobras", 1]}, "oculto": false, "icono": ""},
	{"id": &"MANIOBRA_25", "cat": &"combate", "cond": {"contador": ["maniobras", 25]}, "oculto": false, "icono": ""},
	{"id": &"ARMA_EPICA", "cat": &"flota", "cond": {"arma_rareza": ["epica", 1]}, "oculto": false, "icono": ""},
	{"id": &"ARMA_LEGENDARIA", "cat": &"flota", "cond": {"arma_rareza": ["legendaria", 1]}, "oculto": true, "icono": ""},
	{"id": &"EQUIPO_COMPLETO", "cat": &"flota", "cond": {"pilotos": 4}, "oculto": true, "icono": ""},
	{"id": &"ARCHIVO_GALERIA", "cat": &"flota", "cond": {"galeria": 19}, "oculto": true, "icono": ""},
]


static func ids() -> Array[StringName]:
	var lista: Array[StringName] = []
	for l: Dictionary in LOGROS:
		lista.append(l["id"] as StringName)
	return lista


static func ficha(id: StringName) -> Dictionary:
	for l: Dictionary in LOGROS:
		if l["id"] == id:
			return l
	return {}


static func clave_nombre(id: StringName) -> String:
	return "LOGRO_%s_N" % String(id)


static func clave_desc(id: StringName) -> String:
	return "LOGRO_%s_D" % String(id)


static func color(id: StringName) -> Color:
	match StringName(String(ficha(id).get("cat", "campana"))):
		&"medallas":
			return TemaUI.AMARILLO
		&"insignias", &"combate":
			return TemaUI.NARANJA
		&"coleccion":
			return TemaUI.VERDE
		&"vuelo_libre":
			return TemaUI.AZUL
		&"modos":
			return TemaUI.ROJO
		&"flota":
			return TemaUI.TITANIO
	return TemaUI.CIAN
