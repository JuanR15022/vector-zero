class_name Hud
extends CanvasLayer
## HUD holográfico de caza (GDD §13.4, fase 11): viñeta roja de daño (shader), retícula doble animada, fijaciones que
## se cierran girando, chevrones de amenaza en el borde, barras segmentadas de escudo/casco/turbo con fantasma,
## destello, barrido y crítico, misiles y bengalas con íconos, marcador con anillo de combo, objetivo, barra de jefe,
## ranura opcional de arma/habilidad (fase 9C), radar 2D en zonas abiertas, números flotantes, panel de radio y una
## sola alerta a la vez con prioridad (AlertasHud). Escala por altura (720p-1440p) con DisposicionHud.
## Rendimiento: el lienzo de paneles solo se redibuja si cambia algo o una barra anima; el dinámico (retícula,
## marcadores, alertas) sí cada frame. No se crean nodos por frame.

const CIAN: Color = Paleta.CIAN_PULSO
const ROJO: Color = Paleta.ROJO_AMENAZA
const AMARILLO: Color = Paleta.AMARILLO_BALIZA
## El aviso "escudo bajo" salta al cruzar este umbral hacia abajo y se rearma al pasar REARME_ESCUDO.
const UMBRAL_ESCUDO_BAJO: float = 0.25
const REARME_ESCUDO: float = 0.5

var mision: Mision = null
## Veces que se redibujaron los paneles (las pruebas comprueban que no es cada frame).
var redibujos_paneles: int = 0
var _lienzo: Control = null
## Un lienzo por bloque de paneles (vitales, armas + ranura, marcador, centro): cada uno se redibuja por separado.
var _lienzos_paneles: Array[Control] = []
var _rects: Dictionary = {}
var _con_ranura: bool = false
var _con_radar: bool = false
var _tiempo: float = 0.0
var _marcadores: MarcadoresHud = MarcadoresHud.new()
var _paneles: PanelesHud = PanelesHud.new()
var _radar: RadarHud = RadarHud.new()
var _alertas: AlertasHud = AlertasHud.new()
## v1.2: aerofrenos y ventana de overshoot bajo la retícula (src/ui/hud/indicador_freno.gd).
var indicador_freno: IndicadorFreno = null
var indicador_sigilo: IndicadorSigilo = null
var estatica: EstaticaHud = null
var _carteles: CartelesHud = CartelesHud.new()
var _inicio_anunciado: bool = false
var _jefe_anunciado: Jefe = null
var _jefe_neutralizado: bool = false
## Segundos desde que derribaron la nave (-1 = viva): animación del aviso de derribo.
var _derribo_t: float = -1.0
var _vineta: VinetaDano = null
var _silueta: SiluetaDano = null
var _ayudas: HBoxContainer = null
var _tam_previo: Vector2 = Vector2.ZERO
var _escudo_armado: bool = true
## Armas halladas ya anunciadas con su tarjeta (Mision.armas_halladas crece de una en una).
var _armas_anunciadas: int = 0


