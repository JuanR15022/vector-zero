extends RefCounted
## v1.5 · Transiciones que no se traban (docs/PERF-TRANSICIONES.md, BUGS B-046..B-050):
## - Transicion: siempre termina, no pierde pedidos, no ejecuta dos veces y tapa la entrada mientras dura.
## - Mision por etapas: mismo resultado que de golpe (mismo mundo, mismo azar) y se puede quitar a media carga.
## - Flujo: una sola carga aunque se pida varias veces, pausa de carga que siempre se suelta, y cancelación limpia.
## - Cinemática: el botón con que se llegó no la salta.

const PASO: float = 0.05


func _transicion(arbol: SceneTree) -> Transicion:
	var t: Transicion = Transicion.new()
	t.forzar_animacion = true
	arbol.root.add_child(t)
	# En las pruebas se avanza a mano (sin el reloj real de _process).
	t.set_process(false)
	return t


## Avanza hasta quedar libre; devuelve los pasos usados (o -1 si no terminó en `tope` pasos).
func _hasta_libre(t: Transicion, tope: int = 200) -> int:
	for i: int in range(tope):
		if not t.esta_ocupada():
			return i
		t.avanzar(PASO)
	return -1 if t.esta_ocupada() else tope


func test_transicion_termina_y_ejecuta_una_vez(arbol: SceneTree) -> String:
	var t: Transicion = _transicion(arbol)
	var cuenta: Array[int] = [0]
	t.cambiar(func() -> void: cuenta[0] += 1)
	var error: String = ""
	if not t.esta_ocupada() or cuenta[0] != 0:
		error = "al pedir el cambio debe quedar ocupada y sin ejecutar todavía la acción"
	var pasos: int = _hasta_libre(t)
	if error.is_empty() and pasos < 0:
		error = "la transición no terminó en 200 pasos"
	if error.is_empty() and cuenta[0] != 1:
		error = "la acción debe ejecutarse exactamente una vez (se ejecutó %d)" % cuenta[0]
	if error.is_empty() and (t._cierre > 0.001 or t._telon.mouse_filter != Control.MOUSE_FILTER_IGNORE):
		error = "al terminar deben quedar las hojas abiertas y los clics libres"
	t.queue_free()
	return error


func test_transicion_no_pierde_pedidos(arbol: SceneTree) -> String:
	var t: Transicion = _transicion(arbol)
	var orden: Array[String] = []
	var error: String = ""
	# Cerrando: el segundo pedido espera y corre después del primero.
	t.cambiar(func() -> void: orden.append("a"))
	t.avanzar(PASO)
	t.cambiar(func() -> void: orden.append("b"))
	if _hasta_libre(t) < 0 or orden != (["a", "b"] as Array[String]):
		error = "pedido hecho mientras cierra: se esperaba a, b y salió %s" % str(orden)
	# Dentro de una acción (hojas cerradas): corre en el acto.
	orden.clear()
	t.cambiar(func() -> void:
		orden.append("fuera")
		t.cambiar(func() -> void: orden.append("dentro"))
		orden.append("fin")
	)
	if error.is_empty() and (_hasta_libre(t) < 0 or orden != (["fuera", "dentro", "fin"] as Array[String])):
		error = "pedido hecho dentro de una acción: salió %s" % str(orden)
	# Abriendo (p. ej. una escena que termina justo al abrirse las hojas): vuelve a cerrar y lo ejecuta. Antes se perdía
	# y el juego se quedaba sin pantalla.
	orden.clear()
	t.cambiar(func() -> void: orden.append("uno"))
	for i: int in range(200):
		if t.estado == Transicion.ABRIENDO:
			break
		t.avanzar(PASO)
	if error.is_empty() and t.estado != Transicion.ABRIENDO:
		error = "no llegó a abrir"
	t.cambiar(func() -> void: orden.append("dos"))
	if error.is_empty() and (_hasta_libre(t) < 0 or orden != (["uno", "dos"] as Array[String])):
		error = "pedido hecho mientras abre: salió %s" % str(orden)
	t.queue_free()
	return error


func test_transicion_aguanta_pedidos_seguidos(arbol: SceneTree) -> String:
	var t: Transicion = _transicion(arbol)
	var cuenta: Array[int] = [0]
	var error: String = ""
	for vuelta: int in range(40):
		t.cambiar(func() -> void: cuenta[0] += 1)
		# Pasos irregulares, como frames reales: a veces ninguno, a veces varios.
		for k: int in range(vuelta % 5):
			t.avanzar(PASO * float(1 + vuelta % 3) * 0.5)
	if _hasta_libre(t) < 0:
		error = "tras 40 pedidos seguidos la transición no quedó libre"
	elif cuenta[0] != 40:
		error = "40 pedidos deben ejecutar 40 acciones, una cada uno (fueron %d)" % cuenta[0]
	t.queue_free()
	return error


