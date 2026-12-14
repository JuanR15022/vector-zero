extends RefCounted
## Habilidades de Mateo: identidad del piloto y textos, compatibilidad del guardado, compra y desbloqueo,
## pasivos, activación, enfriamiento y datos para el HUD.

const Base: GDScript = preload("res://tests/test_enemigos.gd")


func test_nombres_de_habilidades_en_es_y_en(_arbol: SceneTree) -> String:
	var nombres: Dictionary = {
		&"mateo": ["Instinto de Cero-1", "Zero-1 Instinct"],
		&"clara": ["Kit de campo de Clara", "Clara's Field Kit"],
		&"krane": ["Maniobras Águila Negra", "Black Eagle Maneuvers"],
		&"valeria": ["Insignia de mando del Faro", "Faro Command Insignia"],
	}
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	if archivo == null:
		return "no se pudo leer textos.csv"
	var filas: Dictionary = {}
	var termino: RegEx = RegEx.create_from_string("(?i)\\b(?:pilotos?|pilots?)\\b")
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() < 3 or not (fila[0].begins_with("PILOTO_") or fila[0].begins_with("ESTILO_PILOTO_")):
			continue
		if fila[1].is_empty() or fila[2].is_empty() or termino.search(fila[1]) != null or termino.search(fila[2]) != null:
			return "texto incompleto o referencia a un piloto equipable en %s" % fila[0]
		filas[fila[0]] = [fila[1], fila[2]]
	for id: StringName in DatosPilotos.ORDEN:
		if filas.get(DatosPilotos.ficha(id)["nombre"]) != nombres.get(id):
			return "nombre de habilidad inesperado en es/en: %s" % id
	return ""


func test_hangar_hud_y_ranuras_muestran_a_mateo(arbol: SceneTree) -> String:
	var progreso_anterior: Dictionary = Guardado.datos["progreso"]
	var persistir: bool = Guardado.persistir
	var locale: String = TranslationServer.get_locale()
	Guardado.persistir = false
	TranslationServer.set_locale("es")
	var progreso: Dictionary = Progreso.nuevo()
	progreso["creditos"] = 1
	progreso["pilotos"] = ["mateo", "clara", "krane", "valeria"]
	Guardado.datos["progreso"] = progreso
	var hangar: Hangar = Hangar.new()
	var selector: SelectorRanuras = SelectorRanuras.new()
	var mision: Mision = Base.crear_mision(arbol)
	arbol.root.add_child(hangar)
	arbol.root.add_child(selector)
	var error: String = ""
	for id: StringName in DatosPilotos.ORDEN:
		hangar._accion_piloto(id)
		selector._enfocar(Guardado.ranura)
		for pantalla: Control in [hangar, selector]:
			var identidad: Node = pantalla.find_child("IdentidadPiloto", true, false)
			if identidad == null:
				error = "%s no presenta al piloto" % pantalla.get_class()
				break
			var nombre: Label = identidad.get_node("Nombre") as Label
			var retrato: TextureRect = identidad.get_node("Retrato") as TextureRect
			if nombre.text != "Tte. Mateo Vega · Cero-1" or retrato.texture == null or retrato.texture.resource_path != "res://assets/retratos/mateo.png":
				error = "identidad de piloto incorrecta con la habilidad %s" % id
				break
		mision.nave.piloto_id = id
		var ranura: Dictionary = PanelesHud.datos_ranura(mision.nave.estado_equipo())
		var piloto: Dictionary = ranura.get("piloto", {}) as Dictionary
		if error.is_empty() and (TranslationServer.translate(piloto.get("nombre", "")) != "Tte. Mateo Vega · Cero-1"
				or piloto.get("retrato") != "res://assets/retratos/mateo.png"):
			error = "identidad de piloto incorrecta en el HUD con la habilidad %s" % id
		if not error.is_empty():
			break
	hangar.queue_free()
	selector.queue_free()
	Base.cerrar(arbol, mision)
	TranslationServer.set_locale(locale)
	Guardado.datos["progreso"] = progreso_anterior
	Guardado.persistir = persistir
	return error