func _ready() -> void:
	layer = 2
	Eventos.jefe_ataque.connect(ataque_jefe)
	# Viñeta de daño y destellos por shader, debajo de todo lo demás del HUD.
	_vineta = VinetaDano.new()
	_vineta.name = "VinetaDano"
	add_child(_vineta)
	_silueta = SiluetaDano.new()
	_silueta.name = "SiluetaDano"
	add_child(_silueta)
	for i: int in range(4):
		var lienzo_p: Control = Control.new()
		lienzo_p.name = "Paneles%d" % i
		lienzo_p.set_anchors_preset(Control.PRESET_FULL_RECT)
		lienzo_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lienzo_p.draw.connect(_dibujar_bloque.bind(i))
		add_child(lienzo_p)
		_lienzos_paneles.append(lienzo_p)
	_lienzo = Control.new()
	_lienzo.name = "Lienzo"
	_lienzo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.draw.connect(_dibujar)
	add_child(_lienzo)
	add_child(RadioPanel.new())
	add_child(Subtitulos.new())
	if mision != null and mision.nave != null and mision.nave.foco != null:
		add_child(MedidorFoco.crear(mision.nave))
	if mision != null:
		indicador_freno = IndicadorFreno.crear(mision)
		add_child(indicador_freno)
		# v1.4 · MANEJO: sobrevuelo y sigilo (bajo la retícula, a la izquierda) y estática del HUD con la cabina dañada.
		indicador_sigilo = IndicadorSigilo.crear(mision)
		add_child(indicador_sigilo)
		estatica = EstaticaHud.new()
		estatica.name = "EstaticaHud"
		add_child(estatica)
	if mision != null and mision.control is ControlJugador:
		_ayudas = HBoxContainer.new()
		_ayudas.name = "Ayudas"
		_ayudas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ayudas.add_theme_constant_override("separation", 20)
		_lienzo.add_child(_ayudas)
		_ayudas.add_child(IconosEntrada.aviso(&"especial", "HUD_EMP"))
		_ayudas.add_child(IconosEntrada.aviso(&"bengalas", "HUD_BENGALAS"))
		_ayudas.add_child(IconosEntrada.aviso(&"vista_trasera", "HUD_VISTA_TRASERA"))
		_ayudas.add_child(IconosEntrada.aviso(&"pausa", "PAUSA_ACCION"))


## Aviso centrado animado. Inicio de misión, sector nuevo, objetivo cumplido y fase del jefe van a los carteles
## cinematográficos (CartelesHud, con su cola con prioridad); el resto (secreto, núcleo, rescate...) a la cola de alertas.
func cartel(texto: String, col: Color = CIAN) -> void:
	if texto.is_empty():
		return
	if _cartel_cinematografico(texto):
		return
	var color_elegido: Color = col
	var prioridad: int = AlertasHud.PRIO_OTRA
	var icono: StringName = &""
	var sonido: StringName = &""
	if col == CIAN:
		if texto.contains("SECRETO") or texto.contains("SECRET") or texto.contains("NÚCLEO") or texto.contains("CORE"):
			color_elegido = AMARILLO
			icono = &"nucleo"
		elif texto.contains("RESCATE") or texto.contains("RESCUED") or texto.contains("DESAFÍO") or texto.contains("CHALLENGE"):
			color_elegido = Paleta.VERDE_VITAL
	_alertas.avisar(StringName(texto), prioridad, texto, color_elegido, icono, 2.6, sonido)


## v1.5 · Un jefe avisa un ataque: alerta con el nombre del ataque mientras dura el aviso (rojo si hay que apartarse ya,
## amarillo cuando lo que se abre es el núcleo). Va por encima de la fijación enemiga y por debajo del misil entrante.
func ataque_jefe(tipo: StringName, aviso: float) -> void:
	var clave: String = String(DatosJefes.TEXTO_AVISO.get(tipo, ""))
	if clave.is_empty():
		return
	var color_aviso: Color = Paleta.NARANJA_AVISO
	if tipo == &"nucleo":
		color_aviso = AMARILLO
	elif tipo in DatosJefes.AVISO_GRAVE:
		color_aviso = ROJO
	_alertas.avisar(&"jefe_ataque", AlertasHud.PRIO_FIJACION + 5, tr(clave), color_aviso, &"aviso", maxf(aviso + 0.4, 1.2), &"", aviso)


## Aviso breve al esquivar un misil (por encima de los carteles, por debajo de objetivo/escudo/fijación/misil).
func mostrar_esquivado() -> void:
	_alertas.avisar(&"esquivado", AlertasHud.PRIO_OTRA + 5, tr("HUD_ESQUIVADO"), CIAN, &"check", 1.1)


## v1.1: un perseguidor se estrelló contra el terreno por la maniobra del jugador (aviso animado con el bono).
func maniobra(puntos: int) -> void:
	_alertas.avisar(&"maniobra", AlertasHud.PRIO_OTRA + 8, tr("HUD_MANIOBRA") % puntos, Paleta.VERDE_VITAL, &"check", 2.0, &"hud_maniobra")


