extends Node
## Escaparate de TODA la capa de interfaz (fase 13) con ventana: monta el juego real (src/main.tscn) dentro de un
## SubViewport del tamaño pedido (1280×720, 1920×1080 o 2560×1440 exactos aunque la pantalla sea más pequeña; la UI
## se escala igual que en el juego: lienzo base 1920×1080 con stretch canvas_items), abre cada pantalla con un
## progreso de muestra en memoria (no toca el guardado), captura PNG/JPG y se cierra sola.
## Lo lanza tools/capturas_ui.sh:
##   godot --path . --windowed --resolution 960x540 tools/escaparate_ui.tscn -- --salida=<carpeta> --res=2560x1440 [--solo=menu,hud]
## Grupos: menu, selector, carga, briefing, hud, pausa, muerte, resultados, jefe, arcade, libre, opciones, records,
## galeria, cine, creditos.

const BASE_ALTO: float = 1080.0

var _salida: String = "res://logs/capturas/ui13"
var _solo: PackedStringArray = []
var _res: Vector2i = Vector2i(1920, 1080)
var _jpg: bool = false
var _vista: SubViewport = null
var _flujo: Flujo = null


func _ready() -> void:
	call_deferred("_correr")


func _correr() -> void:
	for argumento: String in OS.get_cmdline_user_args():
		if argumento.begins_with("--salida="):
			_salida = argumento.get_slice("=", 1)
		elif argumento.begins_with("--solo="):
			_solo = argumento.get_slice("=", 1).split(",")
		elif argumento.begins_with("--res="):
			var partes: PackedStringArray = argumento.get_slice("=", 1).split("x")
			_res = Vector2i(partes[0].to_int(), partes[1].to_int())
		elif argumento == "--jpg":
			_jpg = true
		elif argumento.begins_with("--idioma="):
			TranslationServer.set_locale(argumento.get_slice("=", 1))
	DirAccess.make_dir_recursive_absolute(_salida)
	AudioServer.set_bus_mute(0, true)
	Guardado.persistir = false
	Guardado.datos["progreso"] = _progreso_muestra()
	Juego.modo = &"campana"
	Juego.dificultad = &"normal"
	Juego.nave_elegida = &"vector"
	Dispositivos._cambiar(Dispositivos.TECLADO, 0)
	# Vista a la resolución exacta; la ventana solo la muestra recortada.
	var contenedor: SubViewportContainer = SubViewportContainer.new()
	contenedor.stretch = false
	contenedor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(contenedor)
	_vista = SubViewport.new()
	_vista.size = _res
	_vista.size_2d_override = Vector2i(roundi(BASE_ALTO * float(_res.x) / float(_res.y)), int(BASE_ALTO))
	_vista.size_2d_override_stretch = true
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vista.audio_listener_enable_3d = true
	contenedor.add_child(_vista)
	var principal: Node = (load("res://src/main.tscn") as PackedScene).instantiate()
	_vista.add_child(principal)
	await get_tree().process_frame
	_flujo = principal.get_node("Flujo") as Flujo
	await _esperar(1.8)
	if _toca("menu"):
		await _capturar("01_menu")
		await _pulsar(&"ui_down", 3)
		await _esperar(0.3)
		await _capturar("01b_menu_foco")
		_flujo._abrir_ranuras(&"continuar")
		await _esperar(0.6)
		await _capturar("01c_ranuras")
		_flujo._abrir_menu()
		await _esperar(0.4)
	if _toca("selector"):
		_flujo._abrir_selector(&"campana")
		await _esperar(1.2)
		await _capturar("02_selector_campana")
		_flujo._abrir_selector(&"vuelo_libre")
		await _esperar(1.2)
		await _capturar("02b_selector_vuelo_libre")
		_flujo._abrir_selector_extra()
		await _esperar(1.2)
		await _capturar("02c_selector_extra")
		_flujo._abrir_hangar()
		await _esperar(1.4)
		await _capturar("02d_hangar")
	if _toca("carga"):
		_flujo._abrir_menu()
		await _esperar(0.6)
		var tapa: Node = Precalentado.call(&"_crear_tapa") as Node
		_vista.add_child(tapa)
		await _esperar(0.5)
		await _capturar("03_carga")
		tapa.queue_free()
		await _esperar(0.3)
		_flujo._transicion.cambiar(func() -> void: pass, 0.6)
		await _esperar(0.45)
		await _capturar("03b_transicion")
		await _esperar(0.28)
		await _capturar("03c_transicion_cerrada")
		await _esperar(1.2)
	if _toca("briefing"):
		_flujo._reproducir_cinematica(&"brief_m1", func() -> void: pass, true)
		await _esperar(4.0)
		await _capturar("04_briefing")
		_flujo._cinematica.ir_a_tiempo(DatosCinematicas.duracion_total(&"brief_m1") * 0.6)
		await _esperar(1.5)
		await _capturar("04b_briefing_subtitulos")
		_flujo._quitar_cinematica()
	if _toca("cine"):
		_flujo._reproducir_cinematica(&"intro", func() -> void: pass, false)
		await _esperar(3.0)
		_flujo._cinematica.ir_a_tiempo(DatosCinematicas.duracion_total(&"intro") * 0.45)
		await _esperar(1.8)
		await _capturar("05_cine_subtitulos")
		Input.action_press(&"ui_accept")
		await _esperar(0.5)
		await _capturar("05b_cine_saltar")
		Input.action_release(&"ui_accept")
		_flujo._quitar_cinematica()
		_flujo._abrir_cinematicas()
		await _esperar(1.2)
		await _capturar("05c_selector_cinematicas")
	if _toca("hud") or _toca("pausa") or _toca("muerte") or _toca("resultados") or _toca("corredor") or _toca("derrota"):
		await _mision_m1()
	if _toca("jefe"):
		Juego.modo = &"campana"
		_flujo._abrir_menu()
		await _esperar(0.3)
		_flujo._lanzar(&"jefe_j1")
		await _esperar_mision()
		await _esperar(0.25)
		await _capturar("12_jefe_inicio")
		await _esperar(1.2)
		await _capturar("12b_jefe_cartel")
		await _esperar(4.0)
		await _capturar("12c_jefe_barra")
	if _toca("arcade"):
		_flujo._abrir_menu()
		await _esperar(0.3)
		_flujo._iniciar_arcade()
		await _esperar_mision()
		await _esperar(5.5)
		await _capturar("13_arcade_hud")
	if _toca("libre"):
		_flujo._abrir_menu()
		await _esperar(0.3)
		Juego.modo = &"vuelo_libre"
		_flujo._lanzar(&"m1")
		await _esperar_mision()
		await _esperar(5.5)
		await _capturar("14_vuelo_libre")
		Juego.modo = &"campana"
	if _toca("opciones"):
		_flujo._abrir_opciones()
		await _esperar(1.0)
		for tab: StringName in [&"audio", &"graficos", &"controles", &"idioma"]:
			_flujo._opciones._mostrar_tab(tab)
			await _esperar(0.5)
			await _capturar("15_opciones_%s" % tab)
	if _toca("records"):
		_flujo._abrir_records()
		await _esperar(1.0)
		await _capturar("16_records")
		_flujo._records.pedir_iniciales(&"normal", 1)
		await _esperar(0.7)
		await _capturar("16b_records_iniciales")
	if _toca("galeria"):
		_flujo._abrir_galeria()
		await _esperar(1.4)
		await _capturar("17_galeria")
	if _toca("creditos"):
		_flujo._abrir_creditos()
		await _esperar(2.0)
		await _capturar("18_creditos")
	if "medir" in _solo:
		await _medir_hud()
	get_tree().quit(0)


