extends RefCounted
## v1.2 · FOCO (cámara lenta al fijar misiles): medidor que se gasta, espera y recarga; se agota y no se vuelve a entrar hasta
## recuperar un poco; opción apagada = sin efecto; la escala de tiempo se restaura SIEMPRE (pausa, muerte, fin de misión,
## tienda, salir del árbol, opción apagada) y no pisa un hit-stop; lee el ControlFuente (el bot no lo usa); widget del HUD;
## sonido amortiguado y la opción de Accesibilidad (guardados viejos sin la clave usan el defecto).

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const PASO: float = 1.0 / 60.0


func _estado() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "ajustes": Guardado.datos["ajustes"]}
	Guardado.persistir = false
	Guardado.datos["ajustes"] = (estado["ajustes"] as Dictionary).duplicate(true)
	Ajustes.recargar_desde_guardado()
	return estado


func _restaurar(estado: Dictionary) -> void:
	Engine.time_scale = 1.0
	EfectosPantalla.foco_nivel = 0.0
	Sonido.amortiguar(0.0)
	Guardado.datos["ajustes"] = estado["ajustes"]
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = bool(estado["persistir"])


func _foco_suelto() -> Foco:
	var foco: Foco = Foco.new()
	foco.aplica_tiempo = false
	return foco


## Corre `segundos` de tiempo real con la petición `quiere`.
func _correr(foco: Foco, segundos: float, quiere: bool) -> void:
	for _i: int in range(roundi(segundos / PASO)):
		foco.avanzar(PASO, quiere)


func test_datos_coherentes(_arbol: SceneTree) -> String:
	if DatosFoco.ESCALA_MIN < 0.7 or DatosFoco.ESCALA_MIN > 0.8:
		return "la escala del foco debe ser sutil (0,7 a 0,8)"
	# v1.4: el medidor se recarga rápido (antes tardaba más en recargarse que en gastarse y se sentía como un bloqueo).
	if DatosFoco.DURACION < 2.0 or DatosFoco.DURACION > 5.0 or DatosFoco.RECARGA > DatosFoco.DURACION:
		return "el medidor debe durar unos segundos y recargarse rápido"
	if DatosFoco.REENTRADA <= 0.0 or DatosFoco.REENTRADA >= 1.0 or DatosFoco.RETARDO <= 0.0:
		return "reentrada y retardo fuera de rango"
	if Ajustes.foco_intensidad() <= 0.0 and not Ajustes.valores.has("foco_intensidad"):
		return "por defecto el foco debe estar encendido"
	return ""


