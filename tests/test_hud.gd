extends RefCounted
## Pruebas del HUD animado (fase 4B): crea el HUD sin misión y con misión (jefe + zona abierta),
## le pasa estados extremos (vida_max = 0, escudo_max = 0, combo 0/25/999, puntajes altos, fijaciones, jefe) y no falla.
## Fase 11: prioridad y cola de alertas, barras que reaccionan a Salud.recibir (fantasma, destello, trozo, crítico,
## barrido), contadores de bengalas/misiles y redibujo solo con cambios, ranura opcional 9C, disposición sin solapes en
## 720p/1080p/1440p, escala del panel de radio y expresiones de los retratos.

const Base: GDScript = preload("res://tests/test_enemigos.gd")


func test_hud_sin_mision_y_estados_extremos(arbol: SceneTree) -> String:
	var hud_suelto: Hud = Hud.new()
	arbol.root.add_child(hud_suelto)
	hud_suelto.cartel("PRUEBA SIN MISION")
	hud_suelto._process(0.05)
	await arbol.process_frame
	# Viñeta de daño por shader (radial), debajo del resto del HUD.
	var vineta: VinetaDano = hud_suelto.get_node_or_null(^"VinetaDano") as VinetaDano
	if vineta == null or hud_suelto.get_child(0) != vineta:
		hud_suelto.free()
		return "el HUD no creó la viñeta radial como primer hijo"
	Efectos.vineta_dano = 1.0
	hud_suelto._process(0.05)
	await arbol.process_frame
	Efectos.vineta_dano = 0.0
	arbol.root.remove_child(hud_suelto)
	hud_suelto.free()

	Juego.modo = &"campana"
	Juego.dificultad = &"normal"
	Juego.nave_elegida = &"vector"
	var mision: Mision = Mision.new()
	mision.id_mision = &"jefe_j1"
	mision.control = ControlFuente.new()
	mision.con_hud = true
	mision.vidas = 2
	mision.semilla = 3
	arbol.root.add_child(mision)

	var hud: Hud = mision.hud
	if hud == null:
		Base.cerrar(arbol, mision)
		return "Mision con con_hud=true no creó Hud"

	# Caso 1: valores normales + fijaciones + carteles + flotantes.
	mision.marcador.puntos = 9999999
	mision.marcador.combo = 25
	mision.marcador.ventana = mision.marcador.ventana_base
	mision.nucleos = [1, 2, 3, 4, 5]
	if mision.jefe != null and not mision.jefe.partes.is_empty():
		mision.nave.fijacion.blancos.append(mision.jefe.partes[0])
	Efectos.numero_puntaje(mision.nave.global_position - mision.nave.frente() * 40.0, 1200, 25)
	hud.cartel("NÚCLEO DE DATOS 5/5")
	hud._process(0.05)
	await arbol.process_frame

	# Caso 2: valores extremos / ceros para asegurar que no hay división por cero.
	mision.nave.salud.vida_max = 0.0
	mision.nave.salud.vida = 0.0
	mision.nave.salud.escudo_max = 0.0
	mision.nave.salud.escudo = 0.0
	mision.nave.vuelo.turbo_barra = 0.0
	mision.nave.vuelo.turbo_activo = true
	mision.nave.equipo.poner_laser(2)
	mision.marcador.combo = 999
	mision.marcador.ventana = 0.0
	mision.nave.activa = false
	hud.cartel("SECRETO ENCONTRADO")
	hud._process(0.05)
	await arbol.process_frame

	# Caso 3: jefe en fase 3 y luego vencido.
	if mision.jefe != null:
		mision.jefe._cambiar_fase(3)
		hud._process(0.05)
		await arbol.process_frame
		mision.jefe.vencido = true
		hud._process(0.05)
		await arbol.process_frame

	Base.cerrar(arbol, mision)

	# Caso 4: zona abierta en vuelo libre (radar 2D, recogibles, límites, 720p).
	Juego.modo = &"vuelo_libre"
	var libre: Mision = Mision.new()
	libre.id_mision = &"m1"
	libre.modo_juego = &"vuelo_libre"
	libre.control = ControlFuente.new()
	libre.con_hud = true
	libre.semilla = 1
	arbol.root.add_child(libre)
	if libre.hud != null:
		libre.soltar_recogible(&"emp", libre.nave.global_position + Vector3(20.0, 0.0, -40.0))
		libre.hud._process(0.05)
		await arbol.process_frame
	Base.cerrar(arbol, libre)
	Juego.modo = &"campana"
	return ""


