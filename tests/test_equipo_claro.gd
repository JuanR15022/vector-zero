extends RefCounted
## v1.2 · "Mando, hangar, armas y radar claros": rareza y estilo de naves y pilotos, siluetas propias de las naves (sin cambiar
## colisión ni números), barras comparadas en el hangar, dónde se consigue cada arma, comparación ▲▼ con lo equipado (hangar y
## tienda), tarjeta de arma obtenida (HUD y resultados) y radar/mapa (altura, borde de zona, norte, destinos).

const Base: GDScript = preload("res://tests/test_enemigos.gd")

const CLAVES_NUEVAS: Array[String] = ["ESTILO_NAVE_VECTOR", "ESTILO_NAVE_CERNICALO", "ESTILO_NAVE_BASTION", "ESTILO_PILOTO_MATEO",
	"ESTILO_PILOTO_CLARA", "ESTILO_PILOTO_KRANE", "ESTILO_PILOTO_VALERIA", "HANGAR_ESTILO", "HANGAR_ESTILO_REC", "HANGAR_PILOTO_PASIVO",
	"HANGAR_PILOTO_ACTIVA", "HANGAR_PILOTO_BOTON", "HANGAR_DESBLOQUEO", "STAT_ARMAMENTO", "CMP_DANO", "CMP_CADENCIA", "CMP_ALCANCE",
	"CMP_DPS", "CMP_RADIO", "CMP_VELOCIDAD", "CMP_GIRO", "CMP_FRENTE", "HALLAZGO_SECRETO", "HALLAZGO_TIENDA", "ARMA_TARJETA_TITULO",
	"ARMA_TARJETA_EQUIPAR", "PILOTO_HAB_VALERIA_BOTON", "RES_ARMAS_OBTENIDAS", "RADAR_NORTE", "RADAR_LEY_ENEMIGO", "RADAR_LEY_OBJETIVO",
	"RADAR_LEY_PORTAL", "RADAR_LEY_COMERCIANTE", "RADAR_LEY_ALIADO", "RADAR_LEY_ALTURA", "RADAR_LEY_LIMITE", "RADAR_LEY_NORTE",
	"RADAR_LEY_PASAJE", "RADAR_LEY_JUGADOR", "PAUSA_MAPA", "HUD_DESTINO_OBJETIVO", "HUD_DESTINO_PORTAL"]


func _guardar() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "progreso": (Guardado.datos["progreso"] as Dictionary).duplicate(true),
		"modo": Juego.modo}
	Guardado.persistir = false
	return estado


func _restaurar(estado: Dictionary) -> void:
	Guardado.datos["progreso"] = estado["progreso"]
	Juego.modo = estado["modo"]
	Guardado.persistir = bool(estado["persistir"])
	Sonido.parar_musica(0.0)


func test_textos_nuevos_en_es_y_en(_arbol: SceneTree) -> String:
	var claves: Dictionary = {}
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	if archivo == null:
		return "no se pudo leer textos.csv"
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3 and not fila[1].is_empty() and not fila[2].is_empty():
			claves[fila[0]] = true
	archivo.close()
	for clave: String in CLAVES_NUEVAS:
		if not claves.has(clave):
			return "falta en textos.csv (es y en): %s" % clave
	return ""


func test_rareza_y_estilo_coherentes(_arbol: SceneTree) -> String:
	var anterior: int = -1
	for id: StringName in DatosNaves.ORDEN:
		var f: Dictionary = DatosNaves.FICHAS[id]
		if not f.has("rareza") or not f.has("estilo") or not StringName(f["rareza"]) in DatosRareza.RAREZAS_ORDEN:
			return "nave %s sin rareza o estilo válidos" % id
		if TranslationServer.translate(String(f["estilo"])) == String(f["estilo"]):
			return "falta el texto de estilo de %s" % id
		var orden: int = int(DatosRareza.rareza(StringName(f["rareza"]))["orden"])
		if orden < anterior:
			return "la rareza de las naves no sube con lo difícil de desbloquearlas (%s)" % id
		anterior = orden
	if FichaEquipo.rareza_nave(&"vector") != &"comun" or int(DatosRareza.rareza(FichaEquipo.rareza_nave(&"bastion"))["orden"]) < 2:
		return "la Albatros debe ser común y la Bastión épica o más"
	anterior = -1
	for pid: StringName in DatosPilotos.ORDEN:
		var fp: Dictionary = DatosPilotos.ficha(pid)
		if not fp.has("rareza") or not fp.has("estilo") or TranslationServer.translate(String(fp["estilo"])) == String(fp["estilo"]):
			return "piloto %s sin rareza o estilo" % pid
		var orden_p: int = int(DatosRareza.rareza(StringName(fp["rareza"]))["orden"])
		if orden_p < anterior:
			return "la rareza de los pilotos no sube con su precio (%s)" % pid
		anterior = orden_p
	if FichaEquipo.rareza_piloto(&"mateo") != &"comun" or FichaEquipo.rareza_piloto(&"valeria") != &"legendaria":
		return "Mateo debe ser común (gratis) y Valeria legendaria (la más cara)"
	return ""


