class_name PanelesHud
extends RefCounted
## Paneles del HUD holográfico (GDD §13.4, fase 11). Rectángulos de DisposicionHud; estilo de EstiloHud.
## - Vitales (abajo izquierda): Escudo, Casco y Turbo como BarraHud segmentadas (fantasma, destello, barrido, crítico)
##   con ícono y número legible; el panel tiembla al recibir daño en el casco.
## - Armas (abajo derecha): láser (+ tiempo), misiles y bengalas con íconos (llenos / gastados), EMP con enfriamiento,
##   "180° listo" en vuelo libre.
## - Ranura de equipo (sobre Armas, opcional): identidad de Mateo, arma equipada y habilidad (ícono + enfriamiento).
## - Marcador (arriba derecha): puntaje animado, combo con anillo y multiplicador, cronómetro, núcleos y vidas.
## - Centro superior: objetivo con entrada animada y barra del jefe segmentada con fases y partes.

const COLOR_BLANCO: Color = Color(0.973, 0.980, 0.988)
const VITALES: int = 1
const ARMAS: int = 2
const MARCADOR: int = 4
const CENTRO: int = 8
const TODOS: int = 15

var escudo: BarraHud = BarraHud.new()
var casco: BarraHud = BarraHud.new()
var turbo: BarraHud = BarraHud.new()
var jefe: BarraHud = BarraHud.new()

var _sacudida_casco: float = 0.0
var _casco_prev: float = -1.0
var _puntos_mostrados: float = 0.0
var _combo_prev: int = 0
var _escala_combo: float = 1.0
## Fase 13: puntaje vivo. Ganancia reciente acumulada ("+1 250" bajo el puntaje), brillo y golpe de escala al sumar,
## destello del multiplicador al subir de escalón.
var _puntos_objetivo: int = 0
var _ganancia: int = 0
var _ganancia_t: float = 9.0
var _brillo_puntos: float = 0.0
var _escala_puntos: float = 1.0
var _mult_prev: float = 1.0
var _destello_mult: float = 0.0
const GANANCIA_VISIBLE: float = 1.7
var _ultimo_objetivo: String = ""
var _objetivo_t: float = 1.0
var _firmas: Array = [[], [], [], []]
## Ranura 9C calculada en la última comprobación (la usa el HUD al dibujar sin volver a pedir el estado).
var ranura_actual: Dictionary = {}
var _retrato_piloto: Texture2D


func _init() -> void:
	turbo.critico_activo = false
	jefe.critico_activo = false


func actualizar(delta: float, mision: Mision) -> void:
	_sacudida_casco = maxf(0.0, _sacudida_casco - delta * 4.5)
	_escala_combo = move_toward(_escala_combo, 1.0, delta * 3.2)
	_objetivo_t = minf(1.0, _objetivo_t + delta * 3.0)
	_ganancia_t += delta
	_brillo_puntos = maxf(0.0, _brillo_puntos - delta * 1.8)
	_escala_puntos = move_toward(_escala_puntos, 1.0, delta * 1.6)
	_destello_mult = maxf(0.0, _destello_mult - delta * 1.4)
	if mision == null or mision.nave == null:
		return
	var nave: Nave = mision.nave
	if nave.salud != null:
		var salud: Salud = nave.salud
		escudo.critico_activo = salud.escudo_max > 0.0
		escudo.fijar(salud.escudo / salud.escudo_max if salud.escudo_max > 0.0 else 0.0, delta)
		casco.fijar(salud.vida / salud.vida_max if salud.vida_max > 0.0 else 0.0, delta)
		if _casco_prev >= 0.0 and salud.vida < _casco_prev - 0.1:
			_sacudida_casco = 1.0
		_casco_prev = salud.vida
	if nave.vuelo != null:
		turbo.fijar(nave.vuelo.turbo_barra, delta)
	if mision.marcador != null:
		sumar_puntos(mision.marcador.puntos)
		var objetivo_pts: float = float(mision.marcador.puntos)
		var paso_pts: float = maxf(300.0, absf(objetivo_pts - _puntos_mostrados) * 8.0) * delta
		_puntos_mostrados = move_toward(_puntos_mostrados, objetivo_pts, paso_pts)
		if mision.marcador.combo > _combo_prev:
			_escala_combo = 1.35
		_combo_prev = mision.marcador.combo
		var mult: float = mision.marcador.multiplicador()
		if mult > _mult_prev + 0.01:
			_destello_mult = 1.0
			_escala_combo = 1.6
		_mult_prev = mult
	if mision.jefe != null and is_instance_valid(mision.jefe) and not mision.jefe.vencido:
		jefe.fijar(mision.jefe.fraccion_vida(), delta)
	if mision.tramo_actual != null:
		var linea: String = mision.tramo_actual.texto_hud()
		if linea != _ultimo_objetivo:
			_ultimo_objetivo = linea
			_objetivo_t = 0.0


## Registra el puntaje real: si subió, acumula la ganancia reciente (se reinicia si pasó su tiempo en pantalla) y
## enciende el brillo; el golpe de escala crece con lo sumado. El conteo visible (_puntos_mostrados) lo alcanza solo.
func sumar_puntos(puntos: int) -> void:
	if puntos > _puntos_objetivo:
		var diferencia: int = puntos - _puntos_objetivo
		if _ganancia_t > GANANCIA_VISIBLE:
			_ganancia = 0
		_ganancia += diferencia
		_ganancia_t = 0.0
		_brillo_puntos = 1.0
		_escala_puntos = maxf(_escala_puntos, 1.0 + clampf(float(diferencia) / 2500.0, 0.06, 0.22))
	_puntos_objetivo = puntos


func puntos_mostrados() -> int:
	return roundi(_puntos_mostrados)


func ganancia_reciente() -> int:
	return _ganancia if _ganancia_t <= GANANCIA_VISIBLE else 0


## Avanza el conteo visible sin misión (pruebas y escaparate).
func avanzar_conteo(delta: float) -> void:
	var paso_pts: float = maxf(300.0, absf(float(_puntos_objetivo) - _puntos_mostrados) * 8.0) * delta
	_puntos_mostrados = move_toward(_puntos_mostrados, float(_puntos_objetivo), paso_pts)