# --- Fase 11: HUD holográfico, alertas con prioridad, barras, escala y retratos ------------------------------------

func test_alertas_prioridad_y_cola(arbol: SceneTree) -> String:
	var a: AlertasHud = AlertasHud.new()
	a.avisar(&"tramo", AlertasHud.PRIO_OTRA, "TRAMO", Color.WHITE, &"", 2.0)
	a.actualizar(0.05)
	if a.activa() != &"tramo":
		return "un aviso suelto debe mostrarse (activa=%s)" % a.activa()
	# Un misil reemplaza al cartel, que vuelve a la cola porque le queda tiempo.
	a.sostener(&"misil", AlertasHud.PRIO_MISIL, "MISIL", Color.RED, &"misil")
	a.actualizar(0.05)
	if a.activa() != &"misil" or a.en_cola() != 1:
		return "el misil debe reemplazar al cartel y dejarlo en cola (activa=%s, cola=%d)" % [a.activa(), a.en_cola()]
	# Fijación y escudo bajo mientras hay misil: esperan, nunca se amontonan en pantalla.
	for i: int in range(5):
		a.sostener(&"misil", AlertasHud.PRIO_MISIL, "MISIL", Color.RED, &"misil")
		a.sostener(&"fijacion", AlertasHud.PRIO_FIJACION, "FIJACION", Color.ORANGE, &"fijacion", &"", 0.5)
		a.avisar(&"escudo_bajo", AlertasHud.PRIO_ESCUDO, "ESCUDO BAJO", Color.ORANGE, &"escudo", 2.0, &"escudo_bajo")
		a.actualizar(0.05)
	if a.activa() != &"misil" or a.en_cola() > AlertasHud.COLA_MAX:
		return "con misil activo solo se ve el misil y la cola no crece (activa=%s, cola=%d)" % [a.activa(), a.en_cola()]
	# Se acaba el misil: duración mínima, salida animada y entra la siguiente por prioridad (fijación).
	var t: float = 0.0
	while a.activa() == &"misil" and t < 3.0:
		a.sostener(&"fijacion", AlertasHud.PRIO_FIJACION, "FIJACION", Color.ORANGE, &"fijacion", &"", 0.6)
		a.actualizar(0.05)
		t += 0.05
	if t < AlertasHud.MINIMO_SOSTENIDA - 0.3:
		return "la alerta de misil debe durar al menos %.1f s (duró %.2f)" % [AlertasHud.MINIMO_SOSTENIDA, t]
	if a.activa() != &"fijacion":
		return "tras el misil debe entrar la fijación (activa=%s)" % a.activa()
	# Sin fijación: entra el escudo bajo (y suena).
	t = 0.0
	while a.activa() != &"escudo_bajo" and t < 3.0:
		a.actualizar(0.05)
		t += 0.05
	if a.activa() != &"escudo_bajo" or a.ultimo_sonido != &"escudo_bajo":
		return "después debe entrar ESCUDO BAJO con su sonido (activa=%s, sonido=%s)" % [a.activa(), a.ultimo_sonido]
	# Los avisos que esperan demasiado caducan: todo acaba vacío.
	for i: int in range(200):
		a.actualizar(0.05)
	if a.activa() != &"" or a.en_cola() != 0:
		return "las alertas viejas deben caducar (activa=%s, cola=%d)" % [a.activa(), a.en_cola()]
	# Repetir el mismo aviso no lo vuelve a hacer entrar (ni sonar).
	a.avisar(&"obj", AlertasHud.PRIO_OBJETIVO, "OBJETIVO", Color.GREEN, &"check", 2.0)
	a.actualizar(0.05)
	var entradas: int = a.entradas
	a.avisar(&"obj", AlertasHud.PRIO_OBJETIVO, "OBJETIVO", Color.GREEN, &"check", 2.0)
	a.actualizar(0.05)
	if a.entradas != entradas:
		return "un aviso repetido no debe volver a entrar"
	# Fase 13: el objetivo cumplido es un cartel cinematográfico (CartelesHud) con su prioridad y su sonido, y no ocupa
	# la franja de alertas.
	var hud: Hud = Hud.new()
	arbol.root.add_child(hud)
	hud.cartel(TranslationServer.translate("HUD_OBJETIVO"))
	var act: Dictionary = hud.carteles().actual
	var prio: int = int(act.get("prioridad", -1))
	var sonido: StringName = hud.carteles().ultimo_sonido
	var en_alertas: StringName = hud.alertas().activa()
	arbol.root.remove_child(hud)
	hud.free()
	if prio != CartelesHud.PRIO_OBJETIVO or sonido != &"hud_objetivo" or not DatosAudio.EFECTOS.has(sonido) or en_alertas != &"":
		return "OBJETIVO CUMPLIDO debe ir a los carteles con prioridad de objetivo y sonido hud_objetivo (prio=%d, sonido=%s, alerta=%s)" % [prio, sonido, en_alertas]
	return ""


