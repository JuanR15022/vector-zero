class_name MapaZona
extends Control
## v1.2 · Mapa de la zona libre en la pausa: vista superior (arriba = norte, el -Z del mundo) con lo mismo que el radar pero
## completo: el límite de la zona, tu nave con su rumbo, enemigos, objetivo actual, portal de salida, comerciante, aliado,
## pasajes estrechos y blancos; con la altura relativa (cuña) y una leyenda. Se dibuja de una vez al abrir la pausa (con el
## juego detenido no cambia nada): sin nodos ni coste por frame.

const MARGEN: float = 14.0
const MARGEN_ESCALA: float = 1.12
const PUNTOS_BORDE: int = 96
const COLOR_FONDO: Color = Color(0.012, 0.035, 0.066, 0.86)

var mision: Mision = null
var _col_enemigo: Color = Paleta.ROJO_AMENAZA
var _col_aliado: Color = Paleta.VERDE_VITAL


func _init() -> void:
	name = "MapaZona"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(520.0, 560.0)


func configurar(m: Mision) -> void:
	mision = m
	_col_enemigo = RadarHud.color_bando(&"enemigo", Paleta.ROJO_AMENAZA)
	_col_aliado = RadarHud.color_bando(&"aliado", Paleta.VERDE_VITAL)
	queue_redraw()


## Hay mapa si la misión está en una zona libre con límites.
static func disponible(m: Mision) -> bool:
	return m != null and m.nave != null and m.en_libre() and m.limites != null and m.limites.curva == null


## Marcas del mapa: [{tipo, pos}] (jugador, enemigo, blanco, objetivo, portal, comerciante, aliado, nucleo). Los pasajes van
## aparte (`pasajes`).
static func marcas(m: Mision) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if not disponible(m):
		return lista
	lista.append({"tipo": &"jugador", "pos": m.nave.global_position})
	for e: Enemigo in m.enemigos:
		if is_instance_valid(e) and e.vivo():
			lista.append({"tipo": &"enemigo", "pos": e.global_position})
	for c: Comerciante in m.comerciantes:
		if is_instance_valid(c):
			lista.append({"tipo": &"comerciante", "pos": c.global_position})
	for n: Coleccionable in m.coleccionables:
		if is_instance_valid(n) and not n.recogido:
			lista.append({"tipo": &"nucleo", "pos": n.global_position})
	if m.tramo_actual is TramoArena:
		var arena: TramoArena = m.tramo_actual as TramoArena
		if arena.rescate != null and not arena.rescate.hecho:
			lista.append({"tipo": &"aliado", "pos": arena.rescate.centro})
		for clave: Variant in arena.blancos:
			var b: Variant = arena.blancos[clave]
			if is_instance_valid(b) and (b as BlancoFijo).activo():
				lista.append({"tipo": &"blanco", "pos": (b as BlancoFijo).global_position})
	for destino: Dictionary in RadarHud.destinos_zona(m):
		lista.append({"tipo": destino["tipo"], "pos": destino["pos"]})
	return lista


## Pasajes estrechos de la zona: [{a, b, ancho}] (extremos en el mundo y ancho del hueco).
static func pasajes(m: Mision) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if m != null and m.tramo_actual is TramoArena:
		var arena: TramoArena = m.tramo_actual as TramoArena
		if arena.generador != null:
			for p: Dictionary in arena.generador.pasajes:
				lista.append({"a": p["a"], "b": p["b"], "ancho": float(p["ancho"])})
	return lista


