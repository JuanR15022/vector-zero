class_name MarcadoresHud
extends RefCounted
## Retícula doble (45 m y 110 m) animada (arcos que giran, se abre al disparar, marcas de cargas de fijación),
## rombos de fijación que se cierran girando y cambian de color, corchetes de enemigos con aviso, chevrones de amenaza
## en el borde de pantalla (dobles para perseguidores y misiles, con la distancia del misil) y números flotantes.

const DURACION_CIERRE: float = 0.24
const MAX_FLECHAS_AMENAZA: int = 10

var _tiempos_fijacion: Dictionary = {}
var _disparos_prev: int = 0
var _pulso_disparo: float = 0.0


func actualizar(delta: float, nave: Nave) -> void:
	_pulso_disparo = maxf(0.0, _pulso_disparo - delta * 8.0)
	if nave == null or not is_instance_valid(nave):
		_tiempos_fijacion.clear()
		return
	if nave.armas != null:
		if nave.armas.disparos != _disparos_prev:
			_disparos_prev = nave.armas.disparos
			_pulso_disparo = 1.0
	if nave.fijacion == null:
		_tiempos_fijacion.clear()
		return
	var activos_ids: Array[int] = []
	for blanco: Enemigo in nave.fijacion.blancos:
		if not is_instance_valid(blanco) or not blanco.vivo():
			continue
		var iid: int = blanco.get_instance_id()
		activos_ids.append(iid)
		_tiempos_fijacion[iid] = float(_tiempos_fijacion.get(iid, 0.0)) + delta
	for clave: Variant in _tiempos_fijacion.keys():
		if not int(clave) in activos_ids:
			_tiempos_fijacion.erase(clave)


static func _proyectar(camara: Camera3D, punto: Vector3) -> Vector2:
	if camara.is_position_behind(punto):
		return Vector2.INF
	return camara.unproject_position(punto)


