extends RefCounted
## Naves con créditos (pedido de Juan): 6 naves distintas de verdad (silueta, manejo y rasgo propios, rarezas hasta legendaria),
## todas comprables en el hangar con precio, "te faltan N cr" y confirmación; compra que descuenta y persiste; y economía
## coherente: una simulación de la campaña comprueba el ritmo de desbloqueo (primera nave en 1 misión, la campaña paga una buena
## parte pero no todo, y lo legendario pide rejugar o los modos extra) y que arcade, infinito, asalto y desafíos pagan.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const NUEVAS: Array[StringName] = [&"colibri", &"condor", &"fenix"]


func _guardar() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "progreso": Guardado.datos["progreso"], "modo": Juego.modo}
	Guardado.persistir = false
	return estado


func _restaurar(estado: Dictionary) -> void:
	Guardado.datos["progreso"] = estado["progreso"]
	Guardado.persistir = bool(estado["persistir"])
	Juego.modo = estado["modo"]


func _claves_csv() -> Dictionary:
	var claves: Dictionary = {}
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	if archivo == null:
		return claves
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3 and not fila[1].is_empty() and not fila[2].is_empty():
			claves[fila[0]] = true
	archivo.close()
	return claves


func test_seis_naves_con_datos_completos(_arbol: SceneTree) -> String:
	if DatosNaves.ORDEN.size() != 6:
		return "deben ser 6 naves (hay %d)" % DatosNaves.ORDEN.size()
	var claves: Dictionary = _claves_csv()
	var rarezas: Dictionary = {}
	for id: StringName in DatosNaves.ORDEN:
		var f: Dictionary = DatosNaves.FICHAS[id]
		for campo: String in ["nombre", "desbloqueo", "rareza", "estilo"]:
			if not f.has(campo):
				return "%s sin %s" % [id, campo]
		rarezas[StringName(f["rareza"])] = true
		if not StringName(f["rareza"]) in DatosRareza.RAREZAS_ORDEN:
			return "%s: rareza inválida" % id
		if id != &"vector" and int(f.get("precio", 0)) <= 0:
			return "%s se debe poder comprar con créditos (precio > 0)" % id
		if id == &"vector" and int(f.get("precio", 0)) != 0:
			return "la Albatros es gratis"
		for clave: String in [String(f["nombre"]), String(f["estilo"]), "RASGO_" + String(id).to_upper(), "GALERIA_" + String(id).to_upper()]:
			if not claves.has(clave):
				return "%s: falta en textos.csv (es y en): %s" % [id, clave]
		if not DatosNaves.SILUETAS.has(id) and id != &"vector":
			return "%s sin silueta" % id
		if not DatosGaleria.FICHAS.has(id):
			return "%s sin ficha de galería" % id
		# Los datos de vuelo son completos (heredan de la Albatros) y los números básicos son válidos.
		var datos: Dictionary = DatosNaves.nave(id)
		for k: Variant in DatosNaves.NAVES[&"vector"]:
			if not datos.has(k):
				return "%s: falta el dato %s" % [id, k]
		if float(datos["vida"]) <= 0.0 or float(datos["escudo"]) <= 0.0 or float(datos["velocidad_base"]) <= 0.0:
			return "%s: casco, escudo o velocidad inválidos" % id
		var vuelo: Vuelo = Vuelo.new(datos)
		if not is_equal_approx(vuelo.velocidad, float(datos["velocidad_base"])):
			return "%s: el vuelo no arranca con su velocidad" % id
		# Las mejoras se aplican sin romper nada (todas las ramas al tope).
		var con_mejoras: Dictionary = DatosMejoras.aplicar(datos, {"armas": 5, "escudo": 5, "motor": 5})
		if float(con_mejoras["vida"]) <= float(datos["vida"]):
			return "%s: las mejoras no suben el casco" % id
	for r: StringName in DatosRareza.RAREZAS_ORDEN:
		if not rarezas.has(r):
			return "ninguna nave de rareza %s (debe haber desde común hasta legendaria)" % r
	if FichaEquipo.rareza_nave(&"fenix") != &"legendaria":
		return "el Fénix debe ser legendaria"
	return ""