## Mitad del lado visible (m) para que quepa toda la zona.
static func extension(lim: Limites) -> float:
	var mayor: float = 1.0
	for i: int in range(PUNTOS_BORDE):
		var d: Vector3 = RadarHud.punto_limite(lim, i, PUNTOS_BORDE) - lim.centro
		mayor = maxf(mayor, maxf(absf(d.x), absf(d.z)))
	return mayor * MARGEN_ESCALA


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), COLOR_FONDO)
	draw_rect(Rect2(Vector2.ZERO, size), EstiloHud.alfa(Paleta.CIAN_PULSO, 0.55), false, 1.5)
	if not disponible(mision):
		return
	var esc: float = clampf(size.y / 560.0, 0.8, 1.5)
	var alto_ley: float = 5.0 * 16.0 * esc + 22.0 * esc
	var arriba: float = 34.0 * esc
	var lado: float = minf(size.x - MARGEN * 2.0, size.y - alto_ley - arriba - MARGEN)
	var centro: Vector2 = Vector2(size.x * 0.5, arriba + lado * 0.5)
	draw_string(ThemeDB.fallback_font, Vector2(MARGEN, 22.0 * esc), TranslationServer.translate("PAUSA_MAPA"), HORIZONTAL_ALIGNMENT_LEFT, -1,
		maxi(12, roundi(16.0 * esc)), Paleta.CIAN_PULSO)
	var lim: Limites = mision.limites
	var escala: float = lado * 0.5 / extension(lim)
	var nave_pos: Vector3 = mision.nave.global_position
	# Rejilla suave y borde del mapa.
	var marco: Rect2 = Rect2(centro - Vector2.ONE * lado * 0.5, Vector2.ONE * lado)
	draw_rect(marco, Color(0.02, 0.06, 0.1, 0.55))
	for k: int in range(1, 4):
		var f: float = float(k) / 4.0
		draw_line(Vector2(marco.position.x + marco.size.x * f, marco.position.y), Vector2(marco.position.x + marco.size.x * f, marco.end.y),
			EstiloHud.alfa(Paleta.CIAN_PULSO, 0.1), 1.0)
		draw_line(Vector2(marco.position.x, marco.position.y + marco.size.y * f), Vector2(marco.end.x, marco.position.y + marco.size.y * f),
			EstiloHud.alfa(Paleta.CIAN_PULSO, 0.1), 1.0)
	draw_rect(marco, EstiloHud.alfa(Paleta.CIAN_PULSO, 0.4), false, 1.0)
	# Límite de la zona (trazo continuo; ámbar si la nave está en el aviso).
	var col_lim: Color = RadarHud.COLOR_LIMITE_AVISO if lim.en_aviso(nave_pos) else RadarHud.COLOR_LIMITE
	var previo: Vector2 = _a_mapa(RadarHud.punto_limite(lim, 0, PUNTOS_BORDE), lim.centro, centro, escala)
	for i: int in range(1, PUNTOS_BORDE + 1):
		var actual: Vector2 = _a_mapa(RadarHud.punto_limite(lim, i % PUNTOS_BORDE, PUNTOS_BORDE), lim.centro, centro, escala)
		draw_line(previo, actual, EstiloHud.alfa(col_lim, 0.9), maxf(1.6, 2.0 * esc))
		previo = actual
	# Pasajes estrechos: dos paredes paralelas con el ancho real del hueco.
	for p: Dictionary in pasajes(mision):
		var a: Vector2 = _a_mapa(p["a"] as Vector3, lim.centro, centro, escala)
		var b: Vector2 = _a_mapa(p["b"] as Vector3, lim.centro, centro, escala)
		var dir: Vector2 = (b - a).normalized()
		var perp: Vector2 = Vector2(-dir.y, dir.x) * maxf(float(p["ancho"]) * escala * 0.5, 2.5 * esc)
		draw_line(a + perp, b + perp, RadarHud.COLOR_PASAJE, maxf(1.6, 2.0 * esc))
		draw_line(a - perp, b - perp, RadarHud.COLOR_PASAJE, maxf(1.6, 2.0 * esc))
	# Norte.
	var fuente: Font = ThemeDB.fallback_font
	var f_tam: int = maxi(11, roundi(14.0 * esc))
	draw_colored_polygon(PackedVector2Array([Vector2(marco.end.x - 16.0 * esc, marco.position.y + 8.0 * esc),
		Vector2(marco.end.x - 10.0 * esc, marco.position.y + 22.0 * esc), Vector2(marco.end.x - 22.0 * esc, marco.position.y + 22.0 * esc)]), RadarHud.COLOR_NORTE)
	draw_string(fuente, Vector2(marco.end.x - 20.0 * esc, marco.position.y + 38.0 * esc), TranslationServer.translate("RADAR_NORTE"),
		HORIZONTAL_ALIGNMENT_LEFT, -1, f_tam, RadarHud.COLOR_NORTE)
	# Marcas (la nave al final para que quede encima).
	var jugador: Dictionary = {}
	for m: Dictionary in marcas(mision):
		var tipo: StringName = StringName(m["tipo"])
		if tipo == &"jugador":
			jugador = m
			continue
		var pos: Vector3 = m["pos"] as Vector3
		var q: Vector2 = _a_mapa(pos, lim.centro, centro, escala)
		q = Vector2(clampf(q.x, marco.position.x + 3.0, marco.end.x - 3.0), clampf(q.y, marco.position.y + 3.0, marco.end.y - 3.0))
		_marca(q, tipo, esc)
		RadarHud.marca_altura(self, q, pos.y - nave_pos.y, 4.0 * esc, _color_de(tipo), esc)
	if not jugador.is_empty():
		var q_j: Vector2 = _a_mapa(nave_pos, lim.centro, centro, escala)
		var frente: Vector3 = mision.nave.frente()
		var dir_j: Vector2 = Vector2(frente.x, frente.z).normalized() if Vector2(frente.x, frente.z).length() > 0.05 else Vector2.UP
		var perp_j: Vector2 = Vector2(-dir_j.y, dir_j.x)
		draw_colored_polygon(PackedVector2Array([q_j + dir_j * 9.0 * esc, q_j - dir_j * 6.0 * esc + perp_j * 5.5 * esc,
			q_j - dir_j * 6.0 * esc - perp_j * 5.5 * esc]), Paleta.TITANIO)
	# Leyenda.
	RadarHud.dibujar_leyenda(self, RadarHud.LEYENDA_MAPA, Vector2(MARGEN + 6.0, marco.end.y + 18.0 * esc), size.x * 0.5 - MARGEN, esc, _col_enemigo,
		_col_aliado, 13.0)