## Solo con --solo=medir: coste de la capa de interfaz en vuelo. Alterna bloques de frames con el HUD visible y oculto
## (m1, combo alto, flotantes continuos y un cartel activo) y compara el tiempo de proceso (incluye los _draw del HUD).
func _medir_hud() -> void:
	Juego.modo = &"campana"
	_flujo._abrir_menu()
	await _esperar(0.3)
	_flujo._lanzar(&"m1")
	await _esperar_mision()
	await _esperar(3.0)
	var mision: Mision = _flujo._mision
	var hud: Hud = mision.hud
	mision.nave.salud.inmortal = true
	var tiempos: Dictionary = {true: [], false: []}
	for bloque: int in range(10):
		var visible_hud: bool = bloque % 2 == 0
		hud.visible = visible_hud
		for f: int in range(80):
			if f % 6 == 0:
				var pts: int = mision.marcador.derribo(150)
				Efectos.numero_puntaje(mision.nave.global_position + mision.nave.frente() * 70.0 + mision.nave.basis_vuelo().x * float(f % 5 - 2) * 10.0,
					pts, mision.marcador.combo)
			if f == 0:
				hud.carteles().pedir(&"jefe", "TALADRO-K7", "Neutraliza la amenaza", "ALERTA", Color.RED, CartelesHud.PRIO_JEFE, 3.0)
			await get_tree().process_frame
			if f >= 10:
				(tiempos[visible_hud] as Array).append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	for v: bool in [true, false]:
		var arr: Array = tiempos[v]
		arr.sort()
		var suma: float = 0.0
		for x: float in arr:
			suma += x
		print("MEDIDA HUD visible=%s proceso medio %.3f ms mediana %.3f ms p95 %.3f ms (n=%d)" % [v, suma / arr.size(),
			arr[arr.size() / 2], arr[int(arr.size() * 0.95)], arr.size()])
	# CPU de lo nuevo de la fase 13, cronometrado dentro de un _draw (cartel de jefe activo, marcador animando, flotantes).
	hud.visible = true
	var medidor: Control = Control.new()
	medidor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	medidor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medidor.modulate.a = 0.0
	hud.add_child(medidor)
	var acumulado: Array[int] = [0, 0, 0, 0]
	medidor.draw.connect(func() -> void:
		var tam: Vector2 = medidor.size
		var esc: float = DisposicionHud.escala(tam)
		var t0: int = Time.get_ticks_usec()
		hud._carteles.dibujar(medidor, tam, esc, 1.0)
		var t1: int = Time.get_ticks_usec()
		hud._marcadores.dibujar_flotantes(medidor, mision.camara, ThemeDB.fallback_font, esc)
		var t2: int = Time.get_ticks_usec()
		hud._paneles.dibujar_marcador(medidor, DisposicionHud.calcular(tam)["marcador"] as Rect2, mision, ThemeDB.fallback_font, esc, 1.0)
		var t3: int = Time.get_ticks_usec()
		acumulado[0] += t1 - t0
		acumulado[1] += t2 - t1
		acumulado[2] += t3 - t2
		acumulado[3] += 1
	)
	for f2: int in range(240):
		if f2 % 6 == 0:
			var pts2: int = mision.marcador.derribo(150)
			Efectos.numero_puntaje(mision.nave.global_position + mision.nave.frente() * 70.0, pts2, mision.marcador.combo)
		if f2 % 120 == 0:
			hud.carteles().pedir(&"jefe", "TALADRO-K7", "Neutraliza la amenaza", "ALERTA", Color.RED, CartelesHud.PRIO_JEFE, 3.0)
		medidor.queue_redraw()
		await get_tree().process_frame
	var n: float = float(maxi(acumulado[3], 1))
	print("MEDIDA CPU por frame: cartel %.3f ms · flotantes %.3f ms · marcador %.3f ms (n=%d)" % [float(acumulado[0]) / n / 1000.0,
		float(acumulado[1]) / n / 1000.0, float(acumulado[2]) / n / 1000.0, acumulado[3]])


