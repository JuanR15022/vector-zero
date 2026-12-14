class_name Flujo
extends Node
## Máquina de pantallas completa de VECTOR ZERO (GDD §13.3):
## Menú Principal → Selector (Campaña / Vuelo Libre) / Hangar / Galería / Récords / Opciones / Créditos
## → Misión (con Pausa real) → Resultados → Récords (si hay nuevo récord arcade) / Hangar / Siguiente.
## Conserva `--mision=m1|prueba` y las guardas B-003.

var _transicion: Transicion
var _capa_ui: CanvasLayer
var _pausa: Pausa
var _pantalla: Control = null
var _menu: MenuPrincipal = null
var _selector: SelectorMision = null
var _hangar: Hangar = null
var _galeria: Galeria = null
var _records: Records = null
var _opciones: Opciones = null
var _creditos: Creditos = null
var _selector_cine: SelectorCinematicas = null
var _diario: DiarioMision = null
var _selector_ranuras: SelectorRanuras = null
var _derrota: PantallaDerrota = null
## v1.3: escenas que faltan por ver tras los resultados (cierre, entreactos, hangar o el final), en orden.
var _cines_pendientes: Array[StringName] = []
var _cinematica: Cinematica = null
var _mision: Mision = null
var _resultados: Resultados = null
var _arcade: Arcade = null
var _id: StringName = &"prueba"
## Siguiente misión de la corrida arcade tras la pantalla de resultados (&"" = volver al menú/récords).
var _siguiente: StringName = &""
var _cine_tras_resultados: StringName = &""
var _record_puesto: int = -1
var _record_dif: StringName = &"normal"
## Fase 9C: modo extra (selector, tabla de récords del modo) y tienda del comerciante en vuelo.
var _selector_extra: SelectorExtra = null
var _record_modo: StringName = &"arcade"
var _tienda: TiendaUI = null
## v1.7: modo Relevo (2 jugadores por turnos).
var _relevo: PartidaRelevo = null
var _config_relevo: ConfigRelevo = null
var _turno_relevo: PantallaTurnoRelevo = null
var _res_relevo: ResultadosRelevo = null
var _ultima_config_relevo: Dictionary = {}
## v1.5 · Carga de misión por etapas: pantalla de carga (bajo la transición) y misión a medio construir.
var _carga: PantallaCarga = null
var _cargando: bool = false
## Pruebas: fuerza la carga por etapas también sin pantalla.
var forzar_carga_gradual: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_capa_ui = CanvasLayer.new()
	_capa_ui.name = "CapaUI"
	_capa_ui.layer = 4
	add_child(_capa_ui)

	_transicion = Transicion.new()
	_transicion.name = "Transicion"
	add_child(_transicion)

	_pausa = Pausa.new()
	_pausa.name = "Pausa"
	_pausa.reanudar.connect(func() -> void: _raton(false))
	_pausa.reiniciar_checkpoint.connect(_reiniciar_checkpoint)
	_pausa.volver_hangar.connect(func() -> void: _transicion.cambiar(_abrir_menu if _relevo != null else _abrir_hangar))
	add_child(_pausa)
	# v1.2: pausa automática al perder el foco de la ventana o al desconectarse el mando en uso (solo en misión).
	Dispositivos.mando_en_uso_desconectado.connect(_pausar_solo)

	_tienda = TiendaUI.new()
	_tienda.name = "Tienda"
	_tienda.visible = false
	_tienda.cerrada.connect(func() -> void: _raton(false))
	add_child(_tienda)

	var cine_arg: String = ""
	var cap_arg: String = ""
	for argumento: String in OS.get_cmdline_user_args():
		if argumento.begins_with("--mision="):
			_lanzar(StringName(argumento.get_slice("=", 1)))
			return
		elif argumento.begins_with("--cine="):
			cine_arg = argumento.get_slice("=", 1)
		elif argumento.begins_with("--capturas="):
			cap_arg = argumento.get_slice("=", 1)
	if not cine_arg.is_empty():
		_iniciar_modo_cine(cine_arg, cap_arg)
		return
	_abrir_menu()


func _limpiar_pantallas() -> void:
	_menu = null
	_selector = null
	_hangar = null
	_galeria = null
	_records = null
	_opciones = null
	_creditos = null
	_selector_cine = null
	_selector_extra = null
	_config_relevo = null
	_diario = null
	_selector_ranuras = null
	if _pantalla != null:
		_capa_ui.remove_child(_pantalla)
		_pantalla.queue_free()
		_pantalla = null


func _preparar_entorno_ui() -> void:
	get_tree().paused = false
	Juego.pausado = false
	_pausa.visible = false
	if _tienda != null:
		_tienda.visible = false
	_quitar_cinematica()
	_quitar_derrota()
	_quitar_mision()
	_quitar_resultados()
	_quitar_turno_relevo()
	_quitar_res_relevo()
	Dispositivos.liberar_mando_relevo()
	_limpiar_pantallas()
	_raton(true)