## Color del escalón del multiplicador: x1 tenue, x2 cian, x3 verde, x4 naranja, x5 (sobrecarga) amarillo.
static func color_escalon(mult: float, combo: int) -> Color:
	if combo <= 0:
		return EstiloHud.TEXTO_TENUE
	if mult >= 5.0:
		return Color(1.0, 0.93, 0.35)
	if mult >= 4.0:
		return Paleta.NARANJA_AVISO
	if mult >= 3.0:
		return Paleta.VERDE_VITAL
	if mult >= 2.0:
		return Paleta.CIAN_PULSO
	return Paleta.AMARILLO_BALIZA


## Qué bloques hay que volver a dibujar (máscara de VITALES | ARMAS | MARCADOR | CENTRO): los que cambiaron desde
## el último dibujo o están animando. El HUD tiene un lienzo por bloque y solo redibuja esos.
func necesita_redibujo(mision: Mision) -> int:
	var m: int = 0
	if mision == null or mision.nave == null:
		return m
	var nave: Nave = mision.nave
	# Vitales.
	var f_vit: Array = [roundi(escudo.valor * 1000.0), roundi(casco.valor * 1000.0), roundi(turbo.valor * 1000.0),
		nave.vuelo != null and nave.vuelo.turbo_activo]
	if escudo.animando() or casco.animando() or turbo.animando() or _sacudida_casco > 0.0 or f_vit != _firmas[0]:
		m |= VITALES
	_firmas[0] = f_vit
	# Armas y ranura.
	var estado: Dictionary = nave.estado_equipo()
	var f_arm: Array = [mision.en_libre()]
	for clave: String in ["laser", "laser_restante", "misiles", "misiles_max", "emp", "emp_max", "emp_enfriamiento", "emp_en_vuelo",
			"bengalas", "bengalas_max", "bengala_recarga"]:
		var v: Variant = estado.get(clave, 0)
		f_arm.append(snappedf(float(v), 0.02) if v is float else v)
	ranura_actual = datos_ranura(estado)
	if not ranura_actual.is_empty():
		var hab_f: Dictionary = ranura_actual.get("habilidad", {}) as Dictionary
		var glifo: Dictionary = {}
		if not hab_f.is_empty() and nave.control != null and not nave.control.habilidad_auto:
			glifo = glifo_accion(&"habilidad")
			hab_f["boton"] = glifo
		f_arm.append([String((ranura_actual.get("arma", {}) as Dictionary).get("nombre", "")), hab_f.get("icono"), hab_f.get("color"),
			snappedf(float(hab_f.get("fraccion", 0.0)), 0.01),
			hab_f.get("lista", false), hab_f.get("activa", false), String(glifo.get("texto", "")), glifo.get("textura")])
	if f_arm != _firmas[1] or bool(estado.get("emp_en_vuelo", false)):
		m |= ARMAS
	_firmas[1] = f_arm
	# Marcador (el anillo del combo se vacía de forma continua: se redibuja cada centésima de ventana).
	var t_marcador: int = ceili(mision.modo_relevo.restante) if mision.modo_relevo != null else int(mision.tiempo)
	var f_mar: Array = [roundi(_puntos_mostrados), t_marcador, mision.nucleos.size(), mision.vidas]
	if mision.marcador != null:
		f_mar.append(mision.marcador.combo)
		if mision.marcador.combo > 0:
			f_mar.append(snappedf(mision.marcador.ventana / maxf(mision.marcador.ventana_base, 0.1), 0.01))
			if mision.marcador.combo >= 22:
				m |= MARCADOR
	if _escala_combo > 1.0 or f_mar != _firmas[2] or _brillo_puntos > 0.0 or _escala_puntos > 1.0 or _destello_mult > 0.0 \
			or _ganancia_t <= GANANCIA_VISIBLE + 0.3:
		m |= MARCADOR
	_firmas[2] = f_mar
	# Centro: objetivo y jefe.
	var hay_jefe: bool = mision.jefe != null and is_instance_valid(mision.jefe) and not mision.jefe.vencido
	var f_cen: Array = [_ultimo_objetivo, hay_jefe]
	if _objetivo_t < 1.0 or hay_jefe or jefe.animando() or f_cen != _firmas[3]:
		m |= CENTRO
	_firmas[3] = f_cen
	return m


# --- Vitales ----------------------------------------------------------------------------------------------------

func dibujar_vitales(lienzo: CanvasItem, r0: Rect2, nave: Nave, fuente: Font, esc: float, tiempo: float) -> void:
	if nave.salud == null or nave.vuelo == null:
		return
	var sacudida: Vector2 = Vector2(sin(tiempo * 55.0), cos(tiempo * 48.0)) * (_sacudida_casco * 5.0 * esc)
	var r: Rect2 = Rect2(r0.position + sacudida, r0.size)
	var acento: Color = Paleta.CIAN_PULSO.lerp(Paleta.ROJO_AMENAZA, _sacudida_casco * 0.7)
	if casco.critica():
		acento = Paleta.ROJO_AMENAZA
	EstiloHud.panel(lienzo, r, acento, esc, EstiloHud.SI | EstiloHud.ID)
	var salud: Salud = nave.salud
	var col_escudo: Color = Paleta.AZUL_ESCUDO.lightened(0.18)
	var col_casco: Color = Paleta.VERDE_VITAL
	if casco.valor <= 0.5:
		col_casco = Paleta.AMARILLO_BALIZA if casco.valor > BarraHud.UMBRAL_CRITICO else Paleta.ROJO_AMENAZA
	var col_turbo: Color = Paleta.AMARILLO_BALIZA if nave.vuelo.turbo_activo else Paleta.CIAN_PULSO
	_fila_vital(lienzo, r, 0, escudo, &"escudo", tr("HUD_ESCUDO"), str(roundi(maxf(salud.escudo, 0.0))), col_escudo, 20, fuente, esc, tiempo)
	var etiqueta_casco: String = tr("HUD_CASCO_CRITICO") if casco.critica() and fposmod(tiempo, 0.5) < 0.32 else tr("HUD_VIDA")
	_fila_vital(lienzo, r, 1, casco, &"casco", etiqueta_casco, str(roundi(maxf(salud.vida, 0.0))), col_casco, 20, fuente, esc, tiempo)
	_fila_vital(lienzo, r, 2, turbo, &"turbo", tr("HUD_TURBO"), "%d%%" % roundi(turbo.valor * 100.0), col_turbo, 12, fuente, esc, tiempo)


