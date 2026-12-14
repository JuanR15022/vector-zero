extends RefCounted
## v1.3 · Paquete M · Pasada visual con ventana: lo que se arregló mirando la pantalla y tiene lógica.
## Rocas que se chocan como se ven (envolvente convexa, sin salientes de más), golpe frontal sin media vuelta instantánea,
## menú principal que cabe en pantalla, indicador de freno que no tapa la nave, panel de radio compacto con subtítulos,
## cartel de la reparación, récords de cacería y créditos de la corrida arcade en resultados.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const PASO: float = 1.0 / 60.0


func test_rocas_chocan_como_se_ven(arbol: SceneTree) -> String:
	# Estáticas: lo que se ve nunca sobresale más de ROCA_VISUAL_MAX * radio, ni con la roca más irregular.
	for malla: StringName in [&"roca_0", &"roca_1", &"roca_2", &"roca_3", &"roca_4", &"roca_5", &"bloque_1", &"octaedro"]:
		var escala: Vector3 = CampoAsteroides.escala_tope(malla, Vector3.ONE * 10.0 * 1.35, 10.0)
		var alcance: float = CampoAsteroides.radio_malla(malla) * escala.x
		if alcance > DatosColisiones.ROCA_VISUAL_MAX * 10.0 + 0.01:
			return "%s sobresale %.2f m de una roca de radio 10" % [malla, alcance]
	var forma: Shape3D = CampoAsteroides.forma_visual(&"roca_3", Basis.from_scale(Vector3.ONE * 8.0), 8.0)
	if not forma is ConvexPolygonShape3D:
		return "una roca debe chocar con la envolvente de su malla, no con una esfera"
	if not CampoAsteroides.forma_visual(&"caja_desconocida", Basis.IDENTITY, 3.0) is SphereShape3D:
		return "una malla sin colisión fiel debe seguir con su esfera"
	# En una misión real: todas las rocas con envolvente y dentro del tope; la de colisión coincide con la de dibujo.
	var mision: Mision = Base.crear_mision(arbol, &"m1")
	var error: String = ""
	var campo: CampoAsteroides = mision.campo
	var revisadas: int = 0
	for i: int in range(mini(campo._formas.size(), 60)):
		var roca: Vector4 = campo.rocas[campo._formas_roca[i]]
		var convexa: ConvexPolygonShape3D = campo._formas[i].shape as ConvexPolygonShape3D
		if convexa == null:
			error = "la roca %d sigue con una esfera de colisión" % i
			break
		var lejos: float = 0.0
		for p: Vector3 in convexa.points:
			lejos = maxf(lejos, p.length())
		if lejos > roca.w * DatosColisiones.ROCA_VISUAL_MAX + 0.05 or lejos < roca.w * 0.5:
			error = "la colisión de la roca %d (radio %.1f) llega a %.1f m" % [i, roca.w, lejos]
			break
		revisadas += 1
	if error.is_empty() and revisadas == 0:
		error = "la misión no tiene rocas que revisar"
	for d: Destructible in campo.destructibles:
		if not error.is_empty():
			break
		if d.forma_colision == Piezas.ESFERA and CampoAsteroides.malla_fiel(StringName(d._visual.mesh.resource_name)) \
				and not d._forma.shape is ConvexPolygonShape3D:
			error = "un destructible de roca sigue con esfera"
	Base.cerrar(arbol, mision)
	return error


func test_girar_hacia_limita_el_angulo(_arbol: SceneTree) -> String:
	var desde: Vector3 = Vector3.FORWARD
	var cerca: Vector3 = Vector3(0.1, 0.0, -1.0).normalized()
	if not Nave.girar_hacia(desde, cerca, 0.6, Vector3.UP).is_equal_approx(cerca):
		return "un giro pequeño debe llegar al destino"
	var opuesto: Vector3 = Nave.girar_hacia(desde, Vector3.BACK, 0.6, Vector3.UP)
	if absf(desde.angle_to(opuesto) - 0.6) > 0.01 or not is_equal_approx(opuesto.length(), 1.0):
		return "de frente contra la pared el morro gira como mucho el máximo (%.2f rad)" % desde.angle_to(opuesto)
	return ""