func dibujar_reticula(lienzo: Control, camara: Camera3D, nave: Nave, esc: float, tiempo: float) -> void:
	var frente: Vector3 = nave.frente()
	var cerca: Vector2 = _proyectar(camara, nave.global_position + frente * 45.0)
	var lejos: Vector2 = _proyectar(camara, nave.global_position + frente * 110.0)
	var col_ret: Color = Paleta.CIAN_PULSO
	if nave.mision != null and nave.mision.marcador.combo >= 22:
		col_ret = Paleta.AMARILLO_BALIZA
	var g: float = maxf(1.5, 2.0 * esc)

	if cerca != Vector2.INF and lejos != Vector2.INF:
		# Línea de puntería discontinua entre las dos retículas.
		var paso_l: Vector2 = (lejos - cerca)
		for k: int in range(1, 5):
			var a: Vector2 = cerca + paso_l * (float(k) / 5.0 - 0.04)
			var b: Vector2 = cerca + paso_l * (float(k) / 5.0 + 0.04)
			lienzo.draw_line(a, b, EstiloHud.alfa(col_ret, 0.35), maxf(1.0, esc))

	if cerca != Vector2.INF:
		# Retícula cercana: cuatro arcos que giran despacio, alas laterales y punto central; se abre al disparar.
		var radio_c: float = (22.0 + _pulso_disparo * 6.0) * esc
		var giro: float = tiempo * 0.45
		for k: int in range(4):
			var a0: float = giro + float(k) * PI * 0.5 + 0.3
			lienzo.draw_arc(cerca, radio_c, a0, a0 + 0.95, 10, EstiloHud.alfa(col_ret, 0.16), g * 3.0)
			lienzo.draw_arc(cerca, radio_c, a0, a0 + 0.95, 10, col_ret, g)
		for lado: float in [-1.0, 1.0]:
			lienzo.draw_line(cerca + Vector2(lado * (radio_c + 5.0 * esc), 0.0), cerca + Vector2(lado * (radio_c + 18.0 * esc), 0.0), col_ret, g)
			lienzo.draw_line(cerca + Vector2(lado * (radio_c + 18.0 * esc), 0.0), cerca + Vector2(lado * (radio_c + 18.0 * esc), 4.0 * esc), col_ret, g)
		lienzo.draw_circle(cerca, 2.2 * esc, col_ret)
		# Cargas de fijación: una marca por blanco posible, encendidas las usadas.
		if nave.fijacion != null and nave.fijacion.maximo > 0:
			var n: int = nave.fijacion.maximo
			var usados: int = nave.fijacion.blancos.size()
			if usados > 0:
				for k: int in range(n):
					var a: float = -PI * 0.5 + (float(k) - float(n - 1) * 0.5) * 0.28
					var dir: Vector2 = Vector2(cos(a), sin(a))
					var col_m: Color = Paleta.AMARILLO_BALIZA if k < usados else EstiloHud.alfa(Paleta.AMARILLO_BALIZA, 0.25)
					lienzo.draw_line(cerca + dir * (radio_c + 6.0 * esc), cerca + dir * (radio_c + (13.0 if k < usados else 10.0) * esc), col_m, g * 1.4)

	if lejos != Vector2.INF:
		var radio_l: float = (8.0 + _pulso_disparo * 2.0) * esc
		var rombo: PackedVector2Array = PackedVector2Array([lejos + Vector2(0.0, -radio_l), lejos + Vector2(radio_l, 0.0),
			lejos + Vector2(0.0, radio_l), lejos + Vector2(-radio_l, 0.0), lejos + Vector2(0.0, -radio_l)])
		lienzo.draw_polyline(rombo, EstiloHud.alfa(col_ret, 0.85), maxf(1.2, 1.5 * esc))
		lienzo.draw_circle(lejos, 1.6 * esc, col_ret)

	if nave.control != null and nave.control.mira != Vector3.INF:
		var punto: Vector2 = _proyectar(camara, nave.control.mira)
		if punto != Vector2.INF:
			var r_mira: float = 8.0 * esc
			var blanco: Color = Color(0.95, 0.97, 1.0, 0.9)
			lienzo.draw_arc(punto, r_mira, 0.0, TAU, 18, blanco, maxf(1.2, 1.5 * esc))
			for k: int in range(4):
				var d: Vector2 = Vector2.from_angle(float(k) * PI * 0.5)
				lienzo.draw_line(punto + d * r_mira * 0.45, punto + d * r_mira * 1.5, blanco, maxf(1.0, 1.2 * esc))