func test_transicion_da_frames_antes_de_abrir(arbol: SceneTree) -> String:
	var t: Transicion = _transicion(arbol)
	t.cambiar(func() -> void: pass)
	var cerrada: int = 0
	for i: int in range(200):
		if t.estado == Transicion.CERRADA:
			cerrada += 1
		if not t.esta_ocupada():
			break
		t.avanzar(Transicion.PASO_MAX)
	t.queue_free()
	if cerrada < 2:
		return "con las hojas cerradas debe haber al menos 2 frames para que la pantalla nueva se maquete (hubo %d)" % cerrada
	return ""


func test_transicion_tapa_la_entrada(arbol: SceneTree) -> String:
	var t: Transicion = _transicion(arbol)
	var tecla: InputEventJoypadButton = InputEventJoypadButton.new()
	tecla.button_index = JOY_BUTTON_MISC1
	tecla.pressed = true
	var error: String = ""
	arbol.root.push_input(tecla)
	if arbol.root.is_input_handled():
		error = "libre: la transición no debe comerse la entrada"
	t.cambiar(func() -> void: pass)
	arbol.root.push_input(tecla)
	if error.is_empty() and not arbol.root.is_input_handled():
		error = "en marcha: la entrada debe quedar tapada (doble toque = dos cargas)"
	_hasta_libre(t)
	arbol.root.push_input(tecla)
	if error.is_empty() and arbol.root.is_input_handled():
		error = "al terminar debe soltar la entrada"
	t.queue_free()
	return error


func _mision(id: StringName, gradual: bool) -> Mision:
	Juego.modo = &"campana"
	Juego.dificultad = &"normal"
	Juego.nave_elegida = &"vector"
	var mision: Mision = Mision.new()
	mision.id_mision = id
	mision.control = ControlFuente.new()
	mision.con_hud = false
	mision.semilla = 7
	mision.carga_gradual = gradual
	return mision


func _huella(mision: Mision) -> Dictionary:
	var suma: Vector3 = Vector3.ZERO
	for roca: Vector4 in mision.campo.rocas:
		suma += Vector3(roca.x, roca.y, roca.z) * roca.w
	return {"tramos": mision.tramos.size(), "rocas": mision.campo.rocas.size(), "suma": suma.snappedf(0.01),
		"piezas": mision.campo.cantidad_piezas(), "formas": mision.campo._formas.size(), "zonas": mision.campo._zonas.size(),
		"dibujos": mision.campo.get_child_count(), "enemigos": mision.enemigos.size(), "rng": Juego.rng.state,
		"nave": mision.nave.global_position.snappedf(0.01)}


func test_mision_por_etapas_igual_que_de_golpe(arbol: SceneTree) -> String:
	var error: String = ""
	for id: StringName in [&"m1", &"m5"]:
		var golpe: Mision = _mision(id, false)
		arbol.root.add_child(golpe)
		if not golpe.construccion_lista:
			error = "%s: de golpe, la misión debe estar lista al volver de add_child" % id
		var esperado: Dictionary = _huella(golpe)
		arbol.root.remove_child(golpe)
		golpe.free()
		var etapas: Mision = _mision(id, true)
		arbol.paused = true
		arbol.root.add_child(etapas)
		var frames: int = 0
		if error.is_empty() and etapas.construccion_lista:
			error = "%s: por etapas no debe construirse todo en el frame en que se monta" % id
		while not etapas.construccion_lista and frames < 2000:
			await arbol.process_frame
			frames += 1
		arbol.paused = false
		if error.is_empty() and not etapas.construccion_lista:
			error = "%s: la carga por etapas no terminó en 2000 frames" % id
		if error.is_empty() and frames < 10:
			error = "%s: la carga por etapas debe repartirse en frames (usó %d)" % [id, frames]
		var obtenido: Dictionary = _huella(etapas) if etapas.construccion_lista else {}
		arbol.root.remove_child(etapas)
		etapas.free()
		if error.is_empty() and obtenido != esperado:
			error = "%s: por etapas sale otro mundo: %s en vez de %s" % [id, obtenido, esperado]
		if not error.is_empty():
			break
	return error


func test_mision_se_puede_quitar_a_media_carga(arbol: SceneTree) -> String:
	var mision: Mision = _mision(&"m1", true)
	var avisos: Array[int] = [0]
	mision.construida.connect(func() -> void: avisos[0] += 1)
	arbol.root.add_child(mision)
	for i: int in range(4):
		await arbol.process_frame
	var a_medias: bool = not mision.construccion_lista
	arbol.root.remove_child(mision)
	mision.queue_free()
	for i: int in range(6):
		await arbol.process_frame
	if not a_medias:
		return "a los 4 frames la carga por etapas de M1 ya había terminado: la prueba no prueba nada"
	if avisos[0] != 0:
		return "una misión quitada a media carga no debe avisar que se construyó"
	return ""