func _fila_vital(lienzo: CanvasItem, r: Rect2, fila: int, barra: BarraHud, icono: StringName, etiqueta: String, numero: String,
		col: Color, segmentos: int, fuente: Font, esc: float, tiempo: float) -> void:
	var y: float = r.position.y + (10.0 + 36.0 * float(fila)) * esc
	var alto_barra: float = (9.0 if fila == 2 else 13.0) * esc
	var x_barra: float = r.position.x + 44.0 * esc
	var ancho_barra: float = r.size.x - 44.0 * esc - 76.0 * esc
	var critica: bool = barra.critica()
	var col_texto: Color = col if not critica else Paleta.ROJO_AMENAZA.lerp(Color.WHITE, 0.5 + 0.5 * sin(tiempo * 14.0))
	var centro_ico: Vector2 = Vector2(r.position.x + 22.0 * esc, y + 17.0 * esc)
	lienzo.draw_circle(centro_ico, 13.0 * esc, EstiloHud.alfa(col, 0.12))
	EstiloHud.icono(lienzo, icono, centro_ico, 9.0 * esc, col_texto)
	EstiloHud.texto(lienzo, fuente, etiqueta, Vector2(x_barra, y + 10.0 * esc), maxi(10, roundi(13.0 * esc)),
		EstiloHud.alfa(col_texto.lerp(EstiloHud.TEXTO_TENUE, 0.35), 0.95), 0, maxi(1, roundi(3.0 * esc)))
	barra.dibujar(lienzo, Rect2(Vector2(x_barra, y + 15.0 * esc), Vector2(ancho_barra, alto_barra)), col, esc, segmentos, tiempo)
	EstiloHud.texto(lienzo, fuente, numero, Vector2(r.end.x - 14.0 * esc, y + 29.0 * esc), maxi(14, roundi((18.0 if fila == 2 else 23.0) * esc)),
		COLOR_BLANCO if not critica else col_texto, 2)


# --- Armas ------------------------------------------------------------------------------------------------------

func dibujar_armas(lienzo: CanvasItem, r: Rect2, mision: Mision, nave: Nave, fuente: Font, esc: float, tiempo: float) -> void:
	var estado: Dictionary = nave.estado_equipo()
	EstiloHud.panel(lienzo, r, Paleta.CIAN_PULSO, esc, EstiloHud.SD | EstiloHud.II)
	var x_in: float = r.position.x + 16.0 * esc
	var x_fin: float = r.end.x - 16.0 * esc
	var f_lbl: int = maxi(10, roundi(13.0 * esc))
	var f_num: int = maxi(13, roundi(18.0 * esc))
	var contorno_lbl: int = maxi(1, roundi(3.0 * esc))

	# Fila 1: láser (nombre con el color del nivel y tiempo restante si es temporal).
	var nivel_l: int = int(estado.get("laser", 0))
	var col_l: Color = Paleta.CIAN_PULSO if nivel_l == 0 else (Paleta.AZUL_ESCUDO.lightened(0.2) if nivel_l == 1 else Color(0.78, 1.0, 1.0))
	var y1: float = r.position.y + 24.0 * esc
	EstiloHud.icono(lienzo, &"laser", Vector2(x_in + 9.0 * esc, y1 - 5.0 * esc), 9.0 * esc, col_l)
	EstiloHud.texto(lienzo, fuente, tr(String(estado.get("laser_clave", "HUD_LASER_BASE"))), Vector2(x_in + 26.0 * esc, y1),
		maxi(12, roundi(16.0 * esc)), col_l)
	var rest_l: float = float(estado.get("laser_restante", 0.0))
	var dur_l: float = float(estado.get("laser_duracion", 0.0))
	if rest_l > 0.0 and dur_l > 0.0:
		EstiloHud.texto(lienzo, fuente, "%d s" % ceili(rest_l), Vector2(x_fin, y1), f_num, COLOR_BLANCO, 2)
		var w_t: float = x_fin - x_in
		lienzo.draw_rect(Rect2(Vector2(x_in, y1 + 6.0 * esc), Vector2(w_t, 3.0 * esc)), EstiloHud.VACIO)
		lienzo.draw_rect(Rect2(Vector2(x_in, y1 + 6.0 * esc), Vector2(w_t * clampf(rest_l / dur_l, 0.0, 1.0), 3.0 * esc)), col_l)

	# Fila 2: misiles con íconos.
	var y2: float = r.position.y + 58.0 * esc
	var mis: int = int(estado.get("misiles", 0))
	var mis_max: int = maxi(1, int(estado.get("misiles_max", 1)))
	EstiloHud.texto(lienzo, fuente, tr("HUD_MISILES"), Vector2(x_in, y2), f_lbl, EstiloHud.TEXTO_TENUE, 0, contorno_lbl)
	_fila_iconos(lienzo, &"misil", mis, mis_max, 0.0, Vector2(r.position.x + 104.0 * esc, y2 - 5.0 * esc), x_fin - 52.0 * esc,
		Paleta.AMBAR_CONTENEDOR, esc)
	EstiloHud.texto(lienzo, fuente, "%d/%d" % [mis, mis_max], Vector2(x_fin, y2), f_num, COLOR_BLANCO if mis > 0 else Paleta.ROJO_AMENAZA, 2)

	# Fila 3: EMP (cargas, enfriamiento, detonar) y "180° listo" en vuelo libre.
	var y3: float = r.position.y + 90.0 * esc
	var emp: int = int(estado.get("emp", 0))
	var emp_max: int = maxi(1, int(estado.get("emp_max", 1)))
	var emp_cd: float = float(estado.get("emp_enfriamiento", 0.0))
	var en_vuelo: bool = bool(estado.get("emp_en_vuelo", false))
	EstiloHud.texto(lienzo, fuente, tr("HUD_EMP"), Vector2(x_in, y3), f_lbl, EstiloHud.TEXTO_TENUE, 0, contorno_lbl)
	var fr_cd: float = 0.0
	if emp_cd > 0.0 and not en_vuelo:
		fr_cd = 1.0 - clampf(emp_cd / maxf(float(DatosArmas.EMP.get("enfriamiento", 4.0)), 0.1), 0.0, 1.0)
	if en_vuelo:
		var parpadeo: bool = fposmod(tiempo, 0.35) < 0.2
		EstiloHud.texto(lienzo, fuente, tr("HUD_EMP_DETONAR"), Vector2(r.position.x + 98.0 * esc, y3), maxi(12, roundi(15.0 * esc)),
			Paleta.CIAN_PULSO if parpadeo else Paleta.CIAN_PULSO.lightened(0.5))
	else:
		_fila_iconos(lienzo, &"emp", emp, emp_max, fr_cd, Vector2(r.position.x + 104.0 * esc, y3 - 5.0 * esc), x_fin - 52.0 * esc,
			Paleta.AMARILLO_BALIZA, esc)
	if mision.en_libre():
		EstiloHud.texto(lienzo, fuente, tr("HUD_VUELTA_U"), Vector2(x_fin, y3), f_lbl, Paleta.VERDE_VITAL, 2, contorno_lbl)
	else:
		EstiloHud.texto(lienzo, fuente, "%d/%d" % [emp, emp_max], Vector2(x_fin, y3), f_num, COLOR_BLANCO if emp > 0 else EstiloHud.TEXTO_TENUE, 2)

	# Fila 4: bengalas con íconos y recarga de la siguiente.
	var y4: float = r.position.y + 122.0 * esc
	var ben: int = int(estado.get("bengalas", 0))
	var ben_max: int = maxi(1, int(estado.get("bengalas_max", 4)))
	var ben_rec: float = clampf(float(estado.get("bengala_recarga", 0.0)), 0.0, 1.0) if ben < ben_max else 0.0
	EstiloHud.texto(lienzo, fuente, tr("HUD_BENGALAS"), Vector2(x_in, y4), f_lbl, EstiloHud.TEXTO_TENUE, 0, contorno_lbl)
	_fila_iconos(lienzo, &"bengala", ben, ben_max, ben_rec, Vector2(r.position.x + 104.0 * esc, y4 - 5.0 * esc), x_fin - 52.0 * esc,
		Paleta.AMARILLO_BALIZA, esc)
	EstiloHud.texto(lienzo, fuente, "%d/%d" % [ben, ben_max], Vector2(x_fin, y4), f_num, COLOR_BLANCO if ben > 0 else Paleta.ROJO_AMENAZA, 2)