## v1.2: un perseguidor se pasó por delante al frenar (OVERSHOOT): aviso animado con el bono (más vistoso si fue perfecto).
func overshoot(puntos: int, perfecto: bool) -> void:
	var texto: String = (tr("HUD_OVERSHOOT_PERFECTO") if perfecto else tr("HUD_OVERSHOOT")) % puntos
	_alertas.avisar(&"overshoot", AlertasHud.PRIO_OTRA + 9, texto, Paleta.CIAN_PULSO, &"check", 2.0, &"hud_overshoot")


## v1.2: tutorial de la primera ventana de overshoot ("¡FRENA!" bajo la retícula, sutil).
func aviso_frena() -> void:
	if indicador_freno != null:
		indicador_freno.mostrar_tutorial()


func alertas() -> AlertasHud:
	return _alertas


func carteles() -> CartelesHud:
	return _carteles


## Decide si el texto es un cartel de misión y lo pide con su estilo. Devuelve false si no lo es.
func _cartel_cinematografico(texto: String) -> bool:
	if texto == tr("HUD_OBJETIVO") or texto == tr("HUD_OPCIONAL") or texto.begins_with(tr("HUD_OBJETIVO")) or texto == tr("HUD_DESAFIO_OK"):
		_carteles.pedir(&"objetivo", texto, "", tr("CARTEL_OBJETIVO_ANTE"), Paleta.VERDE_VITAL, CartelesHud.PRIO_OBJETIVO, 2.6, &"hud_objetivo")
		return true
	if mision == null:
		return false
	var j: Jefe = mision.jefe
	if j != null and is_instance_valid(j) and not j.vencido and not j.nombre_fase().is_empty() and texto == tr(j.nombre_fase()):
		_carteles.pedir(&"fase", texto, "", tr("CARTEL_FASE_ANTE") % j.fase, Paleta.NARANJA_AVISO, CartelesHud.PRIO_FASE, 2.4, &"ui_cartel")
		return true
	if mision.tramo_actual != null and texto == mision.tramo_actual.nombre_hud():
		if not _inicio_anunciado:
			_inicio_anunciado = true
			_anunciar_inicio(texto)
		else:
			_carteles.pedir(&"sector", texto, "", tr("CARTEL_SECTOR") % [mision.tramo + 1, mision.tramos.size()], CIAN,
				CartelesHud.PRIO_SECTOR, 2.4, &"ui_cartel")
		return true
	return false


## Cartel de inicio: nombre de la misión grande, operación o modo arriba y el primer sector abajo.
func _anunciar_inicio(tramo_nombre: String) -> void:
	var nombre: String = tr(String(DatosCampana.ficha(mision.id_mision)["nombre"]))
	var partes: PackedStringArray = nombre.split(" · ")
	var titulo: String = tramo_nombre
	var sub: String = ""
	var ante: String = ""
	if mision.id_mision in DatosCampana.ORDEN and partes.size() >= 2:
		titulo = partes[partes.size() - 1]
		sub = tramo_nombre
		ante = tr("CARTEL_OPERACION") % partes[0]
	match mision.modo_juego:
		&"vuelo_libre":
			ante = tr("MENU_VUELO_LIBRE")
		&"arcade":
			ante = tr("MENU_ARCADE")
		&"infinito", &"asalto":
			ante = tr("MENU_MODO_EXTRA")
		&"relevo":
			ante = tr("MENU_RELEVO")
	_carteles.pedir(&"inicio", titulo, sub, ante, CIAN, CartelesHud.PRIO_INICIO, 3.6, &"ui_cartel_mision")


## Jefe a la vista / derrotado: carteles propios (sin tocar el jefe).
func _vigilar_jefe() -> void:
	var j: Jefe = mision.jefe if mision != null else null
	if j == null or not is_instance_valid(j):
		return
	if j != _jefe_anunciado and not j.vencido:
		_jefe_anunciado = j
		_jefe_neutralizado = false
		_carteles.pedir(&"jefe", tr(String(j.datos["nombre"])), tr("CARTEL_JEFE_SUB"), tr("CARTEL_JEFE_ANTE"), ROJO,
			CartelesHud.PRIO_JEFE, 3.4, &"ui_cartel_jefe")
	elif j == _jefe_anunciado and j.vencido and not _jefe_neutralizado:
		_jefe_neutralizado = true
		_carteles.pedir(&"neutralizado", tr("CARTEL_NEUTRALIZADO"), tr(String(j.datos["nombre"])), "", AMARILLO,
			CartelesHud.PRIO_NEUTRALIZADO, 3.0, &"ui_cartel_mision")