func _flujo(arbol: SceneTree) -> Flujo:
	var flujo: Flujo = Flujo.new()
	flujo.forzar_carga_gradual = true
	arbol.root.add_child(flujo)
	return flujo


func test_flujo_carga_una_sola_vez_y_suelta_la_pausa(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	Guardado.persistir = false
	Juego.modo = &"vuelo_libre"
	var flujo: Flujo = _flujo(arbol)
	var error: String = ""
	flujo._lanzar(&"m1")
	var primera: Mision = flujo._mision
	if primera == null or not flujo._cargando or not arbol.paused or flujo._carga == null:
		error = "al lanzar: misión montándose, juego en pausa de carga y pantalla de carga puesta"
	# Pedirla otra vez (doble toque, R, reinicio) durante la carga no monta otra ni reinicia.
	flujo._crear_mision()
	flujo._lanzar(&"m1")
	flujo._reiniciar()
	await arbol.process_frame
	if error.is_empty() and (flujo._mision != primera or _misiones(flujo) != 1):
		error = "durante la carga se montó otra misión (hay %d)" % _misiones(flujo)
	var frames: int = 0
	while flujo._cargando and frames < 3000:
		await arbol.process_frame
		frames += 1
	if error.is_empty() and flujo._cargando:
		error = "la carga no terminó en 3000 frames"
	if error.is_empty() and (arbol.paused or flujo._carga != null or not primera.construccion_lista):
		error = "al terminar: sin pausa, sin pantalla de carga y con la misión lista"
	flujo._abrir_menu()
	arbol.root.remove_child(flujo)
	flujo.queue_free()
	await arbol.process_frame
	arbol.paused = false
	Sonido.parar_musica(0.0)
	Juego.modo = &"campana"
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return error


func _misiones(flujo: Flujo) -> int:
	var total: int = 0
	for hijo: Node in flujo.get_children():
		if hijo is Mision and not hijo.is_queued_for_deletion():
			total += 1
	return total


func test_flujo_cancelar_carga_no_deja_el_juego_pegado(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	Guardado.persistir = false
	Juego.modo = &"vuelo_libre"
	var flujo: Flujo = _flujo(arbol)
	var error: String = ""
	for vuelta: int in range(5):
		flujo._lanzar(&"m1")
		for i: int in range(vuelta * 3):
			await arbol.process_frame
		# Se sale a otra pantalla con la carga a medias (0, 3, 6... frames después).
		flujo._abrir_menu()
		if arbol.paused or flujo._cargando or flujo._mision != null or flujo._carga != null or flujo._menu == null:
			error = "vuelta %d: tras cancelar la carga debe quedar el menú, sin pausa ni restos" % vuelta
			break
		for i: int in range(4):
			await arbol.process_frame
		if arbol.paused or _misiones(flujo) != 0:
			error = "vuelta %d: la carga cancelada siguió viva (pausa o misión)" % vuelta
			break
	arbol.root.remove_child(flujo)
	flujo.queue_free()
	await arbol.process_frame
	arbol.paused = false
	Sonido.parar_musica(0.0)
	Juego.modo = &"campana"
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return error


func test_cinematica_no_se_salta_con_el_boton_de_llegada(arbol: SceneTree) -> String:
	var cine: Cinematica = Cinematica.new()
	cine.forzar_reproduccion = true
	cine.modo_manual = true
	if not cine.configurar(&"brief_m1", true):
		cine.free()
		return "no existe la escena brief_m1"
	var saltos: Array[int] = [0]
	cine.terminada.connect(func(_id: StringName, _saltada: bool) -> void: saltos[0] += 1)
	arbol.root.add_child(cine)
	var error: String = ""
	Input.action_press(&"ui_accept")
	for i: int in range(5):
		cine._procesar_salto(0.1)
	if saltos[0] != 0:
		error = "el botón que venía pulsado saltó la escena"
	Input.action_release(&"ui_accept")
	cine._procesar_salto(0.1)
	Input.action_press(&"ui_accept")
	cine._procesar_salto(0.1)
	if error.is_empty() and saltos[0] != 1:
		error = "tras soltar y volver a pulsar, una escena ya vista debe saltarse (saltos: %d)" % saltos[0]
	Input.action_release(&"ui_accept")
	arbol.root.remove_child(cine)
	cine.queue_free()
	Sonido.parar_musica(0.0)
	return error