func _a_mapa(pos: Vector3, centro_zona: Vector3, centro_px: Vector2, escala: float) -> Vector2:
	return centro_px + Vector2(pos.x - centro_zona.x, pos.z - centro_zona.z) * escala


func _color_de(tipo: StringName) -> Color:
	match tipo:
		&"enemigo":
			return _col_enemigo
		&"aliado":
			return _col_aliado
		&"portal":
			return Paleta.CIAN_PULSO
		&"comerciante", &"nucleo":
			return Paleta.AMARILLO_BALIZA
	return Paleta.AMBAR_CONTENEDOR


func _marca(q: Vector2, tipo: StringName, esc: float) -> void:
	match tipo:
		&"enemigo":
			draw_circle(q, 3.4 * esc, _col_enemigo)
		&"aliado":
			draw_circle(q, 4.2 * esc, _col_aliado)
		&"nucleo":
			draw_circle(q, 3.0 * esc, Paleta.AMARILLO_BALIZA)
		&"blanco":
			draw_rect(Rect2(q - Vector2.ONE * 3.0 * esc, Vector2.ONE * 6.0 * esc), EstiloHud.alfa(Paleta.AMBAR_CONTENEDOR, 0.7))
		&"objetivo":
			draw_rect(Rect2(q - Vector2.ONE * 4.5 * esc, Vector2.ONE * 9.0 * esc), Paleta.AMBAR_CONTENEDOR)
			draw_arc(q, 9.0 * esc, 0.0, TAU, 18, EstiloHud.alfa(Paleta.AMBAR_CONTENEDOR, 0.9), maxf(1.2, 1.5 * esc))
		&"portal":
			draw_arc(q, 7.0 * esc, 0.0, TAU, 20, Paleta.CIAN_PULSO, maxf(1.6, 2.2 * esc))
			draw_arc(q, 3.0 * esc, 0.0, TAU, 12, EstiloHud.alfa(Paleta.CIAN_PULSO, 0.7), 1.2)
		&"comerciante":
			var r: float = 5.5 * esc
			draw_colored_polygon(PackedVector2Array([q + Vector2(0, -r), q + Vector2(r, 0), q + Vector2(0, r), q + Vector2(-r, 0)]), Paleta.AMARILLO_BALIZA)
