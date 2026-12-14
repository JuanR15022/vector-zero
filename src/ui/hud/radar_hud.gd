class_name RadarHud
extends RefCounted
## Radar 2D circular compacto en Zonas Abiertas (GDD §13.4): muestra enemigos en rojo, aliados en verde,
## blancos/portal en blanco-cian y señales/secretos/núcleos cercanos en amarillo pulsante.
## v1.2: altura relativa (cuña y trazo vertical en lo que está claramente por encima o por debajo), borde de la zona
## cuando entra en alcance, norte y puntos cardinales respecto al morro de la nave, leyenda compacta y, para el marcador en
## pantalla y el mapa de la pausa, `destinos_zona` (objetivo actual y portal de salida). Todo se dibuja con primitivas del
## lienzo: sin nodos ni memoria por frame.

const ALCANCE: float = 480.0
const ALCANCE_SECRETO: float = 260.0
## Diferencia de altura (m) a partir de la cual un punto cuenta como "por encima" o "por debajo", y a la que su trazo es el más largo.
const UMBRAL_ALTURA: float = 35.0
const ALTURA_TOPE: float = 150.0
## Segmentos con los que se dibuja el borde de la zona (la mitad se pinta: línea discontinua).
const PASOS_LIMITE: int = 72
const COLOR_NORTE: Color = Color(1.0, 0.78, 0.3)
const COLOR_LIMITE: Color = Color(0.35, 0.8, 1.0)
const COLOR_LIMITE_AVISO: Color = Color(1.0, 0.72, 0.2)
const COLOR_PASAJE: Color = Color(0.45, 0.95, 0.85)
## Leyenda: [forma, clave de texto]. Las formas las dibuja `_icono_leyenda`.
const LEYENDA: Array[Array] = [
	[&"enemigo", "RADAR_LEY_ENEMIGO"], [&"objetivo", "RADAR_LEY_OBJETIVO"], [&"portal", "RADAR_LEY_PORTAL"],
	[&"comerciante", "RADAR_LEY_COMERCIANTE"], [&"aliado", "RADAR_LEY_ALIADO"], [&"altura", "RADAR_LEY_ALTURA"],
	[&"limite", "RADAR_LEY_LIMITE"], [&"norte", "RADAR_LEY_NORTE"],
]
## La del mapa de la pausa suma los pasajes estrechos y tu nave.
const LEYENDA_MAPA: Array[Array] = [
	[&"jugador", "RADAR_LEY_JUGADOR"], [&"enemigo", "RADAR_LEY_ENEMIGO"], [&"objetivo", "RADAR_LEY_OBJETIVO"], [&"portal", "RADAR_LEY_PORTAL"],
	[&"comerciante", "RADAR_LEY_COMERCIANTE"], [&"aliado", "RADAR_LEY_ALIADO"], [&"pasaje", "RADAR_LEY_PASAJE"], [&"limite", "RADAR_LEY_LIMITE"],
	[&"altura", "RADAR_LEY_ALTURA"], [&"norte", "RADAR_LEY_NORTE"],
]


# --- Funciones puras (las usan el radar, el marcador en pantalla, el mapa de la pausa y las pruebas) -------------------

## Color de un bando: el de Ajustes.color_bando(clave) si existe (paleta accesible, la añade otro módulo) o el actual.
static func color_bando(clave: StringName, defecto: Color) -> Color:
	if Ajustes.has_method(&"color_bando"):
		var valor: Variant = Ajustes.call(&"color_bando", clave)
		if valor is Color:
			return valor as Color
	return defecto


## 1 si está claramente por encima (diferencia de altura en el marco de la nave), -1 por debajo y 0 a su altura.
static func altura(rel_y: float) -> int:
	if rel_y > UMBRAL_ALTURA:
		return 1
	if rel_y < -UMBRAL_ALTURA:
		return -1
	return 0


## Posición relativa al morro de la nave (x derecha, y arriba, -z delante).
static func relativa(inv: Basis, origen: Vector3, objetivo: Vector3) -> Vector3:
	return inv * (objetivo - origen)