# --- Fase 13: carteles, puntaje vivo, flotantes, derribo ---------------------------------------------------------

func test_carteles_cola_con_prioridad(_arbol: SceneTree) -> String:
	var c: CartelesHud = CartelesHud.new()
	c.pedir(&"inicio", "UMBRAL DE CENIZA", "Lanzamiento", "OPERACIÓN M1", Color.CYAN, CartelesHud.PRIO_INICIO, 3.0)
	c.actualizar(0.1)
	if c.activo() != &"inicio" or c.ultimo_sonido != &"ui_cartel":
		return "el inicio debe entrar solo y sonar (activo=%s, sonido=%s)" % [c.activo(), c.ultimo_sonido]
	# El jefe lo reemplaza; el inicio vuelve a la cola porque le queda tiempo.
	c.pedir(&"jefe", "TALADRO-K7", "", "ALERTA", Color.RED, CartelesHud.PRIO_JEFE, 3.0, &"ui_cartel_jefe")
	c.actualizar(0.05)
	if c.activo() != &"jefe" or c.en_cola() != 1 or c.ultimo_sonido != &"ui_cartel_jefe":
		return "el jefe debe reemplazar al inicio y dejarlo en cola (activo=%s, cola=%d)" % [c.activo(), c.en_cola()]
	# Un sector (menor prioridad) espera detrás del inicio.
	c.pedir(&"sector", "SECTOR B", "", "", Color.CYAN, CartelesHud.PRIO_SECTOR, 2.0)
	if c.en_cola() != 2:
		return "el sector debe esperar en cola (cola=%d)" % c.en_cola()
	# Con la carga encima no avanza.
	var edad: float = float(c.actual["edad"])
	c.actualizar(1.0, true)
	if not is_equal_approx(float(c.actual["edad"]), edad):
		return "con la pantalla de carga encima el cartel no debe avanzar"
	# Al terminar el jefe entra el inicio (mayor prioridad que el sector); al final todo acaba vacío o caduca.
	var t: float = 0.0
	while c.activo() == &"jefe" and t < 6.0:
		c.actualizar(0.05)
		t += 0.05
	if c.activo() != &"inicio":
		return "tras el jefe debe volver el inicio (activo=%s)" % c.activo()
	for i: int in range(300):
		c.actualizar(0.05)
	if c.activo() != &"" or c.en_cola() != 0:
		return "los carteles deben terminar o caducar (activo=%s, cola=%d)" % [c.activo(), c.en_cola()]
	# Los objetivos del HUD y el inicio de misión van a los carteles, no a la franja de alertas.
	for i: int in range(COLA_REPETIDOS):
		c.pedir(&"objetivo", "OBJETIVO", "", "", Color.GREEN, CartelesHud.PRIO_OBJETIVO, 2.0)
	c.actualizar(0.05)
	if c.entradas > 5 or c.en_cola() != 0:
		return "pedir el mismo cartel varias veces no debe repetirlo (entradas=%d, cola=%d)" % [c.entradas, c.en_cola()]
	return ""