func test_medidor_gasta_espera_y_recarga(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	Ajustes.cambiar("foco_intensidad", 100.0)
	var foco: Foco = _foco_suelto()
	var error: String = ""
	_correr(foco, 1.0, true)
	if not foco.activo or foco.medidor >= 1.0 or foco.escala >= 1.0:
		error = "mantener el foco no gasta medidor ni baja el tiempo (medidor %.2f, escala %.2f)" % [foco.medidor, foco.escala]
	var esperado: float = 1.0 - 1.0 / DatosFoco.DURACION
	if error.is_empty() and absf(foco.medidor - esperado) > 0.03:
		error = "el gasto no sigue la duración (%.3f, esperaba %.3f)" % [foco.medidor, esperado]
	# Soltar: espera el retardo y recién entonces se recarga.
	var tras_soltar: float = foco.medidor
	if error.is_empty():
		_correr(foco, DatosFoco.RETARDO * 0.5, false)
		if foco.medidor > tras_soltar + 0.0001:
			error = "se recarga antes de pasar el retardo"
	if error.is_empty():
		_correr(foco, DatosFoco.RETARDO + 2.0, false)
		if foco.medidor <= tras_soltar + 0.1:
			error = "no se recarga pasado el retardo"
		elif foco.activo or foco.escala != 1.0 and foco.nivel > 0.5:
			error = "al soltar el foco sigue activo"
	if error.is_empty():
		_correr(foco, DatosFoco.RECARGA + DatosFoco.RETARDO + 1.0, false)
		if not is_equal_approx(foco.medidor, 1.0) or foco.escala != 1.0 or foco.nivel != 0.0:
			error = "no vuelve a lleno y a escala 1 (medidor %.3f, escala %.4f)" % [foco.medidor, foco.escala]
	foco.free()
	_restaurar(estado)
	return error


func test_se_agota_y_se_bloquea(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	Ajustes.cambiar("foco_intensidad", 100.0)
	var foco: Foco = _foco_suelto()
	var avisos: Array[int] = [0]
	foco.agotado.connect(func() -> void: avisos[0] += 1)
	var error: String = ""
	_correr(foco, DatosFoco.DURACION + 0.1, true)
	if avisos[0] != 1 or not foco.bloqueado or foco.activo or foco.medidor > 0.0:
		error = "al agotarse no avisa, no se bloquea o sigue activo (avisos %d, medidor %.3f)" % [avisos[0], foco.medidor]
	if error.is_empty():
		# Sigue pulsando: no entra hasta recuperar la fracción de reentrada.
		_correr(foco, 0.3, true)
		if foco.activo:
			error = "vuelve a entrar sin recuperar el medidor mínimo"
	if error.is_empty():
		_correr(foco, DatosFoco.RETARDO + DatosFoco.REENTRADA * DatosFoco.RECARGA + 0.4, false)
		foco.avanzar(PASO, true)
		if not foco.activo or foco.bloqueado:
			error = "no vuelve a entrar al recuperar la reentrada (medidor %.2f)" % foco.medidor
	foco.free()
	_restaurar(estado)
	return error


func test_opcion_apagada_sin_efecto_e_intensidad(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var foco: Foco = _foco_suelto()
	var error: String = ""
	Ajustes.cambiar("foco_intensidad", 0.0)
	_correr(foco, 2.0, true)
	if foco.activo or foco.escala != 1.0 or foco.medidor != 1.0 or foco.nivel != 0.0:
		error = "con la opción apagada el foco hace algo (escala %.2f, medidor %.2f)" % [foco.escala, foco.medidor]
	if error.is_empty():
		Ajustes.cambiar("foco_intensidad", 50.0)
		_correr(foco, 1.0, true)
		var esperada: float = 1.0 - (1.0 - DatosFoco.ESCALA_MIN) * 0.5
		if absf(foco.escala - esperada) > 0.01:
			error = "al 50 %% la escala debe ser %.3f y es %.3f" % [esperada, foco.escala]
	if error.is_empty():
		Ajustes.cambiar("foco_intensidad", 100.0)
		_correr(foco, 1.0, true)
		if absf(foco.escala - DatosFoco.ESCALA_MIN) > 0.01:
			error = "al 100 %% la escala debe ser %.3f y es %.3f" % [DatosFoco.ESCALA_MIN, foco.escala]
	foco.free()
	_restaurar(estado)
	return error


func test_guardado_viejo_sin_la_clave(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	Ajustes.valores.erase("foco_intensidad")
	var error: String = ""
	if not is_equal_approx(Ajustes.foco_intensidad(), DatosFoco.INTENSIDAD_DEFECTO / 100.0):
		error = "sin la clave debe usar el defecto, no fallar"
	Ajustes.cambiar("foco_intensidad", 300.0)
	if error.is_empty() and Ajustes.foco_intensidad() != 1.0:
		error = "la intensidad no se acota a 100 %"
	Ajustes.cambiar("foco_intensidad", -5.0)
	if error.is_empty() and Ajustes.foco_intensidad() != 0.0:
		error = "la intensidad no se acota a 0 %"
	_restaurar(estado)
	return error


## La nave de una misión de prueba con su foco aplicando el tiempo (en headless no lo hace solo).
func _con_nave(arbol: SceneTree) -> Mision:
	var mision: Mision = Base.crear_mision(arbol)
	mision.nave.foco.aplica_tiempo = true
	return mision


func test_el_tiempo_se_restaura_siempre(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	Ajustes.cambiar("foco_intensidad", 100.0)
	var mision: Mision = _con_nave(arbol)
	var foco: Foco = mision.nave.foco
	var error: String = ""
	var cierres: Array[String] = ["pausa", "muerte", "fin", "tienda", "opcion", "salir"]
	for cierre: String in cierres:
		foco.forzar = true
		foco.medidor = 1.0
		foco.bloqueado = false
		for _i: int in range(40):
			foco._process(PASO)
		if Engine.time_scale > DatosFoco.ESCALA_MIN + 0.03 or Engine.time_scale < DatosFoco.ESCALA_MIN - 0.03:
			error = "con el foco activo la escala no llega a %.2f (%.3f) antes del cierre %s" % [DatosFoco.ESCALA_MIN, Engine.time_scale, cierre]
			break
		var tienda: Comerciante = null
		match cierre:
			"pausa":
				arbol.paused = true
			"muerte":
				mision.nave.activa = false
			"fin":
				mision.finalizada = true
			"tienda":
				tienda = Comerciante.new()
				mision.tienda_actual = tienda
			"opcion":
				Ajustes.cambiar("foco_intensidad", 0.0)
			"salir":
				mision.nave.remove_child(foco)
		if cierre != "salir":
			foco._process(PASO)
		if not is_equal_approx(Engine.time_scale, 1.0) or foco.activo or foco.escala != 1.0 or EfectosPantalla.foco_nivel != 0.0 \
				or Sonido.amortiguado != 0.0:
			error = "tras %s la escala/efectos no se restauran (escala %.3f, tinte %.2f)" % [cierre, Engine.time_scale, EfectosPantalla.foco_nivel]
		# Se deja todo como estaba para el siguiente cierre.
		arbol.paused = false
		mision.nave.activa = true
		mision.finalizada = false
		mision.tienda_actual = null
		if tienda != null:
			tienda.free()
		Ajustes.cambiar("foco_intensidad", 100.0)
		if cierre == "salir":
			mision.nave.add_child(foco)
		if not error.is_empty():
			break
	foco.forzar = false
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_no_pisa_el_hit_stop(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	Ajustes.cambiar("foco_intensidad", 100.0)
	var mision: Mision = _con_nave(arbol)
	var foco: Foco = mision.nave.foco
	foco.forzar = true
	Engine.time_scale = 0.06
	Efectos.set(&"_escala_hasta_us", Time.get_ticks_usec() + 5000000)
	for _i: int in range(10):
		foco._process(PASO)
	var error: String = ""
	if not is_equal_approx(Engine.time_scale, 0.06):
		error = "el foco pisó el hit-stop (escala %.3f)" % Engine.time_scale
	Efectos.set(&"_escala_hasta_us", 0)
	Engine.time_scale = 1.0
	foco.forzar = false
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_lee_el_control_fuente_y_el_bot_no_lo_usa(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	Ajustes.cambiar("foco_intensidad", 100.0)
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var foco: Foco = nave.foco
	var error: String = ""
	if foco._quiere():
		error = "sin pulsar nada pide el foco"
	nave.control.misil = true
	# v1.4: basta mantener fijar con algún enemigo vivo en la misión (ya no hace falta tener un blanco en el cono).
	var vivos: Array[Enemigo] = mision.enemigos.duplicate()
	mision.enemigos.clear()
	if error.is_empty() and foco._quiere():
		error = "pulsar fijar sin ningún enemigo en la misión gasta el foco"
	mision.enemigos.append_array(vivos)
	if error.is_empty() and not vivos.is_empty() and not foco._quiere():
		error = "mantener fijar con enemigos vivos debe pedir el foco aunque no haya blanco en el cono"
	var blanco: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, Base.lejos(mision, 1)), 0)
	nave.fijacion.blancos.append(blanco)
	if error.is_empty() and not foco._quiere():
		error = "fijar con un blanco no pide el foco"
	nave.control.misil = false
	if error.is_empty() and foco._quiere():
		error = "sin mantener fijar pide el foco (lee Input en vez del control)"
	nave.fijacion.blancos.clear()
	# El bot: no lo usa por defecto, sí si se le permite o se fuerza.
	var bot: ControlBot = ControlBot.new()
	nave.control = bot
	bot.misil = true
	nave.fijacion.blancos.append(blanco)
	if error.is_empty() and foco._quiere():
		error = "el bot usa el foco por defecto (cambiaría el balance del QA)"
	foco.permitir_bot = true
	if error.is_empty() and not foco._quiere():
		error = "con permitir_bot el bot no puede usar el foco"
	foco.permitir_bot = false
	nave.fijacion.blancos.clear()
	nave.control = mision.control
	bot.free()
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_medidor_en_el_hud(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	Ajustes.cambiar("foco_intensidad", 100.0)
	var mision: Mision = Base.crear_mision(arbol)
	var foco: Foco = mision.nave.foco
	var medidor: MedidorFoco = MedidorFoco.crear(mision.nave)
	arbol.root.add_child(medidor)
	medidor._lleno_t = 99.0
	var error: String = ""
	if medidor.debe_verse():
		error = "el medidor se ve con el foco lleno y quieto"
	foco.medidor = 0.4
	if error.is_empty() and not medidor.debe_verse():
		error = "el medidor no se ve mientras se recarga"
	for _i: int in range(40):
		medidor._process(PASO)
	if error.is_empty() and not medidor.visible:
		error = "el medidor no aparece"
	if error.is_empty() and not is_equal_approx(medidor.barra.valor, 0.4):
		error = "la barra no sigue al medidor (%.2f)" % medidor.barra.valor
	foco.bloqueado = true
	foco.medidor = 0.0
	if error.is_empty() and not medidor.debe_verse():
		error = "agotado no se ve"
	Ajustes.cambiar("foco_intensidad", 0.0)
	if error.is_empty() and medidor.debe_verse():
		error = "con la opción apagada el medidor se ve"
	foco.bloqueado = false
	foco.medidor = 1.0
	arbol.root.remove_child(medidor)
	medidor.free()
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_sonido_amortiguado(_arbol: SceneTree) -> String:
	Sonido.amortiguar(0.6)
	var error: String = ""
	if not is_equal_approx(Sonido.amortiguado, 0.6):
		error = "el sonido no guarda el nivel amortiguado"
	Sonido.amortiguar(5.0)
	if error.is_empty() and Sonido.amortiguado != 1.0:
		error = "el nivel amortiguado no se acota"
	Sonido.amortiguar(0.0)
	if error.is_empty() and Sonido.amortiguado != 0.0:
		error = "no se quita el amortiguado"
	if error.is_empty() and (DatosFoco.CORTE_HZ >= DatosFoco.CORTE_LIBRE_HZ or DatosFoco.BUSES_AMORTIGUADOS.is_empty()):
		error = "datos del sonido amortiguado incoherentes"
	return error


func test_opcion_en_accesibilidad(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var opciones: Opciones = Opciones.new()
	arbol.root.add_child(opciones)
	await arbol.process_frame
	var error: String = ""
	opciones._mostrar_tab(&"accesibilidad")
	opciones._slider_foco.value = 40.0
	if not is_equal_approx(Ajustes.foco_intensidad(), 0.4):
		error = "el control de foco no llega a Ajustes"
	if error.is_empty():
		opciones._slider_foco.value = 0.0
		if Ajustes.foco_intensidad() != 0.0:
			error = "el control de foco no puede apagarlo"
	if error.is_empty():
		Ajustes.cambiar("foco_intensidad", 65.0)
		opciones._refrescar_valores()
		if not is_equal_approx(opciones._slider_foco.value, 65.0) or opciones._val_foco.text != "65%":
			error = "al refrescar, el control de foco no muestra lo guardado"
	if error.is_empty() and opciones._slider_foco.focus_mode == Control.FOCUS_NONE:
		error = "el control de foco no se puede alcanzar con el foco de teclado o mando"
	opciones.free()
	_restaurar(estado)
	return error