## Dirección del norte (-Z del mundo) en el plano del radar (arriba de la pantalla = delante de la nave). ZERO si la nave
## mira casi en vertical y el norte no se distingue.
static func norte(inv: Basis, cardinal: Vector3 = Vector3(0.0, 0.0, -1.0)) -> Vector2:
	var rel: Vector3 = inv * cardinal
	var plano: Vector2 = Vector2(rel.x, rel.z)
	return plano.normalized() if plano.length() > 0.08 else Vector2.ZERO


## Punto i de n sobre el borde de la zona (en su plano horizontal): circunferencia si es esfera, perímetro si es caja.
static func punto_limite(lim: Limites, i: int, n: int) -> Vector3:
	var u: float = float(i) / float(maxi(n, 1))
	if lim.caja == Vector3.ZERO:
		var a: float = u * TAU
		return lim.centro + Vector3(cos(a), 0.0, sin(a)) * lim.radio
	var cx: float = lim.caja.x
	var cz: float = lim.caja.z
	var esquinas: Array[Vector2] = [Vector2(-cx, -cz), Vector2(cx, -cz), Vector2(cx, cz), Vector2(-cx, cz)]
	var lado: int = mini(int(u * 4.0), 3)
	var f: float = u * 4.0 - float(lado)
	var p: Vector2 = esquinas[lado].lerp(esquinas[(lado + 1) % 4], f)
	return lim.centro + lim.orientacion * Vector3(p.x, 0.0, p.y)


## Objetivo actual y portal de salida de la zona libre: [{tipo (&"objetivo" | &"portal"), pos, texto (clave tr)}].
## Vacío fuera de zona libre. El objetivo es el blanco activo más cercano del primer objetivo principal sin cumplir.
static func destinos_zona(mision: Mision) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if mision == null or mision.nave == null or not (mision.tramo_actual is TramoArena):
		return lista
	if mision.modo_relevo != null:
		var destino_r: Dictionary = mision.modo_relevo.destino_hud()
		if not destino_r.is_empty():
			lista.append(destino_r)
		return lista
	var arena: TramoArena = mision.tramo_actual as TramoArena
	var origen: Vector3 = mision.nave.global_position
	for objetivo: Dictionary in arena.objetivos.lista:
		if objetivo["estado"] != Objetivos.ACTIVO or bool(objetivo["opcional"]):
			continue
		var mejor: BlancoFijo = null
		var mejor_d: float = INF
		for id_blanco: StringName in (objetivo["blancos"] as Array):
			var b: Variant = arena.blancos.get(id_blanco)
			if is_instance_valid(b) and (b as BlancoFijo).activo():
				var d: float = (b as BlancoFijo).global_position.distance_squared_to(origen)
				if d < mejor_d:
					mejor_d = d
					mejor = b as BlancoFijo
		if mejor != null:
			lista.append({"tipo": &"objetivo", "pos": mejor.global_position, "texto": "HUD_DESTINO_OBJETIVO"})
		break
	if arena.portal_activo and arena.portal != null and is_instance_valid(arena.portal):
		lista.append({"tipo": &"portal", "pos": arena.portal.global_position, "texto": "HUD_DESTINO_PORTAL"})
	return lista


# --- Dibujo ------------------------------------------------------------------------------------------------------------