func _abrir_menu() -> void:
	_preparar_entorno_ui()
	_arcade = null
	_relevo = null
	_siguiente = &""
	_cine_tras_resultados = &""
	_record_puesto = -1
	_menu = MenuPrincipal.new()
	# v1.4: Jugar y Continuar pasan por la selección de campaña (_abrir_ranuras), que carga o crea la ranura elegida.
	_menu.abrir_ranuras.connect(func(modo_ranuras: StringName) -> void:
		_transicion.cambiar(func() -> void: _abrir_ranuras(modo_ranuras))
	)
	_menu.abrir_selector.connect(func(modo_sel: StringName) -> void:
		_transicion.cambiar(func() -> void: _abrir_selector(modo_sel))
	)
	_menu.iniciar_arcade.connect(func() -> void:
		_transicion.cambiar(_iniciar_arcade)
	)
	# El hangar del menú es el de la campaña: sin esto, tras una corrida arcade "Despegar" empezaba otra corrida (B-037).
	_menu.abrir_hangar.connect(func() -> void:
		Juego.modo = &"campana"
		_transicion.cambiar(_abrir_hangar)
	)
	_menu.abrir_extra.connect(func() -> void: _transicion.cambiar(_abrir_selector_extra))
	_menu.abrir_relevo.connect(func() -> void: _transicion.cambiar(_abrir_config_relevo))
	_menu.abrir_galeria.connect(func() -> void: _transicion.cambiar(_abrir_galeria))
	_menu.abrir_cinematicas.connect(func() -> void: _transicion.cambiar(_abrir_cinematicas))
	_menu.abrir_diario.connect(func() -> void: _transicion.cambiar(_abrir_diario))
	_menu.abrir_records.connect(func() -> void: _transicion.cambiar(_abrir_records))
	_menu.abrir_opciones.connect(func() -> void: _transicion.cambiar(_abrir_opciones))
	_menu.abrir_creditos.connect(func() -> void: _transicion.cambiar(_abrir_creditos))
	_menu.salir.connect(func() -> void: get_tree().quit())
	_pantalla = _menu
	_capa_ui.add_child(_menu)


## Continúa la campaña de la ranura activa: al hangar con su nave y su dificultad.
func _continuar_campana() -> void:
	var p: Dictionary = Guardado.datos["progreso"]
	Juego.modo = &"campana"
	Juego.limpiar_eleccion()
	Juego.nave_elegida = StringName(String(p.get("nave", "vector")))
	Juego.dificultad = StringName(String(p.get("dificultad", "normal")))
	# v1.5: una campaña creada que se cerró antes de ver la escena inicial (o un guardado antiguo sin estrenar) la ve
	# ahora; antes Continuar la dejaba sin presentación para siempre.
	if falta_presentacion(p, Guardado.ranura):
		_transicion.cambiar(func() -> void:
			_reproducir_cinematica(&"intro", func() -> void: _transicion.cambiar(_abrir_hangar))
		)
		return
	_transicion.cambiar(_abrir_hangar)


## ¿La campaña de este progreso no ha visto la escena inicial ni ha completado nada? (nunca la ranura PRUEBA)
static func falta_presentacion(p: Dictionary, ranura_id: String) -> bool:
	if ranura_id == Guardado.RANURA_PRUEBA or Progreso.cinematica_vista(p, &"intro"):
		return false
	for id: StringName in DatosCampana.ORDEN:
		if Progreso.completada(p, id):
			return false
	return true


## Empieza la campaña de la ranura activa desde la escena inicial.
func _empezar_campana() -> void:
	Juego.modo = &"campana"
	# B-036: ni el piloto ni las armas de la partida anterior pasan a la campaña nueva.
	Juego.limpiar_eleccion()
	Juego.nave_elegida = &"vector"
	Juego.dificultad = &"normal"
	_transicion.cambiar(func() -> void:
		_reproducir_cinematica(&"intro", func() -> void:
			_lanzar_con_briefing(&"m1")
		)
	)


## v1.4 · Selección de campaña (4 ranuras + PRUEBA). Cargar deja esa ranura activa y sigue como "Continuar"; una ranura
## vacía empieza una campaña nueva en ella (nunca pisa otra).
func _abrir_ranuras(modo_ranuras: StringName) -> void:
	_preparar_entorno_ui()
	_selector_ranuras = SelectorRanuras.new()
	_selector_ranuras.modo = modo_ranuras
	_selector_ranuras.cargar.connect(func(id: String) -> void:
		if Guardado.usar_ranura(id):
			_continuar_campana()
	)
	_selector_ranuras.nueva.connect(func(id: String) -> void:
		if Guardado.crear_ranura(id):
			_empezar_campana()
	)
	_selector_ranuras.volver.connect(func() -> void: _transicion.cambiar(_abrir_menu))
	_pantalla = _selector_ranuras
	_capa_ui.add_child(_selector_ranuras)


## Tiempo jugado de la campaña activa: corre con una misión en vuelo (no en pausa, resultados ni menús).
func _process(delta: float) -> void:
	if _mision != null and not _cargando and _resultados == null and not get_tree().paused and Juego.modo != DatosRelevo.MODO:
		Guardado.sumar_tiempo(delta)