## Fila de íconos: `llenos` brillantes, el siguiente con su recarga (arco) y el resto apagados.
static func _fila_iconos(lienzo: CanvasItem, icono: StringName, llenos: int, total: int, recarga: float, inicio: Vector2, x_max: float,
		col: Color, esc: float) -> void:
	var r_ico: float = 9.0 * esc
	var paso: float = minf(22.0 * esc, (x_max - inicio.x) / float(maxi(total, 1)))
	r_ico = minf(r_ico, paso * 0.45)
	for k: int in range(total):
		var c: Vector2 = inicio + Vector2(float(k) * paso + r_ico, 0.0)
		if k < llenos:
			lienzo.draw_circle(c, r_ico * 1.45, EstiloHud.alfa(col, 0.14))
			EstiloHud.icono(lienzo, icono, c, r_ico, col, true)
		else:
			EstiloHud.icono(lienzo, icono, c, r_ico, Color(0.6, 0.72, 0.82, 0.3), false)
			if k == llenos and recarga > 0.0:
				lienzo.draw_arc(c, r_ico * 1.35, -PI * 0.5, -PI * 0.5 + TAU * recarga, 16, col, maxf(1.0, 1.6 * esc))


# --- Ranura de arma equipada y habilidad (fase 9C, opcional) -----------------------------------------------------

## Lee lo que el HUD necesita de `Nave.estado_equipo()`. Claves esperadas (todas opcionales):
##  "arma": {"nombre": clave tr, "rareza": &"comun|rara|epica|legendaria", "color": Color (si falta, el de la rareza),
##           "rareza_nombre": clave tr (si falta, la de DatosRareza)}
##  "habilidad": {"nombre": clave tr, "icono": &"sobrecarga|reparacion|frenesi|barrido|...", "fraccion": 0..1 (1 = cargada),
##                "lista": bool, "activa": bool (en uso), "color": Color}
##  "piloto_nombre" y "piloto_retrato": identidad de Mateo para el encabezado de la ranura.
## Si no vienen, se leen las claves planas de la 9C ("arma_primaria_nombre", "_rareza", "_color"; "habilidad_nombre",
## "habilidad_fraccion", "habilidad_lista", "habilidad_activa", "piloto", "piloto_color") o se derivan de "arma_primaria"
## (DatosRareza) y "piloto" (DatosPilotos). Solo se muestran si sus textos están traducidos.
static func datos_ranura(estado: Dictionary) -> Dictionary:
	var salida: Dictionary = {}
	var arma: Dictionary = (estado.get("arma", {}) as Dictionary).duplicate() if estado.get("arma") is Dictionary else {}
	if arma.is_empty() and estado.has("arma_primaria_nombre"):
		arma = {"nombre": String(estado["arma_primaria_nombre"]), "rareza": StringName(estado.get("arma_primaria_rareza", &"comun"))}
		if estado.get("arma_primaria_color") is Color:
			arma["color"] = estado["arma_primaria_color"]
	if arma.is_empty() and estado.has("arma_primaria"):
		var ficha: Dictionary = DatosRareza.ARMAS.get(StringName(estado["arma_primaria"]), {}) as Dictionary
		if not ficha.is_empty():
			arma = {"nombre": String(ficha.get("nombre", "")), "rareza": StringName(ficha.get("rareza", &"comun"))}
	if not arma.is_empty() and _traducido(String(arma.get("nombre", ""))):
		var rareza: Dictionary = DatosRareza.RAREZAS.get(StringName(arma.get("rareza", &"comun")), {}) as Dictionary
		if not arma.has("color"):
			arma["color"] = rareza.get("color", Paleta.TITANIO)
		if not arma.has("rareza_nombre"):
			arma["rareza_nombre"] = String(rareza.get("nombre", ""))
		salida["arma"] = arma
	var hab: Dictionary = (estado.get("habilidad", {}) as Dictionary).duplicate() if estado.get("habilidad") is Dictionary else {}
	if hab.is_empty() and estado.has("habilidad_fraccion") and estado.has("piloto"):
		var ficha_hab: Dictionary = DatosPilotos.ficha(StringName(estado["piloto"]))
		hab = {"nombre": String(estado.get("habilidad_nombre", ficha_hab.get("habilidad", ""))), "icono": StringName(ficha_hab.get("activa", &"")),
			"fraccion": float(estado["habilidad_fraccion"]), "lista": bool(estado.get("habilidad_lista", false)),
			"activa": bool(estado.get("habilidad_activa", false)), "color": estado.get("piloto_color", ficha_hab.get("color", Paleta.CIAN_PULSO))}
	if not hab.is_empty() and _traducido(String(hab.get("nombre", ""))):
		salida["habilidad"] = hab
	if not salida.is_empty() and _traducido(String(estado.get("piloto_nombre", ""))):
		salida["piloto"] = {"nombre": estado["piloto_nombre"], "retrato": estado.get("piloto_retrato", "")}
	return salida


