extends Node
## Escaparate de pantallas con VENTANA (pase visual de la fase 9C): monta el juego (src/main.tscn), abre cada pantalla
## con un progreso de muestra en memoria (no toca el guardado), captura PNG y se cierra solo.
## Escena: tools/escaparate_pantallas.tscn. Lo lanza tools/capturas_pantallas.sh:
##   godot --path . --resolution 1280x720 tools/escaparate_pantallas.tscn -- --salida=<carpeta> [--solo=menu,hangar]
## Grupos: menu, extra, hangar, records, otras (selector, opciones, galería, cinemáticas, créditos), mision (comerciante, tienda, HUD con la ranura de habilidad, radio y turbo).

var _salida: String = "res://logs/capturas/pantallas_9c"
var _solo: PackedStringArray = []
var _flujo: Flujo = null


func _ready() -> void:
	call_deferred("_correr")


func _correr() -> void:
	for argumento: String in OS.get_cmdline_user_args():
		if argumento.begins_with("--salida="):
			_salida = argumento.get_slice("=", 1)
		elif argumento.begins_with("--solo="):
			_solo = argumento.get_slice("=", 1).split(",")
	DirAccess.make_dir_recursive_absolute(_salida)
	AudioServer.set_bus_mute(0, true)
	Guardado.persistir = false
	Guardado.datos["progreso"] = _progreso_muestra()
	Juego.modo = &"campana"
	Juego.dificultad = &"normal"
	Juego.nave_elegida = &"vector"
	Dispositivos._cambiar(Dispositivos.TECLADO, 0)
	# Igual que el juego: escena principal (Principal crea el Flujo y abre el menú).
	var principal: Node = (load("res://src/main.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(principal)
	await get_tree().process_frame
	_flujo = principal.get_node("Flujo") as Flujo
	await _esperar(1.6)
	if _toca("menu"):
		await _capturar("01_menu")
		await _pulsar(&"ui_down", 3)
		await _capturar("01b_menu_foco")
	if _toca("extra"):
		_flujo._abrir_selector_extra()
		await _esperar(1.0)
		await _capturar("02_selector_extra")
		await _pulsar(&"ui_right")
		await _capturar("02b_selector_extra_foco")
	if _toca("hangar"):
		await _hangar()
	if _toca("records"):
		_flujo._abrir_records()
		await _esperar(0.8)
		for tabla: StringName in [&"infinito", &"asalto"]:
			_flujo._records.elegir_tabla(tabla)
			await _esperar(0.5)
			await _capturar("04_records_%s" % tabla)
	if _toca("otras"):
		# Resto de pantallas a pantalla completa (comprobación del arreglo de anclas de esta pasada).
		for par: Array in [["09_selector_campana", _flujo._abrir_selector.bind(&"campana")], ["10_opciones", _flujo._abrir_opciones],
				["11_galeria", _flujo._abrir_galeria], ["12_cinematicas", _flujo._abrir_cinematicas], ["13_creditos", _flujo._abrir_creditos]]:
			(par[1] as Callable).call()
			await _esperar(1.2)
			await _capturar(String(par[0]))
	if _toca("mision"):
		await _mision()
	get_tree().quit(0)


func _toca(grupo: String) -> bool:
	return _solo.is_empty() or grupo in _solo


func _hangar() -> void:
	_flujo._abrir_hangar()
	await _esperar(1.2)
	var hangar: Hangar = _flujo._hangar
	for tab: StringName in [&"armas", &"pilotos", &"pinturas"]:
		hangar._mostrar_tab(tab)
		await _esperar(0.5)
		await _capturar("03_hangar_%s" % tab)
	hangar._mostrar_tab(&"armas")
	await _esperar(0.3)
	await _pulsar(&"ui_down", 6)
	await _capturar("03b_hangar_armas_foco")
	# Equipar una épica y comprar una legendaria: destello del color de la rareza a medio camino.
	hangar._accion_arma(&"canon_nova")
	await _esperar(0.08)
	await _capturar("03c_hangar_equipar_epica")
	await _esperar(0.6)
	hangar._accion_arma(&"sable_cuantico")
	await _esperar(0.08)
	await _capturar("03d_hangar_comprar_legendaria")
	await _esperar(0.6)
	hangar._mostrar_tab(&"pilotos")
	await _esperar(0.3)
	hangar._accion_piloto(&"krane")
	await _esperar(0.08)
	await _capturar("03e_hangar_comprar_piloto")
	await _esperar(0.6)


func _mision() -> void:
	_flujo._lanzar(&"m1")
	await _esperar(6.0)
	var mision: Mision = _flujo._mision
	if mision == null or mision.nave == null:
		push_error("capturas_pantallas: la misión no arrancó")
		return
	var nave: Nave = mision.nave
	await _capturar("05_m1_hud_teclado")
	Radio.decir(&"mendez", "RADIO_M1_001", 5.0, DatosRadioGuion.PRIO_JEFE)
	await _esperar(1.6)
	await _capturar("05b_m1_radio_mendez")
	Dispositivos._cambiar(Dispositivos.PLAYSTATION, 0)
	await _esperar(0.3)
	await _capturar("05c_m1_hud_playstation")
	Dispositivos._cambiar(Dispositivos.XBOX, 0)
	await _esperar(0.3)
	await _capturar("05d_m1_hud_xbox")
	Dispositivos._cambiar(Dispositivos.TECLADO, 0)
	# Turbo sostenido: la estela del motor no debe tapar la nave ni la retícula.
	Input.action_press(&"turbo")
	await _esperar(0.9)
	await _capturar("06_m1_turbo")
	await _esperar(0.5)
	await _capturar("06b_m1_turbo")
	Input.action_release(&"turbo")
	# Comerciante delante de la nave: aparición, aviso y nave.
	var donde: Vector3 = nave.global_position + nave.frente() * 150.0 + Vector3.UP * 10.0 + nave.basis_vuelo().x * 25.0
	var comerciante: Comerciante = mision.agregar_comerciante(donde, 30.0)
	await _esperar(0.25)
	await _capturar("07_comerciante_aparece")
	await _esperar(0.6)
	await _capturar("07b_comerciante_aviso")
	# Toma cercana de la nave del comerciante (aspecto del modelo).
	var cerca: Comerciante = mision.agregar_comerciante(nave.global_position + nave.frente() * 110.0 + Vector3.UP * 6.0
		+ nave.basis_vuelo().x * 14.0, 10.0)
	await _esperar(0.9)
	await _capturar("07c_comerciante_cerca")
	mision.quitar_comerciante(cerca)
	mision.abrir_tienda(comerciante)
	await _esperar(0.6)
	await _capturar("08_tienda")
	await _pulsar(&"ui_down", 2)
	await _capturar("08b_tienda_foco")
	var tienda: TiendaUI = _flujo._tienda
	for i: int in range(comerciante.ofertas.size()):
		if StringName(comerciante.ofertas[i].get("tipo", &"")) == &"arma":
			tienda._comprar(i)
			break
	await _esperar(0.06)
	await _capturar("08c_tienda_compra")
	await _esperar(0.8)
	tienda.cerrar()
	await _esperar(0.3)


## Progreso de muestra: créditos para comprar, armas de cada rareza, dos pilotos, pinturas y récords de los modos extra.
func _progreso_muestra() -> Dictionary:
	var p: Dictionary = Progreso.nuevo()
	p["creditos"] = 9400
	p["armas"] = ["laser_estandar", "misil_estandar", "canon_rafaga", "pulso_rebote", "canon_nova", "misil_enjambre"]
	p["arma_primaria"] = "pulso_rebote"
	p["pilotos"] = ["mateo", "clara"]
	p["piloto"] = "clara"
	p["pinturas"] = ["estandar", "ambar", "artico"]
	p["pintura"] = "ambar"
	var iniciales: Array[String] = ["JJR", "VAL", "KRN", "CLR", "MAT", "ZRO", "ACE"]
	for tabla: String in ["records_infinito", "records_asalto"]:
		var lista: Array = []
		for i: int in range(7):
			lista.append({"iniciales": iniciales[i], "puntaje": 184000 - i * 21350, "nave_id": ["vector", "cernicalo", "bastion"][i % 3],
				"ronda": 14 - i * 2 if tabla == "records_infinito" else 5 - i % 5, "completa": i == 0, "dificultad": "normal",
				"fecha_iso": "2026-11-%02dT20:00:00" % (20 + i % 4)})
		p[tabla] = {"normal": lista}
	return p


func _esperar(segundos: float) -> void:
	var fin: int = Time.get_ticks_msec() + int(segundos * 1000.0)
	while Time.get_ticks_msec() < fin:
		# Sin capturar el ratón del usuario mientras corre el escaparate.
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		await get_tree().process_frame


func _pulsar(accion: StringName, veces: int = 1) -> void:
	for _i: int in range(veces):
		var evento: InputEventAction = InputEventAction.new()
		evento.action = accion
		evento.pressed = true
		Input.parse_input_event(evento)
		await get_tree().process_frame
		var suelta: InputEventAction = InputEventAction.new()
		suelta.action = accion
		suelta.pressed = false
		Input.parse_input_event(suelta)
		await _esperar(0.12)


func _capturar(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var imagen: Image = get_tree().root.get_texture().get_image()
	var ruta: String = _salida.path_join(nombre + ".png")
	imagen.save_png(ruta)
	print("captura ", ruta, " ", imagen.get_size())