func dibujar_enemigos_y_amenazas(lienzo: Control, camara: Camera3D, mision: Mision, fuente: Font, tam: Vector2, esc: float, tiempo: float) -> void:
	var centro_pant: Vector2 = tam * 0.5
	var margen_pant: float = 44.0 * esc
	var rect_pant: Rect2 = Rect2(Vector2(margen_pant, margen_pant), tam - Vector2(margen_pant * 2.0, margen_pant * 2.0))
	var fuera: Array[Dictionary] = []
	var g: float = maxf(1.4, 1.8 * esc)
	var anillo: Vector2 = anillo_amenazas(tam, esc)

	for enemigo: Enemigo in mision.enemigos:
		if not is_instance_valid(enemigo) or not enemigo.vivo():
			continue
		var dist: float = mision.nave.global_position.distance_to(enemigo.global_position)
		var detras: bool = camara.is_position_behind(enemigo.global_position)
		var punto: Vector2 = Vector2.INF if detras else camara.unproject_position(enemigo.global_position)
		var fijado: bool = mision.nave.fijacion != null and mision.nave.fijacion.fijado(enemigo)

		if not detras and rect_pant.has_point(punto):
			if fijado:
				_dibujar_rombo_fijado(lienzo, mision.nave, enemigo, punto, fuente, esc, tiempo)
			else:
				var avisando: bool = enemigo.en_aviso()
				var pulso: float = 0.65 + 0.35 * sin(tiempo * 18.0) if avisando else 1.0
				var col_e: Color = EstiloHud.alfa(Paleta.NARANJA_AVISO, pulso) if avisando else EstiloHud.alfa(Paleta.ROJO_AMENAZA, 0.9)
				var r_e: float = (13.0 if avisando else 10.0) * esc + (sin(tiempo * 4.0) * 0.8 * esc if not avisando else 0.0)
				var codo_e: float = 5.0 * esc
				for esq: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var c: Vector2 = punto + esq * r_e
					if avisando:
						lienzo.draw_polyline(PackedVector2Array([c - Vector2(esq.x * codo_e, 0.0), c, c - Vector2(0.0, esq.y * codo_e)]),
							EstiloHud.alfa(col_e, col_e.a * 0.25), g * 3.0)
					lienzo.draw_polyline(PackedVector2Array([c - Vector2(esq.x * codo_e, 0.0), c, c - Vector2(0.0, esq.y * codo_e)]), col_e, g)
				if avisando:
					EstiloHud.icono(lienzo, &"aviso", punto + Vector2(0.0, -r_e - 10.0 * esc), 6.0 * esc, col_e, true)
			if mision.nave.fijacion != null and mision.nave.fijacion.blanco_cola == enemigo and not fijado and mision.nave.fijacion.progreso_cola > 0.02:
				var prog_c: float = clampf(mision.nave.fijacion.progreso_cola, 0.0, 1.0)
				var listo: bool = mision.nave.fijacion.listo_cola
				var col_c: Color = Paleta.AMARILLO_BALIZA if listo else Paleta.CIAN_PULSO.lerp(Paleta.AMARILLO_BALIZA, prog_c * 0.6)
				var r_c: float = lerpf(30.0, 19.0, prog_c) * esc
				lienzo.draw_arc(punto, r_c, -PI * 0.5, -PI * 0.5 + TAU * prog_c, 24, col_c, g * 1.3)
				var giro_c: float = tiempo * (2.0 + prog_c * 6.0)
				for k: int in range(3):
					var d: Vector2 = Vector2.from_angle(giro_c + float(k) * TAU / 3.0)
					lienzo.draw_line(punto + d * (r_c + 3.0 * esc), punto + d * (r_c + 9.0 * esc), col_c, g)
				if listo:
					EstiloHud.texto(lienzo, fuente, tr("HUD_FIJACION_LISTA"), punto + Vector2(r_c + 12.0 * esc, 4.0 * esc),
						maxi(10, roundi(12.0 * esc)), Paleta.AMARILLO_BALIZA)
			_dibujar_rotulo_especial(lienzo, enemigo, punto, fuente, esc, tiempo)
			if dist < 340.0 and enemigo.salud != null and enemigo.salud.vida < enemigo.salud.vida_max:
				var w_bar: float = 30.0 * esc
				var fr: float = clampf(enemigo.salud.vida / maxf(enemigo.salud.vida_max, 1.0), 0.0, 1.0)
				var p_bar: Vector2 = punto + Vector2(-w_bar * 0.5, -20.0 * esc)
				EstiloHud.abanico(lienzo, EstiloHud.paralelogramo(p_bar.x, p_bar.y, w_bar, 4.0 * esc, 2.0 * esc), Color(0.03, 0.05, 0.1, 0.8))
				EstiloHud.abanico(lienzo, EstiloHud.paralelogramo(p_bar.x, p_bar.y, w_bar * fr, 4.0 * esc, 2.0 * esc), Paleta.ROJO_AMENAZA)
		else:
			if fuera.size() < 40:
				var persiguiendo: bool = enemigo is EnemigoCaza and (enemigo as EnemigoCaza).persiguiendo()
				var dir2: Vector2 = _dir_borde(camara, centro_pant, enemigo.global_position)
				fuera.append({
					"dir": dir2,
					"dist": dist,
					"aviso": enemigo.en_aviso() or fijado or persiguiendo,
					"fijado": fijado,
					"persiguiendo": persiguiendo,
				})

	if not fuera.is_empty():
		fuera.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if bool(a["persiguiendo"]) != bool(b["persiguiendo"]):
				return bool(a["persiguiendo"])
			if bool(a["aviso"]) != bool(b["aviso"]):
				return bool(a["aviso"])
			return float(a["dist"]) < float(b["dist"])
		)
		var tope: int = mini(MAX_FLECHAS_AMENAZA, fuera.size())
		for i: int in range(tope):
			var item: Dictionary = fuera[i]
			var col_f: Color = Paleta.AMARILLO_BALIZA if bool(item["fijado"]) else (Paleta.NARANJA_AVISO if bool(item["aviso"]) else Paleta.ROJO_AMENAZA)
			var cerca_f: float = 1.0 - clampf(float(item["dist"]) / 600.0, 0.0, 1.0)
			var tam_tri: float = ((13.0 if bool(item["persiguiendo"]) else 9.0) + 4.0 * cerca_f) * esc
			if not bool(item["persiguiendo"]) and not bool(item["aviso"]):
				col_f = EstiloHud.alfa(col_f, 0.55 + 0.45 * cerca_f)
			_dibujar_flecha_borde(lienzo, centro_pant, anillo, item["dir"] as Vector2, tam_tri, col_f, bool(item["persiguiendo"]))

	_dibujar_comerciantes(lienzo, camara, mision, fuente, centro_pant, rect_pant, anillo, esc, tiempo)
	_dibujar_destinos_zona(lienzo, camara, mision, fuente, centro_pant, rect_pant, anillo, esc, tiempo)

	# Misiles enemigos entrantes (incluso por detrás): chevrones rojos grandes con la distancia.
	if mision.misiles_enemigos != null:
		var entrantes: Array[Misil] = _misiles_entrantes(mision)
		var tope_m: int = mini(4, entrantes.size())
		var latido: float = 0.6 + 0.4 * sin(tiempo * 18.0)
		for i: int in range(tope_m):
			var cohete: Misil = entrantes[i]
			var dir_m: Vector2 = _dir_borde(camara, centro_pant, cohete.global_position)
			var col_m: Color = EstiloHud.alfa(Paleta.ROJO_AMENAZA.lerp(Color.WHITE, 0.25 * latido), 0.7 + 0.3 * latido)
			var punta: Vector2 = _dibujar_flecha_borde(lienzo, centro_pant, anillo - Vector2(30.0, 30.0) * esc, dir_m, 16.0 * esc, col_m, true)
			var d_m: int = roundi(cohete.global_position.distance_to(mision.nave.global_position))
			EstiloHud.texto(lienzo, fuente, tr("HUD_METROS") % d_m, punta - dir_m * 34.0 * esc + Vector2(0.0, 4.0 * esc),
				maxi(10, roundi(13.0 * esc)), Paleta.ROJO_AMENAZA.lerp(Color.WHITE, 0.4), 1)