func dibujar(lienzo: Control, mision: Mision, esc: float, tiempo: float, rect: Rect2 = Rect2()) -> void:
	if mision == null or mision.nave == null or not mision.en_libre():
		return
	var radio: float = 56.0 * esc
	# Debajo de RadioPanel (y = 24..148) para no solaparse nunca; con `rect` (DisposicionHud) se centra en él.
	var centro: Vector2 = Vector2(24.0 * esc + radio, 162.0 * esc + radio)
	if rect.has_area():
		radio = rect.size.x * 0.5 - 2.0 * esc
		centro = rect.get_center()
	var nave: Nave = mision.nave
	var marco: Basis = nave.basis_vuelo()
	var inv: Basis = marco.inverse()
	var col_enemigo: Color = color_bando(&"enemigo", Paleta.ROJO_AMENAZA)
	var col_aliado: Color = color_bando(&"aliado", Paleta.VERDE_VITAL)

	lienzo.draw_circle(centro, radio, Color(0.012, 0.035, 0.066, 0.66))
	lienzo.draw_arc(centro, radio, 0.0, TAU, 40, EstiloHud.alfa(Paleta.CIAN_PULSO, 0.12), 5.0 * esc)
	lienzo.draw_arc(centro, radio, 0.0, TAU, 40, Color(Paleta.CIAN_PULSO.r, Paleta.CIAN_PULSO.g, Paleta.CIAN_PULSO.b, 0.7), maxf(1.2, 1.5 * esc))
	for k: int in range(12):
		var d: Vector2 = Vector2.from_angle(float(k) * TAU / 12.0)
		lienzo.draw_line(centro + d * radio, centro + d * (radio - (6.0 if k % 3 == 0 else 3.0) * esc),
			EstiloHud.alfa(Paleta.CIAN_PULSO, 0.6), maxf(1.0, esc))
	lienzo.draw_arc(centro, radio * 0.5, 0.0, TAU, 28, Color(Paleta.CIAN_PULSO.r, Paleta.CIAN_PULSO.g, Paleta.CIAN_PULSO.b, 0.25), 1.0)

	# v1.2 · Bloqueador: con la interferencia encendida el radar solo muestra estática y el rótulo (vuelve al derribarlo).
	if nave.fijacion != null and nave.fijacion.interferida():
		dibujar_estatica(lienzo, centro, radio, esc, tiempo)
		return

	# Borde de la zona: solo se ve la parte que entra en el alcance del radar.
	if mision.limites != null:
		_dibujar_limite(lienzo, centro, radio, mision.limites, nave.global_position, inv, esc)

	# Cono de visión frontal y barrido sutil.
	var cono: float = 0.55
	var p_izq: Vector2 = centro + Vector2(sin(-cono), -cos(-cono)) * radio
	var p_der: Vector2 = centro + Vector2(sin(cono), -cos(cono)) * radio
	lienzo.draw_line(centro, p_izq, Color(Paleta.CIAN_PULSO.r, Paleta.CIAN_PULSO.g, Paleta.CIAN_PULSO.b, 0.28), 1.0)
	lienzo.draw_line(centro, p_der, Color(Paleta.CIAN_PULSO.r, Paleta.CIAN_PULSO.g, Paleta.CIAN_PULSO.b, 0.28), 1.0)
	var ang_barrido: float = fposmod(tiempo * 2.2, TAU) - PI * 0.5
	lienzo.draw_line(centro, centro + Vector2(cos(ang_barrido), sin(ang_barrido)) * radio, Color(Paleta.CIAN_PULSO.r, Paleta.CIAN_PULSO.g, Paleta.CIAN_PULSO.b, 0.18), 1.2)

	_dibujar_norte(lienzo, centro, radio, inv, esc)

	# Enemigos.
	for enemigo: Enemigo in mision.enemigos:
		if not is_instance_valid(enemigo) or not enemigo.vivo():
			continue
		var rel_e: Vector3 = relativa(inv, nave.global_position, enemigo.global_position)
		var p_e: Vector2 = centro + _plano(rel_e, radio, ALCANCE)
		var col_e: Color = Paleta.NARANJA_AVISO if enemigo.en_aviso() else col_enemigo
		var r_punto: float = (3.4 if enemigo is ParteJefe else 2.3) * esc
		lienzo.draw_circle(p_e, r_punto, col_e)
		marca_altura(lienzo, p_e, rel_e.y, r_punto, col_e, esc)

	# Coleccionables (Núcleos de Datos).
	var pulso_am: float = 0.65 + 0.35 * sin(tiempo * 6.0)
	for col_obj: Coleccionable in mision.coleccionables:
		if not is_instance_valid(col_obj) or col_obj.recogido:
			continue
		if col_obj.global_position.distance_to(nave.global_position) <= ALCANCE:
			var rel_c: Vector3 = relativa(inv, nave.global_position, col_obj.global_position)
			var p_c: Vector2 = centro + _plano(rel_c, radio, ALCANCE)
			var col_n: Color = Color(Paleta.AMARILLO_BALIZA.r, Paleta.AMARILLO_BALIZA.g, Paleta.AMARILLO_BALIZA.b, pulso_am)
			lienzo.draw_circle(p_c, 2.8 * esc, col_n)
			marca_altura(lienzo, p_c, rel_c.y, 2.8 * esc, col_n, esc)

	# Recogibles.
	for cap: Recogible in mision.recogibles:
		if not is_instance_valid(cap) or cap.recogido:
			continue
		var rel_r: Vector3 = relativa(inv, nave.global_position, cap.global_position)
		var p_r: Vector2 = centro + _plano(rel_r, radio, ALCANCE)
		var col_r: Color = DatosRecogibles.tipo(cap.tipo).get("color", Paleta.CIAN_PULSO) as Color
		lienzo.draw_circle(p_r, 2.2 * esc, col_r)

	# Rescate aliado, blancos, secretos cercanos y portal en TramoArena.
	if mision.tramo_actual is TramoArena:
		var arena: TramoArena = mision.tramo_actual as TramoArena
		if arena.rescate != null and not arena.rescate.hecho:
			var rel_al: Vector3 = relativa(inv, nave.global_position, arena.rescate.centro)
			var p_al: Vector2 = centro + _plano(rel_al, radio, ALCANCE)
			lienzo.draw_circle(p_al, 3.5 * esc, col_aliado)
			marca_altura(lienzo, p_al, rel_al.y, 3.5 * esc, col_aliado, esc)
		var destino_objetivo: Vector3 = Vector3.INF
		for destino: Dictionary in destinos_zona(mision):
			if StringName(destino["tipo"]) == &"objetivo":
				destino_objetivo = destino["pos"] as Vector3
		for clave: Variant in arena.blancos:
			var b: Variant = arena.blancos[clave]
			if is_instance_valid(b) and (b as BlancoFijo).activo():
				var rel_b: Vector3 = relativa(inv, nave.global_position, (b as BlancoFijo).global_position)
				var p_b: Vector2 = centro + _plano(rel_b, radio, ALCANCE)
				lienzo.draw_rect(Rect2(p_b - Vector2.ONE * 2.5 * esc, Vector2.ONE * 5.0 * esc), Paleta.AMBAR_CONTENEDOR)
				marca_altura(lienzo, p_b, rel_b.y, 3.0 * esc, Paleta.AMBAR_CONTENEDOR, esc)
				# El blanco del objetivo actual lleva un anillo que late (es el que marca también la pantalla).
				if destino_objetivo != Vector3.INF and (b as BlancoFijo).global_position.is_equal_approx(destino_objetivo):
					lienzo.draw_arc(p_b, (4.6 + 1.2 * pulso_am) * esc, 0.0, TAU, 14, EstiloHud.alfa(Paleta.AMBAR_CONTENEDOR, 0.9), maxf(1.0, esc))
		if arena.secretos != null:
			for clave_s: Variant in arena.secretos.blancos:
				var bs: Variant = arena.secretos.blancos[clave_s]
				if is_instance_valid(bs) and (bs as BlancoFijo).activo():
					if (bs as BlancoFijo).global_position.distance_to(nave.global_position) <= ALCANCE_SECRETO:
						var rel_s: Vector3 = relativa(inv, nave.global_position, (bs as BlancoFijo).global_position)
						var p_s: Vector2 = centro + _plano(rel_s, radio, ALCANCE)
						var col_s: Color = Color(Paleta.AMARILLO_BALIZA.r, Paleta.AMARILLO_BALIZA.g, Paleta.AMARILLO_BALIZA.b, pulso_am)
						lienzo.draw_circle(p_s, 2.8 * esc, col_s)
						marca_altura(lienzo, p_s, rel_s.y, 2.8 * esc, col_s, esc)
		if arena.portal_activo and arena.portal != null:
			var rel_p: Vector3 = relativa(inv, nave.global_position, arena.portal.global_position)
			var p_p: Vector2 = centro + _plano(rel_p, radio, ALCANCE)
			lienzo.draw_arc(p_p, 4.2 * esc, 0.0, TAU, 12, Paleta.CIAN_PULSO, 1.8)
			marca_altura(lienzo, p_p, rel_p.y, 4.2 * esc, Paleta.CIAN_PULSO, esc)

	# Comerciantes (fase 9C): rombo ámbar con anillo (siempre en el borde si está lejos: hay que ir a buscarlo).
	for comerciante: Comerciante in mision.comerciantes:
		if not is_instance_valid(comerciante):
			continue
		var rel_m: Vector3 = relativa(inv, nave.global_position, comerciante.global_position)
		var p_m: Vector2 = centro + _plano(rel_m, radio, ALCANCE)
		var r_m: float = 4.0 * esc
		lienzo.draw_colored_polygon(PackedVector2Array([p_m + Vector2(0, -r_m), p_m + Vector2(r_m, 0), p_m + Vector2(0, r_m),
			p_m + Vector2(-r_m, 0)]), Paleta.AMARILLO_BALIZA)
		lienzo.draw_arc(p_m, r_m * (1.6 + 0.3 * pulso_am), 0.0, TAU, 14, EstiloHud.alfa(Paleta.AMARILLO_BALIZA, 0.7), maxf(1.0, esc))
		marca_altura(lienzo, p_m, rel_m.y, r_m * 1.9, Paleta.AMARILLO_BALIZA, esc)

	# Nave del jugador al centro.
	var tri: PackedVector2Array = PackedVector2Array([
		centro + Vector2(0.0, -5.0 * esc),
		centro + Vector2(3.8 * esc, 4.0 * esc),
		centro + Vector2(-3.8 * esc, 4.0 * esc),
	])
	lienzo.draw_colored_polygon(tri, Paleta.TITANIO)

	_dibujar_leyenda(lienzo, centro, radio, esc, col_enemigo, col_aliado)