func _abrir_selector(modo_sel: StringName) -> void:
	_preparar_entorno_ui()
	_selector = SelectorMision.new()
	_selector.modo_selector = modo_sel
	_selector.despegar.connect(func(mision_id: StringName) -> void:
		_transicion.cambiar(func() -> void: _al_despegar(mision_id))
	)
	_selector.volver.connect(func() -> void: _transicion.cambiar(_abrir_menu))
	_pantalla = _selector
	_capa_ui.add_child(_selector)


func _abrir_selector_extra() -> void:
	_preparar_entorno_ui()
	_arcade = null
	_record_puesto = -1
	_selector_extra = SelectorExtra.new()
	_selector_extra.jugar.connect(func(modo_extra: StringName) -> void:
		var p: Dictionary = Guardado.datos["progreso"]
		Juego.modo = modo_extra
		Juego.nave_elegida = StringName(String(p.get("nave", "vector")))
		Juego.dificultad = StringName(String(p.get("dificultad", "normal")))
		_transicion.cambiar(func() -> void: _lanzar(modo_extra))
	)
	_selector_extra.abrir_records.connect(func(modo_extra: StringName) -> void:
		_transicion.cambiar(func() -> void:
			_abrir_records()
			_records.elegir_tabla(modo_extra)
		)
	)
	_selector_extra.volver.connect(func() -> void: _transicion.cambiar(_abrir_menu))
	_pantalla = _selector_extra
	_capa_ui.add_child(_selector_extra)


func _abrir_tienda(comerciante: Comerciante) -> void:
	if _mision == null or _tienda == null:
		return
	_raton(true)
	_tienda.abrir(_mision, comerciante)


func _abrir_hangar() -> void:
	_preparar_entorno_ui()
	_arcade = null
	_siguiente = &""
	_cine_tras_resultados = &""
	_record_puesto = -1
	_hangar = Hangar.new()
	_hangar.despegar.connect(func(mision_id: StringName) -> void:
		_transicion.cambiar(func() -> void: _al_despegar(mision_id))
	)
	_hangar.volver.connect(func() -> void: _transicion.cambiar(_abrir_menu))
	_pantalla = _hangar
	_capa_ui.add_child(_hangar)


func _abrir_galeria() -> void:
	_preparar_entorno_ui()
	_galeria = Galeria.new()
	_galeria.volver.connect(func() -> void: _transicion.cambiar(_abrir_menu))
	_pantalla = _galeria
	_capa_ui.add_child(_galeria)


func _abrir_records() -> void:
	_preparar_entorno_ui()
	_records = Records.new()
	_records.volver.connect(func() -> void: _transicion.cambiar(_abrir_menu))
	_pantalla = _records
	_capa_ui.add_child(_records)


func _abrir_opciones() -> void:
	_preparar_entorno_ui()
	_opciones = Opciones.new()
	_opciones.volver.connect(func() -> void: _transicion.cambiar(_abrir_menu))
	_pantalla = _opciones
	_capa_ui.add_child(_opciones)


## `tras_final`: llegan desde el final de campaña; al cerrar los créditos sigue la escena poscréditos y luego el menú.
func _abrir_creditos(tras_final: bool = false) -> void:
	_preparar_entorno_ui()
	_creditos = Creditos.new()
	if tras_final:
		_creditos.volver.connect(func() -> void: _transicion.cambiar(_abrir_poscreditos))
	else:
		_creditos.volver.connect(func() -> void: _transicion.cambiar(_abrir_menu))
	_pantalla = _creditos
	_capa_ui.add_child(_creditos)


func _abrir_poscreditos() -> void:
	_reproducir_cinematica(&"poscreditos", func() -> void: _transicion.cambiar(_abrir_menu))


func _abrir_diario() -> void:
	_preparar_entorno_ui()
	_diario = DiarioMision.new()
	_diario.volver.connect(func() -> void: _transicion.cambiar(_abrir_menu))
	_pantalla = _diario
	_capa_ui.add_child(_diario)


func _abrir_cinematicas() -> void:
	_preparar_entorno_ui()
	_selector_cine = SelectorCinematicas.new()
	_selector_cine.reproducir.connect(func(cine_id: StringName) -> void:
		_transicion.cambiar(func() -> void:
			_reproducir_cinematica(cine_id, func() -> void:
				_transicion.cambiar(_abrir_cinematicas)
			, true)
		)
	)
	_selector_cine.volver.connect(func() -> void: _transicion.cambiar(_abrir_menu))
	_pantalla = _selector_cine
	_capa_ui.add_child(_selector_cine)


func _iniciar_arcade() -> void:
	var p: Dictionary = Guardado.datos["progreso"]
	Juego.modo = &"arcade"
	Juego.nave_elegida = StringName(String(p.get("nave", "vector")))
	Juego.dificultad = StringName(String(p.get("dificultad", "normal")))
	_arcade = Arcade.new(Juego.dificultad, Juego.nave_elegida)
	_record_puesto = -1
	_lanzar(_arcade.mision)