## v1.2 · Arma nueva hallada en la misión: tarjeta con su nombre, rareza (con su color), 2-3 estadísticas y "Equípala en el
## hangar". Se crea una sola vez por arma (no hay nodos por frame) y se desvanece sola.
func _vigilar_armas() -> void:
	if mision == null or mision.nave == null:
		return
	while _armas_anunciadas < mision.armas_halladas.size():
		var id: StringName = StringName(mision.armas_halladas[_armas_anunciadas])
		_armas_anunciadas += 1
		mostrar_tarjeta_arma(id)


func mostrar_tarjeta_arma(id: StringName) -> Control:
	if not DatosRareza.existe(id) or mision == null or mision.nave == null:
		return null
	var fila: HBoxContainer = HBoxContainer.new()
	fila.name = "TarjetaArmaHallada"
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.set_anchors_preset(Control.PRESET_TOP_WIDE)
	var alto_pant: float = maxf(_lienzo.size.y if _lienzo != null else 720.0, 480.0)
	fila.offset_top = alto_pant * 0.30
	fila.offset_bottom = fila.offset_top + 150.0
	fila.add_child(FichaEquipo.tarjeta_arma(id, mision.nave.datos))
	add_child(fila)
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		fila.modulate.a = 0.0
		var tw: Tween = fila.create_tween()
		tw.tween_property(fila, "modulate:a", 1.0, 0.25)
		tw.tween_interval(5.0)
		tw.tween_property(fila, "modulate:a", 0.0, 0.6)
		tw.tween_callback(fila.queue_free)
	return fila


func _process(delta: float) -> void:
	_tiempo += delta
	_vigilar_alertas()
	_vigilar_jefe()
	_vigilar_armas()
	_alertas.actualizar(delta)
	_carteles.actualizar(delta, Precalentado.ocupado())
	if mision != null and mision.nave != null and not mision.nave.activa and not mision.finalizada:
		if _derribo_t < 0.0:
			_derribo_t = 0.0
			Sonido.efecto(&"ui_derribado")
		else:
			_derribo_t += delta
	else:
		_derribo_t = -1.0
	_paneles.actualizar(delta, mision)
	_marcadores.actualizar(delta, mision.nave if mision != null else null)
	if _vineta != null:
		_vineta.nave = mision.nave if mision != null else null
	if _silueta != null:
		_silueta.nave = mision.nave if mision != null else null
	if estatica != null:
		# v1.4: con la cabina dañada los paneles del HUD parpadean a ráfagas (la silueta de daño no: es la que lo explica).
		estatica.nave = mision.nave if mision != null else null
		if _lienzo != null and not is_equal_approx(_lienzo.modulate.a, estatica.alfa_hud):
			_lienzo.modulate.a = estatica.alfa_hud
			for lienzo_p: Control in _lienzos_paneles:
				lienzo_p.modulate.a = estatica.alfa_hud
	if _lienzo == null:
		return
	var tam: Vector2 = _lienzo.size
	var cambio_tam: bool = tam != _tam_previo
	_tam_previo = tam
	if _ayudas != null:
		_colocar_ayudas(tam)
	_lienzo.queue_redraw()
	var mascara: int = _paneles.necesita_redibujo(mision)
	var con_ranura: bool = not _paneles.ranura_actual.is_empty()
	var con_radar: bool = mision != null and mision.en_libre()
	if cambio_tam or con_ranura != _con_ranura or con_radar != _con_radar or _rects.is_empty():
		_con_ranura = con_ranura
		_con_radar = con_radar
		_rects = DisposicionHud.calcular(tam, con_ranura, con_radar)
		mascara = PanelesHud.TODOS
	for i: int in range(_lienzos_paneles.size()):
		if mascara & (1 << i):
			_lienzos_paneles[i].queue_redraw()