const COLA_REPETIDOS: int = 4


func test_puntaje_cuenta_y_ganancia(_arbol: SceneTree) -> String:
	var p: PanelesHud = PanelesHud.new()
	p.sumar_puntos(1250)
	if p.ganancia_reciente() != 1250:
		return "la ganancia reciente debe ser 1250 (es %d)" % p.ganancia_reciente()
	p.sumar_puntos(1700)
	if p.ganancia_reciente() != 1700:
		return "las ganancias seguidas se acumulan (es %d)" % p.ganancia_reciente()
	# El conteo visible alcanza el valor final sin pasarse.
	var pasos: int = 0
	while p.puntos_mostrados() != 1700 and pasos < 600:
		p.avanzar_conteo(1.0 / 60.0)
		pasos += 1
		if p.puntos_mostrados() > 1700:
			return "el conteo no debe pasarse del valor final"
	if p.puntos_mostrados() != 1700:
		return "el conteo debe llegar al valor final (%d)" % p.puntos_mostrados()
	# La ganancia caduca tras su tiempo en pantalla y la siguiente empieza de cero.
	p.actualizar(PanelesHud.GANANCIA_VISIBLE + 0.1, null)
	if p.ganancia_reciente() != 0:
		return "la ganancia debe caducar"
	p.sumar_puntos(1800)
	if p.ganancia_reciente() != 100:
		return "tras caducar, la ganancia nueva empieza de cero (es %d)" % p.ganancia_reciente()
	# Escalones del multiplicador con colores distintos.
	var colores: Dictionary = {}
	for m: float in [1.0, 2.0, 3.0, 4.0, 5.0]:
		colores[PanelesHud.color_escalon(m, 5)] = true
	if colores.size() != 5:
		return "cada escalón del multiplicador debe tener su color"
	return ""


func test_barras_reaccionan_a_salud(arbol: SceneTree) -> String:
	Juego.modo = &"campana"
	var mision: Mision = Mision.new()
	mision.id_mision = &"prueba"
	mision.control = ControlFuente.new()
	mision.con_hud = true
	mision.semilla = 2
	arbol.root.add_child(mision)
	var hud: Hud = mision.hud
	if hud == null:
		Base.cerrar(arbol, mision)
		return "sin HUD"
	var salud: Salud = mision.nave.salud
	hud._process(0.016)
	var p: PanelesHud = hud._paneles
	if not is_equal_approx(p.escudo.valor, salud.escudo / salud.escudo_max) or not is_equal_approx(p.casco.valor, 1.0):
		Base.cerrar(arbol, mision)
		return "las barras no arrancan con la salud (escudo %.2f, casco %.2f)" % [p.escudo.valor, p.casco.valor]
	# Daño grande: atraviesa el escudo y llega al casco.
	var golpe: Golpe = Golpe.new(salud.escudo + salud.vida_max * 0.85, Golpe.EXPLOSION, null, mision.nave.global_position)
	golpe.bando = Capas.BANDO_ENEMIGO
	salud.iframes = 0.0
	salud.recibir(golpe)
	hud._process(0.016)
	var fallo: String = ""
	if p.escudo.valor > 0.01 or p.casco.valor > 0.2:
		fallo = "las barras no bajaron con Salud.recibir (escudo %.2f, casco %.2f)" % [p.escudo.valor, p.casco.valor]
	elif p.casco.fantasma <= p.casco.valor + 0.1 or p.casco.destello <= 0.0 or p.casco.trozos_activos() == 0:
		fallo = "al perder casco debe quedar fantasma, destello y trozo que cae"
	elif not p.casco.critica():
		fallo = "con el casco al %.0f %% la barra debe estar en crítico" % (p.casco.valor * 100.0)
	elif hud.alertas().activa() != &"escudo_bajo" and hud.alertas().en_cola() == 0:
		fallo = "sin escudo debe saltar la alerta ESCUDO BAJO"
	if fallo.is_empty():
		# El fantasma espera y luego alcanza al valor.
		for i: int in range(120):
			p.actualizar(0.016, mision)
		if p.casco.fantasma > p.casco.valor + 0.01 or p.casco.trozos_activos() != 0:
			fallo = "el fantasma debe alcanzar al valor tras ~2 s (fantasma %.2f, valor %.2f)" % [p.casco.fantasma, p.casco.valor]
	if fallo.is_empty():
		# Reparación: barrido al recuperar de golpe.
		salud.curar(salud.vida_max * 0.5)
		p.actualizar(0.016, mision)
		if p.casco.barrido <= 0.0 or p.casco.critica():
			fallo = "al curar debe haber barrido y salir de crítico"
	Base.cerrar(arbol, mision)
	return fallo