func _al_despegar(id: StringName) -> void:
	_limpiar_pantallas()
	# Del modo extra al hangar (pausa o resultados) y "Despegar": la misión elegida es de campaña, no una ronda del
	# modo extra con los tramos de otra misión (B-037).
	if Juego.modo in DatosModoExtra.MODOS:
		Juego.modo = &"campana"
	if Juego.modo == &"arcade":
		_arcade = Arcade.new(Juego.dificultad, Juego.nave_elegida)
		id = _arcade.mision
	if Juego.modo == &"campana":
		_lanzar_con_briefing(id)
	else:
		_lanzar(id)


func _lanzar_con_briefing(id: StringName) -> void:
	var brief_id: StringName = DatosCinematicas.briefing_de_mision(id)
	if brief_id == &"":
		_lanzar(id)
		return
	_reproducir_cinematica(brief_id, func() -> void:
		_lanzar(id)
	)


func _lanzar(id: StringName) -> void:
	_limpiar_pantallas()
	_id = id if DatosCampana.tiene_nivel(id) else &"prueba"
	_crear_mision()


## ¿Se monta la misión por etapas con pantalla de carga? Con ventana, siempre; sin pantalla (pruebas, humo) se
## construye de golpe como siempre.
func _carga_gradual() -> bool:
	return forzar_carga_gradual or DisplayServer.get_name() != "headless"


func _crear_mision() -> void:
	# B-003: si ya hay una misión (dos reinicios en el mismo frame) no se crea otra.
	if _mision != null:
		return
	Traza.paso_inicio()
	_mision = Mision.new()
	_mision.name = "Mision"
	_mision.process_mode = Node.PROCESS_MODE_PAUSABLE
	_mision.id_mision = _id
	_mision.modo_juego = Juego.modo
	var ctrl_jugador: ControlJugador = ControlJugador.new()
	if _relevo != null and Juego.modo == DatosRelevo.MODO:
		_mision.semilla = int(_relevo.mision_actual.get("semilla", 1))
		ctrl_jugador.configurar_dispositivo(_relevo.modo_entrada, _relevo.mando_activo())
		_mision.relevo_info = _relevo.info_turno_actual()
		if _relevo.modo_entrada == DatosRelevo.ENTRADA_DOS_MANDOS:
			Dispositivos.fijar_mando_relevo(_relevo.mando_activo(), DatosRelevo.COLORES_JUGADOR[_relevo.jugador_actual])
		else:
			Dispositivos.liberar_mando_relevo()
	_mision.control = ctrl_jugador
	_mision.vidas = _arcade.vidas if _arcade != null else -1
	_mision.progreso_en_vivo = Juego.modo == &"vuelo_libre"
	_mision.terminada.connect(_al_terminar)
	_mision.tienda_abierta.connect(_abrir_tienda)
	_mision.derrota.connect(_al_ser_derrotado)
	if not _carga_gradual():
		add_child(_mision)
		_raton(false)
		return
	# v1.5: la pantalla de carga sale YA y la misión se construye paso a paso debajo, con el juego en pausa (nada
	# corre a medio montar: ni la nave, ni la radio, ni el copiloto). Antes era un solo frame congelado de 1 a 16 s.
	_cargando = true
	_mision.carga_gradual = true
	_poner_carga(_id)
	get_tree().paused = true
	add_child(_mision)
	_terminar_carga(_mision)


## Espera a que la misión esté construida y precalentada y la destapa. Si entre tanto se quitó (otra pantalla), no
## toca nada: _quitar_mision ya dejó todo en su sitio.
func _terminar_carga(m: Mision) -> void:
	if not m.construccion_lista:
		await m.construida
	if m != _mision or not is_instance_valid(m):
		return
	if Precalentado.activo and not Precalentado.hecho:
		await Precalentado.precalentar_mision(m, false, false)
	else:
		# Dos frames tapados: el mundo se dibuja por primera vez (y compila lo suyo) antes de destapar.
		await get_tree().process_frame
		await get_tree().process_frame
	if m != _mision or not is_instance_valid(m):
		return
	_cargando = false
	get_tree().paused = false
	_quitar_carga(true)
	# La nave arranca donde está: sin el salto de interpolación del frame en que se destapa.
	if m.nave != null:
		m.nave.reset_physics_interpolation()
	_raton(false)
	Traza.paso("flujo.mision_destapada")


func _poner_carga(id: StringName) -> void:
	_quitar_carga(false)
	_carga = PantallaCarga.new()
	_carga.name = "CargaMision"
	_carga.id_mision = id
	# Bajo la transición (50): las hojas se abren sobre la pantalla de carga; sobre la pausa (20) y los resultados.
	_carga.capa = 45
	add_child(_carga)


func _quitar_carga(con_fundido: bool) -> void:
	if _carga == null:
		return
	if con_fundido and is_instance_valid(_carga):
		_carga.cerrar()
	elif is_instance_valid(_carga):
		_carga.queue_free()
	_carga = null