## Condiciones continuas → alertas sostenidas (misil, fijación, límite) y aviso puntual de escudo bajo.
func _vigilar_alertas() -> void:
	if mision == null or mision.nave == null or mision.finalizada:
		return
	var nave: Nave = mision.nave
	if not nave.activa:
		return
	if mision.misiles_enemigos != null and mision.amenaza_misil() < DatosAudio.ALERTA_MISIL_DISTANCIA:
		_alertas.sostener(&"misil", AlertasHud.PRIO_MISIL, tr("HUD_MISIL_ALERTA"), ROJO, &"misil")
	var fij: Dictionary = mision.estado_fijacion_enemiga()
	if bool(fij.get("activo", false)):
		var prog: float = clampf(float(fij.get("progreso", 0.0)), 0.0, 1.0)
		_alertas.sostener(&"fijacion", AlertasHud.PRIO_FIJACION, tr("HUD_FIJACION"), Paleta.NARANJA_AVISO.lerp(ROJO, prog), &"fijacion", &"", prog)
	if mision.en_libre() and mision.limites != null and mision.limites.en_aviso(nave.global_position):
		var rotulo: String = tr("HUD_LIMITE_CORREDOR") if mision.limites.curva != null else tr("HUD_LIMITE")
		_alertas.sostener(&"limite", AlertasHud.PRIO_LIMITE, rotulo, AMARILLO, &"aviso")
	# v1.4 · CORREDOR: fuera del radio útil la tormenta del borde mete estática en el HUD (además del aviso y el empuje).
	if estatica != null:
		var borde: float = 0.0
		if mision.en_libre() and mision.limites != null and mision.limites.curva != null:
			var f: float = mision.limites.fraccion(nave.global_position)
			if f > 1.0:
				borde = lerpf(DatosCorredor.ESTATICA_MIN, DatosCorredor.ESTATICA_MAX,
					clampf((f - 1.0) / (DatosCorredor.FRACCION_DURA - 1.0), 0.0, 1.0))
		estatica.extra = borde
	if nave.salud != null and nave.salud.escudo_max > 0.0 and nave.salud.viva():
		var fr: float = nave.salud.escudo / nave.salud.escudo_max
		if _escudo_armado and fr < UMBRAL_ESCUDO_BAJO:
			_escudo_armado = false
			_alertas.avisar(&"escudo_bajo", AlertasHud.PRIO_ESCUDO, tr("HUD_ESCUDO_BAJO"), Paleta.NARANJA_AVISO, &"escudo", 2.0, &"escudo_bajo")
		elif fr > REARME_ESCUDO:
			_escudo_armado = true


func _colocar_ayudas(tam: Vector2) -> void:
	var e: float = DisposicionHud.escala(tam)
	var r: Rect2 = DisposicionHud.calcular(tam)["ayudas"] as Rect2
	var esc_ayudas: float = minf(maxf(e, 0.9), r.size.x / maxf(_ayudas.size.x, 1.0))
	_ayudas.scale = Vector2(esc_ayudas, esc_ayudas)
	_ayudas.position = Vector2(tam.x * 0.5 - _ayudas.size.x * esc_ayudas * 0.5, r.end.y - _ayudas.size.y * esc_ayudas)


## Dibuja un bloque de paneles (0 vitales, 1 armas + ranura, 2 marcador, 3 objetivo + jefe).
func _dibujar_bloque(bloque: int) -> void:
	redibujos_paneles += 1
	if mision == null or mision.nave == null or _rects.is_empty():
		return
	var lienzo_p: Control = _lienzos_paneles[bloque]
	var esc: float = DisposicionHud.escala(lienzo_p.size)
	var fuente: Font = ThemeDB.fallback_font
	var nave: Nave = mision.nave
	match bloque:
		0:
			_paneles.dibujar_vitales(lienzo_p, _rects["vitales"] as Rect2, nave, fuente, esc, _tiempo)
		1:
			_paneles.dibujar_armas(lienzo_p, _rects["armas"] as Rect2, mision, nave, fuente, esc, _tiempo)
			if _rects.has("ranura") and not _paneles.ranura_actual.is_empty():
				_paneles.dibujar_ranura(lienzo_p, _rects["ranura"] as Rect2, _paneles.ranura_actual, fuente, esc)
		2:
			_paneles.dibujar_marcador(lienzo_p, _rects["marcador"] as Rect2, mision, fuente, esc, _tiempo)
		3:
			_paneles.dibujar_objetivo(lienzo_p, _rects["objetivo"] as Rect2, fuente, esc)
			_paneles.dibujar_jefe(lienzo_p, _rects["jefe"] as Rect2, mision, fuente, esc, _tiempo)