## Cuña y trazo vertical sobre un punto que está claramente por encima (hacia arriba de la pantalla) o por debajo.
static func marca_altura(lienzo: Control, pos: Vector2, rel_y: float, r_punto: float, col: Color, esc: float) -> void:
	var s: int = altura(rel_y)
	if s == 0:
		return
	var fuerza: float = clampf((absf(rel_y) - UMBRAL_ALTURA) / (ALTURA_TOPE - UMBRAL_ALTURA), 0.0, 1.0)
	var largo: float = lerpf(2.5, 6.5, fuerza) * esc
	var dir: Vector2 = Vector2(0.0, -float(s))
	var base: Vector2 = pos + dir * (r_punto + largo)
	lienzo.draw_line(pos + dir * r_punto, base, EstiloHud.alfa(col, 0.85), maxf(1.0, 0.9 * esc))
	lienzo.draw_colored_polygon(PackedVector2Array([base + dir * 2.6 * esc, base + Vector2(1.9 * esc, 0.0), base - Vector2(1.9 * esc, 0.0)]),
		EstiloHud.alfa(col, 0.95))


## Borde de la zona (esfera o caja) en trazos: solo los tramos que caen dentro del disco del radar.
func _dibujar_limite(lienzo: Control, centro: Vector2, radio: float, lim: Limites, origen: Vector3, inv: Basis, esc: float) -> void:
	if lim.curva != null:
		return
	var aviso: bool = lim.en_aviso(origen)
	var col: Color = EstiloHud.alfa(COLOR_LIMITE_AVISO if aviso else COLOR_LIMITE, 0.85 if aviso else 0.6)
	var escala: float = (radio - 4.0) / ALCANCE
	var tope: float = (radio - 2.0 * esc) * (radio - 2.0 * esc)
	var previo: Vector2 = _plano_libre(relativa(inv, origen, punto_limite(lim, 0, PASOS_LIMITE)), escala)
	for i: int in range(1, PASOS_LIMITE + 1):
		var actual: Vector2 = _plano_libre(relativa(inv, origen, punto_limite(lim, i % PASOS_LIMITE, PASOS_LIMITE)), escala)
		if i % 2 == 1 and previo.length_squared() <= tope and actual.length_squared() <= tope:
			lienzo.draw_line(centro + previo, centro + actual, col, maxf(1.3, 1.6 * esc))
		previo = actual