## v1.2 · Rótulo sobre los enemigos que hay que reconocer de un vistazo: el as rival VESPER (su nombre, en violeta) y el
## Bloqueador que interfiere (INTERFERENCIA, en magenta: prioridad de derribo).
static func _dibujar_rotulo_especial(lienzo: Control, enemigo: Enemigo, punto: Vector2, fuente: Font, esc: float, tiempo: float) -> void:
	var texto: String = ""
	var col: Color = Color.WHITE
	if enemigo is EnemigoVesper:
		texto = TranslationServer.translate("HUD_VESPER_NOMBRE")
		col = Color(0.78, 0.55, 1.0)
	elif enemigo is EnemigoBloqueador and (enemigo as EnemigoBloqueador).activo():
		texto = TranslationServer.translate("HUD_BLOQUEADOR_ROTULO")
		col = EstiloHud.alfa(Color(1.0, 0.3, 0.88), 0.7 + 0.3 * sin(tiempo * 8.0))
	if texto.is_empty():
		return
	var tam: int = maxi(10, roundi(12.0 * esc))
	var ancho: float = fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	EstiloHud.texto(lienzo, fuente, texto, punto + Vector2(-ancho * 0.5, -26.0 * esc), tam, col)


func _dibujar_rombo_fijado(lienzo: Control, nave: Nave, enemigo: Enemigo, punto: Vector2, fuente: Font, esc: float, tiempo: float) -> void:
	var edad: float = float(_tiempos_fijacion.get(enemigo.get_instance_id(), DURACION_CIERRE))
	var t: float = clampf(edad / DURACION_CIERRE, 0.0, 1.0)
	var ease_t: float = 1.0 - pow(1.0 - t, 3.0)
	# Se cierra girando de 45° a 0° y pasa de blanco a amarillo.
	var r: float = lerpf(34.0, 15.0, ease_t) * esc
	var ang: float = lerpf(PI * 0.25, 0.0, ease_t)
	var col: Color = Color.WHITE.lerp(Paleta.AMARILLO_BALIZA, ease_t)
	var g: float = maxf(1.6, 2.4 * esc)
	var pts: PackedVector2Array = PackedVector2Array()
	for k: int in range(5):
		var a: float = ang + float(k % 4) * PI * 0.5
		pts.append(punto + Vector2(cos(a), sin(a)) * r)
	lienzo.draw_polyline(pts, EstiloHud.alfa(col, 0.22), g * 3.0)
	lienzo.draw_polyline(pts, col, g)
	if t >= 1.0:
		# Fijado: cuatro marcas que giran alrededor y apuntan al blanco.
		var giro: float = tiempo * 2.4
		for k: int in range(4):
			var d: Vector2 = Vector2.from_angle(giro + float(k) * PI * 0.5)
			var base: Vector2 = punto + d * (r + 10.0 * esc)
			var perp: Vector2 = Vector2(-d.y, d.x) * 4.0 * esc
			EstiloHud.abanico(lienzo, PackedVector2Array([base - d * 5.0 * esc, base + perp, base - perp]), col)
		if edad < 0.7:
			var a_txt: float = 1.0 - clampf((edad - 0.4) / 0.3, 0.0, 1.0)
			EstiloHud.texto(lienzo, fuente, tr("HUD_FIJACION_LISTA"), punto + Vector2(0.0, -r - 16.0 * esc), maxi(10, roundi(12.0 * esc)),
				EstiloHud.alfa(Paleta.AMARILLO_BALIZA, a_txt), 1)
	var idx: int = nave.fijacion.blancos.find(enemigo) + 1
	if idx > 0:
		var f_tam: int = maxi(10, roundi(12.0 * esc))
		var p_caja: Vector2 = punto + Vector2(r + 6.0 * esc, 2.0 * esc)
		lienzo.draw_rect(Rect2(p_caja - Vector2(0.0, 11.0 * esc), Vector2(13.0 * esc, 14.0 * esc)), EstiloHud.alfa(Color(0.05, 0.04, 0.0), 0.75))
		lienzo.draw_rect(Rect2(p_caja - Vector2(0.0, 11.0 * esc), Vector2(13.0 * esc, 14.0 * esc)), col, false, maxf(1.0, esc))
		EstiloHud.texto(lienzo, fuente, str(idx), p_caja + Vector2(6.5 * esc, 0.0), f_tam, col, 1, 0)