## Pared (240 x 240 x 12 m) con su cara a 'distancia' m de 'desde' hacia 'dir' (como test_colisiones).
func _pared(arbol: SceneTree, mision: Mision, desde: Vector3, dir: Vector3, distancia: float) -> void:
	var cuerpo: StaticBody3D = StaticBody3D.new()
	cuerpo.collision_layer = Capas.MUNDO
	cuerpo.collision_mask = 0
	var forma: CollisionShape3D = CollisionShape3D.new()
	var caja: BoxShape3D = BoxShape3D.new()
	caja.size = Vector3(240.0, 240.0, 12.0)
	forma.shape = caja
	cuerpo.add_child(forma)
	mision.add_child(cuerpo)
	cuerpo.global_transform = Transform3D(Util3D.mirando(dir), desde + dir.normalized() * (distancia + 6.0))
	await arbol.physics_frame
	await arbol.physics_frame


func test_golpe_frontal_sin_media_vuelta_y_con_rebote(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var origen: Vector3 = Base.lejos(mision, 6)
	await _pared(arbol, mision, origen, Vector3(0, 0, -1), 20.0)
	var nave: Nave = mision.nave
	nave.set_physics_process(false)
	nave.limites = null
	nave.carril = null
	nave.global_position = origen
	nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
	nave.vuelo.velocidad = 52.0
	nave.global_basis = Basis.IDENTITY
	var error: String = ""
	var frente_antes: Vector3 = nave.frente()
	var tick_golpe: int = -1
	var z_golpe: float = 0.0
	for i: int in range(120):
		nave._physics_process(PASO)
		if tick_golpe < 0 and nave.choques > 0:
			tick_golpe = i
			z_golpe = nave.global_position.z
			var giro: float = frente_antes.angle_to(-nave.vuelo.orientacion.z)
			if nave.ultimo_choque.get("clase", &"") != &"frontal":
				error = "debía ser un golpe frontal: %s" % str(nave.ultimo_choque)
			elif giro > DatosColisiones.GIRO_MAX_FRONTAL + 0.01:
				error = "el morro giró %.2f rad en un tick (máximo %.2f): parece un salto" % [giro, DatosColisiones.GIRO_MAX_FRONTAL]
			elif nave.rebote_vel.dot(Vector3(0, 0, 1)) <= 1.0:
				error = "el golpe frontal no empuja la nave hacia fuera de la pared (%s)" % nave.rebote_vel
		elif tick_golpe >= 0 and i == tick_golpe + 12:
			if nave.global_position.z <= z_golpe + 0.5:
				error = "tras el golpe la nave no se aparta de la pared (z %.2f, golpe en %.2f)" % [nave.global_position.z, z_golpe]
			break
		if not error.is_empty():
			break
	if error.is_empty() and tick_golpe < 0:
		error = "no llegó a chocar"
	if error.is_empty() and nave.global_position.z < origen.z - 20.0 + 0.3:
		error = "atravesó la pared"
	Base.cerrar(arbol, mision)
	return error


func test_menu_principal_cabe_en_pantalla(arbol: SceneTree) -> String:
	var menu: MenuPrincipal = MenuPrincipal.new()
	arbol.root.add_child(menu)
	for _i: int in range(4):
		await arbol.process_frame
	var alto: float = menu.get_viewport_rect().size.y
	var error: String = ""
	for b: Button in menu._botones:
		if b.get_global_rect().end.y > alto + 0.5:
			error = "el botón '%s' se sale por abajo (%.0f > %.0f)" % [b.text, b.get_global_rect().end.y, alto]
			break
	arbol.root.remove_child(menu)
	menu.free()
	return error


func test_indicador_freno_no_tapa_la_nave(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var indicador: IndicadorFreno = IndicadorFreno.crear(mision)
	mision.add_child(indicador)
	indicador.mostrar_tutorial()
	indicador._process(0.5)
	var tam: Vector2 = indicador.get_viewport_rect().size
	var e: float = DisposicionHud.escala(tam)
	var error: String = ""
	if indicador.position.x < tam.x * 0.5 + 150.0 * e:
		error = "el indicador empieza en x=%.0f: cae encima de la nave (centro %.0f)" % [indicador.position.x, tam.x * 0.5]
	elif indicador.position.x + indicador.size.x > tam.x:
		error = "el indicador se sale por la derecha"
	Base.cerrar(arbol, mision)
	return error


func test_radio_compacta_con_subtitulos(arbol: SceneTree) -> String:
	var antes: bool = Ajustes.subtitulos_activos()
	var panel: RadioPanel = RadioPanel.new()
	arbol.root.add_child(panel)
	await arbol.process_frame
	var error: String = ""
	Ajustes.cambiar("subtitulos", true)
	panel._al_recibir_linea(&"clara", "RADIO_M1_002", 2.0)
	if panel._texto_lbl.visible or panel._onda.size.x < 200.0 * panel._esc:
		error = "con subtítulos el panel de radio debe ir sin texto y con la onda grande"
	Ajustes.cambiar("subtitulos", false)
	panel._al_recibir_linea(&"clara", "RADIO_M1_002", 2.0)
	if error.is_empty() and not panel._texto_lbl.visible:
		error = "sin subtítulos el panel de radio debe escribir la frase"
	Ajustes.cambiar("subtitulos", antes)
	arbol.root.remove_child(panel)
	panel.free()
	Radio.vaciar()
	return error


func test_cartel_de_reparacion_dice_averias(_arbol: SceneTree) -> String:
	var texto: String = DatosRecogibles.texto_cartel(&"reparacion")
	var casco: int = roundi(float(DatosRecogibles.tipo(&"reparacion")["casco"]))
	if texto.contains("%") or not texto.contains(str(casco)):
		return "el cartel de la reparación debe decir el casco que repara: '%s'" % texto
	if texto == tr("HUD_REC_REPARACION"):
		return "el cartel de la reparación sigue diciendo solo el casco"
	return ""


func test_records_de_caceria(arbol: SceneTree) -> String:
	var copia: Variant = Guardado.datos.get("caceria")
	var persistir: bool = Guardado.persistir
	Guardado.persistir = false
	Guardado.datos["caceria"] = {"cobradas": [], "records": {"m2": {"tiempo": 83.4}, "m1": {"tiempo": 61.2}}}
	var records: Records = Records.new()
	arbol.root.add_child(records)
	await arbol.process_frame
	records.elegir_tabla(&"caceria")
	await arbol.process_frame
	var error: String = ""
	if records.filas_visibles() != 2:
		error = "la tabla de cacerías debe enseñar los 2 récords (enseña %d)" % records.filas_visibles()
	elif records._col_puntaje.text != tr("REC_COL_TIEMPO"):
		error = "la columna de la cacería debe ser el tiempo"
	records.elegir_tabla(&"arcade")
	if error.is_empty() and records._col_puntaje.text != tr("REC_COL_PUNTAJE"):
		error = "al volver a arcade la columna debe ser el puntaje"
	arbol.root.remove_child(records)
	records.free()
	if copia == null:
		Guardado.datos.erase("caceria")
	else:
		Guardado.datos["caceria"] = copia
	Guardado.persistir = persistir
	return error


func test_creditos_de_la_corrida_arcade_en_resultados(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	var entrada: Dictionary = {"iniciales": "JJR", "puntaje": 52000, "dificultad": "normal", "nave_id": "vector",
		"mision_max": "m3", "completa": false, "paga": true, "fecha_iso": "2026-11-26T00:00:00"}
	Progreso.registrar_record(p, entrada)
	var esperado: int = Progreso.pago_arcade(entrada)
	var creditos: Dictionary = Flujo.creditos_de_corrida(entrada)
	if esperado <= 0:
		return "la corrida de prueba debía pagar créditos"
	if int(creditos.get("total", 0)) != esperado:
		return "resultados debe enseñar los %d créditos de la corrida (enseña %s)" % [esperado, str(creditos)]
	if not Flujo.creditos_de_corrida({"puntaje": 9000}).is_empty():
		return "una corrida sin pago no enseña créditos"
	return ""


func test_hangar_escala_las_letras_fijas(arbol: SceneTree) -> String:
	var antes: float = TemaUI.escala_texto
	TemaUI.escala_texto = 1.3
	var hangar: Hangar = Hangar.new()
	arbol.root.add_child(hangar)
	await arbol.process_frame
	var error: String = ""
	if hangar._creditos.get_theme_font_size("font_size") != roundi(22.0 * 1.3):
		error = "con el texto al 130 %% los créditos del hangar no crecen (%d)" % hangar._creditos.get_theme_font_size("font_size")
	arbol.root.remove_child(hangar)
	hangar.free()
	TemaUI.escala_texto = antes
	return error
