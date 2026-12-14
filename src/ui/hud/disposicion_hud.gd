class_name DisposicionHud
extends RefCounted
## Disposición del HUD por resolución (fase 11): un único sitio calcula los rectángulos de cada bloque a partir del
## tamaño de pantalla, con escala por altura (1080p = 1). Lo usan el dibujo, el panel de radio y las pruebas de solapes.

const ESCALA_MIN: float = 0.65
const ESCALA_MAX: float = 1.5
const MARGEN: float = 24.0
const VITALES: Vector2 = Vector2(336.0, 118.0)
const ARMAS: Vector2 = Vector2(304.0, 138.0)
const RANURA: Vector2 = Vector2(304.0, 88.0)
const MARCADOR: Vector2 = Vector2(296.0, 112.0)
const RADIO: Vector2 = Vector2(452.0, 128.0)
const RADAR: float = 116.0
const OBJETIVO: Vector2 = Vector2(560.0, 44.0)
const JEFE: Vector2 = Vector2(540.0, 56.0)
const ALERTA: Vector2 = Vector2(560.0, 70.0)
const AYUDAS: Vector2 = Vector2(640.0, 34.0)
## v1.2: zona de subtítulos (abajo al centro, encima de las ayudas, entre vitales y armas y bajo el anillo de chevrones
## de amenaza). Caben dos líneas al 100 %; con texto más grande o más largo, el texto crece hacia arriba.
const SUBTITULOS_ANCHO: float = 1120.0
const SUBTITULOS_HOLGURA_ANILLO: float = 20.0


static func escala(tam: Vector2) -> float:
	return clampf(tam.y / 1080.0, ESCALA_MIN, ESCALA_MAX)


## Rectángulos de cada bloque. `con_ranura`: hay arma equipada / habilidad (fase 9C). `con_radar`: zona abierta.
static func calcular(tam: Vector2, con_ranura: bool = false, con_radar: bool = false) -> Dictionary:
	var e: float = escala(tam)
	var m: float = MARGEN * e
	var r: Dictionary = {}
	r["vitales"] = Rect2(Vector2(m, tam.y - m - VITALES.y * e), VITALES * e)
	var armas: Rect2 = Rect2(Vector2(tam.x - m - ARMAS.x * e, tam.y - m - ARMAS.y * e), ARMAS * e)
	r["armas"] = armas
	if con_ranura:
		r["ranura"] = Rect2(Vector2(armas.position.x, armas.position.y - 10.0 * e - RANURA.y * e), RANURA * e)
	r["marcador"] = Rect2(Vector2(tam.x - m - MARCADOR.x * e, m), MARCADOR * e)
	var radio: Rect2 = Rect2(Vector2(m, m), RADIO * e)
	r["radio"] = radio
	if con_radar:
		r["radar"] = Rect2(Vector2(m, radio.end.y + 14.0 * e), Vector2(RADAR, RADAR) * e)
	# Centro: entre el radio (izquierda) y el marcador (derecha), sin pisarlos.
	var libre_izq: float = radio.end.x + 12.0 * e
	var libre_der: float = tam.x - m - MARCADOR.x * e - 12.0 * e
	var ancho_obj: float = minf(OBJETIVO.x * e, (minf(tam.x * 0.5 - libre_izq, libre_der - tam.x * 0.5)) * 2.0)
	r["objetivo"] = Rect2(Vector2(tam.x * 0.5 - ancho_obj * 0.5, m * 0.5), Vector2(ancho_obj, OBJETIVO.y * e))
	var ancho_jefe: float = minf(JEFE.x * e, ancho_obj)
	r["jefe"] = Rect2(Vector2(tam.x * 0.5 - ancho_jefe * 0.5, m * 0.5 + OBJETIVO.y * e + 6.0 * e), Vector2(ancho_jefe, JEFE.y * e))
	r["alerta"] = Rect2(Vector2(tam.x * 0.5 - ALERTA.x * e * 0.5, tam.y * 0.235 - ALERTA.y * e * 0.5), ALERTA * e)
	var ancho_ayudas: float = minf(AYUDAS.x * e, armas.position.x - (m + VITALES.x * e) - 24.0 * e)
	r["ayudas"] = Rect2(Vector2(tam.x * 0.5 - ancho_ayudas * 0.5, tam.y - 14.0 * e - AYUDAS.y * e), Vector2(ancho_ayudas, AYUDAS.y * e))
	var libre_sub: float = minf(tam.x * 0.5 - (m + VITALES.x * e), armas.position.x - tam.x * 0.5) - 20.0 * e
	var ancho_sub: float = minf(SUBTITULOS_ANCHO * e, libre_sub * 2.0)
	var fondo_sub: float = (r["ayudas"] as Rect2).position.y - 8.0 * e
	var tope_sub: float = tam.y * 0.5 + MarcadoresHud.anillo_amenazas(tam, e).y + SUBTITULOS_HOLGURA_ANILLO * e
	r["subtitulos"] = Rect2(Vector2(tam.x * 0.5 - ancho_sub * 0.5, tope_sub), Vector2(ancho_sub, maxf(fondo_sub - tope_sub, 1.0)))
	return r


## Pares de bloques que se pisan (vacío = disposición correcta) y bloques que salen de la pantalla.
static func solapes(rects: Dictionary, tam: Vector2) -> Array[String]:
	var fallos: Array[String] = []
	var claves: Array = rects.keys()
	var pantalla: Rect2 = Rect2(Vector2.ZERO, tam)
	for i: int in range(claves.size()):
		var a: Rect2 = rects[claves[i]] as Rect2
		if not pantalla.encloses(a):
			fallos.append("%s fuera de pantalla" % claves[i])
		for j: int in range(i + 1, claves.size()):
			var b: Rect2 = rects[claves[j]] as Rect2
			if a.intersects(b):
				fallos.append("%s pisa %s" % [claves[i], claves[j]])
	return fallos