func test_carga_habilidad_equipada_del_guardado_compatible(_arbol: SceneTree) -> String:
	var guardado: Node = (load("res://src/autoload/guardado.gd") as GDScript).new()
	guardado.set("raiz", "user://pruebas/piloto_v15/")
	guardado.set("persistir", true)
	var ruta: String = guardado.call("ruta_ranura", "1")
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	if archivo == null:
		guardado.free()
		return "no se pudo preparar el guardado de prueba"
	archivo.store_string('{"version":6,"ranura":"1","progreso":{"piloto":"krane","pilotos":["mateo","krane"]}}')
	archivo.close()
	guardado.call("cargar")
	var progreso: Dictionary = (guardado.get("datos") as Dictionary)["progreso"]
	guardado.free()
	if Progreso.piloto_equipado(progreso) != &"krane" or progreso["pilotos"] != ["mateo", "krane"]:
		return "el guardado anterior perdió la habilidad equipada o las adquiridas"
	return ""


func test_fichas(_arbol: SceneTree) -> String:
	if DatosPilotos.ORDEN.size() < 4:
		return "menos de 4 habilidades"
	var activas: Dictionary = {}
	for id: StringName in DatosPilotos.ORDEN:
		var f: Dictionary = DatosPilotos.ficha(id)
		for clave: String in ["nombre", "rasgo", "habilidad", "mentor", "retrato_mentor", "color", "enfriamiento", "duracion", "pasivo", "activa", "efecto", "desbloqueo", "precio"]:
			if not f.has(clave):
				return "%s sin %s" % [id, clave]
		for clave_tr: String in [String(f["nombre"]), String(f["rasgo"]), String(f["habilidad"]), String(f["mentor"])]:
			if TranslationServer.translate(clave_tr) == clave_tr:
				return "falta el texto %s" % clave_tr
		if not ResourceLoader.exists(String(f["retrato_mentor"])):
			return "%s sin retrato del mentor" % id
		if (f["pasivo"] as Dictionary).is_empty():
			return "%s sin rasgo pasivo" % id
		activas[f["activa"]] = true
	if activas.size() != DatosPilotos.ORDEN.size():
		return "hay habilidades repetidas"
	return ""


func test_pasivos(_arbol: SceneTree) -> String:
	var base: Dictionary = DatosNaves.nave(&"vector")
	var krane: Dictionary = DatosPilotos.aplicar_pasivo(base, &"krane")
	if float(krane["velocidad_base"]) <= float(base["velocidad_base"]) or float(krane["laser_dano"]) <= float(base["laser_dano"]):
		return "el rasgo de Krane no sube velocidad y daño"
	var clara: Dictionary = DatosPilotos.aplicar_pasivo(base, &"clara")
	if int(clara["emp_max"]) != int(base["emp_max"]) + 1 or float(clara["escudo_recarga"]) <= float(base["escudo_recarga"]):
		return "el rasgo de Clara no mejora escudo y EMP"
	if DatosPilotos.bono_creditos(&"valeria") <= 1.0 or DatosPilotos.bono_creditos(&"mateo") != 1.0:
		return "el bono de créditos de Valeria no está"
	return ""