func test_siluetas_propias_sin_cambiar_colision_ni_numeros(arbol: SceneTree) -> String:
	var cajas: Dictionary = {}
	for id: StringName in DatosNaves.ORDEN:
		var visual: Node3D = Modelos.visual_nave(id)
		var tiene_piezas: bool = visual.get_node_or_null("Piezas") != null
		if id != &"vector" and not tiene_piezas:
			visual.free()
			return "%s no añade piezas a su silueta" % id
		if id == &"vector" and tiene_piezas:
			visual.free()
			return "la Albatros debe ser el modelo base"
		if tiene_piezas:
			var piezas: MeshInstance3D = visual.get_node("Piezas") as MeshInstance3D
			if piezas.mesh == null or piezas.mesh.get_surface_count() < 1 or not piezas.get_surface_override_material(0) is ShaderMaterial:
				visual.free()
				return "%s: las piezas no tienen malla o material de pintura" % id
			if not piezas in (visual.get_meta(&"mallas", []) as Array):
				visual.free()
				return "%s: las piezas no están en las mallas que pintan y destellan" % id
		# En el árbol (como en el hangar) para medir con las transformaciones reales.
		arbol.root.add_child(visual)
		var caja: AABB = Hangar._caja_modelo(visual)
		cajas[id] = caja
		arbol.root.remove_child(visual)
		visual.queue_free()
		await arbol.process_frame
	var v: Vector3 = (cajas[&"vector"] as AABB).size
	for id: StringName in [&"cernicalo", &"bastion"]:
		var s: Vector3 = (cajas[id] as AABB).size
		if s.is_equal_approx(v) or (s - v).length() < 0.3:
			return "la silueta de %s es casi idéntica a la de la Albatros" % id
	if (cajas[&"cernicalo"] as AABB).size.is_equal_approx((cajas[&"bastion"] as AABB).size):
		return "el Cernícalo y la Bastión tienen la misma silueta"
	# Ningún número de vuelo ni la colisión cambian: el radio es el de siempre.
	for id: StringName in DatosNaves.ORDEN:
		if float(DatosNaves.nave(id)["radio_colision"]) != 1.4:
			return "cambió la colisión de %s" % id
	return ""