func test_contadores_y_ranura_9c(arbol: SceneTree) -> String:
	Juego.modo = &"campana"
	var mision: Mision = Mision.new()
	mision.id_mision = &"prueba"
	mision.control = ControlFuente.new()
	mision.con_hud = true
	mision.semilla = 4
	arbol.root.add_child(mision)
	var hud: Hud = mision.hud
	var p: PanelesHud = hud._paneles
	mision.marcador.combo = 0
	hud._process(0.016)
	# Con todo quieto los paneles no piden redibujo; al gastar una bengala o un misil, sí.
	for i: int in range(200):
		p.actualizar(0.016, mision)
	p.necesita_redibujo(mision)
	var quieto: bool = p.necesita_redibujo(mision) == 0
	var estado: Dictionary = mision.nave.estado_equipo()
	mision.nave.equipo.bengalas = maxi(0, int(estado.get("bengalas", 1)) - 1)
	var tras_bengala: bool = p.necesita_redibujo(mision) & PanelesHud.ARMAS != 0
	mision.nave.misiles = maxi(0, int(estado.get("misiles", 1)) - 1)
	var tras_misil: bool = p.necesita_redibujo(mision) & PanelesHud.ARMAS != 0
	await arbol.process_frame
	Base.cerrar(arbol, mision)
	if not quieto:
		return "sin cambios los paneles no deben redibujarse cada frame"
	if not tras_bengala or not tras_misil:
		return "el contador de bengalas/misiles no fuerza el redibujo (bengala=%s, misil=%s)" % [tras_bengala, tras_misil]
	# Ranura 9C: vacía sin datos o con textos sin traducir; con el diccionario documentado, color de rareza y habilidad.
	if not PanelesHud.datos_ranura({}).is_empty():
		return "sin datos de arma/habilidad la ranura no debe mostrarse"
	if not PanelesHud.datos_ranura({"arma": {"nombre": "CLAVE_QUE_NO_EXISTE", "rareza": &"epica"}}).is_empty():
		return "con textos sin traducir la ranura no debe mostrarse"
	var ranura: Dictionary = PanelesHud.datos_ranura({
		"arma": {"nombre": "HUD_LASER_BASE", "rareza": &"epica"},
		"habilidad": {"nombre": "HUD_EMP", "icono": &"sobrecarga", "fraccion": 0.4, "lista": false},
	})
	var arma: Dictionary = ranura.get("arma", {}) as Dictionary
	if arma.is_empty() or (arma.get("color") as Color) != (DatosRareza.RAREZAS[&"epica"]["color"] as Color):
		return "la ranura no tomó el color de la rareza épica"
	if not ranura.has("habilidad"):
		return "la ranura no muestra la habilidad del piloto"
	# Claves planas que expone la 9C en Nave.estado_equipo().
	var plana: Dictionary = PanelesHud.datos_ranura({"arma_primaria_nombre": "HUD_LASER_BASE", "arma_primaria_rareza": &"rara",
		"arma_primaria_color": Color.RED, "piloto": &"clara", "habilidad_nombre": "HUD_EMP", "habilidad_fraccion": 1.0,
		"habilidad_lista": true, "habilidad_activa": false})
	if (plana.get("arma", {}) as Dictionary).get("color") != Color.RED or not bool((plana.get("habilidad", {}) as Dictionary).get("lista", false)):
		return "la ranura no lee las claves planas de la 9C (arma_primaria_*, habilidad_*)"
	return ""