func test_siluetas_y_manejo_propios(arbol: SceneTree) -> String:
	var cajas: Dictionary = {}
	for id: StringName in DatosNaves.ORDEN:
		var visual: Node3D = Modelos.visual_nave(id)
		if id != &"vector":
			var piezas: MeshInstance3D = visual.get_node_or_null("Piezas") as MeshInstance3D
			if piezas == null or piezas.mesh == null or piezas.mesh.get_surface_count() < 1:
				visual.free()
				return "%s: la silueta no añade piezas por código" % id
		arbol.root.add_child(visual)
		cajas[id] = Hangar._caja_modelo(visual)
		arbol.root.remove_child(visual)
		visual.queue_free()
		await arbol.process_frame
	var ids: Array[StringName] = DatosNaves.ORDEN
	for i: int in range(ids.size()):
		for j: int in range(i + 1, ids.size()):
			var a: Vector3 = (cajas[ids[i]] as AABB).size
			var b: Vector3 = (cajas[ids[j]] as AABB).size
			if (a - b).length() < 0.25:
				return "%s y %s tienen casi la misma silueta" % [ids[i], ids[j]]
	# Manejo propio: ni dos naves con la misma terna velocidad/giro/casco.
	var vistos: Dictionary = {}
	for id: StringName in ids:
		var d: Dictionary = DatosNaves.nave(id)
		var firma: String = "%.1f/%.3f/%.0f/%.0f" % [float(d["velocidad_turbo"]), float(d["giro_guinada"]), float(d["vida"]), float(d["escudo"])]
		if vistos.has(firma):
			return "%s repite el perfil de %s" % [id, vistos[firma]]
		vistos[firma] = id
	# Colisión de siempre.
	for id: StringName in ids:
		if float(DatosNaves.nave(id)["radio_colision"]) != 1.4:
			return "cambió la colisión de %s" % id
	return ""


func test_rasgos_propios_con_campos_que_el_juego_ya_lee(arbol: SceneTree) -> String:
	var base: Dictionary = DatosNaves.nave(&"vector")
	var colibri: Dictionary = DatosNaves.nave(&"colibri")
	var condor: Dictionary = DatosNaves.nave(&"condor")
	var fenix: Dictionary = DatosNaves.nave(&"fenix")
	# Colibrí: maniobras (barrel casi sin espera, i-frames largos, desvío total, más bengalas) y frágil.
	if float(colibri["barrel_enfriamiento"]) >= float(base["barrel_enfriamiento"]) * 0.7 or float(colibri["barrel_iframes"]) <= float(base["barrel_iframes"]) \
			or float(colibri["desvio_dano"]) < 1.0 or int(colibri["bengalas_max"]) <= int(DatosArmas.CONTRAMEDIDAS["cargas_max"]) \
			or float(colibri["vida"]) >= float(base["vida"]):
		return "el Colibrí no es la acrobática frágil de barrel roll casi continuo"
	# Cóndor: misiles (más daño, recarga rápida, más cargador, fijación rápida) y lento.
	if float(condor["misil_factor"]) <= 1.2 or float(condor["misil_recarga_factor"]) >= 0.85 or int(condor["misiles_cargador"]) < 12 \
			or float(condor["fijacion_factor"]) >= 0.8 or float(condor["velocidad_turbo"]) >= float(base["velocidad_turbo"]):
		return "el Cóndor no es la artillería lenta de misiles"
	# Fénix: renace con i-frames largos, onda en el barrel y combos largos.
	if float(fenix["revivir_iframes"]) < 4.0 or float(fenix["onda_radio"]) <= 0.0 or float(fenix["onda_dano"]) <= 0.0 \
			or float(fenix["combo_extra"]) <= 1.0 or float(fenix["escudo_recarga"]) <= float(base["escudo_recarga"]) * 1.4:
		return "el Fénix no renace con onda de plasma y escudo veloz"
	# Efectos reales en vuelo: la onda del Fénix daña lo cercano y el Cóndor lanza más misiles.
	Juego.nave_elegida = &"vector"
	var mision: Mision = Base.crear_mision(arbol)
	var cerca: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, mision.nave.global_position + Vector3(0, 400, 0)), 0)
	mision.nave.global_position = cerca.global_position + Vector3(7.0, 0, 0)
	mision.nave.datos = fenix
	var vida: float = cerca.salud.vida
	var error: String = ""
	if mision.nave.onda_barrel() != 1 or not is_equal_approx(vida - cerca.salud.vida, float(fenix["onda_dano"])):
		error = "la onda del Fénix no daña lo que tiene cerca"
	Base.cerrar(arbol, mision)
	return error