## Norte (N) y los otros tres puntos cardinales en el borde del radar, girados según el rumbo de la nave.
func _dibujar_norte(lienzo: Control, centro: Vector2, radio: float, inv: Basis, esc: float) -> void:
	var dir_n: Vector2 = norte(inv)
	if dir_n == Vector2.ZERO:
		return
	var fuente: Font = ThemeDB.fallback_font
	var tam: int = maxi(9, roundi(11.0 * esc))
	var tangente: Vector2 = Vector2(-dir_n.y, dir_n.x)
	lienzo.draw_colored_polygon(PackedVector2Array([centro + dir_n * (radio - 8.0 * esc), centro + dir_n * radio + tangente * 3.2 * esc,
		centro + dir_n * radio - tangente * 3.2 * esc]), COLOR_NORTE)
	var dentro: Vector2 = centro + dir_n * (radio - 15.0 * esc)
	lienzo.draw_string(fuente, dentro + Vector2(-3.5 * esc, 4.0 * esc), tr_corto("RADAR_NORTE"), HORIZONTAL_ALIGNMENT_LEFT, -1, tam, COLOR_NORTE)
	for k: int in range(1, 4):
		var d: Vector2 = dir_n.rotated(float(k) * PI * 0.5)
		lienzo.draw_circle(centro + d * (radio - 3.0 * esc), 1.5 * esc, EstiloHud.alfa(COLOR_NORTE, 0.6))