func test_escala_sin_solapes(_arbol: SceneTree) -> String:
	for tam: Vector2 in [Vector2(1280, 720), Vector2(1920, 1080), Vector2(2560, 1440)]:
		for ranura: bool in [false, true]:
			for radar: bool in [false, true]:
				var rects: Dictionary = DisposicionHud.calcular(tam, ranura, radar)
				var fallos: Array[String] = DisposicionHud.solapes(rects, tam)
				if not fallos.is_empty():
					return "%dx%d (ranura=%s, radar=%s): %s" % [tam.x, tam.y, ranura, radar, ", ".join(fallos)]
		var e: float = DisposicionHud.escala(tam)
		# El anillo de chevrones de amenaza pasa por dentro de los paneles: ningún chevrón pisa un bloque.
		var todos: Dictionary = DisposicionHud.calcular(tam, true, true)
		var anillo: Vector2 = MarcadoresHud.anillo_amenazas(tam, e)
		for k: int in range(72):
			var dir: Vector2 = Vector2.from_angle(float(k) * TAU / 72.0)
			var punto: Vector2 = tam * 0.5 + dir / sqrt(pow(dir.x / anillo.x, 2.0) + pow(dir.y / anillo.y, 2.0))
			var caja: Rect2 = Rect2(punto - Vector2(18.0, 18.0) * e, Vector2(36.0, 36.0) * e)
			for clave: Variant in todos:
				if (todos[clave] as Rect2).intersects(caja):
					return "%dx%d: el chevrón de amenaza a %d° pisa %s" % [tam.x, tam.y, k * 5, clave]
		if not is_equal_approx(e, tam.y / 1080.0):
			return "la escala a %dx%d debería ser %.3f (es %.3f)" % [tam.x, tam.y, tam.y / 1080.0, e]
		# Fase 13: el cartel cinematográfico queda bajo la franja de alertas, sobre la retícula y sin pisar paneles.
		var banda: Rect2 = CartelesHud.rect_banda(tam, e)
		if banda.position.y < (todos["alerta"] as Rect2).end.y - 1.0:
			return "%dx%d: el cartel pisa la franja de alertas" % [tam.x, tam.y]
		if banda.end.y > tam.y * 0.5 - 48.0 * e:
			return "%dx%d: el cartel baja hasta la retícula" % [tam.x, tam.y]
		for clave2: String in ["radio", "marcador", "objetivo", "jefe", "vitales", "armas", "radar", "ranura"]:
			if todos.has(clave2) and (todos[clave2] as Rect2).intersects(banda):
				return "%dx%d: el cartel pisa %s" % [tam.x, tam.y, clave2]
	return ""


func test_panel_radio_escala_y_expresiones(arbol: SceneTree) -> String:
	# El panel escala con la altura del viewport donde vive (SubViewport de 1440p).
	var vista: SubViewport = SubViewport.new()
	vista.size = Vector2i(2560, 1440)
	arbol.root.add_child(vista)
	var hud: Hud = Hud.new()
	vista.add_child(hud)
	var panel: RadioPanel = null
	for h: Node in hud.get_children():
		if h is RadioPanel:
			panel = h as RadioPanel
	if panel == null:
		arbol.root.remove_child(vista)
		vista.free()
		return "el HUD no creó el panel de radio"
	panel._al_recibir_linea(&"clara", "RADIO_M1_002", 3.0)
	for i: int in range(20):
		panel._process(0.05)
	var esperado: Vector2 = DisposicionHud.RADIO * (1440.0 / 1080.0)
	var tam_obtenido: Vector2 = panel.size
	var x_obtenida: float = panel.position.x
	var mostrando: bool = panel.mostrando()
	arbol.root.remove_child(vista)
	vista.free()
	if not tam_obtenido.is_equal_approx(esperado) or not mostrando or absf(x_obtenida - DisposicionHud.MARGEN * 1440.0 / 1080.0) > 1.0:
		return "el panel de radio no escala a 1440p (tamaño %s, esperado %s, x %.1f)" % [tam_obtenido, esperado, x_obtenida]
	# Expresiones por evento y por salud del jugador.
	var casos: Array = [
		[&"clara", {}, 1.0, &"normal"],
		[&"clara", {"evento": &"jefe_fase"}, 1.0, &"alerta"],
		[&"mateo", {"evento": &"jugador_golpeado"}, 1.0, &"herido"],
		[&"clara", {"evento": &"jugador_golpeado"}, 1.0, &"alerta"],
		[&"krane", {"evento": &"jefe_derrotado"}, 1.0, &"herido"],
		[&"mateo", {}, 0.2, &"herido"],
		[&"clara", {}, 0.2, &"alerta"],
		[&"abaco", {}, 0.2, &"normal"],
		[&"mendez", {"expresion": &"herido"}, 1.0, &"herido"],
	]
	for caso: Array in casos:
		var obtenida: StringName = RadioPanel.expresion_linea(caso[0], caso[1], caso[2], &"mateo")
		if obtenida != caso[3]:
			return "expresión de %s con %s y vida %.1f: %s (esperada %s)" % [caso[0], caso[1], caso[2], obtenida, caso[3]]
	# Todas las variantes de retrato existen (normal, alerta, herido; reposo y habla).
	for id: StringName in DatosRadioGuion.nombres_personajes():
		var base: String = String(DatosRadioGuion.personaje(id)["retrato"]).get_basename()
		for sufijo: String in ["", "_habla", "_alerta", "_alerta_habla", "_herido", "_herido_habla"]:
			if not ResourceLoader.exists(base + sufijo + ".png"):
				return "falta el retrato %s%s.png" % [base, sufijo]
	return ""