func _dibujar() -> void:
	var tam: Vector2 = _lienzo.size
	if tam.x <= 1.0 or tam.y <= 1.0:
		return
	var fuente: Font = ThemeDB.fallback_font
	var esc: float = DisposicionHud.escala(tam)
	var rects: Dictionary = _rects if not _rects.is_empty() else DisposicionHud.calcular(tam)
	if mision != null and mision.nave != null and mision.camara != null:
		var camara: Camera3D = mision.camara
		var nave: Nave = mision.nave
		if nave.activa:
			_marcadores.dibujar_reticula(_lienzo, camara, nave, esc, _tiempo)
		_marcadores.dibujar_enemigos_y_amenazas(_lienzo, camara, mision, fuente, tam, esc, _tiempo)
		_marcadores.dibujar_flotantes(_lienzo, camara, fuente, esc)
		if rects.has("radar"):
			_radar.dibujar(_lienzo, mision, esc, _tiempo, rects["radar"] as Rect2)
		if nave.control != null and nave.control.vista_trasera:
			_etiqueta_modo(fuente, tr("HUD_VISTA_TRASERA"), Vector2(tam.x * 0.5, (rects["alerta"] as Rect2).position.y - 14.0 * esc), esc)
		if not nave.activa and not mision.finalizada:
			_dibujar_derribo(tam, esc)
	var urgente: float = 1.0 if _alertas.activa() in [&"misil", &"fijacion"] else 0.0
	_carteles.dibujar(_lienzo, tam, esc, _tiempo, urgente)
	_alertas.dibujar(_lienzo, fuente, (rects["alerta"] as Rect2).get_center(), esc, _tiempo)