func _quitar_mision() -> void:
	if _cargando:
		# Se deja una carga a medias: fuera la pantalla de carga y la pausa de carga.
		_cargando = false
		get_tree().paused = false
		_quitar_carga(false)
	if _mision == null:
		return
	# B-003: la referencia se suelta YA; un segundo evento en el mismo frame no vuelve a quitarla.
	var vieja: Mision = _mision
	_mision = null
	remove_child(vieja)
	vieja.queue_free()


# --- Derrota (v1.4, DatosVidas) ---------------------------------------------------------------------------------------

## Campaña sin naves: la misión queda en suspenso y se elige cómo seguir.
func _al_ser_derrotado(info: Dictionary) -> void:
	if _derrota != null or _mision == null:
		return
	_pausa.visible = false
	_derrota = PantallaDerrota.new()
	_derrota.name = "Derrota"
	_derrota.continuar_control.connect(_derrota_continuar)
	_derrota.reiniciar_mision.connect(_reiniciar)
	_derrota.ir_hangar.connect(_derrota_al_hangar)
	add_child(_derrota)
	_derrota.mostrar(info)
	_raton(true)


func _quitar_derrota() -> void:
	if _derrota != null:
		_derrota.queue_free()
		_derrota = null


## Sigue desde el último punto de control (con su costo: Mision.continuar_tras_derrota).
func _derrota_continuar() -> void:
	_quitar_derrota()
	if _mision == null:
		return
	_raton(false)
	Sonido.musica_mision(_mision.id_mision)
	_mision.continuar_tras_derrota()


## Deja la misión: lo derrotado cuenta para la galería (como cualquier misión fallida) y se vuelve al hangar.
func _derrota_al_hangar() -> void:
	if _mision != null:
		Progreso.registrar(Guardado.datos["progreso"], _mision.abandonar())
		Guardado.guardar()
	_transicion.cambiar(_abrir_hangar)


## Línea de resultados con lo que costaron las naves perdidas y haber seguido tras una derrota ("" si no costó nada).
static func nota_naves(r: Dictionary, creditos: Dictionary) -> String:
	var perdidas: int = int(r.get("naves_perdidas", 0))
	if int(r.get("vidas_max", 0)) <= 0 or perdidas <= 0:
		return ""
	var lineas: PackedStringArray = PackedStringArray()
	lineas.append(String(TranslationServer.translate("RES_NAVES_PERDIDAS")) % [perdidas,
		int((r.get("desglose", {}) as Dictionary).get("penalizacion", 0)), -int(creditos.get("perdidos", 0))])
	var tope: String = String(r.get("medalla_tope", ""))
	if not tope.is_empty():
		lineas.append(String(TranslationServer.translate("RES_MEDALLA_TOPE")) % TranslationServer.translate("MEDALLA_" + tope.to_upper()))
	return "\n".join(lineas)


func _quitar_resultados() -> void:
	if _resultados != null:
		_resultados.queue_free()
		_resultados = null


func _al_terminar(r: Dictionary) -> void:
	# La nave ya no lee al jugador (un clic en resultados no debe capturar el ratón).
	_mision.control.set_process_unhandled_input(false)
	if _relevo != null and Juego.modo == DatosRelevo.MODO:
		Dispositivos.liberar_mando_relevo()
		_relevo.registrar_turno(r)
		if _relevo.terminada:
			_mostrar_resultados_relevo()
		else:
			_mostrar_turno_relevo()
		return
	var progreso: Dictionary = Guardado.datos["progreso"]
	var creditos: Dictionary = {}
	var extra: String = ""
	var nuevo_record: bool = false
	_record_puesto = -1
	_cine_tras_resultados = &""
	if _arcade != null:
		_siguiente = _arcade.cerrar_mision(r)
		extra = tr("RES_ARCADE") % [_arcade.puntaje, _arcade.vidas]
		if _siguiente == &"":
			var ini_prev: String = String(progreso.get("iniciales", "VZ0"))
			var entrada: Dictionary = _arcade.entrada_record(ini_prev)
			var puesto: int = Progreso.registrar_record(progreso, entrada)
			# v1.3 M: el pago de la corrida (Progreso.pago_arcade, ya sumado) se ve en resultados como en campaña.
			creditos = Flujo.creditos_de_corrida(entrada)
			Guardado.guardar()
			if puesto >= 0:
				_record_puesto = puesto
				_record_dif = _arcade.dificultad
				nuevo_record = true
				extra += "\n" + tr("RES_RECORD") % (puesto + 1)
	elif Juego.modo in DatosModoExtra.MODOS:
		extra = _cerrar_modo_extra(r, progreso)
		creditos = Progreso.registrar(progreso, r)
		nuevo_record = _record_puesto >= 0
		Guardado.guardar()
	else:
		var mision_res: StringName = StringName(String(r.get("mision", "")))
		_cines_pendientes.clear()
		if Juego.modo == &"campana" and bool(r.get("completada", false)):
			# v1.3: la historia sigue en calma tras los resultados (cierre, escena de hangar...), solo la primera vez.
			_cines_pendientes = DatosHistoria.escenas_tras_mision(progreso, mision_res)
			# El final se ve siempre al completar la M6 en campaña (lleva a créditos y poscréditos).
			if mision_res == &"m6" and not &"final" in _cines_pendientes:
				_cines_pendientes.append(&"final")
		creditos = Progreso.registrar(progreso, r)
		# Vuelo libre cobra los Núcleos al recogerlos: se muestran aquí también.
		creditos["total"] = int(creditos.get("total", 0)) + int(r.get("creditos_en_vivo", 0))
		Guardado.guardar()
	_resultados = Resultados.new()
	_resultados.continuar.connect(_continuar)
	_resultados.reintentar.connect(_reiniciar)
	_resultados.ir_hangar.connect(func() -> void: _transicion.cambiar(_abrir_hangar))
	add_child(_resultados)
	_resultados.mostrar(r, creditos, extra, nuevo_record)
	if extra.is_empty():
		_resultados.poner_nota(Flujo.nota_naves(r, creditos))
	_raton(true)