func _mision_m1() -> void:
	Juego.modo = &"campana"
	_flujo._abrir_menu()
	await _esperar(0.3)
	_flujo._lanzar(&"m1")
	await _esperar_mision()
	var mision: Mision = _flujo._mision
	if mision == null:
		push_error("escaparate_ui: la misión no arrancó")
		return
	await _esperar(0.35)
	await _capturar("06_m1_inicio_cartel")
	await _esperar(1.0)
	await _capturar("06b_m1_inicio_cartel")
	await _esperar(4.5)
	if _toca("hud"):
		await _capturar("07_hud")
		var nave: Nave = mision.nave
		for i: int in range(14):
			var pts: int = mision.marcador.derribo(150)
			if i % 4 == 0:
				Efectos.numero_puntaje(nave.global_position + nave.frente() * (60.0 + float(i) * 6.0) + nave.basis_vuelo().x * (float(i % 3) - 1.0) * 14.0, pts, mision.marcador.combo)
		Efectos.numero_flotante(nave.global_position + nave.frente() * 45.0 + nave.basis_vuelo().x * -12.0, "-38", Paleta.ROJO_AMENAZA, 1.0)
		await _esperar(0.25)
		await _capturar("07b_puntaje_combo")
		await _esperar(0.9)
		await _capturar("07c_puntaje_combo_fin")
		mision.objetivo_cumplido(&"escaparate", false)
		await _esperar(0.45)
		await _capturar("08_objetivo_cumplido")
		await _esperar(2.6)
		mision.cartel(tr("HUD_SECRETO"))
		await _esperar(0.5)
		await _capturar("08b_secreto")
		await _esperar(2.6)
	if _toca("corredor") and mision.limites != null and mision.limites.curva != null:
		# v1.4 · TRAMOS: vuelo libre en el corredor; la nave se lleva fuera del radio útil para ver el aviso, la
		# estática del HUD y el empuje de la tormenta del borde.
		await _capturar("07d_corredor_libre")
		var eje: Vector3 = mision.limites.punto_eje(mision.nave.global_position)
		mision.nave.global_position = eje + mision.nave.basis_vuelo().x * DatosCorredor.RADIO * 1.35
		await _esperar(0.9)
		await _capturar("07e_corredor_borde")
		await _esperar(2.5)
		await _capturar("07f_corredor_regreso")
	if _toca("pausa"):
		_flujo._alternar_pausa()
		await _esperar(0.6)
		await _capturar("09_pausa")
		await _pulsar(&"ui_down", 2)
		await _esperar(0.2)
		await _capturar("09b_pausa_foco")
		_flujo._pausa._abrir_confirmacion()
		await _esperar(0.4)
		await _capturar("09c_pausa_confirmar")
		_flujo._pausa._cerrar_confirmacion()
		_flujo._alternar_pausa()
		await _esperar(0.5)
	if _toca("muerte"):
		var golpe: Golpe = Golpe.new(99999.0, Golpe.CHOQUE)
		golpe.bando = Capas.BANDO_ENEMIGO
		mision.nave.salud.salvaguarda = false
		mision.nave.salud.iframes = 0.0
		mision.nave.salud.recibir(golpe)
		await _esperar(0.5)
		await _capturar("10_derribado")
		await _esperar(2.2)
	if _toca("derrota"):
		# v1.4 · MORIR PESA: pantalla de derrota (sin naves) con la radio de Méndez y lo que cuesta cada salida.
		_flujo._al_ser_derrotado({"mision": "m1", "radio": "DERROTA_RADIO_M1", "nombre_control": "2/5",
			"vidas_max": 3, "perdida_creditos": 0.25, "medalla_tope": "plata"})
		await _esperar(0.6)
		await _capturar("10b_derrota_entrada")
		await _esperar(4.5)
		await _capturar("10c_derrota")
		_flujo._quitar_derrota()
		await _esperar(0.3)
	if _toca("resultados"):
		mision._terminar(true)
		await _esperar(0.5)
		await _capturar("11_resultados_entrada")
		await _esperar(4.0)
		await _capturar("11b_resultados")
		var muestras: Array = [["11c_resultados_oro", _resultado_muestra("oro", true, ["as", "relampago"]), true, 1.1],
			["11d_resultados_oro_final", _resultado_muestra("oro", true, ["as", "relampago"]), true, 5.2],
			["11e_resultados_fallida", _resultado_muestra("", false, []), false, 4.0]]
		for m: Array in muestras:
			_flujo._quitar_resultados()
			var res: Resultados = Resultados.new()
			_flujo._resultados = res
			_flujo.add_child(res)
			res.mostrar(m[1] as Dictionary, {"total": 1840} if bool(m[2]) else {}, "", bool(m[2]))
			await _esperar(float(m[3]))
			await _capturar(String(m[0]))
		_flujo._quitar_resultados()