static func tr_corto(clave: String) -> String:
	return TranslationServer.translate(clave)


## Leyenda compacta bajo el radar: dos columnas de formas con su rótulo.
func _dibujar_leyenda(lienzo: Control, centro: Vector2, radio: float, esc: float, col_enemigo: Color, col_aliado: Color) -> void:
	dibujar_leyenda(lienzo, LEYENDA, Vector2(centro.x - radio, centro.y + radio + 10.0 * esc), radio, esc, col_enemigo, col_aliado)


## v1.2 · Radar interferido por un Bloqueador: rayas de estática que saltan (ruido determinista del tiempo, sin tocar
## Juego.rng) y el rótulo INTERFERENCIA en magenta.
static func dibujar_estatica(lienzo: Control, centro: Vector2, radio: float, esc: float, tiempo: float) -> void:
	var magenta: Color = Color(1.0, 0.25, 0.85)
	var cuadro: float = floorf(tiempo * 24.0)
	for k: int in range(14):
		var azar: float = fposmod(sin((cuadro + float(k) * 7.31) * 12.9898) * 43758.5453, 1.0)
		var y: float = (azar * 2.0 - 1.0) * radio * 0.92
		var mitad: float = sqrt(maxf(0.0, radio * radio - y * y)) * (0.4 + 0.6 * fposmod(azar * 7.7, 1.0))
		var x0: float = (fposmod(azar * 3.3, 1.0) * 2.0 - 1.0) * (radio - mitad) * 0.5
		lienzo.draw_line(centro + Vector2(x0 - mitad, y), centro + Vector2(x0 + mitad, y),
			EstiloHud.alfa(Paleta.TITANIO if k % 3 != 0 else magenta, 0.15 + 0.3 * azar), maxf(1.0, esc))
	var fuente: Font = ThemeDB.fallback_font
	var tam: int = maxi(9, roundi(11.0 * esc))
	var texto: String = TranslationServer.translate("HUD_INTERFERENCIA")
	var ancho: float = fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var parpadeo: float = 0.65 + 0.35 * sin(tiempo * 9.0)
	lienzo.draw_string(fuente, centro + Vector2(-ancho * 0.5, tam * 0.35), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam,
		EstiloHud.alfa(magenta, parpadeo))


