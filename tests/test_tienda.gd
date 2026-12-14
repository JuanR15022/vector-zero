extends RefCounted
## Pruebas de la tienda del comerciante (fase 9C): ofertas rotatorias sembradas por Juego.rng, compras con créditos del
## juego (armas que se equipan, suministros que se aplican, pinturas), el comerciante en la misión (abrir, comprar,
## cerrar), su sitio en las Zonas Abiertas de m1-m6 (libre de rocas y piezas), la interfaz que pausa y se usa con
## acciones de mando, y lo que elige comprar el bot.

const Base: GDScript = preload("res://tests/test_enemigos.gd")


func test_ofertas_sembradas(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	var a: RandomNumberGenerator = RandomNumberGenerator.new()
	var b: RandomNumberGenerator = RandomNumberGenerator.new()
	a.seed = 7
	b.seed = 7
	var oa: Array[Dictionary] = DatosTienda.generar_ofertas(a, p, 1)
	var ob: Array[Dictionary] = DatosTienda.generar_ofertas(b, p, 1)
	if oa.size() != 5:
		return "no hay 5 ofertas: %d" % oa.size()
	for i: int in range(oa.size()):
		if oa[i]["id"] != ob[i]["id"]:
			return "la misma semilla da otra oferta"
	var tipos: Dictionary = {}
	for o: Dictionary in oa:
		tipos[o["tipo"]] = int(tipos.get(o["tipo"], 0)) + 1
		if int(o["precio"]) <= 0:
			return "oferta sin precio: %s" % o["id"]
		if String(o["id"]) in (p["armas"] as Array):
			return "ofrece un arma que ya se tiene"
	if int(tipos.get(&"arma", 0)) != 2 or int(tipos.get(&"suministro", 0)) != 2 or int(tipos.get(&"pintura", 0)) != 1:
		return "reparto de ofertas raro: %s" % str(tipos)
	for o: Dictionary in DatosTienda.generar_ofertas(a, p, 5, false):
		if o["tipo"] == &"pintura":
			return "ofrece pinturas en el modo extra"
		if o["tipo"] == &"arma" and DatosRareza.orden_rareza(StringName(o["id"])) < 1:
			return "en la ronda 5 ofrece armas comunes"
	return ""


func test_comprar_ofertas(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var p: Dictionary = Progreso.nuevo()
	var error: String = ""
	var arma: Dictionary = {"tipo": &"arma", "id": &"canon_nova", "precio": 2850, "comprada": false}
	if bool(DatosTienda.comprar_oferta(p, arma, nave)["ok"]):
		error = "compra sin créditos"
	p["creditos"] = 4000
	if error.is_empty() and not bool(DatosTienda.comprar_oferta(p, arma, nave)["ok"]):
		error = "no compra el arma"
	if error.is_empty() and (nave.armas.arma_id != &"canon_nova" or int(p["creditos"]) != 1150):
		error = "el arma comprada no se equipa o no se cobra"
	if error.is_empty() and StringName(DatosTienda.comprar_oferta(p, arma, nave)["motivo"]) != &"ya_comprada":
		error = "deja comprar dos veces la misma oferta"
	nave.salud.vida = 20.0
	var casco: Dictionary = {"tipo": &"suministro", "id": &"recarga_casco", "precio": 160, "comprada": false}
	DatosTienda.comprar_oferta(p, casco, nave)
	if error.is_empty() and nave.salud.vida <= 20.0:
		error = "la reparación no cura el casco"
	var dano: Dictionary = {"tipo": &"suministro", "id": &"mejora_dano_temp", "precio": 260, "comprada": false}
	DatosTienda.comprar_oferta(p, dano, nave)
	if error.is_empty() and nave.armas.bono_dano_temp <= 1.0:
		error = "el núcleo de daño no sube el daño"
	var pintura: Dictionary = {"tipo": &"pintura", "id": &"carmesi", "precio": 600, "comprada": false}
	DatosTienda.comprar_oferta(p, pintura, nave)
	if error.is_empty() and (not "carmesi" in (p["pinturas"] as Array) or String(p["pintura"]) != "carmesi"):
		error = "la pintura comprada no queda desbloqueada y puesta"
	Base.cerrar(arbol, mision)
	return error


func test_comerciante_en_mision(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	mision.cartera = Progreso.nuevo()
	mision.cartera["creditos"] = 10000
	var abiertas: Array = []
	var cerradas: Array = []
	var error: String = ""
	var donde: Vector3 = mision.nave.global_position + Vector3(0, 0, -60)
	var c: Comerciante = mision.agregar_comerciante(donde, 80.0, 1, true)
	if c.ofertas.is_empty():
		error = "el comerciante llega sin ofertas"
	# Sin nadie que escuche (sin interfaz ni bot) no se abre.
	if error.is_empty() and mision.abrir_tienda(c):
		error = "abre la tienda sin interfaz"
	c.cooldown = 0.0
	mision.tienda_abierta.connect(func(x: Comerciante) -> void: abiertas.append(x))
	mision.tienda_cerrada.connect(func(x: Comerciante) -> void: cerradas.append(x))
	if error.is_empty() and not c.vigilar(mision.nave.global_position, 0.1):
		error = "no se activa al llegar a su radio"
	if error.is_empty() and not mision.abrir_tienda(c):
		error = "no abre la tienda"
	if error.is_empty() and (abiertas.size() != 1 or mision.tienda_actual != c):
		error = "no avisa de la tienda abierta"
	var indice: int = -1
	for i: int in range(c.ofertas.size()):
		if c.ofertas[i]["tipo"] == &"suministro":
			indice = i
	if error.is_empty() and not bool(mision.comprar(indice)["ok"]):
		error = "no compra en la tienda abierta"
	mision.cerrar_tienda()
	if error.is_empty() and (cerradas.size() != 1 or mision.tienda_actual != null or c.cooldown <= 0.0):
		error = "cerrar no libera la tienda ni pone la espera"
	mision.quitar_comerciante(c)
	if error.is_empty() and not mision.comerciantes.is_empty():
		error = "el comerciante no se va"
	Base.cerrar(arbol, mision)
	return error


## En cada Zona Abierta de m1-m6 el comerciante tiene sitio fuera de rocas y piezas y dentro del límite.
func test_sitio_en_zonas_abiertas(arbol: SceneTree) -> String:
	for id: StringName in DatosTienda.COMERCIANTE["misiones"]:
		var mision: Mision = Base.crear_mision(arbol, id)
		var hay_zona: bool = false
		var error: String = ""
		for t: Tramo in mision.tramos:
			var zona: TramoArena = t as TramoArena
			if zona == null or not bool(zona.datos.get("zona_abierta", false)):
				continue
			hay_zona = true
			var p: Vector3 = zona.punto_comerciante()
			if p == Vector3.INF:
				error = "%s: sin sitio para el comerciante en el tramo %d" % [id, zona.indice]
			elif mision.campo.ocupado(p, 20.0) or (zona.generador != null and zona.generador.piezas.choca(p, 20.0)):
				error = "%s: el comerciante queda dentro de geometría" % id
		Base.cerrar(arbol, mision)
		if not error.is_empty():
			return error
		if not hay_zona:
			return "%s no tiene Zona Abierta" % id
	return ""


func test_interfaz_pausa_y_mando(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	mision.cartera = Progreso.nuevo()
	mision.cartera["creditos"] = 10000
	var tienda: TiendaUI = TiendaUI.new()
	arbol.root.add_child(tienda)
	mision.tienda_abierta.connect(func(c: Comerciante) -> void: tienda.abrir(mision, c))
	var c: Comerciante = mision.agregar_comerciante(mision.nave.global_position, 80.0)
	var error: String = ""
	mision.abrir_tienda(c)
	if not tienda.visible or not arbol.paused:
		error = "la tienda no se muestra o no pausa"
	if error.is_empty() and (tienda._botones.is_empty() or not tienda._botones[0].has_focus()):
		error = "la tienda no deja el foco en la primera oferta (mando)"
	var antes: int = int(mision.cartera["creditos"])
	if not tienda._botones.is_empty():
		tienda._botones[0].pressed.emit()
	if error.is_empty() and int(mision.cartera["creditos"]) >= antes:
		error = "el botón no compra"
	var cancelar: InputEventAction = InputEventAction.new()
	cancelar.action = &"ui_cancel"
	cancelar.pressed = true
	tienda._unhandled_input(cancelar)
	if error.is_empty() and (tienda.visible or arbol.paused or mision.tienda_actual != null):
		error = "Volver no cierra la tienda ni quita la pausa"
	arbol.paused = false
	tienda.queue_free()
	Base.cerrar(arbol, mision)
	return error


func test_compras_del_bot(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var ofertas: Array[Dictionary] = [
		{"tipo": &"pintura", "id": &"carmesi", "precio": 600, "comprada": false},
		{"tipo": &"suministro", "id": &"recarga_casco", "precio": 160, "comprada": false},
		{"tipo": &"arma", "id": &"lanza_perforante", "precio": 1550, "comprada": false},
		{"tipo": &"arma", "id": &"canon_rafaga", "precio": 420, "comprada": false},
	]
	var error: String = ""
	var elegidas: Array[int] = ControlBot.elegir_compras(ofertas, 2000, nave)
	if not 2 in elegidas or 0 in elegidas:
		error = "el bot no compra la mejor arma o compra pinturas: %s" % str(elegidas)
	nave.salud.vida = nave.salud.vida_max * 0.3
	elegidas = ControlBot.elegir_compras(ofertas, 300, nave)
	if error.is_empty() and elegidas != ([1] as Array[int]):
		error = "con el casco bajo y pocos créditos no repara: %s" % str(elegidas)
	Base.cerrar(arbol, mision)
	return error


## B-033: en arcade no hay comerciante en las Zonas Abiertas, la cartera no es la del guardado (sin créditos) y no se
## anuncia botín que nunca se guardaría.
func test_arcade_sin_comerciante_ni_cartera_del_guardado(arbol: SceneTree) -> String:
	var modo: StringName = Juego.modo
	Juego.modo = &"arcade"
	Juego.dificultad = &"normal"
	Juego.nave_elegida = &"vector"
	var mision: Mision = Mision.new()
	mision.id_mision = &"m1"
	mision.modo_juego = &"arcade"
	mision.control = ControlFuente.new()
	mision.con_hud = false
	mision.vidas = 3
	mision.semilla = 3
	arbol.root.add_child(mision)
	var error: String = ""
	if is_same(mision.cartera, Guardado.datos.get("progreso")) or int(mision.cartera.get("creditos", 0)) != 0:
		error = "en arcade la tienda compraría con los créditos de la campaña"
	var zonas: int = 0
	for t: Tramo in mision.tramos:
		var zona: TramoArena = t as TramoArena
		if zona == null or not bool(zona.datos.get("zona_abierta", false)):
			continue
		zonas += 1
		zona._comerciante_puesto = false
		zona._poner_comerciante()
	if error.is_empty() and zonas == 0:
		error = "m1 sin Zona Abierta"
	if error.is_empty() and not mision.comerciantes.is_empty():
		error = "aparece el comerciante en arcade"
	if error.is_empty() and mision.hallar_arma(&"canon_nova", Vector3.ZERO):
		error = "en arcade se anuncia un arma hallada que no se guarda"
	Base.cerrar(arbol, mision)
	Juego.modo = modo
	return error


## B-035: el Inyector de motor (+12 %) sobrevive al freno analógico (L2 a medias y soltar), lo compre con o sin freno.
func test_motor_temporal_sobrevive_al_freno(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var control: ControlJugador = ControlJugador.new()
	var p: Dictionary = Progreso.nuevo()
	p["creditos"] = 10000
	var base: float = float(nave.datos["velocidad_base"])
	var factor: float = float(DatosTienda.suministro(&"mejora_motor_temp")["motor_temp"])
	var error: String = ""
	DatosTienda.comprar_oferta(p, {"tipo": &"suministro", "id": &"mejora_motor_temp", "precio": 240, "comprada": false}, nave)
	control.freno = true
	control._aplicar_gatillos(nave, 0.5, 0.0)
	control.freno = false
	control._aplicar_gatillos(nave, 0.0, 0.0)
	if not is_equal_approx(float(nave.vuelo.datos["velocidad_base"]), base * factor):
		error = "soltar el freno parcial borra el bono de motor: %.2f" % float(nave.vuelo.datos["velocidad_base"])
	# Segunda compra con el gatillo a medias: vale ya y sigue al soltar.
	control.freno = true
	control._aplicar_gatillos(nave, 0.4, 0.0)
	DatosTienda.comprar_oferta(p, {"tipo": &"suministro", "id": &"mejora_motor_temp", "precio": 240, "comprada": false}, nave)
	if error.is_empty() and not is_equal_approx(float(nave.vuelo.datos["velocidad_base"]), base * factor * factor):
		error = "comprar con el freno a medias no sube la velocidad del vuelo"
	control.freno = false
	control._aplicar_gatillos(nave, 0.0, 0.0)
	if error.is_empty() and not is_equal_approx(float(nave.vuelo.datos["velocidad_base"]), base * factor * factor):
		error = "el segundo bono se pierde al soltar el freno"
	control.free()
	Base.cerrar(arbol, mision)
	return error


## Revisión final (P3): comprar en la tienda suena una sola vez (ui_comprar o ui_error, no los dos ni dos errores) y el
## destello de rareza se lanza con la fila ya maquetada (antes la fila se acababa de rehacer y no tenía su sitio).
func test_tienda_un_sonido_y_destello_maquetado(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	mision.cartera = Progreso.nuevo()
	mision.cartera["creditos"] = 0
	var tienda: TiendaUI = TiendaUI.new()
	arbol.root.add_child(tienda)
	mision.tienda_abierta.connect(func(c: Comerciante) -> void: tienda.abrir(mision, c))
	var c: Comerciante = mision.agregar_comerciante(mision.nave.global_position, 80.0)
	var sonidos: Array[StringName] = []
	var oyente: Callable = func(id: StringName) -> void: sonidos.append(id)
	Sonido.efecto_pedido.connect(oyente)
	mision.abrir_tienda(c)
	var error: String = ""
	sonidos.clear()
	tienda._botones[0].pressed.emit()
	if sonidos.count(&"ui_error") != 1 or &"ui_comprar" in sonidos:
		error = "sin créditos suena %s (debe ser un solo ui_error)" % str(sonidos)
	mision.cartera["creditos"] = 100000
	sonidos.clear()
	tienda._botones[0].pressed.emit()
	if error.is_empty() and (sonidos.count(&"ui_comprar") != 1 or &"ui_error" in sonidos):
		error = "comprar suena %s (debe ser un solo ui_comprar)" % str(sonidos)
	var fila: Control = tienda._lista.get_child(0) as Control
	for _f: int in range(3):
		await arbol.process_frame
	var final: Rect2 = fila.get_global_rect()
	if error.is_empty() and (tienda._destello_rect.size.x <= 0.0 or not tienda._destello_rect.is_equal_approx(final)):
		error = "el destello de compra sale antes de maquetar la fila: %s (luego %s)" % [str(tienda._destello_rect), str(final)]
	Sonido.efecto_pedido.disconnect(oyente)
	tienda.cerrar()
	arbol.paused = false
	tienda.queue_free()
	Base.cerrar(arbol, mision)
	return error


## v1.5 (B-065): tras comprar, el foco queda en la oferta siguiente (no vuelve a la primera); sin créditos, se queda
## en la misma. Antes saltaba siempre a la primera y una pulsación de más compraba otra cosa.
func test_tras_comprar_el_foco_no_vuelve_a_la_primera(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	mision.cartera = Progreso.nuevo()
	mision.cartera["creditos"] = 100000
	var tienda: TiendaUI = TiendaUI.new()
	arbol.root.add_child(tienda)
	mision.tienda_abierta.connect(func(c: Comerciante) -> void: tienda.abrir(mision, c))
	var c: Comerciante = mision.agregar_comerciante(mision.nave.global_position, 80.0)
	mision.abrir_tienda(c)
	var error: String = ""
	if tienda._botones.size() < 4:
		error = "la tienda debería tener al menos 4 ofertas: %d" % tienda._botones.size()
	if error.is_empty():
		tienda._botones[2].grab_focus()
		tienda._botones[2].pressed.emit()
		var foco: Control = arbol.root.gui_get_focus_owner()
		var esperado: int = 3
		if foco == null or not foco in tienda._botones or tienda._indices[tienda._botones.find(foco)] != esperado:
			error = "tras comprar la tercera oferta el foco debe ir a la cuarta, está en %s" % [foco]
	if error.is_empty():
		mision.cartera["creditos"] = 100000
		var otra: Button = arbol.root.gui_get_focus_owner() as Button
		var creditos_antes: int = int(mision.cartera["creditos"])
		otra.pressed.emit()
		if int(mision.cartera["creditos"]) != creditos_antes:
			error = "una segunda pulsación pegada a la compra (A duplicada) cobró otra oferta"
	if error.is_empty():
		tienda._ultima_compra_ms = -100000
		mision.cartera["creditos"] = 0
		var foco_antes: int = tienda._indices[tienda._botones.find(arbol.root.gui_get_focus_owner())]
		(arbol.root.gui_get_focus_owner() as Button).pressed.emit()
		var foco: Control = arbol.root.gui_get_focus_owner()
		if foco == null or not foco in tienda._botones or tienda._indices[tienda._botones.find(foco)] != foco_antes:
			error = "sin créditos el foco debe quedarse en la misma oferta"
	tienda.cerrar()
	arbol.paused = false
	tienda.queue_free()
	Base.cerrar(arbol, mision)
	return error