func _resultado_muestra(medalla: String, completada: bool, insignias: Array) -> Dictionary:
	return {"mision": "m1", "completada": completada, "puntaje": 48250 if completada else 9120, "medalla": medalla,
		"insignias": insignias, "nucleos": [0, 2, 3], "secretos": ["a"], "opcionales": ["b", "c"], "rescates": ["r"],
		"tiempo": 512.4, "derribos": 87, "combo_max": 24,
		"desglose": {"combate": 31800 if completada else 8120, "jefe": 8000 if completada else 0, "tiempo": 2400 if completada else 0,
			"salud": 1900 if completada else 0, "exploracion": 4150 if completada else 1000, "multiplicador": 1.25 if completada else 1.0}}


func _esperar_mision() -> void:
	var limite: int = Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < limite and (_flujo._mision == null or not _flujo._mision.construccion_lista or _flujo._cargando):
		await get_tree().process_frame
	await _esperar(0.2)
	while Time.get_ticks_msec() < limite and Precalentado.ocupado():
		await get_tree().process_frame


func _toca(grupo: String) -> bool:
	return _solo.is_empty() or grupo in _solo


## Progreso de muestra: créditos, armas de cada rareza, dos pilotos, pinturas, misiones hechas y récords.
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
		_vista.push_input(evento)
		await get_tree().process_frame
		var suelta: InputEventAction = InputEventAction.new()
		suelta.action = accion
		suelta.pressed = false
		_vista.push_input(suelta)
		await _esperar(0.12)


func _capturar(nombre: String) -> void:
	await RenderingServer.frame_post_draw
	var imagen: Image = _vista.get_texture().get_image()
	var ruta: String = _salida.path_join(nombre + (".jpg" if _jpg else ".png"))
	if _jpg:
		imagen.save_jpg(ruta, 0.88)
	else:
		imagen.save_png(ruta)
	print("captura ", ruta, " ", imagen.get_size())