## Comerciante (fase 9C): rombo ámbar con "COMERCIANTE" y la distancia si está en pantalla; chevrón ámbar en el anillo
## si no. No se dibuja con la tienda abierta.
func _dibujar_comerciantes(lienzo: Control, camara: Camera3D, mision: Mision, fuente: Font, centro_pant: Vector2, rect_pant: Rect2,
		anillo: Vector2, esc: float, tiempo: float) -> void:
	if mision.tienda_actual != null:
		return
	var col: Color = Paleta.AMARILLO_BALIZA
	var f_tam: int = maxi(10, roundi(13.0 * esc))
	for comerciante: Comerciante in mision.comerciantes:
		if not is_instance_valid(comerciante):
			continue
		var pos: Vector3 = comerciante.global_position
		var dist: int = roundi(mision.nave.global_position.distance_to(pos))
		var detras: bool = camara.is_position_behind(pos)
		var punto: Vector2 = Vector2.INF if detras else camara.unproject_position(pos)
		if not detras and rect_pant.has_point(punto):
			var r: float = (15.0 + 2.0 * sin(tiempo * 3.0)) * esc
			var rombo: PackedVector2Array = PackedVector2Array([punto + Vector2(0, -r), punto + Vector2(r, 0), punto + Vector2(0, r),
				punto + Vector2(-r, 0), punto + Vector2(0, -r)])
			lienzo.draw_polyline(rombo, EstiloHud.alfa(col, 0.25), maxf(3.0, 5.0 * esc))
			lienzo.draw_polyline(rombo, col, maxf(1.4, 2.0 * esc))
			EstiloHud.icono(lienzo, &"nucleo", punto, 4.0 * esc, col, true)
			EstiloHud.texto(lienzo, fuente, tr("HUD_COMERCIANTE"), punto + Vector2(0.0, -r - 8.0 * esc), f_tam, col, 1)
			EstiloHud.texto(lienzo, fuente, tr("HUD_METROS") % dist, punto + Vector2(0.0, r + 16.0 * esc), f_tam, EstiloHud.TEXTO, 1)
		else:
			var dir: Vector2 = _dir_borde(camara, centro_pant, pos)
			var punta: Vector2 = _dibujar_flecha_borde(lienzo, centro_pant, anillo, dir, 12.0 * esc, col)
			EstiloHud.texto(lienzo, fuente, tr("HUD_METROS") % dist, punta - dir * 30.0 * esc + Vector2(0.0, 4.0 * esc), f_tam, col, 1)