## v1.3 M: créditos que enseña la pantalla de resultados al terminar una corrida arcade (lo que pagó
## Progreso.registrar_record en la entrada); vacío si no pagó nada (modo prueba, corrida sin pago).
static func creditos_de_corrida(entrada: Dictionary) -> Dictionary:
	var pago: int = int(entrada.get("creditos", 0))
	return {"total": pago} if pago > 0 else {}


## Modo extra: registra la marca en su tabla (top 10) y devuelve el texto de resultados.
func _cerrar_modo_extra(r: Dictionary, progreso: Dictionary) -> String:
	var modo_r: StringName = Juego.modo
	var entrada: Dictionary = ModoExtra.entrada_record(r, String(progreso.get("iniciales", "VZ0")))
	var puesto: int = Progreso.registrar_record_modo(progreso, modo_r, entrada)
	var texto: String = ""
	if modo_r == &"infinito":
		texto = tr("RES_EXTRA_INFINITO") % [int(r.get("rondas_superadas", 0)), int(r.get("puntaje", 0))]
	else:
		texto = tr("RES_EXTRA_ASALTO") % [int(r.get("rondas_superadas", 0)), int(DatosModoExtra.ASALTO["total_etapas"]),
			int(r.get("puntaje", 0))]
		if bool(r.get("victoria", false)):
			texto = tr("RES_EXTRA_VICTORIA") + "
" + texto
	if puesto >= 0:
		_record_puesto = puesto
		_record_dif = Juego.dificultad
		_record_modo = modo_r
		texto += "
" + tr("RES_RECORD") % (puesto + 1)
	var halladas: PackedStringArray = []
	for arma_id: Variant in r.get("armas_halladas", []):
		halladas.append(tr(String(DatosRareza.arma(StringName(String(arma_id)))["nombre"])))
	if not halladas.is_empty():
		texto += "
" + tr("RES_ARMAS_HALLADAS") % ", ".join(halladas)
	return texto


func _unhandled_input(evento: InputEvent) -> void:
	if _mision == null or _cargando or _pausa.visible or _derrota != null or (_tienda != null and _tienda.visible) \
			or _turno_relevo != null or _res_relevo != null:
		return
	if _resultados != null:
		if evento.is_action_pressed(&"ui_accept"):
			_continuar()
		elif evento.is_action_pressed(&"reiniciar") and _arcade == null:
			_reiniciar()
		return
	if evento.is_action_pressed(&"reiniciar") and _arcade == null and _relevo == null:
		_reiniciar()
	elif evento.is_action_pressed(&"pausa"):
		if _relevo != null and _relevo.modo_entrada == DatosRelevo.ENTRADA_DOS_MANDOS \
				and (evento is InputEventJoypadButton or evento is InputEventJoypadMotion) \
				and evento.device != _relevo.mando_activo():
			return
		_alternar_pausa()


func _continuar() -> void:
	if _arcade != null:
		if _siguiente != &"":
			_transicion.cambiar(func() -> void:
				_quitar_resultados()
				_quitar_mision()
				_id = _siguiente
				_crear_mision.call_deferred()
			)
			return
		if _record_puesto >= 0:
			var dif_rec: StringName = _record_dif
			var pos_rec: int = _record_puesto
			_transicion.cambiar(func() -> void:
				_abrir_records()
				_records.pedir_iniciales(dif_rec, pos_rec)
			)
			return
		_transicion.cambiar(_abrir_menu)
		return
	if Juego.modo in DatosModoExtra.MODOS:
		if _record_puesto >= 0:
			var dif_x: StringName = _record_dif
			var pos_x: int = _record_puesto
			var modo_x: StringName = _record_modo
			_transicion.cambiar(func() -> void:
				_abrir_records()
				_records.pedir_iniciales(dif_x, pos_x, modo_x)
			)
			return
		_transicion.cambiar(_abrir_selector_extra)
		return
	if _cine_tras_resultados != &"":
		# Compatibilidad: una sola cinemática pedida a mano va delante de la cola.
		_cines_pendientes.push_front(_cine_tras_resultados)
		_cine_tras_resultados = &""
	if not _cines_pendientes.is_empty():
		_transicion.cambiar(func() -> void:
			_quitar_resultados()
			_quitar_mision()
			_siguiente_cine_pendiente()
		)
		return
	_transicion.cambiar(_abrir_hangar)