static func _traducido(clave: String) -> bool:
	return not clave.is_empty() and TranslationServer.translate(clave) != clave


func dibujar_ranura(lienzo: CanvasItem, r: Rect2, ranura: Dictionary, fuente: Font, esc: float) -> void:
	var arma: Dictionary = ranura.get("arma", {}) as Dictionary
	var hab: Dictionary = ranura.get("habilidad", {}) as Dictionary
	var acento: Color = arma.get("color", Paleta.CIAN_PULSO) as Color if not arma.is_empty() else Paleta.CIAN_PULSO
	EstiloHud.panel(lienzo, r, acento, esc, EstiloHud.SD | EstiloHud.II)
	var cy: float = r.position.y + r.size.y * 0.5
	var piloto: Dictionary = ranura.get("piloto", {}) as Dictionary
	if not piloto.is_empty():
		if _retrato_piloto == null:
			_retrato_piloto = TemaUI.cargar_textura(String(piloto["retrato"]))
		if _retrato_piloto != null:
			lienzo.draw_texture_rect(_retrato_piloto, Rect2(r.position + Vector2(12.0, 6.0) * esc, Vector2(24.0, 24.0) * esc), false)
		EstiloHud.texto(lienzo, fuente, tr(String(piloto["nombre"])), r.position + Vector2(44.0, 23.0) * esc,
			maxi(11, roundi(14.0 * esc)), EstiloHud.TEXTO_TENUE)
		cy += 16.0 * esc
	if not arma.is_empty():
		var col_a: Color = arma["color"] as Color
		var c_rombo: Vector2 = Vector2(r.position.x + 24.0 * esc, cy)
		lienzo.draw_circle(c_rombo, 14.0 * esc, EstiloHud.alfa(col_a, 0.2))
		EstiloHud.icono(lienzo, &"nucleo", c_rombo, 10.0 * esc, col_a, true)
		var ancho_txt: float = r.size.x - 44.0 * esc - (112.0 * esc if not hab.is_empty() else 12.0 * esc)
		var nombre: String = _recortar(fuente, tr(String(arma.get("nombre", ""))), ancho_txt, maxi(12, roundi(15.0 * esc)))
		EstiloHud.texto(lienzo, fuente, nombre, Vector2(r.position.x + 44.0 * esc, cy - 2.0 * esc), maxi(12, roundi(15.0 * esc)), col_a.lightened(0.2))
		var clave_rareza: String = String(arma.get("rareza_nombre", ""))
		if _traducido(clave_rareza):
			EstiloHud.texto(lienzo, fuente, tr(clave_rareza), Vector2(r.position.x + 44.0 * esc, cy + 15.0 * esc), maxi(10, roundi(11.0 * esc)),
				EstiloHud.alfa(col_a, 0.85), 0, maxi(1, roundi(3.0 * esc)))
	if not hab.is_empty():
		var col_h: Color = hab.get("color", Paleta.CIAN_PULSO) as Color
		var fraccion: float = clampf(float(hab.get("fraccion", 1.0)), 0.0, 1.0)
		var lista: bool = bool(hab.get("lista", fraccion >= 1.0))
		var activa: bool = bool(hab.get("activa", false))
		var c_h: Vector2 = Vector2(r.end.x - 34.0 * esc, cy)
		var r_h: float = 19.0 * esc
		var hexa: PackedVector2Array = EstiloHud._poligono_regular(c_h, r_h, 6, PI / 6.0)
		EstiloHud.abanico(lienzo, hexa, Color(0.02, 0.05, 0.09, 0.8))
		if lista or activa:
			# Halo fijo (sin latido: así la ranura no obliga a redibujar los paneles cada frame).
			lienzo.draw_circle(c_h, r_h * 1.3, EstiloHud.alfa(col_h, 0.22))
		lienzo.draw_arc(c_h, r_h * 1.12, -PI * 0.5, -PI * 0.5 + TAU, 28, EstiloHud.alfa(col_h, 0.18), maxf(2.0, 3.0 * esc))
		lienzo.draw_arc(c_h, r_h * 1.12, -PI * 0.5, -PI * 0.5 + TAU * fraccion, 28, col_h if lista else EstiloHud.alfa(col_h, 0.8), maxf(2.0, 3.0 * esc))
		EstiloHud.icono(lienzo, StringName(hab.get("icono", &"")), c_h, r_h * 0.55, col_h if (lista or activa) else EstiloHud.alfa(col_h, 0.45), true)
		var rotulo: String = tr("HUD_HABILIDAD_LISTA") if lista else "%d%%" % roundi(fraccion * 100.0)
		var x_der: float = c_h.x - r_h - 10.0 * esc
		var glifo: Dictionary = hab.get("boton", {}) as Dictionary
		if glifo.is_empty():
			EstiloHud.texto(lienzo, fuente, rotulo, Vector2(x_der, cy + 5.0 * esc), maxi(10, roundi(12.0 * esc)),
				col_h if lista else EstiloHud.TEXTO_TENUE, 2, maxi(1, roundi(3.0 * esc)))
		else:
			# Botón del dispositivo activo arriba y "LISTA" / % debajo (jugador: la habilidad no se dispara sola).
			dibujar_glifo(lienzo, fuente, glifo, Vector2(x_der, cy - 8.0 * esc), esc, col_h if lista else EstiloHud.TEXTO_TENUE, lista)
			EstiloHud.texto(lienzo, fuente, rotulo, Vector2(x_der, cy + 17.0 * esc), maxi(10, roundi(12.0 * esc)),
				col_h if lista else EstiloHud.TEXTO_TENUE, 2, maxi(1, roundi(3.0 * esc)))


## Glifo del enlace vigente de `accion` en el dispositivo activo: {"textura": Texture2D o null (botones frontales),
## "texto": String ("X", "L3", "LS"...)}. Vacío si la acción no tiene enlace en ese dispositivo.
static func glifo_accion(accion: StringName) -> Dictionary:
	var familia: StringName = Dispositivos.tipo_actual
	var evento: InputEvent = IconosEntrada.evento_para(accion, familia)
	if evento == null:
		return {}
	return {"textura": IconosEntrada.textura_evento(evento, familia), "texto": IconosEntrada.texto_evento(evento, familia)}