## v1.2 · Objetivo actual y portal de salida de la zona libre: marcador en pantalla con su rótulo, la distancia y la altura
## relativa ("+40 m" / "-40 m"); si están fuera de vista, un chevrón en el anillo con la distancia apuntando hacia ellos.
## Objetivo en ámbar y portal en cian (los mismos colores que el radar y el mapa de la pausa).
func _dibujar_destinos_zona(lienzo: Control, camara: Camera3D, mision: Mision, fuente: Font, centro_pant: Vector2, rect_pant: Rect2,
		anillo: Vector2, esc: float, tiempo: float) -> void:
	if not mision.en_libre():
		return
	var f_tam: int = maxi(10, roundi(13.0 * esc))
	var origen: Vector3 = mision.nave.global_position
	for destino: Dictionary in RadarHud.destinos_zona(mision):
		var es_portal: bool = StringName(destino["tipo"]) == &"portal"
		var col: Color = Paleta.CIAN_PULSO if es_portal else Paleta.AMBAR_CONTENEDOR
		var pos: Vector3 = destino["pos"] as Vector3
		var dist: int = roundi(origen.distance_to(pos))
		var alto: int = roundi(pos.y - origen.y)
		var rotulo: String = tr(String(destino["texto"]))
		var distancia: String = tr("HUD_METROS") % dist
		if absi(alto) >= int(RadarHud.UMBRAL_ALTURA):
			distancia += "  %s%d m" % ["+" if alto > 0 else "-", absi(alto)]
		var detras: bool = camara.is_position_behind(pos)
		var punto: Vector2 = Vector2.INF if detras else camara.unproject_position(pos)
		if not detras and rect_pant.has_point(punto):
			var r: float = (14.0 + 2.0 * sin(tiempo * 3.0)) * esc
			if es_portal:
				lienzo.draw_arc(punto, r, 0.0, TAU, 24, EstiloHud.alfa(col, 0.3), maxf(3.0, 5.0 * esc))
				lienzo.draw_arc(punto, r, 0.0, TAU, 24, col, maxf(1.4, 2.0 * esc))
			else:
				var rombo: PackedVector2Array = PackedVector2Array([punto + Vector2(0, -r), punto + Vector2(r, 0), punto + Vector2(0, r),
					punto + Vector2(-r, 0), punto + Vector2(0, -r)])
				lienzo.draw_polyline(rombo, EstiloHud.alfa(col, 0.3), maxf(3.0, 5.0 * esc))
				lienzo.draw_polyline(rombo, col, maxf(1.4, 2.0 * esc))
			EstiloHud.texto(lienzo, fuente, rotulo, punto + Vector2(0.0, -r - 8.0 * esc), f_tam, col, 1)
			EstiloHud.texto(lienzo, fuente, distancia, punto + Vector2(0.0, r + 16.0 * esc), f_tam, EstiloHud.TEXTO, 1)
		else:
			var dir: Vector2 = _dir_borde(camara, centro_pant, pos)
			var punta: Vector2 = _dibujar_flecha_borde(lienzo, centro_pant, anillo - Vector2(14.0, 14.0) * esc, dir, 12.0 * esc, col)
			EstiloHud.texto(lienzo, fuente, rotulo, punta - dir * 30.0 * esc + Vector2(0.0, -8.0 * esc), f_tam, col, 1)
			EstiloHud.texto(lienzo, fuente, distancia, punta - dir * 30.0 * esc + Vector2(0.0, 6.0 * esc), f_tam, EstiloHud.TEXTO, 1)