## v1.5 (revisión Codex): el aviso de ataque de un jefe que se queda en la cola detrás de un misil no aparece cuando el
## ataque ya salió; si entra tarde, dura solo lo que le queda de plazo.
func test_aviso_con_plazo_no_llega_tarde(_arbol: SceneTree) -> String:
	var a: AlertasHud = AlertasHud.new()
	a.sostener(&"misil", AlertasHud.PRIO_MISIL, "MISIL", Color.RED)
	a.avisar(&"jefe_ataque", AlertasHud.PRIO_FIJACION + 5, "RAYO", Color.ORANGE, &"aviso", 1.4, &"", 1.0)
	var t: float = 0.0
	while t < 1.5:
		a.sostener(&"misil", AlertasHud.PRIO_MISIL, "MISIL", Color.RED)
		a.actualizar(0.05)
		t += 0.05
	for _i: int in range(40):
		a.actualizar(0.05)
		if not a.actual.is_empty() and a.actual["id"] == &"jefe_ataque":
			return "el aviso del jefe apareció después de su plazo (ataque ya salido)"
	var b: AlertasHud = AlertasHud.new()
	b.sostener(&"misil", AlertasHud.PRIO_MISIL, "MISIL", Color.RED)
	b.avisar(&"jefe_ataque", AlertasHud.PRIO_FIJACION + 5, "RAYO", Color.ORANGE, &"aviso", 2.0, &"", 1.6)
	for _i: int in range(6):
		b.sostener(&"misil", AlertasHud.PRIO_MISIL, "MISIL", Color.RED)
		b.actualizar(0.05)
	var vista: bool = false
	for _i: int in range(60):
		b.actualizar(0.05)
		if not b.actual.is_empty() and b.actual["id"] == &"jefe_ataque":
			vista = true
			if float(b.actual["duracion"]) > 2.0 - 0.25:
				return "el aviso que entra tarde debe durar solo lo que le queda (dura %.2f)" % float(b.actual["duracion"])
			break
	if not vista:
		return "un aviso con plazo todavía vigente debe mostrarse al salir el misil"
	return ""


## v1.5 (revisión Codex): mientras una transición tapa la pantalla, Transicion.bloqueando avisa a lo que lee Input directo
## (saltar una cinemática).
func test_transicion_avisa_que_bloquea(arbol: SceneTree) -> String:
	var tr_nodo: Transicion = Transicion.new()
	arbol.root.add_child(tr_nodo)
	var error: String = ""
	if Transicion.bloqueando:
		error = "recién creada no debe bloquear"
	tr_nodo.estado = Transicion.LIBRE + 1
	if error.is_empty() and not Transicion.bloqueando:
		error = "cerrando debe bloquear"
	tr_nodo.estado = Transicion.LIBRE
	if error.is_empty() and Transicion.bloqueando:
		error = "libre no debe bloquear"
	tr_nodo.estado = Transicion.LIBRE + 1
	arbol.root.remove_child(tr_nodo)
	tr_nodo.free()
	if error.is_empty() and Transicion.bloqueando:
		error = "al salir del árbol no debe quedar bloqueando"
	return error