## Dibuja un glifo de entrada alineado a la derecha en `derecha` (centro vertical): textura del botón o tecla en una
## cápsula biselada con el texto. Devuelve el ancho usado.
static func dibujar_glifo(lienzo: CanvasItem, fuente: Font, glifo: Dictionary, derecha: Vector2, esc: float, col: Color, lleno: bool) -> float:
	var lado: float = 23.0 * esc
	var textura: Texture2D = glifo.get("textura") as Texture2D
	if textura != null:
		lienzo.draw_texture_rect(textura, Rect2(derecha - Vector2(lado, lado * 0.5), Vector2(lado, lado)), false,
			Color.WHITE if lleno else Color(1, 1, 1, 0.55))
		return lado
	var texto_g: String = String(glifo.get("texto", ""))
	var tam: int = maxi(11, roundi(14.0 * esc))
	var ancho: float = maxf(lado, fuente.get_string_size(texto_g, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 10.0 * esc)
	var caja: Rect2 = Rect2(derecha - Vector2(ancho, lado * 0.5 - 1.0 * esc), Vector2(ancho, lado - 2.0 * esc))
	var pts: PackedVector2Array = EstiloHud.biselado(caja, 4.0 * esc, EstiloHud.SI | EstiloHud.ID)
	EstiloHud.abanico(lienzo, pts, EstiloHud.alfa(col, 0.22) if lleno else Color(0.02, 0.05, 0.09, 0.8))
	pts.append(pts[0])
	lienzo.draw_polyline(pts, col, maxf(1.0, 1.4 * esc))
	EstiloHud.texto(lienzo, fuente, texto_g, Vector2(caja.get_center().x, caja.get_center().y + float(tam) * 0.36), tam,
		Color.WHITE if lleno else col, 1)
	return ancho


static func _recortar(fuente: Font, s: String, ancho: float, tam: int) -> String:
	if fuente.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x <= ancho:
		return s
	var corto: String = s
	while corto.length() > 3 and fuente.get_string_size(corto + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > ancho:
		corto = corto.left(corto.length() - 1)
	return corto + "…"


# --- Marcador ---------------------------------------------------------------------------------------------------

func dibujar_marcador(lienzo: CanvasItem, r: Rect2, mision: Mision, _fuente: Font, esc: float, tiempo: float) -> void:
	if mision.marcador == null:
		return
	var marcador: Marcador = mision.marcador
	var sobre: bool = marcador.combo >= 22
	var mult_v: float = marcador.multiplicador()
	var col_c: Color = color_escalon(mult_v, marcador.combo)
	var acento: Color = col_c if marcador.combo > 0 else Paleta.CIAN_PULSO
	EstiloHud.panel(lienzo, r, acento, esc, EstiloHud.SD | EstiloHud.II)
	var f_dato: Font = TemaUI.fuente_dato()
	var f_rot: Font = TemaUI.fuente_titulo()
	var x_der: float = r.end.x - 16.0 * esc
	EstiloHud.texto(lienzo, f_rot, tr("HUD_PUNTAJE"), Vector2(x_der, r.position.y + 21.0 * esc), maxi(9, roundi(11.0 * esc)),
		EstiloHud.TEXTO_TENUE, 2, maxi(1, roundi(3.0 * esc)))
	# Puntaje: cuenta hacia el valor real, golpe de escala anclado a la derecha y halo del acento al sumar.
	var cifra: String = _miles(roundi(_puntos_mostrados))
	var f_pts: int = maxi(20, roundi(34.0 * esc))
	var ancla: Vector2 = Vector2(x_der, r.position.y + 57.0 * esc)
	var ancho_c: float = f_dato.get_string_size(cifra, HORIZONTAL_ALIGNMENT_LEFT, -1, f_pts).x
	lienzo.draw_set_transform(ancla, 0.0, Vector2(_escala_puntos, _escala_puntos))
	if _brillo_puntos > 0.0:
		lienzo.draw_string_outline(f_dato, Vector2(-ancho_c, 0.0), cifra, HORIZONTAL_ALIGNMENT_LEFT, -1, f_pts, maxi(6, roundi(12.0 * esc)),
			EstiloHud.alfa(acento, 0.3 * _brillo_puntos))
	EstiloHud.texto(lienzo, f_dato, cifra, Vector2.ZERO, f_pts, COLOR_BLANCO.lerp(acento.lightened(0.5), _brillo_puntos * 0.45), 2)
	lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Ganancia reciente bajo el puntaje: sube un poco al aparecer y se apaga al final.
	if _ganancia > 0 and _ganancia_t <= GANANCIA_VISIBLE:
		var a_g: float = clampf((GANANCIA_VISIBLE - _ganancia_t) / 0.45, 0.0, 1.0)
		var sube: float = (1.0 - clampf(_ganancia_t / 0.18, 0.0, 1.0)) * 6.0 * esc
		EstiloHud.texto(lienzo, f_dato, "+" + _miles(_ganancia), Vector2(x_der, r.position.y + 76.0 * esc + sube), maxi(11, roundi(15.0 * esc)),
			EstiloHud.alfa(acento.lightened(0.3), a_g), 2)

	# Fila inferior: cronómetro, núcleos y vidas (de derecha a izquierda). En Relevo: tiempo restante y jugador/ronda.
	var y_f: float = r.position.y + 98.0 * esc
	var f_fila: int = maxi(11, roundi(15.0 * esc))
	var x: float = x_der
	if mision.modo_relevo != null:
		var rel: ModoRelevo = mision.modo_relevo
		var segs_r: int = maxi(0, ceili(rel.restante))
		var col_t: Color = Paleta.ROJO_AMENAZA if segs_r <= 10 and fposmod(tiempo, 0.5) < 0.3 else EstiloHud.TEXTO_TENUE
		x -= EstiloHud.texto(lienzo, f_dato, "%02d:%02d" % [int(floorf(float(segs_r) / 60.0)), segs_r % 60],
			Vector2(x, y_f), f_fila, col_t, 2) + 6.0 * esc
		EstiloHud.icono(lienzo, &"reloj", Vector2(x - 7.0 * esc, y_f - 5.0 * esc), 7.0 * esc, col_t)
		x -= 22.0 * esc
		var col_j: Color = DatosRelevo.COLORES_JUGADOR[clampi(rel.jugador_indice, 0, 1)]
		var tag_r: String = tr("RELEVO_HUD_MARCA") % [rel.jugador_indice + 1, rel.ronda, rel.rondas_total, rel.nivel]
		EstiloHud.texto(lienzo, f_dato, tag_r, Vector2(x, y_f), maxi(10, roundi(12.0 * esc)), col_j, 2)
	else:
		if mision.vidas >= 0:
			x -= EstiloHud.texto(lienzo, f_dato, str(mision.vidas), Vector2(x, y_f), f_fila, COLOR_BLANCO, 2) + 6.0 * esc
			EstiloHud.icono(lienzo, &"vida", Vector2(x - 7.0 * esc, y_f - 5.0 * esc), 7.0 * esc, Paleta.VERDE_VITAL)
			x -= 26.0 * esc
		var nucleos_txt: String = "%d/%d" % [mision.nucleos.size(), DatosCampana.NUCLEOS_POR_MISION]
		x -= EstiloHud.texto(lienzo, f_dato, nucleos_txt, Vector2(x, y_f), f_fila, Paleta.AMARILLO_BALIZA, 2) + 6.0 * esc
		EstiloHud.icono(lienzo, &"nucleo", Vector2(x - 7.0 * esc, y_f - 5.0 * esc), 7.0 * esc, Paleta.AMARILLO_BALIZA)
		x -= 26.0 * esc
		var segs: int = maxi(0, int(mision.tiempo))
		x -= EstiloHud.texto(lienzo, f_dato, "%02d:%02d" % [int(floorf(float(segs) / 60.0)), segs % 60], Vector2(x, y_f), f_fila, EstiloHud.TEXTO_TENUE, 2) + 6.0 * esc
		EstiloHud.icono(lienzo, &"reloj", Vector2(x - 7.0 * esc, y_f - 5.0 * esc), 7.0 * esc, EstiloHud.TEXTO_TENUE)

	# Combo: anillo del color del escalón que se vacía con la ventana, multiplicador grande dentro, golpe de escala al
	# subir y onda expansiva + destello al cambiar de escalón.
	var c_anillo: Vector2 = Vector2(r.position.x + 48.0 * esc, r.position.y + 50.0 * esc)
	var r_anillo: float = 28.0 * esc * _escala_combo
	var resto: float = clampf(marcador.ventana / maxf(marcador.ventana_base, 0.1), 0.0, 1.0) if marcador.combo > 0 else 0.0
	lienzo.draw_circle(c_anillo, r_anillo, Color(0.0, 0.02, 0.05, 0.5))
	if marcador.combo > 0:
		lienzo.draw_circle(c_anillo, r_anillo * 0.92, EstiloHud.alfa(col_c, 0.08 + 0.18 * _destello_mult))
	lienzo.draw_arc(c_anillo, r_anillo, 0.0, TAU, 36, EstiloHud.alfa(col_c, 0.16), maxf(3.0, 4.0 * esc))
	if resto > 0.0:
		lienzo.draw_arc(c_anillo, r_anillo, -PI * 0.5, -PI * 0.5 + TAU * resto, 36, EstiloHud.alfa(col_c, 0.25), maxf(6.0, 10.0 * esc))
		lienzo.draw_arc(c_anillo, r_anillo, -PI * 0.5, -PI * 0.5 + TAU * resto, 36, col_c, maxf(3.0, 4.0 * esc))
		var punta: Vector2 = c_anillo + Vector2(cos(-PI * 0.5 + TAU * resto), sin(-PI * 0.5 + TAU * resto)) * r_anillo
		lienzo.draw_circle(punta, maxf(2.0, 3.2 * esc), col_c.lightened(0.5))
	if _destello_mult > 0.0:
		var onda: float = 1.0 - _destello_mult
		lienzo.draw_arc(c_anillo, r_anillo + onda * 26.0 * esc, 0.0, TAU, 40, EstiloHud.alfa(col_c, _destello_mult * 0.9), maxf(1.5, 3.0 * esc * _destello_mult))
	if sobre:
		var giro: float = tiempo * 3.0
		for k: int in range(3):
			var a: float = giro + float(k) * TAU / 3.0
			lienzo.draw_arc(c_anillo, r_anillo + 6.0 * esc, a, a + 0.6, 8, col_c, maxf(1.5, 2.0 * esc))
	var mult: String = "×" + _multiplicador(mult_v)
	var f_mult: int = maxi(13, roundi(21.0 * esc * _escala_combo))
	EstiloHud.texto(lienzo, f_dato, mult, Vector2(c_anillo.x, c_anillo.y + float(f_mult) * 0.36), f_mult, col_c.lightened(0.15) if marcador.combo > 0 else col_c, 1)
	var pie: String = tr("HUD_SOBRECARGA") if sobre and fposmod(tiempo, 1.0) < 0.5 else tr("HUD_COMBO_CORTO") % marcador.combo
	EstiloHud.texto(lienzo, f_rot, pie, Vector2(c_anillo.x, r.position.y + 101.0 * esc), maxi(9, roundi(10.0 * esc)), col_c, 1,
		maxi(1, roundi(3.0 * esc)))


static func _miles(n: int) -> String:
	var s: String = str(absi(n))
	var salida: String = ""
	while s.length() > 3:
		salida = " " + s.right(3) + salida
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + salida


static func _multiplicador(valor: float) -> String:
	return str(int(valor)) if is_equal_approx(valor, roundf(valor)) else "%.1f" % valor


# --- Centro superior: objetivo y jefe ---------------------------------------------------------------------------

func dibujar_objetivo(lienzo: CanvasItem, r: Rect2, fuente: Font, esc: float) -> void:
	if _ultimo_objetivo.is_empty():
		return
	var t: float = 1.0 - pow(1.0 - _objetivo_t, 3.0)
	var centro: Vector2 = Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5 + (1.0 - t) * -14.0 * esc)
	var f_obj: int = maxi(13, roundi(18.0 * esc))
	var texto: String = _recortar(fuente, _ultimo_objetivo, r.size.x - 60.0 * esc, f_obj)
	var ancho_txt: float = fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, f_obj).x
	var media: float = minf(ancho_txt * 0.5 + 40.0 * esc, r.size.x * 0.5) * t
	# Banda con degradado hacia los lados (sin caja dura) y filo cian bajo el texto.
	var fondo: Color = Color(0.01, 0.04, 0.08, 0.55 * t)
	var borde: Color = Color(0.01, 0.04, 0.08, 0.0)
	var cian: Color = Paleta.CIAN_PULSO
	var y0: float = centro.y - 16.0 * esc
	var y1: float = centro.y + 14.0 * esc
	var y2: float = centro.y + 15.5 * esc
	for lado: float in [-1.0, 1.0]:
		var xb: float = centro.x + lado * media
		EstiloHud.degradado(lienzo, PackedVector2Array([Vector2(centro.x, y0), Vector2(xb, y0), Vector2(xb, y1), Vector2(centro.x, y1)]),
			PackedColorArray([fondo, borde, borde, fondo]))
		EstiloHud.degradado(lienzo, PackedVector2Array([Vector2(centro.x, y1), Vector2(xb, y1), Vector2(xb, y2), Vector2(centro.x, y2)]),
			PackedColorArray([EstiloHud.alfa(cian, 0.9 * t), EstiloHud.alfa(cian, 0.0), EstiloHud.alfa(cian, 0.0), EstiloHud.alfa(cian, 0.9 * t)]))
	for lado: float in [-1.0, 1.0]:
		var cx: float = centro.x + lado * (ancho_txt * 0.5 + 16.0 * esc)
		EstiloHud.icono(lienzo, &"nucleo", Vector2(cx, centro.y - 1.0 * esc), 4.0 * esc, EstiloHud.alfa(cian, t), true)
	EstiloHud.texto(lienzo, fuente, texto, Vector2(centro.x, centro.y + float(f_obj) * 0.35), f_obj, EstiloHud.alfa(COLOR_BLANCO, t), 1)