## Leyenda de formas y rótulos en dos columnas (la usan el radar y el mapa de la pausa).
static func dibujar_leyenda(lienzo: Control, items: Array[Array], origen: Vector2, ancho_col: float, esc: float, col_enemigo: Color,
		col_aliado: Color, tam_base: float = 10.0) -> void:
	var fuente: Font = ThemeDB.fallback_font
	var tam: int = maxi(8, roundi(tam_base * esc))
	var alto_fila: float = (tam_base + 3.0) * esc
	for i: int in range(items.size()):
		var forma: StringName = items[i][0] as StringName
		var p: Vector2 = origen + Vector2(float(i % 2) * ancho_col, float(i >> 1) * alto_fila)
		icono_leyenda(lienzo, forma, p + Vector2(4.0 * esc, 0.0), esc, col_enemigo, col_aliado)
		lienzo.draw_string(fuente, p + Vector2(11.0 * esc, 3.5 * esc), tr_corto(String(items[i][1])), HORIZONTAL_ALIGNMENT_LEFT, -1, tam,
			EstiloHud.alfa(Paleta.TITANIO, 0.78))


static func icono_leyenda(lienzo: Control, forma: StringName, p: Vector2, esc: float, col_enemigo: Color, col_aliado: Color) -> void:
	match forma:
		&"enemigo":
			lienzo.draw_circle(p, 2.3 * esc, col_enemigo)
		&"aliado":
			lienzo.draw_circle(p, 2.8 * esc, col_aliado)
		&"objetivo":
			lienzo.draw_rect(Rect2(p - Vector2.ONE * 2.4 * esc, Vector2.ONE * 4.8 * esc), Paleta.AMBAR_CONTENEDOR)
		&"portal":
			lienzo.draw_arc(p, 3.4 * esc, 0.0, TAU, 10, Paleta.CIAN_PULSO, 1.5)
		&"comerciante":
			var r: float = 3.4 * esc
			lienzo.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]),
				Paleta.AMARILLO_BALIZA)
		&"altura":
			lienzo.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3.4 * esc), p + Vector2(2.6 * esc, 0.8 * esc), p + Vector2(-2.6 * esc, 0.8 * esc)]),
				EstiloHud.alfa(Paleta.TITANIO, 0.9))
			lienzo.draw_line(p + Vector2(0, 0.8 * esc), p + Vector2(0, 3.6 * esc), EstiloHud.alfa(Paleta.TITANIO, 0.9), maxf(1.0, esc))
		&"limite":
			lienzo.draw_line(p + Vector2(-3.5 * esc, 0), p + Vector2(-0.8 * esc, 0), COLOR_LIMITE, maxf(1.3, 1.5 * esc))
			lienzo.draw_line(p + Vector2(1.0 * esc, 0), p + Vector2(3.5 * esc, 0), COLOR_LIMITE, maxf(1.3, 1.5 * esc))
		&"norte":
			lienzo.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3.6 * esc), p + Vector2(2.8 * esc, 2.6 * esc), p + Vector2(-2.8 * esc, 2.6 * esc)]),
				COLOR_NORTE)
		&"pasaje":
			lienzo.draw_line(p + Vector2(-3.5 * esc, -2.0 * esc), p + Vector2(3.5 * esc, -2.0 * esc), COLOR_PASAJE, maxf(1.3, 1.6 * esc))
			lienzo.draw_line(p + Vector2(-3.5 * esc, 2.0 * esc), p + Vector2(3.5 * esc, 2.0 * esc), COLOR_PASAJE, maxf(1.3, 1.6 * esc))
		&"jugador":
			lienzo.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -3.8 * esc), p + Vector2(3.0 * esc, 3.0 * esc), p + Vector2(-3.0 * esc, 3.0 * esc)]),
				Paleta.TITANIO)


## Punto del plano del radar sin recortar al borde (para el contorno de la zona, que se recorta por tramos).
static func _plano_libre(rel: Vector3, escala: float) -> Vector2:
	return Vector2(rel.x, rel.z) * escala


## Plano del radar de una posición relativa, recortada al borde del disco.
static func _plano(rel: Vector3, radio_px: float, alcance: float) -> Vector2:
	var plano: Vector2 = Vector2(rel.x, rel.z) / maxf(alcance, 1.0)
	if plano.length() > 1.0:
		plano = plano.normalized()
	return plano * (radio_px - 4.0)


static func _proyectar_radar(origen: Vector3, marco: Basis, objetivo: Vector3, radio_px: float, alcance: float) -> Vector2:
	return _plano(marco.inverse() * (objetivo - origen), radio_px, alcance)