func test_desbloqueo_compra_y_nave(_arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	Guardado.persistir = false
	var p: Dictionary = Progreso.nuevo()
	var error: String = ""
	if Progreso.pilotos_desbloqueados(p) != ([&"mateo"] as Array[StringName]):
		error = "no se empieza solo con Mateo"
	Progreso.registrar(p, {"mision": "m2", "modo": "campana", "dificultad": "normal", "completada": true, "puntaje": 0,
		"medalla": "", "insignias": [], "nucleos": [], "secretos": [], "opcionales": [], "rescates": []})
	if error.is_empty() and not &"clara" in Progreso.pilotos_desbloqueados(p):
		error = "completar M2 no desbloquea a Clara"
	p["creditos"] = 1000
	if error.is_empty() and Progreso.comprar_piloto(p, &"krane"):
		error = "compra a Krane sin créditos suficientes"
	p["creditos"] = 5000
	if error.is_empty() and (not Progreso.comprar_piloto(p, &"krane") or Progreso.piloto_equipado(p) != &"krane"):
		error = "no compra ni equipa a Krane"
	# La nave aplica el pasivo del piloto equipado, salvo en arcade (nave base).
	Guardado.datos["progreso"] = p
	var modo: StringName = Juego.modo
	var piloto: StringName = Juego.piloto_elegido
	Juego.piloto_elegido = &""
	Juego.nave_elegida = &"vector"
	Juego.modo = &"campana"
	var con: Dictionary = Juego.datos_nave()
	Juego.modo = &"arcade"
	var sin: Dictionary = Juego.datos_nave()
	if error.is_empty() and float(con["velocidad_base"]) <= float(sin["velocidad_base"]):
		error = "la nave no aplica el rasgo del piloto (o el arcade lo aplica)"
	Juego.modo = modo
	Juego.piloto_elegido = piloto
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return error


func test_habilidades(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var error: String = ""
	nave.piloto_id = &"clara"
	nave.salud.vida = 20.0
	nave.salud.escudo = 0.0
	if not nave.activar_habilidad_piloto() or nave.salud.vida <= 20.0 or nave.salud.escudo < nave.salud.escudo_max:
		error = "la reparación de Clara no cura ni llena el escudo"
	if error.is_empty() and nave.activar_habilidad_piloto():
		error = "la habilidad no respeta el enfriamiento"
	nave.habilidad_cd = 0.0
	nave.piloto_id = &"mateo"
	var nivel: int = nave.equipo.laser
	nave.activar_habilidad_piloto()
	if error.is_empty() and (nave.armas.bono_cadencia_piloto <= 1.0 or nave.equipo.laser <= nivel):
		error = "la sobrecarga de Mateo no sube cadencia y láser"
	nave.habilidad_cd = 0.0
	nave.piloto_id = &"krane"
	nave.vuelo.turbo_barra = 0.0
	nave.activar_habilidad_piloto()
	if error.is_empty() and nave.vuelo.turbo_barra < 1.0:
		error = "el frenesí de Krane no llena el turbo"
	nave.habilidad_cd = 0.0
	nave.piloto_id = &"valeria"
	for i: int in range(6):
		mision.pool_enemigos.disparar(nave.global_position + Vector3(i * 5.0, 0, -30), Vector3(0, 0, 10), 5.0)
	nave.activar_habilidad_piloto()
	if error.is_empty() and mision.pool_enemigos.cantidad_activos() != 0:
		error = "el barrido de Valeria no borra las balas"
	# Al pasar la duración, la cadencia vuelve a la normal.
	nave._actualizar_habilidad(10.0)
	if error.is_empty() and nave.armas.bono_cadencia_piloto != 1.0:
		error = "la habilidad no termina"
	# Automática: Mateo con combo alto y enemigos cerca.
	nave.habilidad_cd = 0.0
	nave.piloto_id = &"mateo"
	mision.marcador.combo = int(DatosPilotos.AUTO["combo"])
	nave._actualizar_habilidad(0.01)
	if error.is_empty() and nave.habilidad_cd <= 0.0:
		error = "la habilidad no se dispara sola con combo alto"
	Base.cerrar(arbol, mision)
	return error


## Botón propio: con el jugador la habilidad no se dispara sola; se dispara al pulsar "habilidad" si está lista
## (y no si está en enfriamiento); el bot (habilidad_auto) la sigue usando sola.
func test_boton_de_habilidad(arbol: SceneTree) -> String:
	var error: String = ""
	var prueba_j: ControlJugador = ControlJugador.new()
	var prueba_b: ControlBot = ControlBot.new()
	var auto_j: bool = prueba_j.habilidad_auto
	var auto_b: bool = prueba_b.habilidad_auto
	prueba_j.free()
	prueba_b.free()
	if auto_j or not auto_b:
		return "ControlJugador debe pedir botón y ControlBot usarla sola"
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var fuente_bot: ControlFuente = nave.control
	var jugador: ControlJugador = ControlJugador.new()
	nave.control = jugador
	nave.piloto_id = &"mateo"
	nave.habilidad_cd = 0.0
	mision.marcador.combo = int(DatosPilotos.AUTO["combo"])
	mision.marcador.ventana = mision.marcador.ventana_base
	nave._actualizar_habilidad(0.01)
	if nave.habilidad_cd > 0.0:
		error = "con el jugador la habilidad se disparó sola"
	# Godot lee el flanco de la acción en el tick de física siguiente a la pulsación.
	await arbol.process_frame
	Input.action_press(&"habilidad")
	await arbol.physics_frame
	await arbol.process_frame
	Input.action_release(&"habilidad")
	if error.is_empty() and nave.habilidad_cd <= 0.0:
		error = "pulsar el botón de habilidad no la activó"
	if error.is_empty() and jugador.habilidad:
		error = "el pulso de habilidad no se consumió"
	# En enfriamiento, pulsar no hace nada.
	var cd: float = nave.habilidad_cd
	jugador.habilidad = true
	nave._physics_process(1.0 / 60.0)
	if error.is_empty() and nave.habilidad_cd > cd:
		error = "la habilidad se reactivó en enfriamiento"
	# El bot (o cualquier fuente con habilidad_auto) la sigue usando sola.
	nave.control = fuente_bot
	nave.habilidad_cd = 0.0
	nave._actualizar_habilidad(0.01)
	if error.is_empty() and nave.habilidad_cd <= 0.0:
		error = "el bot ya no usa la habilidad sola"
	jugador.free()
	Base.cerrar(arbol, mision)
	return error


func test_estado_para_el_hud(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var estado: Dictionary = mision.nave.estado_equipo()
	var error: String = ""
	for clave: String in ["arma_primaria", "arma_primaria_rareza", "arma_primaria_color", "arma_secundaria",
			"arma_secundaria_rareza", "piloto", "piloto_nombre", "piloto_retrato", "habilidad_nombre", "habilidad_lista",
			"habilidad_fraccion", "habilidad_enfriamiento", "habilidad_activa", "bono_dano_temp"]:
		if not estado.has(clave):
			error = "estado_equipo sin %s" % clave
			break
	Base.cerrar(arbol, mision)
	return error


## B-036: el hangar equipa la habilidad en el guardado y "Nueva campaña" limpia las elecciones forzadas.
func test_nueva_campana_no_hereda_habilidad(arbol: SceneTree) -> String:
	var persistir: bool = Guardado.persistir
	var copia: Dictionary = (Guardado.datos["progreso"] as Dictionary).duplicate(true)
	var piloto_antes: StringName = Juego.piloto_elegido
	var modo_antes: StringName = Juego.modo
	Guardado.persistir = false
	var p: Dictionary = Progreso.nuevo()
	(p["pilotos"] as Array).append("valeria")
	Guardado.datos["progreso"] = p
	Juego.piloto_elegido = &""
	var hangar: Hangar = Hangar.new()
	arbol.root.add_child(hangar)
	hangar._accion_piloto(&"valeria")
	var error: String = ""
	if Progreso.piloto_equipado(p) != &"valeria":
		error = "el hangar no equipa la habilidad en el guardado"
	if error.is_empty() and Juego.piloto_elegido != &"":
		error = "el hangar fuerza Juego.piloto_elegido (se arrastra a otras partidas)"
	hangar.queue_free()
	await arbol.process_frame
	Juego.piloto_elegido = &"valeria"
	Juego.arma_primaria = &"canon_nova"
	var flujo: Flujo = Flujo.new()
	arbol.root.add_child(flujo)
	flujo._empezar_campana()
	if error.is_empty() and (Juego.piloto_elegido != &"" or Juego.arma_primaria != &"laser_estandar"):
		error = "Nueva campaña conserva la habilidad o el arma de la partida anterior"
	flujo.queue_free()
	await arbol.process_frame
	Sonido.parar_musica(0.0)
	Juego.limpiar_eleccion()
	Juego.piloto_elegido = piloto_antes
	Juego.modo = modo_antes
	Guardado.datos["progreso"] = copia
	Guardado.persistir = persistir
	return error