static func _dir_borde(camara: Camera3D, centro: Vector2, pos_mundo: Vector3) -> Vector2:
	var local: Vector3 = camara.global_basis.inverse() * (pos_mundo - camara.global_position)
	var v: Vector2 = Vector2(local.x, -local.y)
	if v.length_squared() < 0.0001:
		v = Vector2.DOWN if local.z > 0.0 else Vector2.UP
	elif not camara.is_position_behind(pos_mundo):
		var proy: Vector2 = camara.unproject_position(pos_mundo) - centro
		if proy.length_squared() > 1.0:
			v = proy
	return v.normalized()


## Radios del anillo de amenazas: una elipse alrededor del centro que pasa por dentro de los paneles (no los pisa).
static func anillo_amenazas(tam: Vector2, esc: float) -> Vector2:
	return Vector2(maxf(tam.x * 0.5 - 200.0 * esc, 120.0 * esc), maxf(tam.y * 0.5 - 172.0 * esc, 100.0 * esc))


## Chevrón con halo sobre el anillo de amenazas apuntando a `dir`. Devuelve la punta (para rotular al lado).
static func _dibujar_flecha_borde(lienzo: Control, centro: Vector2, radios: Vector2, dir: Vector2, escala_tri: float, col: Color,
		doble: bool = false) -> Vector2:
	var k_e: float = 1.0 / sqrt(pow(dir.x / maxf(radios.x, 1.0), 2.0) + pow(dir.y / maxf(radios.y, 1.0), 2.0))
	var pos_borde: Vector2 = centro + dir * k_e
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var punta: Vector2 = pos_borde + dir * escala_tri
	var chevron: PackedVector2Array = PackedVector2Array([
		punta, pos_borde - dir * (escala_tri * 0.55) + perp * (escala_tri * 0.8), pos_borde - dir * (escala_tri * 0.1),
		pos_borde - dir * (escala_tri * 0.55) - perp * (escala_tri * 0.8)])
	var halo: PackedVector2Array = PackedVector2Array([
		punta + dir * escala_tri * 0.3, pos_borde - dir * (escala_tri * 0.8) + perp * (escala_tri * 1.1),
		pos_borde - dir * (escala_tri * 0.8) - perp * (escala_tri * 1.1)])
	EstiloHud.abanico(lienzo, halo, EstiloHud.alfa(col, col.a * 0.18))
	EstiloHud.abanico(lienzo, chevron, col)
	if doble:
		var atras: Vector2 = -dir * escala_tri * 0.75
		var segundo: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in chevron:
			segundo.append(p + atras)
		EstiloHud.abanico(lienzo, segundo, EstiloHud.alfa(col, col.a * 0.55))
	return punta


static func _misiles_entrantes(mision: Mision) -> Array[Misil]:
	var lista: Array[Misil] = []
	if mision.misiles_enemigos == null:
		return lista
	for cohete: Misil in mision.misiles_enemigos.misiles:
		if cohete.activo and not cohete.perdido and cohete.objetivo == mision.nave:
			if cohete.global_position.distance_to(mision.nave.global_position) < 420.0:
				lista.append(cohete)
	lista.sort_custom(func(a: Misil, b: Misil) -> bool:
		return a.global_position.distance_squared_to(mision.nave.global_position) < b.global_position.distance_squared_to(mision.nave.global_position)
	)
	return lista


## Anchos de texto de los flotantes ya medidos (texto|tamaño): evita medir cadenas en cada frame.
var _anchos: Dictionary = {}