## Reproduce en orden las escenas tras la misión (cada una saltable); al acabar va al hangar, o a los créditos tras el final.
func _siguiente_cine_pendiente() -> void:
	if _cines_pendientes.is_empty():
		_transicion.cambiar(_abrir_hangar)
		return
	var cine_sig: StringName = _cines_pendientes.pop_front()
	_reproducir_cinematica(cine_sig, func() -> void:
		if cine_sig == &"final":
			_cines_pendientes.clear()
			_transicion.cambiar(func() -> void: _abrir_creditos(true))
		elif _cines_pendientes.is_empty():
			_transicion.cambiar(_abrir_hangar)
		else:
			_transicion.cambiar(_siguiente_cine_pendiente)
	)


func _reproducir_cinematica(id: StringName, al_terminar_cb: Callable, forzar_vista: bool = false) -> void:
	_preparar_entorno_ui()
	if not DatosCinematicas.existe(id):
		if al_terminar_cb.is_valid():
			al_terminar_cb.call()
		return
	var p: Dictionary = Guardado.datos["progreso"] as Dictionary
	var vista: bool = forzar_vista or Progreso.cinematica_vista(p, id)
	var cine: Cinematica = Cinematica.new()
	cine.name = "Cinematica"
	# Escena poscréditos: con los 30 Núcleos de Datos se reproduce su versión ampliada.
	var completa: bool = id == &"poscreditos" and Progreso.final_verdadero_disponible(p)
	cine.completa = completa
	cine.configurar(id, vista)
	cine.terminada.connect(func(cine_id: StringName, _saltada: bool) -> void:
		var progreso_cine: Dictionary = Guardado.datos["progreso"] as Dictionary
		var cambio: bool = Progreso.marcar_cinematica_vista(progreso_cine, cine_id)
		if completa and Progreso.marcar_final_verdadero_visto(progreso_cine):
			cambio = true
		if cambio:
			Guardado.guardar()
		# v1.5: la última imagen se queda hasta que cierran las hojas; lo que venga después (otra escena, la carga de la
		# misión, una pantalla) se monta con ellas cerradas. Antes se quitaba ya y lo siguiente congelaba ese frame.
		_transicion.cambiar(func() -> void:
			if _cinematica == cine:
				_quitar_cinematica()
			if al_terminar_cb.is_valid():
				al_terminar_cb.call()
		)
	)
	_cinematica = cine
	add_child(cine)
	if cine._saltar_lbl != null:
		var etiqueta: Label = cine._saltar_lbl
		var clave: String = "CINE_GLIFO_SALTAR" if vista else "CINE_GLIFO_MANTENER"
		etiqueta.get_parent().add_child(IconosEntrada.aviso(&"ui_accept", clave))
		etiqueta.hide()
	_raton(false)


func _quitar_cinematica() -> void:
	if _cinematica == null:
		return
	var vieja: Cinematica = _cinematica
	_cinematica = null
	remove_child(vieja)
	vieja.queue_free()


func _iniciar_modo_cine(id_str: String, dir_capturas: String) -> void:
	var cola: Array[StringName] = []
	if id_str == "todas":
		cola = DatosCinematicas.ORDEN_TODAS.duplicate()
	elif id_str == "historia":
		cola = DatosCinematicas.ORDEN_HISTORIA.duplicate()
	elif DatosCinematicas.existe(StringName(id_str)):
		cola = [StringName(id_str)]
	else:
		printerr("Cinematica desconocida: ", id_str)
		get_tree().quit(1)
		return
	var carpeta: String = dir_capturas if not dir_capturas.is_empty() else "res://logs/capturas/cine"
	if not carpeta.is_absolute_path():
		carpeta = "res://" + carpeta
	DirAccess.make_dir_recursive_absolute(carpeta)
	_capturar_cola_cine(cola, carpeta)


func _capturar_cola_cine(cola: Array[StringName], carpeta: String) -> void:
	await get_tree().process_frame
	for id: StringName in cola:
		var cine: Cinematica = Cinematica.new()
		cine.name = "CineCaptura_%s" % String(id)
		cine.forzar_reproduccion = true
		cine.modo_manual = true
		cine.configurar(id, false)
		add_child(cine)
		var dur: float = DatosCinematicas.duracion_total(id)
		var fracciones: Array[float] = [0.18, 0.52, 0.86]
		for k: int in range(fracciones.size()):
			cine.ir_a_tiempo(dur * fracciones[k])
			for _f: int in range(3):
				await get_tree().process_frame
			var img: Image = get_viewport().get_texture().get_image()
			if img != null:
				img.save_png(carpeta.path_join("%s_%02d.png" % [String(id), k + 1]))
		remove_child(cine)
		cine.queue_free()
		await get_tree().process_frame
	Sonido.parar_musica(0.0)
	get_tree().quit(0)


