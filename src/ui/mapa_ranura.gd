class_name MapaRanura
extends Control
## Mini mapa estelar de una campaña guardada (selector de ranuras, v1.4): las 6 misiones como sistemas unidos por la
## ruta; cada sistema se enciende al completarse, con el color de su mejor medalla, y gana un anillo cuando su jefe cayó.
## Solo dibuja; el estado sale de `estado(progreso)` (puro, lo comprueban las pruebas).

const COLOR_MEDALLA: Dictionary = {"": Color("#00E5FF"), "bronce": Color("#CD7F32"), "plata": Color("#C9D3DC"), "oro": Color("#FFD43B")}
## Altura relativa de cada sistema en la tira (zigzag suave: se lee como una ruta, no como una barra).
const ALTURAS: Array[float] = [0.62, 0.34, 0.58, 0.30, 0.60, 0.38]

var progreso: Dictionary = {}:
	set(valor):
		progreso = valor
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Jefe de cada misión de campaña (id de DatosJefes), leído de los datos de la misión.
static func jefe_de(id: StringName) -> String:
	for tramo: Variant in DatosCampana.definicion(id).get("tramos", []):
		if tramo is Dictionary and (tramo as Dictionary).has("jefe"):
			return String((tramo as Dictionary)["jefe"])
	return ""


## Estado de cada misión, en orden: [{id, completada, medalla ("" | bronce | plata | oro), jefe (vencido), abierta}].
static func estado(p: Dictionary) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var derrotados: Array = p.get("derrotados", []) if p.get("derrotados") is Array else []
	for id: StringName in DatosCampana.ORDEN:
		var hecha: bool = not p.is_empty() and Progreso.completada(p, id)
		var medalla: String = ""
		if hecha:
			medalla = String(Progreso.ficha(p, id).get("medalla", ""))
		var jefe: String = jefe_de(id)
		lista.append({"id": String(id), "completada": hecha, "medalla": medalla,
			"jefe": not jefe.is_empty() and jefe in derrotados,
			"abierta": not p.is_empty() and Progreso.mision_desbloqueada(p, id)})
	return lista


static func completadas(p: Dictionary) -> int:
	var n: int = 0
	for e: Dictionary in estado(p):
		if bool(e["completada"]):
			n += 1
	return n


static func jefes_vencidos(p: Dictionary) -> int:
	var n: int = 0
	for e: Dictionary in estado(p):
		if bool(e["jefe"]):
			n += 1
	return n


func _draw() -> void:
	var lista: Array[Dictionary] = estado(progreso)
	var n: int = lista.size()
	if n == 0:
		return
	var margen: float = 16.0
	var paso: float = (size.x - margen * 2.0) / float(maxi(1, n - 1))
	var puntos: PackedVector2Array = PackedVector2Array()
	for i: int in range(n):
		puntos.append(Vector2(margen + paso * float(i), size.y * ALTURAS[i % ALTURAS.size()]))
	for i: int in range(n - 1):
		var hecho: bool = bool(lista[i]["completada"])
		draw_line(puntos[i], puntos[i + 1], Color(TemaUI.CIAN, 0.75) if hecho else Color(TemaUI.BORDE, 0.5), 2.0 if hecho else 1.0, true)
	var fuente: Font = TemaUI.fuente_dato()
	for i: int in range(n):
		var e: Dictionary = lista[i]
		var c: Vector2 = puntos[i]
		if bool(e["completada"]):
			var color: Color = COLOR_MEDALLA.get(String(e["medalla"]), COLOR_MEDALLA[""]) as Color
			draw_circle(c, 11.0, Color(color, 0.16))
			draw_circle(c, 6.0, color)
			if bool(e["jefe"]):
				draw_arc(c, 10.0, 0.0, TAU, 24, Color(color, 0.95), 1.5, true)
		else:
			var tenue: Color = Color(TemaUI.TEXTO_TENUE, 0.75 if bool(e["abierta"]) else 0.3)
			draw_arc(c, 5.0, 0.0, TAU, 20, tenue, 1.5, true)
		draw_string(fuente, c + Vector2(-5.0, 24.0), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11,
			Color(TemaUI.TEXTO_TENUE, 0.9 if bool(e["completada"]) else 0.5))