## Números y textos flotantes (fase 13): entran con un pop que se pasa y vuelve, suben frenando, derivan un poco hacia
## un lado (alternado por casilla, para no apilarse), contorno oscuro + halo de su color, y se apagan al final.
## Los grandes (escala >= 1.2: combo alto, parte de jefe, desvío) llevan un filo de luz debajo; los de combo muestran
## el multiplicador en pequeño.
func dibujar_flotantes(lienzo: Control, camara: Camera3D, _fuente: Font, esc: float) -> void:
	var f_dato: Font = TemaUI.fuente_dato()
	var indice: int = 0
	for slot: Dictionary in Efectos.flotantes:
		indice += 1
		if not bool(slot["activo"]):
			continue
		var pos_3d: Vector3 = slot["pos"] as Vector3
		var edad: float = float(slot["edad"])
		var dur: float = maxf(float(slot["duracion"]), 0.1)
		var t: float = clampf(edad / dur, 0.0, 1.0)
		var subida: float = 1.0 - pow(1.0 - t, 2.2)
		var punto: Vector2 = _proyectar(camara, pos_3d + Vector3(0.0, subida * 5.5, 0.0))
		if punto == Vector2.INF:
			continue
		var lado: float = -1.0 if indice % 2 == 0 else 1.0
		punto.x += lado * subida * 14.0 * esc
		var txt: String = String(slot["texto"])
		var col: Color = slot["color"] as Color
		var escala: float = float(slot["escala"])
		var alfa: float = 1.0 - clampf((t - 0.62) / 0.38, 0.0, 1.0)
		alfa *= clampf(edad / 0.05, 0.0, 1.0)
		# Pop: 0 → 1,45 → 1 en ~0,22 s (sobrepaso amortiguado).
		var u: float = clampf(edad / 0.22, 0.0, 1.0)
		var pop: float = 1.0 + 0.45 * sin(u * PI) * (1.0 - u * 0.5) if u < 1.0 else 1.0
		pop *= lerpf(0.6, 1.0, clampf(edad / 0.08, 0.0, 1.0))
		var f_tam: int = maxi(12, roundi(21.0 * escala * esc))
		var clave_a: String = txt + "|" + str(f_tam)
		var ancho: float = float(_anchos.get(clave_a, -1.0))
		if ancho < 0.0:
			if _anchos.size() > 256:
				_anchos.clear()
			ancho = f_dato.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, f_tam).x
			_anchos[clave_a] = ancho
		lienzo.draw_set_transform(punto, 0.0, Vector2(pop, pop))
		var origen: Vector2 = Vector2(-ancho * 0.5, float(f_tam) * 0.35)
		if escala >= 1.2:
			lienzo.draw_string_outline(f_dato, origen, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, f_tam, maxi(6, roundi(11.0 * esc)),
				EstiloHud.alfa(col, 0.22 * alfa))
		lienzo.draw_string_outline(f_dato, origen, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, f_tam, maxi(3, roundi(4.0 * esc)),
			Color(0.0, 0.015, 0.04, 0.9 * alfa))
		lienzo.draw_string(f_dato, origen, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, f_tam, EstiloHud.alfa(col.lerp(Color.WHITE, 0.25 * (1.0 - u)), alfa))
		var combo: int = int(slot.get("combo", 0))
		if combo >= 3:
			var f_c: int = maxi(9, roundi(11.0 * esc))
			var p_c: Vector2 = Vector2(ancho * 0.5 + 4.0 * esc, -float(f_tam) * 0.15)
			var txt_c: String = "×%d" % combo
			lienzo.draw_string_outline(f_dato, p_c, txt_c, HORIZONTAL_ALIGNMENT_LEFT, -1, f_c, maxi(2, roundi(3.0 * esc)), Color(0.0, 0.015, 0.04, 0.9 * alfa))
			lienzo.draw_string(f_dato, p_c, txt_c, HORIZONTAL_ALIGNMENT_LEFT, -1, f_c, EstiloHud.alfa(col.lightened(0.3), alfa))
		if escala >= 1.2:
			var y_l: float = float(f_tam) * 0.55
			var w_l: float = ancho * 0.5 * (0.4 + 0.6 * u)
			lienzo.draw_line(Vector2(-w_l, y_l), Vector2(w_l, y_l), EstiloHud.alfa(col, 0.75 * alfa), maxf(1.0, 1.6 * esc))
		lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