func _reiniciar() -> void:
	# Durante una carga no hay nada que reiniciar (y no se monta otra encima).
	if _cargando:
		return
	_transicion.cambiar(func() -> void:
		get_tree().paused = false
		Juego.pausado = false
		_pausa.visible = false
		_quitar_derrota()
		_quitar_resultados()
		_quitar_mision()
		_crear_mision.call_deferred()
	)


func _reiniciar_checkpoint() -> void:
	if _mision == null:
		return
	_raton(false)
	# v1.4: con naves contadas (campaña) volver al punto de control gasta una (Mision.reiniciar_punto_control).
	_mision.reiniciar_punto_control()


func _notification(que: int) -> void:
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_pausar_solo()


## Pausa automática (Accesibilidad › Pausa automática): nunca en headless, bot, perf ni capturas (Ajustes lo decide), y solo
## con una misión en vuelo: no sobre la pausa, los resultados, la tienda del comerciante ni con el árbol ya pausado.
func _pausar_solo() -> void:
	if not Ajustes.pausa_automatica_permitida() or _mision == null or _cargando or not _mision.is_inside_tree() or _pausa.visible \
			or _derrota != null or _resultados != null or (_tienda != null and _tienda.visible) or get_tree().paused:
		return
	_alternar_pausa()


func _alternar_pausa() -> void:
	if _pausa.visible:
		_pausa.cerrar()
		_raton(false)
	else:
		_pausa.abrir(_arcade != null or Juego.modo in DatosModoExtra.MODOS or Juego.modo == DatosRelevo.MODO)
		_raton(true)


# --- Modo Relevo (v1.7) ------------------------------------------------------------------------------------------

func _abrir_config_relevo() -> void:
	_preparar_entorno_ui()
	_relevo = null
	_config_relevo = ConfigRelevo.new()
	if not _ultima_config_relevo.is_empty():
		_config_relevo.configurar(_ultima_config_relevo)
	_config_relevo.empezar.connect(_iniciar_relevo)
	_config_relevo.volver.connect(func() -> void: _transicion.cambiar(_abrir_menu))
	_pantalla = _config_relevo
	_capa_ui.add_child(_config_relevo)


func _iniciar_relevo(cfg: Dictionary) -> void:
	_ultima_config_relevo = cfg.duplicate(true)
	_relevo = PartidaRelevo.new()
	var nombres_arr: Array[String] = []
	for n_v: Variant in (cfg.get("nombres", []) as Array):
		nombres_arr.append(String(n_v))
	var naves_arr: Array[StringName] = []
	for nv_v: Variant in (cfg.get("naves", []) as Array):
		naves_arr.append(StringName(String(nv_v)))
	var mandos_arr: Array[int] = []
	for m_v: Variant in (cfg.get("mandos", []) as Array):
		mandos_arr.append(int(m_v))
	_relevo.configurar(nombres_arr, naves_arr, int(cfg.get("rondas", DatosRelevo.RONDAS_DEFECTO)),
		StringName(String(cfg.get("modo_entrada", DatosRelevo.ENTRADA_COMPARTIDO))), mandos_arr)
	Juego.modo = DatosRelevo.MODO
	_transicion.cambiar(_mostrar_turno_relevo)


func _mostrar_turno_relevo() -> void:
	_quitar_mision()
	_quitar_res_relevo()
	_quitar_turno_relevo()
	_limpiar_pantallas()
	_raton(true)
	_turno_relevo = PantallaTurnoRelevo.new()
	_turno_relevo.listo.connect(func() -> void:
		_transicion.cambiar(_lanzar_turno_relevo)
	)
	add_child(_turno_relevo)
	_turno_relevo.mostrar(_relevo)


func _quitar_turno_relevo() -> void:
	if _turno_relevo != null:
		_turno_relevo.queue_free()
		_turno_relevo = null


func _lanzar_turno_relevo() -> void:
	_quitar_turno_relevo()
	_quitar_mision()
	if _relevo == null:
		_abrir_menu()
		return
	Juego.modo = DatosRelevo.MODO
	Juego.nave_elegida = _relevo.nave_actual()
	Juego.relevo_mundo = StringName(_relevo.mision_actual.get("mundo", &"m3"))
	_id = DatosRelevo.MODO
	_crear_mision()


func _mostrar_resultados_relevo() -> void:
	_quitar_mision()
	_quitar_turno_relevo()
	_quitar_res_relevo()
	_raton(true)
	_res_relevo = ResultadosRelevo.new()
	_res_relevo.revancha.connect(_revancha_relevo)
	_res_relevo.configurar.connect(func() -> void: _transicion.cambiar(_abrir_config_relevo))
	_res_relevo.ir_menu.connect(func() -> void: _transicion.cambiar(_abrir_menu))
	add_child(_res_relevo)
	_res_relevo.mostrar(_relevo)


func _quitar_res_relevo() -> void:
	if _res_relevo != null:
		_res_relevo.queue_free()
		_res_relevo = null


func _revancha_relevo() -> void:
	if _relevo == null:
		return
	_relevo.revancha()
	_transicion.cambiar(_mostrar_turno_relevo)


func _raton(visible_raton: bool) -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible_raton else Input.MOUSE_MODE_CAPTURED