## v1.5 (revisión Codex, 2.ª): un aviso con plazo que se muestra y otro misil lo desplaza no vuelve después del plazo.
func test_aviso_desplazado_respeta_su_plazo(_arbol: SceneTree) -> String:
	var a: AlertasHud = AlertasHud.new()
	a.avisar(&"jefe_ataque", AlertasHud.PRIO_FIJACION + 5, "EMBESTIDA", Color.ORANGE, &"aviso", 1.5, &"", 1.1)
	a.actualizar(0.3)
	for _i: int in range(12):
		a.sostener(&"misil", AlertasHud.PRIO_MISIL, "MISIL", Color.RED)
		a.actualizar(0.05)
	var t: float = 0.9
	while t < 4.0:
		a.actualizar(0.05)
		t += 0.05
		if t > 1.15 and not a.actual.is_empty() and a.actual["id"] == &"jefe_ataque" and not bool(a.actual["saliendo"]):
			return "el aviso desplazado volvió a los %.2f s, después de su plazo de 1,1 s" % t
	return ""


## v1.5 (revisión Codex, 3.ª): renovar un aviso con plazo (otro ataque mientras se ve el anterior) usa el plazo nuevo.
func test_aviso_renovado_usa_el_plazo_nuevo(_arbol: SceneTree) -> String:
	var a: AlertasHud = AlertasHud.new()
	a.avisar(&"jefe_ataque", AlertasHud.PRIO_FIJACION + 5, "RAYO", Color.ORANGE, &"aviso", 3.0, &"", 2.6)
	a.actualizar(0.5)
	a.avisar(&"jefe_ataque", AlertasHud.PRIO_FIJACION + 5, "DRONES", Color.ORANGE, &"aviso", 1.2, &"", 0.8)
	var t: float = 0.5
	while t < 3.0:
		a.actualizar(0.05)
		t += 0.05
		if t > 1.35 and not a.actual.is_empty() and a.actual["id"] == &"jefe_ataque" and not bool(a.actual["saliendo"]):
			return "el aviso renovado sigue a los %.2f s; su plazo nuevo vencía a 1,3 s" % t
	return ""


## v1.5 (revisión Codex, 4.ª): el aviso renovado toma el color del ataque nuevo.
func test_aviso_renovado_cambia_de_color(_arbol: SceneTree) -> String:
	var a: AlertasHud = AlertasHud.new()
	a.avisar(&"jefe_ataque", 45, "RAYO", Color.RED, &"aviso", 2.0, &"", 1.6)
	a.actualizar(0.2)
	a.avisar(&"jefe_ataque", 45, "DRONES", Color.ORANGE, &"aviso", 2.0, &"", 1.6)
	if a.actual.is_empty() or a.actual["color"] != Color.ORANGE or a.actual["texto"] != "DRONES":
		return "el aviso renovado conserva el color o el texto del anterior"
	return ""


## v1.5 (revisión Codex, 5.ª): un aviso al que le quedan milisegundos de plazo no entra (se vería cuando ya pasó).
func test_aviso_casi_vencido_no_entra(_arbol: SceneTree) -> String:
	var a: AlertasHud = AlertasHud.new()
	a.sostener(&"misil", AlertasHud.PRIO_MISIL, "MISIL", Color.RED)
	a.avisar(&"jefe_ataque", 45, "RAYO", Color.RED, &"aviso", 1.2, &"", 1.1)
	var t: float = 0.0
	while t < 0.8:
		a.sostener(&"misil", AlertasHud.PRIO_MISIL, "MISIL", Color.RED)
		a.actualizar(0.05)
		t += 0.05
	for _i: int in range(40):
		a.actualizar(0.05)
		if not a.actual.is_empty() and a.actual["id"] == &"jefe_ataque":
			return "entró un aviso al que le quedaban %.2f s de plazo" % (1.1 - t)
	return ""