## Derribo: velo rojo en los bordes, banda con "DERRIBADO" grande que entra con golpe y parpadeo, cómo sigue la
## partida (vidas o punto de control) y una barra que se llena hasta la reaparición.
func _dibujar_derribo(tam: Vector2, esc: float) -> void:
	var t: float = maxf(_derribo_t, 0.0)
	var entra: float = 1.0 - pow(1.0 - clampf(t / 0.35, 0.0, 1.0), 3.0)
	var rojo_v: Color = Color(0.35, 0.0, 0.03, 0.42 * entra)
	var nada: Color = Color(rojo_v.r, rojo_v.g, rojo_v.b, 0.0)
	var alto_v: float = tam.y * 0.32
	EstiloHud.degradado(_lienzo, PackedVector2Array([Vector2(0.0, 0.0), Vector2(tam.x, 0.0), Vector2(tam.x, alto_v), Vector2(0.0, alto_v)]),
		PackedColorArray([rojo_v, rojo_v, nada, nada]))
	EstiloHud.degradado(_lienzo, PackedVector2Array([Vector2(0.0, tam.y - alto_v), Vector2(tam.x, tam.y - alto_v), Vector2(tam.x, tam.y), Vector2(0.0, tam.y)]),
		PackedColorArray([nada, nada, rojo_v, rojo_v]))
	var centro: Vector2 = Vector2(tam.x * 0.5, tam.y * 0.42)
	var semi: float = tam.x * 0.36 * entra
	var alto: float = 116.0 * esc
	var fondo: Color = Color(0.08, 0.0, 0.02, 0.7 * entra)
	var nada2: Color = Color(fondo.r, fondo.g, fondo.b, 0.0)
	for lado: float in [-1.0, 1.0]:
		var xb: float = centro.x + lado * semi
		EstiloHud.degradado(_lienzo, PackedVector2Array([Vector2(centro.x, centro.y - alto * 0.5), Vector2(xb, centro.y - alto * 0.5),
			Vector2(xb, centro.y + alto * 0.5), Vector2(centro.x, centro.y + alto * 0.5)]), PackedColorArray([fondo, nada2, nada2, fondo]))
		for y_f: float in [centro.y - alto * 0.5, centro.y + alto * 0.5]:
			EstiloHud.degradado(_lienzo, PackedVector2Array([Vector2(centro.x, y_f - 1.0 * esc), Vector2(xb, y_f - 1.0 * esc), Vector2(xb, y_f + 1.0 * esc),
				Vector2(centro.x, y_f + 1.0 * esc)]), PackedColorArray([EstiloHud.alfa(ROJO, entra), EstiloHud.alfa(ROJO, 0.0), EstiloHud.alfa(ROJO, 0.0), EstiloHud.alfa(ROJO, entra)]))
	var f_tit: int = maxi(26, roundi(58.0 * esc))
	var fuente_t: Font = TemaUI.fuente_titulo()
	var titulo: String = tr("HUD_DERRIBADO")
	# Golpe de escala al entrar y parpadeo breve (fallo de señal) en los primeros frames.
	var golpe: float = 1.0 + 0.35 * (1.0 - entra)
	var parpadeo: float = 0.35 if t < 0.3 and fposmod(t, 0.08) < 0.03 else 1.0
	_lienzo.draw_set_transform(centro, 0.0, Vector2(golpe, golpe))
	var ancho_t: float = fuente_t.get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, f_tit).x
	_lienzo.draw_string_outline(fuente_t, Vector2(-ancho_t * 0.5, float(f_tit) * 0.2), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, f_tit,
		maxi(8, roundi(16.0 * esc)), EstiloHud.alfa(ROJO, 0.22 * entra * parpadeo))
	EstiloHud.texto(_lienzo, fuente_t, titulo, Vector2(0.0, float(f_tit) * 0.2), f_tit, EstiloHud.alfa(Color(1.0, 0.36, 0.4), entra * parpadeo), 1)
	_lienzo.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var sub: String = tr("HUD_REAPARICION")
	if mision.vidas == 0:
		sub = tr("HUD_SIN_VIDAS")
	elif mision.vidas > 0:
		sub = tr("HUD_VIDAS_RESTANTES") % mision.vidas
	var f_sub: int = maxi(12, roundi(19.0 * esc))
	EstiloHud.texto(_lienzo, TemaUI.fuente_cuerpo(), sub, Vector2(centro.x, centro.y + alto * 0.36), f_sub, EstiloHud.alfa(EstiloHud.TEXTO, entra), 1)
	var prog: float = clampf(t / Mision.ESPERA_REVIVIR, 0.0, 1.0)
	var w_b: float = 220.0 * esc
	var r_b: Rect2 = Rect2(Vector2(centro.x - w_b * 0.5, centro.y + alto * 0.5 + 12.0 * esc), Vector2(w_b, 4.0 * esc))
	_lienzo.draw_rect(r_b, Color(0.0, 0.0, 0.0, 0.5 * entra))
	_lienzo.draw_rect(Rect2(r_b.position, Vector2(w_b * prog, r_b.size.y)), EstiloHud.alfa(ROJO.lightened(0.2), entra))


## Rótulo de modo (vista trasera): píldora ámbar con el texto, sin competir con las alertas.
func _etiqueta_modo(fuente: Font, texto: String, centro: Vector2, esc: float) -> void:
	var f_tam: int = maxi(11, roundi(14.0 * esc))
	var ancho: float = fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, f_tam).x + 28.0 * esc
	var r: Rect2 = Rect2(centro - Vector2(ancho * 0.5, 11.0 * esc), Vector2(ancho, 22.0 * esc))
	var pts: PackedVector2Array = EstiloHud.biselado(r, 8.0 * esc, EstiloHud.SI | EstiloHud.SD | EstiloHud.ID | EstiloHud.II)
	EstiloHud.abanico(_lienzo, pts, Color(0.08, 0.06, 0.0, 0.7))
	pts.append(pts[0])
	_lienzo.draw_polyline(pts, AMARILLO, maxf(1.0, 1.5 * esc))
	EstiloHud.texto(_lienzo, fuente, texto, centro + Vector2(0.0, float(f_tam) * 0.36), f_tam, AMARILLO, 1)