func test_estadisticas_y_comparacion_de_naves(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	var filas: Array[Dictionary] = FichaEquipo.comparar_nave(&"bastion", &"vector", p)
	if filas.size() != 5:
		return "las barras de la nave deben ser 5 (casco, escudo, velocidad, giro, armamento)"
	for f: Dictionary in filas:
		var clave: String = String(f["clave"])
		var s: int = int(f["signo"])
		# La Bastión: más casco/escudo/daño; menos velocidad y giro.
		if clave in ["vida", "escudo"] and s <= 0:
			return "la Bastión debería ganar en %s" % clave
		if clave in ["velocidad", "giro"] and s >= 0:
			return "la Bastión debería perder en %s" % clave
	for f2: Dictionary in FichaEquipo.comparar_nave(&"vector", &"vector", p):
		if int(f2["signo"]) != 0 or not String(f2["delta"]).is_empty():
			return "la nave equipada no se compara consigo misma"
	if FichaEquipo.texto_delta(10.0, 10.0) != "=" or not FichaEquipo.texto_delta(12.0, 10.0).begins_with("▲") \
			or not FichaEquipo.texto_delta(8.0, 10.0).begins_with("▼"):
		return "las flechas de comparación no son ▲ ▼ ="
	if FichaEquipo.color_signo(1) != TemaUI.VERDE or FichaEquipo.color_signo(-1) != TemaUI.ROJO:
		return "las flechas deben ser verdes (mejor) y rojas (peor)"
	return ""


func test_donde_se_consigue_cada_arma(_arbol: SceneTree) -> String:
	var n: int = 0
	for id: StringName in DatosRareza.ORDEN:
		var def: Dictionary = DatosRareza.arma(id)
		var texto: String = FichaEquipo.donde_se_consigue(id)
		var de_serie: bool = int(def.get("precio", 0)) <= 0 and DatosRareza.desbloqueo(id).is_empty()
		if de_serie:
			continue
		n += 1
		if texto.is_empty():
			return "%s bloqueada sin decir dónde se consigue" % id
		for crudo: String in ["COND_", "HALLAZGO_", "%d", "%s", "ARMA_"]:
			if texto.contains(crudo):
				return "%s: el texto de dónde se consigue tiene claves o marcas sin resolver (%s): %s" % [id, crudo, texto]
	if n != 10:
		return "se esperaban 10 armas con origen (las 2 de serie no) y hay %d" % n
	# El botín de secreto se nombra (el pulso de rebote sale en un secreto de la M1).
	if not FichaEquipo.donde_se_consigue(&"pulso_rebote").contains(TranslationServer.translate(String(DatosCampana.ficha(&"m1")["nombre"]))):
		return "no dice en qué misión está el secreto del pulso de rebote"
	return ""


func test_comparacion_de_armas(_arbol: SceneTree) -> String:
	var datos: Dictionary = DatosNaves.nave(&"vector")
	for fila: Dictionary in FichaEquipo.comparar_arma(&"laser_estandar", &"laser_estandar", datos):
		if int(fila["signo"]) != 0 or not String(fila["delta"]).is_empty():
			return "el arma equipada no lleva flechas"
	var filas: Array[Dictionary] = FichaEquipo.comparar_arma(&"escopeta_plasma", &"laser_estandar", datos)
	var por_clave: Dictionary = {}
	for f: Dictionary in filas:
		por_clave[String(f["clave"])] = f
	for clave: String in ["CMP_DANO", "CMP_CADENCIA", "CMP_ALCANCE", "CMP_DPS"]:
		if not por_clave.has(clave):
			return "falta %s en la comparación de primarias" % clave
	if int((por_clave["CMP_ALCANCE"] as Dictionary)["signo"]) != -1 or not String((por_clave["CMP_ALCANCE"] as Dictionary)["delta"]).begins_with("▼"):
		return "la escopeta (145 m) debe tener ▼ de alcance frente al láser (260 m)"
	if int((por_clave["CMP_DANO"] as Dictionary)["signo"]) != -1:
		return "la escopeta debe tener ▼ de daño por haz"
	# Igual: la ráfaga alcanza lo mismo que el láser de serie.
	var rafaga: Array[Dictionary] = FichaEquipo.comparar_arma(&"canon_rafaga", &"laser_estandar", datos)
	var igual: bool = false
	for f2: Dictionary in rafaga:
		if String(f2["clave"]) == "CMP_ALCANCE" and String(f2["delta"]) == "=":
			igual = true
	if not igual:
		return "el alcance igual debe mostrarse con ="
	var bb: String = FichaEquipo.bbcode_comparacion(&"canon_nova", &"laser_estandar", datos)
	if not bb.contains("[color=#") or not (bb.contains("▲") or bb.contains("▼")):
		return "la comparación en BBCode no trae flechas de color: %s" % bb
	# Secundarias: otra familia de estadísticas, sin mezclar con primarias.
	var mina: Array[Dictionary] = FichaEquipo.comparar_arma(&"mina_gravedad", &"misil_estandar", datos)
	if mina.size() != 4 or String(mina[0]["clave"]) != "CMP_DANO":
		return "las secundarias comparan daño, radio, velocidad y giro"
	return ""


func test_progreso_de_desbloqueo(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	var texto: String = FichaEquipo.progreso_condicion(p, {"platas": 6})
	if not texto.contains("(0/6)"):
		return "debe mostrar el progreso 0/6 de las platas: %s" % texto
	for m: String in ["m1", "m2", "m3"]:
		Progreso.ficha(p, StringName(m))["medalla"] = "plata"
	texto = FichaEquipo.progreso_condicion(p, {"platas": 6})
	if not texto.contains("(3/6)"):
		return "debe mostrar 3/6 con tres platas: %s" % texto
	var dos: String = FichaEquipo.progreso_condicion(p, DatosNaves.FICHAS[&"cernicalo"]["desbloqueo"] as Dictionary)
	if not dos.contains(TranslationServer.translate("COND_O")) or not dos.contains("(3/3)"):
		return "Cernícalo: dos condiciones, con el progreso de las platas (3/3): %s" % dos
	return ""


func test_hangar_muestra_rareza_estilo_barras_y_pilotos(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	var p: Dictionary = Progreso.nuevo()
	p["creditos"] = 100000
	Guardado.datos["progreso"] = p
	var hangar: Hangar = Hangar.new()
	arbol.root.add_child(hangar)
	await arbol.process_frame
	var error: String = ""
	for id: StringName in DatosNaves.ORDEN:
		var fila: Array = hangar._naves_filas[id] as Array
		var barras: Array = fila[3] as Array
		if barras.size() != 5:
			error = "la fila de %s no tiene 5 barras" % id
			break
		for par: Variant in barras:
			if (((par as Array)[0]) as ProgressBar).value <= 0.0:
				error = "barra a cero en %s" % id
	if error.is_empty():
		var bastion: Array = hangar._naves_filas[&"bastion"] as Array
		var cond: Label = bastion[1] as Label
		if not cond.visible or not cond.text.contains("0/18"):
			error = "la Bastión bloqueada debe mostrar su progreso de núcleos (0/18): %s" % cond.text
		var delta: Label = (((bastion[3] as Array)[0]) as Array)[1] as Label
		if not delta.text.begins_with("▲"):
			error = "la Bastión (casco) debe verse ▲ frente a la Albatros equipada"
		var propia: Label = (((hangar._naves_filas[&"vector"] as Array)[3] as Array)[0] as Array)[1] as Label
		if error.is_empty() and not propia.text.is_empty():
			error = "la nave equipada no lleva flechas"
	# Armas: las 12 filas con comparación; las bloqueadas dicen dónde se consiguen.
	if error.is_empty():
		for aid: StringName in DatosRareza.ORDEN:
			var fa: Array = hangar._armas_filas[aid] as Array
			var cmp: RichTextLabel = fa[3] as RichTextLabel
			if cmp.text.is_empty():
				error = "%s sin comparación en el hangar" % aid
				break
			var cond_a: Label = fa[0] as Label
			if cond_a.visible and (cond_a.text.is_empty() or cond_a.text.contains("%")):
				error = "%s: texto de hallazgo mal: %s" % [aid, cond_a.text]
				break
	# Pilotos: rasgo, habilidad con su botón, estilo recomendado, rareza.
	if error.is_empty():
		var pilotos: Array[Node] = hangar.find_children("*", "IconosEntrada", true, false)
		if pilotos.size() < DatosPilotos.ORDEN.size():
			error = "cada piloto debe mostrar su botón de habilidad"
		var valeria: Array = hangar._pilotos_filas[&"valeria"] as Array
		if not (valeria[0] as Label).text.contains("0/6"):
			error = "Valeria bloqueada debe mostrar el progreso de platas 0/6: %s" % (valeria[0] as Label).text
	arbol.root.remove_child(hangar)
	hangar.free()
	_restaurar(estado)
	return error


func test_visor_cambia_con_la_nave(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	var p: Dictionary = Progreso.nuevo()
	p["creditos"] = 1
	Guardado.datos["progreso"] = p
	var hangar: Hangar = Hangar.new()
	arbol.root.add_child(hangar)
	await arbol.process_frame
	var error: String = ""
	var antes: AABB = Hangar._caja_modelo(hangar._modelo_nave) if hangar._modelo_nave != null else AABB()
	hangar._previsualizar_nave(&"bastion")
	if hangar._nave_visor != &"bastion" or hangar._modelo_nave == null or hangar._modelo_nave.get_node_or_null("Piezas") == null:
		error = "el visor no muestra la Bastión al darle el foco a su fila"
	elif Hangar._caja_modelo(hangar._modelo_nave).size.is_equal_approx(antes.size):
		error = "la silueta de la vista previa es igual a la equipada"
	hangar._mostrar_tab(&"mejoras")
	if error.is_empty() and hangar._nave_visor != &"vector":
		error = "al salir de la pestaña Naves el visor debe volver a la nave equipada"
	arbol.root.remove_child(hangar)
	hangar.free()
	_restaurar(estado)
	return error


func test_tienda_compara_con_lo_equipado(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	var mision: Mision = Base.crear_mision(arbol)
	mision.cartera = Progreso.nuevo()
	mision.cartera["creditos"] = 10000
	var tienda: TiendaUI = TiendaUI.new()
	arbol.root.add_child(tienda)
	var comerciante: Comerciante = mision.agregar_comerciante(mision.nave.global_position, 80.0)
	# Dos armas seguras en la oferta para no depender del azar.
	comerciante.ofertas = [DatosTienda.generar_ofertas(Juego.rng, mision.cartera)[0]]
	comerciante.ofertas.append({"tipo": &"arma", "id": &"canon_nova", "nombre": "ARMA_CANON_NOVA", "desc": "ARMA_DESC_CANON_NOVA",
		"precio": 100, "rareza": &"legendaria", "color": DatosRareza.color_rareza(&"legendaria"), "comprada": false})
	tienda.abrir(mision, comerciante)
	await arbol.process_frame
	var error: String = ""
	var comparaciones: Array[Node] = tienda._raiz.find_children("Comparacion", "RichTextLabel", true, false)
	var armas: int = 0
	for o: Dictionary in comerciante.ofertas:
		if StringName(o["tipo"]) == &"arma":
			armas += 1
	if comparaciones.size() != armas or armas == 0:
		error = "cada arma de la tienda debe traer su comparación (%d de %d)" % [comparaciones.size(), armas]
	elif not (comparaciones[comparaciones.size() - 1] as RichTextLabel).text.contains("▲"):
		error = "el cañón nova debe mostrar alguna ▲ frente al láser de serie: %s" % (comparaciones[comparaciones.size() - 1] as RichTextLabel).text
	tienda.cerrar()
	arbol.paused = false
	arbol.root.remove_child(tienda)
	tienda.free()
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_tarjeta_de_arma_en_hud_y_resultados(arbol: SceneTree) -> String:
	var estado: Dictionary = _guardar()
	Juego.modo = &"campana"
	Juego.dificultad = &"normal"
	Juego.nave_elegida = &"vector"
	var mision: Mision = Mision.new()
	mision.id_mision = &"jefe_j1"
	mision.control = ControlFuente.new()
	mision.con_hud = true
	mision.semilla = 3
	arbol.root.add_child(mision)
	var error: String = ""
	var hud: Hud = mision.hud
	if hud == null:
		Base.cerrar(arbol, mision)
		_restaurar(estado)
		return "sin HUD"
	if not mision.hallar_arma(&"lanza_perforante", mision.nave.global_position):
		error = "no se pudo hallar el arma"
	hud._process(0.05)
	var tarjeta: Node = hud.get_node_or_null("TarjetaArmaHallada")
	if error.is_empty() and tarjeta == null:
		error = "el HUD no muestra la tarjeta del arma hallada"
	elif error.is_empty():
		var textos: String = ""
		for l: Node in tarjeta.find_children("*", "Label", true, false):
			textos += (l as Label).text + " | "
		for esperado: String in [TranslationServer.translate("ARMA_LANZA_PERFORANTE"), TranslationServer.translate("RAREZA_EPICA"),
				TranslationServer.translate("ARMA_TARJETA_EQUIPAR")]:
			if not textos.to_upper().contains(esperado.to_upper()):
				error = "la tarjeta no dice %s: %s" % [esperado, textos]
	hud._process(0.05)
	if error.is_empty() and hud.find_children("TarjetaArmaHallada", "HBoxContainer", false, false).size() != 1:
		error = "la tarjeta debe crearse una sola vez por arma"
	Base.cerrar(arbol, mision)
	if error.is_empty():
		var res: Resultados = Resultados.new()
		arbol.root.add_child(res)
		res.mostrar({"mision": "m1", "completada": true, "puntaje": 100, "medalla": "bronce", "desglose": {},
			"armas_halladas": ["canon_nova", "haz_arco"]}, {}, "")
		if not res._armas_caja.visible or res._armas_caja.get_child_count() < 3:
			error = "resultados no lista las armas obtenidas (título + 2 tarjetas)"
		res.mostrar({"mision": "m1", "completada": true, "puntaje": 100, "medalla": "bronce", "desglose": {}}, {}, "")
		if error.is_empty() and res._armas_caja.visible:
			error = "resultados sin armas no debe mostrar la lista"
		arbol.root.remove_child(res)
		res.free()
	_restaurar(estado)
	return error


func test_radar_funciones_puras(_arbol: SceneTree) -> String:
	if RadarHud.altura(100.0) != 1 or RadarHud.altura(-100.0) != -1 or RadarHud.altura(10.0) != 0:
		return "la altura relativa no distingue encima/debajo/a su altura"
	# Norte: con la nave mirando al norte (-Z) el norte está arriba del radar; mirando al este, a la izquierda.
	var n0: Vector2 = RadarHud.norte(Basis.IDENTITY)
	if not n0.is_equal_approx(Vector2(0.0, -1.0)):
		return "el norte debería quedar arriba del radar con la nave mirando al norte: %s" % n0
	var este: Basis = Basis(Vector3.UP, -PI * 0.5)
	var n1: Vector2 = RadarHud.norte(este.inverse())
	if n1.x >= -0.9:
		return "con la nave mirando al este el norte debe ir a la izquierda: %s" % n1
	if RadarHud.norte(Basis(Vector3.RIGHT, PI * 0.5).inverse()) != Vector2.ZERO:
		return "mirando en vertical el norte no se distingue y no debe dibujarse"
	# Límite de zona: esfera y caja.
	var esfera: Limites = Limites.new(Vector3(10, 0, 10), 300.0)
	for i: int in range(8):
		if not is_equal_approx(RadarHud.punto_limite(esfera, i, 8).distance_to(esfera.centro), 300.0):
			return "los puntos del borde de la esfera no están a su radio"
	var caja: Limites = Limites.de_caja(Vector3.ZERO, Basis.IDENTITY, Vector3(400, 100, 200), 0.85, 1.35)
	for i2: int in range(16):
		var q: Vector3 = RadarHud.punto_limite(caja, i2, 16)
		if absf(absf(q.x) - 200.0) > 0.01 and absf(absf(q.z) - 100.0) > 0.01:
			return "el punto %d del borde de la caja no está sobre su perímetro: %s" % [i2, q]
	# Colores de bando: el actual si Ajustes no lo ofrece; si lo ofrece, el suyo.
	var def: Color = Color(1, 0, 0)
	var col: Color = RadarHud.color_bando(&"enemigo", def)
	if not Ajustes.has_method(&"color_bando") and col != def:
		return "sin Ajustes.color_bando debe devolver el color actual"
	return ""


func test_destinos_y_mapa_de_la_zona(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var error: String = ""
	if not MapaZona.disponible(mision):
		error = "la zona de jefe es libre y debería tener mapa"
	var arena: TramoArena = mision.tramo_actual as TramoArena
	if error.is_empty() and arena == null:
		error = "no hay tramo de arena"
	if error.is_empty():
		var portal: MeshInstance3D = MeshInstance3D.new()
		arbol.root.add_child(portal)
		portal.global_position = mision.nave.global_position + Vector3(0, 40, -300)
		var previo_portal: MeshInstance3D = arena.portal
		var previo_activo: bool = arena.portal_activo
		arena.portal = portal
		arena.portal_activo = true
		var destinos: Array[Dictionary] = RadarHud.destinos_zona(mision)
		var hay_portal: bool = false
		for d: Dictionary in destinos:
			if StringName(d["tipo"]) == &"portal" and (d["pos"] as Vector3).is_equal_approx(portal.global_position):
				hay_portal = true
		if not hay_portal:
			error = "el portal de salida activo debe estar entre los destinos del marcador en pantalla"
		var marcas: Array[Dictionary] = MapaZona.marcas(mision)
		var tipos: Dictionary = {}
		for m: Dictionary in marcas:
			tipos[StringName(m["tipo"])] = true
		if error.is_empty() and (not tipos.has(&"jugador") or not tipos.has(&"portal")):
			error = "el mapa debe llevar a tu nave y al portal: %s" % str(tipos.keys())
		arena.portal = previo_portal
		arena.portal_activo = previo_activo
		arbol.root.remove_child(portal)
		portal.free()
	if error.is_empty() and MapaZona.extension(mision.limites) <= 1.0:
		error = "la extensión del mapa no cubre la zona"
	Base.cerrar(arbol, mision)
	return error


func test_pausa_con_mapa_y_dibujo_sin_errores(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	Efectos.mision_actual = mision
	var pausa: Pausa = Pausa.new()
	arbol.root.add_child(pausa)
	await arbol.process_frame
	pausa.abrir(false)
	await arbol.process_frame
	var error: String = ""
	if not pausa._mapa.visible:
		error = "la pausa en una zona libre debe mostrar el mapa"
	else:
		# Dibujo real del mapa (en headless el lienzo ejecuta _draw igualmente).
		pausa._mapa.queue_redraw()
		await arbol.process_frame
	pausa.cerrar()
	arbol.root.remove_child(pausa)
	pausa.free()
	arbol.paused = false
	Efectos.mision_actual = null
	Base.cerrar(arbol, mision)
	return error