func dibujar_jefe(lienzo: CanvasItem, r: Rect2, mision: Mision, fuente: Font, esc: float, tiempo: float) -> void:
	var j: Jefe = mision.jefe
	if j == null or not is_instance_valid(j) or j.vencido:
		return
	var rojo: Color = Paleta.ROJO_AMENAZA
	var f_jefe: int = maxi(11, roundi(15.0 * esc))
	var fase_texto: String = tr("HUD_JEFE_FASE") % j.fase
	if not j.nombre_fase().is_empty():
		fase_texto += " · " + tr(j.nombre_fase())
	var centro_x: float = r.position.x + r.size.x * 0.5
	# Fase 13: placa oscura con filo rojo detrás de todo el bloque (legible sobre cielos claros) y nombre en la
	# fuente de títulos, claro con contorno.
	var placa: Rect2 = Rect2(r.position - Vector2(14.0, 6.0) * esc, r.size + Vector2(28.0, 12.0) * esc)
	EstiloHud.panel(lienzo, placa, rojo, esc, EstiloHud.SI | EstiloHud.ID, 0.95)
	EstiloHud.abanico(lienzo, EstiloHud.biselado(placa, 14.0 * esc, EstiloHud.SI | EstiloHud.ID), Color(0.05, 0.0, 0.02, 0.35))
	EstiloHud.texto(lienzo, TemaUI.fuente_titulo(), tr(String(j.datos["nombre"])).to_upper(), Vector2(r.position.x + 4.0 * esc, r.position.y + 14.0 * esc),
		f_jefe, Color(1.0, 0.82, 0.82))
	EstiloHud.texto(lienzo, fuente, fase_texto, Vector2(r.end.x - 4.0 * esc, r.position.y + 14.0 * esc), maxi(10, roundi(13.0 * esc)),
		EstiloHud.TEXTO, 2)
	var barra: Rect2 = Rect2(Vector2(r.position.x, r.position.y + 20.0 * esc), Vector2(r.size.x, 12.0 * esc))
	lienzo.draw_rect(Rect2(barra.position - Vector2(4.0, 3.0) * esc, barra.size + Vector2(8.0, 6.0) * esc), Color(0.02, 0.02, 0.04, 0.6))
	jefe.dibujar(lienzo, barra, rojo, esc, 40, tiempo)
	var incl: float = barra.size.y * 0.55
	for umbral: Variant in j.datos.get("fases", []):
		var x_m: float = barra.position.x + (barra.size.x - incl) * float(umbral) + incl * 0.5
		lienzo.draw_line(Vector2(x_m, barra.position.y - 4.0 * esc), Vector2(x_m, barra.end.y + 4.0 * esc), COLOR_BLANCO, maxf(1.5, 2.0 * esc))
	var y_info: float = barra.end.y + 6.0 * esc
	if j.nucleo_expuesto():
		var pulso: float = 0.5 + 0.5 * sin(tiempo * 10.0)
		EstiloHud.texto(lienzo, fuente, tr("HUD_NUCLEO_EXPUESTO"), Vector2(centro_x, y_info + 14.0 * esc), maxi(11, roundi(14.0 * esc)),
			Paleta.AMARILLO_BALIZA.lerp(Color.WHITE, pulso * 0.4), 1)
	elif not j.partes.is_empty():
		var n_partes: int = j.partes.size()
		var hueco: float = 4.0 * esc
		var ancho_p: float = minf(42.0 * esc, (r.size.x - float(n_partes - 1) * hueco) / float(n_partes))
		var px: float = centro_x - (float(n_partes) * ancho_p + float(n_partes - 1) * hueco) * 0.5
		for p: ParteJefe in j.partes:
			var col_p: Color = Color(0.25, 0.28, 0.34, 0.7)
			var fr_p: float = 0.0
			if is_instance_valid(p) and p.vivo():
				fr_p = clampf(p.salud.vida / maxf(p.salud.vida_max, 1.0), 0.0, 1.0)
				if p.es_nucleo:
					col_p = Paleta.AMARILLO_BALIZA if p.atacable() else Color(0.55, 0.6, 0.7, 0.65)
				else:
					col_p = Paleta.NARANJA_AVISO
			EstiloHud.abanico(lienzo, EstiloHud.paralelogramo(px, y_info, ancho_p, 5.0 * esc, 3.0 * esc), Color(0.05, 0.08, 0.14, 0.75))
			if fr_p > 0.0:
				EstiloHud.abanico(lienzo, EstiloHud.paralelogramo(px, y_info, ancho_p * fr_p, 5.0 * esc, 3.0 * esc), col_p)
			px += ancho_p + hueco