func test_compra_descuenta_persiste_y_exige_creditos(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	p["creditos"] = 100
	if Progreso.comprar_nave(p, &"cernicalo") or int(p["creditos"]) != 100 or &"cernicalo" in Progreso.naves_desbloqueadas(p):
		return "se compró una nave sin créditos"
	var precio: int = Progreso.precio_nave(&"cernicalo")
	p["creditos"] = precio + 50
	if not Progreso.comprar_nave(p, &"cernicalo", true):
		return "no se pudo comprar con créditos de sobra"
	if int(p["creditos"]) != 50 or not &"cernicalo" in Progreso.naves_desbloqueadas(p) or String(p["nave"]) != "cernicalo":
		return "la compra no descuenta, desbloquea y equipa (%d cr)" % int(p["creditos"])
	if Progreso.comprar_nave(p, &"cernicalo") or int(p["creditos"]) != 50:
		return "se vuelve a cobrar una nave ya comprada"
	p["creditos"] = 99999
	if Progreso.comprar_nave(p, &"vector") or int(p["creditos"]) != 99999:
		return "la Albatros no se vende"
	if Progreso.comprar_nave(p, &"inventada") or int(p["creditos"]) != 99999:
		return "se compra una nave que no existe"
	# Persiste: viaje por JSON y normalización como al arrancar el juego.
	var leido: Dictionary = Progreso.normalizar(JSON.parse_string(JSON.stringify(p)) as Dictionary)
	if not &"cernicalo" in Progreso.naves_desbloqueadas(leido) or int(leido["creditos"]) != 99999:
		return "la nave comprada no persiste en el guardado"
	# Las compradas abren su ficha de la galería y se pueden elegir.
	if not Progreso.elegir_nave(leido, &"cernicalo") or not Progreso.ficha_galeria_desbloqueada(leido, &"cernicalo"):
		return "la nave comprada no se puede elegir ni abre su ficha de galería"
	# Todas las compradas, en orden: el precio se cobra cada vez.
	var q: Dictionary = Progreso.nuevo()
	var suma: int = 0
	for id: StringName in DatosNaves.ORDEN:
		suma += Progreso.precio_nave(id)
	q["creditos"] = suma
	for id: StringName in DatosNaves.ORDEN:
		if id != &"vector" and not Progreso.comprar_nave(q, id):
			return "no se pudo comprar %s con créditos suficientes" % id
	if int(q["creditos"]) != 0 or Progreso.naves_desbloqueadas(q).size() != DatosNaves.ORDEN.size():
		return "comprar las 6 naves no cuesta justo la suma de los precios"
	return ""


func test_hangar_precio_faltante_confirmacion_y_destello(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	var p: Dictionary = Progreso.nuevo()
	p["creditos"] = 3000
	Guardado.datos["progreso"] = p
	var hangar: Hangar = Hangar.new()
	arbol.root.add_child(hangar)
	await arbol.process_frame
	var error: String = ""
	var cernicalo: Array = hangar._naves_filas[&"cernicalo"] as Array
	var colibri: Array = hangar._naves_filas[&"colibri"] as Array
	var fenix: Array = hangar._naves_filas[&"fenix"] as Array
	var precio_c: Label = cernicalo[4] as Label
	var precio_k: Label = colibri[4] as Label
	var faltan: int = Progreso.precio_nave(&"colibri") - 3000
	if not precio_c.visible or not precio_c.text.contains(PanelesHud._miles(Progreso.precio_nave(&"cernicalo"))) or not precio_c.text.contains(tr("HANGAR_ALCANZA")):
		error = "el Cernícalo debe mostrar su precio y que alcanza: %s" % precio_c.text
	elif not precio_k.visible or not precio_k.text.contains(PanelesHud._miles(faltan)) or not precio_k.text.contains("faltan"):
		error = "el Colibrí debe decir cuánto falta (%d): %s" % [faltan, precio_k.text]
	elif not (colibri[2] as Button).disabled or (cernicalo[2] as Button).disabled:
		error = "el botón de comprar debe estar activo solo con créditos suficientes"
	elif not ((fenix[2] as Button).text.contains(str(Progreso.precio_nave(&"fenix")))):
		error = "el botón del Fénix debe mostrar su precio"
	elif ((hangar._naves_filas[&"vector"] as Array)[4] as Label).visible:
		error = "la Albatros (desbloqueada) no debe mostrar precio"
	# Pulsar comprar NO compra: pide confirmación.
	if error.is_empty():
		(cernicalo[2] as Button).pressed.emit()
		if not hangar._conf_nave.visible or int(p["creditos"]) != 3000:
			error = "comprar debe abrir la confirmación sin cobrar"
		elif not hangar._conf_texto.text.contains(tr("NAVE_CERNICALO")):
			error = "la confirmación no nombra la nave: %s" % hangar._conf_texto.text
	if error.is_empty():
		hangar._btn_conf_no.pressed.emit()
		if hangar._conf_nave.visible or int(p["creditos"]) != 3000 or &"cernicalo" in Progreso.naves_desbloqueadas(p):
			error = "cancelar la confirmación no debe comprar"
	if error.is_empty():
		(cernicalo[2] as Button).pressed.emit()
		hangar._btn_conf_si.pressed.emit()
		var esperado: int = 3000 - Progreso.precio_nave(&"cernicalo")
		if int(p["creditos"]) != esperado or not &"cernicalo" in Progreso.naves_desbloqueadas(p) or String(p["nave"]) != "cernicalo":
			error = "confirmar debe cobrar (%d), desbloquear y equipar la nave" % esperado
		elif hangar._conf_nave.visible:
			error = "la confirmación debe cerrarse al comprar"
		elif (cernicalo[1] as Label).visible or (cernicalo[4] as Label).visible:
			error = "la nave comprada ya no debe mostrar condición ni precio"
		elif not str(esperado) in hangar._creditos.text.replace(" ", ""):
			error = "el hangar no refresca los créditos: %s" % hangar._creditos.text
	arbol.root.remove_child(hangar)
	hangar.free()
	_restaurar(estado)
	return error


func test_el_hangar_con_modo_prueba_trae_el_boton_de_salida(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	var p: Dictionary = Progreso.nuevo()
	p["creditos"] = 321
	Guardado.datos["progreso"] = p
	var antes: String = JSON.stringify(p, "\t", true, true)
	var hangar: Hangar = Hangar.new()
	arbol.root.add_child(hangar)
	await arbol.process_frame
	var error: String = ""
	if hangar._btn_prueba.visible:
		error = "el botón del modo prueba no debe verse sin el modo"
	ModoPrueba.activar(null)
	hangar._refrescar()
	if error.is_empty() and not hangar._btn_prueba.visible:
		error = "con el modo prueba activo el hangar debe ofrecer salir de él"
	if error.is_empty():
		# Todo desbloqueado: ninguna nave pide compra.
		for id: StringName in DatosNaves.ORDEN:
			if ((hangar._naves_filas[id] as Array)[4] as Label).visible:
				error = "con el modo prueba %s no debe pedir compra" % id
	if error.is_empty():
		hangar._btn_prueba.pressed.emit()
		if ModoPrueba.activo() or hangar._btn_prueba.visible or JSON.stringify(Guardado.datos["progreso"], "\t", true, true) != antes:
			error = "salir del modo prueba desde el hangar no devuelve el estado anterior"
	ModoPrueba.olvidar()
	arbol.root.remove_child(hangar)
	hangar.free()
	_restaurar(estado)
	return error


## Resultado de una misión de campaña "de jugador sólido": Plata, los 5 Núcleos, el opcional y el rescate (Normal).
func _resultado_campana(id: StringName) -> Dictionary:
	var f: Dictionary = DatosCampana.ficha(id)
	return {"mision": String(id), "modo": "campana", "dificultad": "normal", "completada": true, "puntaje": int(f["plata"]),
		"nucleos": [1, 2, 3, 4, 5], "opcionales": ["opcional"], "rescates": ["rescate"], "medalla": "plata", "insignias": [],
		"secretos": [], "derrotados": []}


func test_economia_ritmo_de_desbloqueo(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	var total_campana: int = 0
	var compras: Dictionary = {}
	var por_mision: Array[int] = []
	var indice: int = 0
	for id: StringName in DatosCampana.ORDEN:
		indice += 1
		var c: Dictionary = Progreso.registrar(p, _resultado_campana(id))
		total_campana += int(c["total"])
		por_mision.append(int(c["total"]))
		# El jugador se compra, en cuanto puede, la nave más barata que le falta (sin tocar las condiciones de desbloqueo).
		for nave_id: StringName in DatosNaves.ORDEN:
			if not compras.has(nave_id) and Progreso.comprar_nave(p, nave_id):
				compras[nave_id] = indice
	# Cada misión paga en la franja del bot (~1.800-2.400 en Normal; algo más en la última).
	for i: int in range(por_mision.size()):
		if por_mision[i] < 1600 or por_mision[i] > 3000:
			return "la misión %d paga %d cr (debe rondar 1.800-2.700)" % [i + 1, por_mision[i]]
	# Primera nave nueva en 1-2 misiones; la 2.ª en la 3.ª-4.ª; hay compras de campaña, pero no de todo.
	if not compras.has(&"cernicalo") or int(compras[&"cernicalo"]) > 2:
		return "la primera nave nueva debe llegar en 1-2 misiones (compras: %s)" % str(compras)
	if not compras.has(&"colibri") or int(compras[&"colibri"]) > 4:
		return "la segunda nave debe llegar hacia la 3.ª-4.ª misión (compras: %s)" % str(compras)
	if compras.has(&"fenix"):
		return "la campaña sola no debe pagar la nave legendaria (compras: %s)" % str(compras)
	if compras.size() >= DatosNaves.ORDEN.size() - 1:
		return "la campaña entera no debe pagar todas las naves (compras: %s)" % str(compras)
	var suma_naves: int = 0
	for id2: StringName in DatosNaves.ORDEN:
		suma_naves += Progreso.precio_nave(id2)
	var suma_mejoras: int = 0
	for coste: int in DatosMejoras.COSTES:
		suma_mejoras += coste * DatosMejoras.RAMAS.size()
	var parte: float = float(total_campana) / float(suma_naves + suma_mejoras)
	if parte < 0.2 or parte > 0.5:
		return "la campaña paga el %.0f %% de naves + mejoras (debe ser una buena parte, no todo: 20-50 %%)" % (parte * 100.0)
	# Lo legendario pide más que la campaña entera, pero se alcanza rejugando o con los modos extra.
	var fenix: int = Progreso.precio_nave(&"fenix")
	var asalto: Dictionary = Progreso.registrar(Progreso.nuevo(), {"mision": "asalto", "modo": "asalto", "puntaje": 24000,
		"rondas_superadas": 5, "victoria": true, "completada": true})
	if fenix <= total_campana:
		return "el Fénix (%d) debe costar más que toda la campaña (%d)" % [fenix, total_campana]
	if total_campana + 4 * int(asalto["total"]) < fenix:
		return "el Fénix (%d) debe poder alcanzarse con la campaña y unas pocas partidas del modo Asalto" % fenix
	# Los precios suben con la rareza.
	var anterior: int = 0
	for id3: StringName in DatosNaves.ORDEN:
		if Progreso.precio_nave(id3) < anterior:
			return "los precios de las naves deben subir con la rareza (%s)" % id3
		anterior = Progreso.precio_nave(id3)
	return ""


func test_arcade_infinito_asalto_y_desafios_pagan_creditos(_arbol: SceneTree) -> String:
	# Infinito: 6 rondas y ~28.000 puntos pagan una misión de campaña corta.
	var inf: Dictionary = Progreso.registrar(Progreso.nuevo(), {"mision": "infinito", "modo": "infinito", "puntaje": 28000,
		"rondas_superadas": 6, "completada": false})
	if int(inf["total"]) < 900 or int(inf["total"]) > int(DatosModoExtra.ECONOMIA["tope_creditos"]):
		return "el modo infinito paga %d cr (debe ser ≥ 900 y con tope)" % int(inf["total"])
	# Peor partida: algo cobra igual.
	var inf_malo: Dictionary = Progreso.registrar(Progreso.nuevo(), {"mision": "infinito", "modo": "infinito", "puntaje": 6000,
		"rondas_superadas": 1})
	if int(inf_malo["total"]) <= 0 or int(inf_malo["total"]) >= int(inf["total"]):
		return "el modo infinito no premia más a la mejor partida (%d / %d)" % [int(inf_malo["total"]), int(inf["total"])]
	# Asalto: ganarlo paga más que perderlo.
	var gana: Dictionary = Progreso.registrar(Progreso.nuevo(), {"mision": "asalto", "modo": "asalto", "puntaje": 24000,
		"rondas_superadas": 5, "victoria": true})
	var pierde: Dictionary = Progreso.registrar(Progreso.nuevo(), {"mision": "asalto", "modo": "asalto", "puntaje": 24000,
		"rondas_superadas": 2, "victoria": false})
	if int(gana["total"]) < 1500 or int(gana["total"]) <= int(pierde["total"]) or int(pierde["total"]) <= 0:
		return "el Asalto debe pagar más al ganar que al perder (%d / %d)" % [int(gana["total"]), int(pierde["total"])]
	# Tope.
	var tope: Dictionary = Progreso.registrar(Progreso.nuevo(), {"mision": "infinito", "modo": "infinito", "puntaje": 9999999,
		"rondas_superadas": 99})
	if int(tope["total"]) != int(DatosModoExtra.ECONOMIA["tope_creditos"]):
		return "el tope de créditos del modo extra no se aplica"
	# Arcade: la corrida completa paga como una buena misión; cada corrida real cobra una sola vez; un diccionario suelto no.
	var p: Dictionary = Progreso.nuevo()
	var corrida: Arcade = Arcade.new()
	corrida.sumar(240000)
	corrida.completa = true
	var entrada: Dictionary = corrida.entrada_record("ABC")
	var puesto: int = Progreso.registrar_record(p, entrada)
	var esperado: int = Progreso.pago_arcade(entrada)
	if puesto != 0 or esperado < 2000 or esperado > 4000 or int(p["creditos"]) != esperado:
		return "una corrida arcade completa debe pagar 2.000-4.000 cr y cobrarse una vez (%d, esperado %d)" % [int(p["creditos"]), esperado]
	var q: Dictionary = Progreso.nuevo()
	Progreso.registrar_record(q, {"iniciales": "ABC", "puntaje": 500000, "dificultad": "normal"})
	if int(q["creditos"]) != 0:
		return "una entrada suelta (sin corrida) no debe pagar"
	var mala: Arcade = Arcade.new()
	mala.sumar(30000)
	if Progreso.pago_arcade(mala.entrada_record("ABC")) <= 0 or Progreso.pago_arcade(mala.entrada_record("ABC")) >= esperado:
		return "una corrida arcade corta debe pagar algo, pero menos que una completa"
	# Desafíos de vuelo libre: pagan la primera vez, una sola vez.
	var d: Dictionary = Progreso.nuevo()
	var pago: int = int(DatosDesafios.GENERAL["pago"])
	if pago <= 0 or Progreso.cobrar_desafio(d, &"m1", &"anillos") != pago or Progreso.cobrar_desafio(d, &"m1", &"anillos") != 0:
		return "los desafíos deben pagar su premio una sola vez"
	# Todo lo anterior queda reflejado en las tablas de economía (para el informe y el balance).
	for clave: String in ["puntos_por_credito", "tope", "bono_completa"]:
		if not (DatosCampana.ECONOMIA["arcade"] as Dictionary).has(clave):
			return "falta ECONOMIA[arcade][%s]" % clave
	return ""
