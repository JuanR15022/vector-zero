extends RefCounted
## Pruebas del copiloto (v1.4, DatosCopiloto · ColaCopiloto · SensoresCopiloto · autoload Copiloto): líneas cortas con
## texto es/en y voz propia, prioridades y descartes de la cola, esperas por categoría, caducidad, niveles (completo /
## esencial / apagado), convivencia con la Radio (calla con historia, la Radio espera su aviso), misil entrante con lado
## y distancia que se acorta hasta "¡rompe ya!", terreno al frente con la salida libre, daño por zonas, escudo, munición,
## subtítulos y opciones. Todo en headless: el audio es un no-op y la lógica se mide igual.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const PALABRAS_MAX: int = 5
const DURACION_MAX: float = 1.9


func _textos() -> Dictionary:
	var textos: Dictionary = {}
	var archivo: FileAccess = FileAccess.open("res://i18n/textos.csv", FileAccess.READ)
	if archivo == null:
		return textos
	while not archivo.eof_reached():
		var fila: PackedStringArray = archivo.get_csv_line()
		if fila.size() >= 3 and not fila[0].is_empty() and fila[0] != "keys":
			textos[fila[0]] = [fila[1], fila[2]]
	archivo.close()
	return textos


func _estado() -> Dictionary:
	var estado: Dictionary = {"persistir": Guardado.persistir, "ajustes": Guardado.datos["ajustes"], "simuladas": Sonido.voces_simuladas}
	Guardado.persistir = false
	Guardado.datos["ajustes"] = (estado["ajustes"] as Dictionary).duplicate(true)
	Ajustes.recargar_desde_guardado()
	Ajustes.cambiar("copiloto_nivel", DatosCopiloto.NIVEL_COMPLETO)
	Ajustes.cambiar("subtitulos", true)
	Radio.vaciar()
	Copiloto.reiniciar()
	return estado


func _restaurar(estado: Dictionary) -> void:
	Radio.vaciar()
	Copiloto.reiniciar()
	Sonido.parar_voz()
	Sonido.voces_simuladas = bool(estado["simuladas"])
	Guardado.datos["ajustes"] = estado["ajustes"]
	Ajustes.recargar_desde_guardado()
	Guardado.persistir = bool(estado["persistir"])


## Avanza la cola del copiloto `segundos` en pasos de 0,05 s (sin frames del motor).
func _pasar(segundos: float) -> void:
	var t: float = 0.0
	while t < segundos:
		Copiloto._reloj += 0.05
		Copiloto._avanzar_cola(0.05)
		t += 0.05


func test_lineas_cortas_con_texto_y_voz(_arbol: SceneTree) -> String:
	var textos: Dictionary = _textos()
	var claves: Array[String] = DatosCopiloto.claves()
	if claves.size() < 40:
		return "el copiloto debería tener al menos 40 líneas (tiene %d)" % claves.size()
	for clave: String in claves:
		if not textos.has(clave):
			return "falta la fila de %s en textos.csv" % clave
		for idioma: int in [0, 1]:
			var texto: String = String((textos[clave] as Array)[idioma])
			if texto.strip_edges().is_empty():
				return "%s sin texto en %s" % [clave, ["es", "en"][idioma]]
			if texto.split(" ", false).size() > PALABRAS_MAX:
				return "%s es larga para un aviso (%s)" % [clave, texto]
		if not DatosVoces.existe(clave):
			return "falta la voz de %s (py -3.13 tools/voces/generar_voces.py)" % clave
		var audio: AudioStream = DatosVoces.cargar(clave)
		if audio == null or audio.get_length() <= 0.2 or audio.get_length() > DURACION_MAX:
			return "la voz de %s dura %.2f s (debe ser un aviso corto)" % [clave, audio.get_length() if audio != null else 0.0]
	for categoria: Variant in DatosCopiloto.CATEGORIAS:
		var ficha: Dictionary = DatosCopiloto.CATEGORIAS[categoria] as Dictionary
		for campo: String in ["prio", "espera", "caduca", "esencial"]:
			if not ficha.has(campo):
				return "a la categoría %s le falta %s" % [categoria, campo]
	# Lo que salva la vida tiene que salir también en "solo lo esencial".
	for vital: StringName in [&"rompe", &"misil_aviso", &"misil", &"terreno", &"escudo", &"casco", &"zona"]:
		if not bool(DatosCopiloto.categoria(vital)["esencial"]):
			return "%s debe ser esencial" % vital
	return ""


func test_cola_prioridades_y_descartes(_arbol: SceneTree) -> String:
	var cola: ColaCopiloto = ColaCopiloto.new()
	# Lo trivial sale si no hay nada más...
	if not cola.pedir(&"derribo", "COP_V_DERRIBO_1", 0.0):
		return "un aviso trivial con la cola vacía debe aceptarse"
	var primera: Dictionary = cola.avanzar(0.016, 0.0)
	if String(primera.get("clave", "")) != "COP_V_DERRIBO_1" or bool(primera["interrumpe"]):
		return "la primera línea debe sonar sin interrumpir a nadie (%s)" % primera
	cola.fijar_duracion(0.8)
	# ...y se descarta si ya hay algo sonando o en cola.
	if cola.pedir(&"contactos", "COP_V_CONTACTOS", 0.1):
		return "lo trivial debe descartarse mientras suena otra línea"
	if not cola.pedir(&"municion", "COP_V_SIN_MISILES", 0.1):
		return "un aviso normal debe quedar en cola mientras suena otro"
	if not cola.avanzar(0.1, 0.2).is_empty():
		return "un aviso normal no debe cortar la línea en curso"
	# Lo crítico corta a lo que vale menos y pasa por delante de la cola.
	if not cola.pedir(&"misil", "COP_V_MISIL_IZQ", 0.2):
		return "el aviso de misil debe aceptarse"
	var critica: Dictionary = cola.avanzar(0.016, 0.22)
	if String(critica.get("clave", "")) != "COP_V_MISIL_IZQ" or not bool(critica["interrumpe"]):
		return "lo crítico debe interrumpir un aviso trivial (%s)" % critica
	cola.fijar_duracion(1.1)
	# Otro crítico no corta a un crítico; lo urgente sí.
	cola.pedir(&"misil", "COP_V_DIST_300", 0.3)
	if not cola.avanzar(0.016, 0.32).is_empty():
		return "un aviso crítico no debe cortar a otro crítico"
	cola.pedir(&"rompe", "COP_V_ROMPE", 0.4)
	var urgente: Dictionary = cola.avanzar(0.016, 0.42)
	if String(urgente.get("clave", "")) != "COP_V_ROMPE" or not bool(urgente["interrumpe"]):
		return "\"¡rompe ya!\" debe cortar cualquier aviso (%s)" % urgente
	cola.fijar_duracion(0.6)
	# El escalón de distancia y el aviso de munición ya caducaron cuando termina (0,7 s y 4 s): solo queda el de munición.
	var siguiente: Dictionary = cola.avanzar(1.5, 1.95)
	if String(siguiente.get("clave", "")) != "COP_V_SIN_MISILES":
		return "tras lo urgente debe salir lo que siga vigente y no el escalón viejo (%s)" % siguiente
	cola.fijar_duracion(0.9)
	# Espera por categoría: no se repite hasta que pase.
	var espera: float = float(DatosCopiloto.categoria(&"municion")["espera"])
	cola.avanzar(2.0, 4.0)
	if cola.pedir(&"municion", "COP_V_SIN_BENGALAS", 4.0):
		return "la categoría munición debe respetar su espera de %.1f s" % espera
	if not cola.pedir(&"municion", "COP_V_SIN_BENGALAS", 1.95 + espera + 0.1):
		return "pasada la espera, la categoría vuelve a estar libre"
	# Caducidad: un aviso que no pudo salir a tiempo no sale viejo.
	var vieja: ColaCopiloto = ColaCopiloto.new()
	vieja.pedir(&"terreno", "COP_V_ARRIBA", 0.0)
	if not vieja.avanzar(0.1, 0.1, ColaCopiloto.BLOQUEADO).is_empty():
		return "con la radio bloqueando no debe sonar nada"
	if not vieja.avanzar(0.1, 0.1 + float(DatosCopiloto.categoria(&"terreno")["caduca"]) + 0.1).is_empty() or vieja.pendientes() != 0:
		return "un aviso de terreno caducado no debe sonar tarde"
	# Cola corta: se queda con lo de más prioridad.
	var llena: ColaCopiloto = ColaCopiloto.new()
	llena.pedir(&"municion", "COP_V_SIN_MISILES", 0.0)
	llena.pedir(&"objetivo", "COP_V_OBJETIVO", 0.0)
	llena.pedir(&"detras", "COP_V_DETRAS", 0.0)
	llena.pedir(&"zona", "COP_V_ZONA_MOTOR_1", 0.0)
	llena.pedir(&"escudo", "COP_V_ESCUDO_CAIDO", 0.0)
	if llena.pendientes() != DatosCopiloto.COLA_MAX:
		return "la cola no debe pasar de %d avisos (tiene %d)" % [DatosCopiloto.COLA_MAX, llena.pendientes()]
	var orden: Array[String] = []
	for _i: int in range(DatosCopiloto.COLA_MAX):
		var item: Dictionary = llena.avanzar(3.0, 0.0)
		orden.append(String(item.get("clave", "")))
	if orden[0] != "COP_V_ZONA_MOTOR_1" or orden[1] != "COP_V_ESCUDO_CAIDO" or orden[2] != "COP_V_SIN_MISILES":
		return "la cola debe ordenar por prioridad y, a igual prioridad, por llegada (%s)" % str(orden)
	return ""


func test_niveles_completo_esencial_apagado(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	if Ajustes.copiloto_nivel() != DatosCopiloto.NIVEL_COMPLETO or Ajustes.volumen_copiloto() <= 0.0:
		error = "por defecto el copiloto va completo y con volumen"
	Ajustes.cambiar("copiloto_nivel", DatosCopiloto.NIVEL_ESENCIAL)
	if error.is_empty() and Copiloto.decir(&"derribo", DatosCopiloto.DERRIBOS[0]):
		error = "en \"solo lo esencial\" no se cantan los derribos"
	if error.is_empty() and Copiloto.decir(&"municion", DatosCopiloto.SIN_MISILES):
		error = "en \"solo lo esencial\" no se avisa de la munición"
	if error.is_empty() and not Copiloto.decir(&"misil_aviso", String(DatosCopiloto.MISIL_LADO[&"cola"])):
		error = "en \"solo lo esencial\" el misil entrante sí se avisa"
	Ajustes.cambiar("copiloto_nivel", DatosCopiloto.NIVEL_APAGADO)
	Copiloto.reiniciar()
	if error.is_empty() and (Copiloto.decir(&"rompe", DatosCopiloto.ROMPE) or Copiloto.avisar(&"fijando")):
		error = "apagado, el copiloto no dice nada"
	_pasar(0.3)
	if error.is_empty() and not Copiloto.historial.is_empty():
		error = "apagado, no debe sonar ninguna línea"
	_restaurar(estado)
	return error


func test_no_pisa_a_la_radio_y_la_radio_lo_espera(_arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	var dichas: Array[String] = []
	var anotar: Callable = func(clave: String, _categoria: StringName, _duracion: float) -> void: dichas.append(clave)
	Copiloto.linea.connect(anotar)
	# Línea de historia sonando: el copiloto calla, hasta lo urgente; y lo que esperaba caduca en vez de salir tarde.
	Radio.decir(&"mendez", "RADIO_M1_001", 3.0, DatosRadioGuion.PRIO_HISTORIA)
	Radio._process(0.016)
	if not Radio.voz_viva() or Copiloto.bloqueo_radio() != ColaCopiloto.BLOQUEADO:
		error = "una línea de historia debe bloquear al copiloto"
	Copiloto.decir(&"rompe", DatosCopiloto.ROMPE)
	Copiloto.decir(&"escudo", DatosCopiloto.ESCUDO_CAIDO)
	_pasar(1.0)
	if error.is_empty() and not dichas.is_empty():
		error = "el copiloto habló encima de una línea de historia (%s)" % str(dichas)
	Radio.vaciar()
	_pasar(0.2)
	if error.is_empty() and dichas != ["COP_V_ESCUDO_CAIDO"]:
		error = "al callar la radio debe salir lo vigente (escudo) y no el \"rompe\" viejo (%s)" % str(dichas)
	# Línea de ambiente: solo pasa lo crítico.
	dichas.clear()
	Copiloto.reiniciar()
	Radio.decir(&"clara", "RADIO_M1_010", 3.0, DatosRadioGuion.PRIO_AMBIENTE)
	Radio._process(0.016)
	Copiloto.decir(&"municion", DatosCopiloto.SIN_MISILES)
	Copiloto.decir(&"terreno", String(DatosCopiloto.TERRENO[&"arriba"]))
	_pasar(0.3)
	if error.is_empty() and dichas != ["COP_V_ARRIBA"]:
		error = "sobre una línea de ambiente solo debe pasar lo crítico (%s)" % str(dichas)
	# La Radio espera a que el copiloto termine su aviso antes de empezar la línea siguiente (un máximo).
	dichas.clear()
	Radio.vaciar()
	Copiloto.reiniciar()
	Copiloto.decir(&"escudo", DatosCopiloto.ESCUDO_BAJO_L)
	_pasar(0.05)
	if error.is_empty() and not Copiloto.hablando():
		error = "el copiloto debería estar hablando"
	Radio.decir(&"mendez", "RADIO_M1_001", 3.0, DatosRadioGuion.PRIO_HISTORIA)
	Radio._process(0.1)
	if error.is_empty() and not Radio.activa().is_empty() and Radio.voz_viva():
		error = "la radio debe esperar a que el copiloto termine su aviso"
	_pasar(2.0)
	Radio._process(0.1)
	if error.is_empty() and (not Radio.voz_viva() or String(Radio.activa().get("clave", "")) != "RADIO_M1_001"):
		error = "cuando el copiloto termina, la línea de radio empieza"
	# ...y nunca espera más de ESPERA_RADIO_MAX aunque el copiloto encadene avisos.
	Radio.vaciar()
	Copiloto.reiniciar()
	Radio.decir(&"mendez", "RADIO_M1_008", 3.0, DatosRadioGuion.PRIO_HISTORIA)
	var esperado: float = 0.0
	while esperado < DatosCopiloto.ESPERA_RADIO_MAX + 0.5 and not Radio.voz_viva():
		Copiloto.decir(&"misil", String(DatosCopiloto.MISIL_LADO[&"cola"]) if int(esperado * 10.0) % 2 == 0 else DatosCopiloto.escalon_distancia(150))
		Copiloto.decir(&"rompe", DatosCopiloto.ROMPE)
		Copiloto._avanzar_cola(0.1)
		Copiloto.cola.fijar_duracion(5.0)
		Copiloto._reloj += 0.1
		Radio._process(0.1)
		esperado += 0.1
	if error.is_empty() and (not Radio.voz_viva() or esperado > DatosCopiloto.ESPERA_RADIO_MAX + 0.25):
		error = "la radio no debe esperar al copiloto más de %.1f s (esperó %.1f)" % [DatosCopiloto.ESPERA_RADIO_MAX, esperado]
	if error.is_empty() and esperado < DatosCopiloto.ESPERA_RADIO_MAX - 0.25:
		error = "con el copiloto hablando sin parar la radio debía esperar su máximo (esperó %.1f s)" % esperado
	Copiloto.linea.disconnect(anotar)
	_restaurar(estado)
	return error


func test_lado_y_escalones_del_misil(_arbol: SceneTree) -> String:
	var base: Basis = Basis.IDENTITY
	var casos: Dictionary = {
		&"frente": Vector3(10.0, 5.0, -200.0), &"cola": Vector3(-20.0, 0.0, 150.0),
		&"izquierda": Vector3(-150.0, 10.0, -20.0), &"derecha": Vector3(120.0, -30.0, 40.0),
	}
	for esperado: StringName in casos:
		var lado: StringName = SensoresCopiloto.lado(base, casos[esperado] as Vector3)
		if lado != esperado:
			return "un misil en %s debe venir por %s (dio %s)" % [casos[esperado], esperado, lado]
	# Con la nave girada 90° a la derecha (morro hacia +X), lo que está en -Z queda a su izquierda.
	var girada: Basis = Basis(Vector3.UP, -PI * 0.5)
	if SensoresCopiloto.lado(girada, Vector3(0.0, 0.0, -100.0)) != &"izquierda":
		return "el lado debe medirse respecto al morro de la nave, no al mundo"
	if SensoresCopiloto.escalon(450.0) != 0 or SensoresCopiloto.escalon(299.0) != 300 or SensoresCopiloto.escalon(250.0) != 300 \
			or SensoresCopiloto.escalon(40.0) != 150:
		return "los escalones de distancia no cuadran con DatosCopiloto.MISIL_ESCALONES"
	# Misil que se acerca de 430 m a 0 a 85 m/s, sondeado a 8 Hz: lado, 300, 150 y "rompe", cada uno una vez y en orden.
	var estado: Dictionary = {}
	var dicho: Array[String] = []
	var distancia: float = 430.0
	var paso: float = 1.0 / DatosCopiloto.SONDEO_HZ
	while distancia > 0.0:
		var aviso: Dictionary = SensoresCopiloto.aviso_misil(estado, distancia, 85.0, &"izquierda")
		if not aviso.is_empty():
			dicho.append(String(aviso["clave"]))
		distancia -= 85.0 * paso
	var esperado_orden: Array[String] = ["COP_V_MISIL_IZQ", "COP_V_DIST_300", "COP_V_DIST_150", "COP_V_ROMPE"]
	if dicho != esperado_orden:
		return "el misil debe cantarse con el lado y la distancia que se acorta (%s)" % str(dicho)
	# Lanzado a bocajarro: directo "¡rompe ya!", sin recitar distancias.
	var cerca: Dictionary = {}
	var primero: Dictionary = SensoresCopiloto.aviso_misil(cerca, 55.0, 80.0, &"cola")
	if String(primero.get("clave", "")) != DatosCopiloto.ROMPE or not SensoresCopiloto.aviso_misil(cerca, 40.0, 80.0, &"cola").is_empty():
		return "un misil a bocajarro debe dar un solo \"¡rompe ya!\""
	# Un misil que se aleja no vuelve a cantar escalones mayores.
	var lejos: Dictionary = {"anunciado": true, "escalon": 150}
	if not SensoresCopiloto.aviso_misil(lejos, 350.0, -30.0, &"cola").is_empty():
		return "un misil que se aleja no debe cantar distancias"
	return ""


func test_misil_entrante_en_mision(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	Copiloto.reiniciar()
	nave.vuelo.orientacion = Basis.IDENTITY
	nave.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 300.0, 0.0))
	nave.velocidad_mundo = Vector3.ZERO
	var datos_m: Dictionary = {"dano": 15.0, "velocidad": 90.0, "giro": 1.2, "vida": 8.0, "proximidad": 4.0}
	var desde: Vector3 = nave.global_position + Vector3(-380.0, 0.0, -40.0)
	var misil: Misil = mision.misiles_enemigos.lanzar(desde, Vector3.RIGHT, nave, datos_m, null)
	var error: String = ""
	var paso: float = 1.0 / DatosCopiloto.SONDEO_HZ
	var sub: int = 6
	# El misil vuela (a mano, sin frames) y el copiloto sondea a su frecuencia.
	for _i: int in range(48):
		if not misil.activo:
			break
		Copiloto.sondear(paso)
		for _k: int in range(sub):
			if misil.activo:
				misil._physics_process(paso / float(sub))
			Copiloto._reloj += paso / float(sub)
			Copiloto._avanzar_cola(paso / float(sub))
	var dichas: Array[String] = Copiloto.historial.duplicate()
	if not "COP_V_MISIL_IZQ" in dichas:
		error = "no avisó del misil por la izquierda (%s)" % str(dichas)
	elif dichas.find("COP_V_ROMPE") < 0:
		error = "no gritó \"¡rompe ya!\" antes del impacto (%s)" % str(dichas)
	else:
		var cantadas: int = 0
		var ultimo: int = 9999
		for clave: String in dichas:
			if clave.begins_with("COP_V_DIST_"):
				var valor: int = clave.trim_prefix("COP_V_DIST_").to_int()
				if valor >= ultimo:
					error = "las distancias deben acortarse (%s)" % str(dichas)
				ultimo = valor
				cantadas += 1
		if error.is_empty() and cantadas < 1:
			error = "debe cantar al menos una distancia entre el aviso y el \"rompe\" (%s)" % str(dichas)
		if error.is_empty() and dichas.find("COP_V_ROMPE") < dichas.find("COP_V_MISIL_IZQ"):
			error = "el orden debe ser lado, distancia, rompe (%s)" % str(dichas)
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_misil_evadido(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	Copiloto.reiniciar()
	nave.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 300.0, 0.0))
	var datos_m: Dictionary = {"dano": 15.0, "velocidad": 60.0, "giro": 1.2, "vida": 8.0, "proximidad": 4.0}
	var misil: Misil = mision.misiles_enemigos.lanzar(nave.global_position + Vector3(0.0, 0.0, 300.0), Vector3.FORWARD, nave, datos_m, null)
	var paso: float = 1.0 / DatosCopiloto.SONDEO_HZ
	Copiloto.sondear(paso)
	_pasar(1.5)
	misil.perdido = true
	# El episodio se cierra tras MISIL_FIN_EPISODIO sin amenaza (no al primer sondeo: puede venir otro misil detrás).
	Copiloto._reloj += paso
	Copiloto.sondear(paso)
	_pasar(0.3)
	var error: String = ""
	if DatosCopiloto.EVADIDO in Copiloto.historial:
		error = "no debe cantar \"evadido\" al instante: espera a que no venga otro misil"
	var espera: float = 0.0
	while espera < DatosCopiloto.MISIL_FIN_EPISODIO + paso:
		Copiloto._reloj += paso
		Copiloto.sondear(paso)
		espera += paso
	_pasar(1.6)
	if error.is_empty() and Copiloto.historial.find("COP_V_MISIL_COLA") != 0:
		error = "debe avisar del misil en cola (%s)" % str(Copiloto.historial)
	elif error.is_empty() and not DatosCopiloto.EVADIDO in Copiloto.historial:
		error = "un misil que pierde el rastro sin dar debe cantarse como evadido (%s)" % str(Copiloto.historial)
	misil.apagar()
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


## Una salva de cuatro misiles no se recita cuatro veces: un aviso con el lado, los escalones una vez y los "rompe" que
## deje su espera. Y un misil que te da no se canta como evadido.
func test_salva_de_misiles_no_satura(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	Copiloto.reiniciar()
	nave.vuelo.orientacion = Basis.IDENTITY
	nave.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 300.0, 0.0))
	nave.velocidad_mundo = Vector3.ZERO
	nave.salud.inmortal = true
	var datos_m: Dictionary = {"dano": 1.0, "velocidad": 90.0, "giro": 1.2, "vida": 8.0, "proximidad": 4.0}
	var salva: Array[Misil] = []
	for k: int in range(4):
		var desde: Vector3 = nave.global_position + Vector3(0.0, float(k) * 6.0, 330.0 + float(k) * 45.0)
		salva.append(mision.misiles_enemigos.lanzar(desde, Vector3.FORWARD, nave, datos_m, null))
	var paso: float = 1.0 / DatosCopiloto.SONDEO_HZ
	var sub: int = 6
	for _i: int in range(80):
		Copiloto.sondear(paso)
		for _k: int in range(sub):
			for misil: Misil in salva:
				if misil.activo:
					misil._physics_process(paso / float(sub))
			Copiloto._reloj += paso / float(sub)
			Copiloto._avanzar_cola(paso / float(sub))
	var dichas: Array[String] = Copiloto.historial.duplicate()
	var lados: int = 0
	var escalones: int = 0
	var rompes: int = 0
	for clave: String in dichas:
		if clave in DatosCopiloto.MISIL_LADO.values():
			lados += 1
		elif clave.begins_with("COP_V_DIST_"):
			escalones += 1
		elif clave == DatosCopiloto.ROMPE:
			rompes += 1
	var error: String = ""
	if lados != 1:
		error = "una salva se avisa una vez con su lado (se avisó %d veces: %s)" % [lados, str(dichas)]
	elif escalones > DatosCopiloto.MISIL_ESCALONES.size():
		error = "los escalones de distancia no se repiten por cada misil de la salva (%s)" % str(dichas)
	elif rompes < 1 or rompes > 2:
		error = "\"¡rompe ya!\" debe sonar, pero no una vez por misil (%d: %s)" % [rompes, str(dichas)]
	elif dichas.size() > 6:
		error = "cuatro misiles no deben pasar de 6 avisos (%d: %s)" % [dichas.size(), str(dichas)]
	# Si un misil te dio durante el episodio, no hay "misil evadido".
	Copiloto.reiniciar()
	var ultimo: Misil = mision.misiles_enemigos.lanzar(nave.global_position + Vector3(0.0, 0.0, 200.0), Vector3.FORWARD, nave, datos_m, null)
	Copiloto.sondear(paso)
	_pasar(0.5)
	Eventos.jugador_golpeado.emit(Golpe.new(5.0, Golpe.MISIL, null, nave.global_position), 5.0)
	ultimo.apagar()
	var t: float = 0.0
	while t < DatosCopiloto.MISIL_FIN_EPISODIO + 0.5:
		Copiloto._reloj += paso
		Copiloto.sondear(paso)
		t += paso
	_pasar(1.5)
	if error.is_empty() and DatosCopiloto.EVADIDO in Copiloto.historial:
		error = "un misil que te dio no se canta como evadido (%s)" % str(Copiloto.historial)
	for misil: Misil in salva:
		if misil.activo:
			misil.apagar()
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_terreno_al_frente_dice_la_salida(arbol: SceneTree) -> String:
	if SensoresCopiloto.aviso_terreno({&"arriba": true, &"izquierda": true}) != "COP_V_ARRIBA":
		return "con arriba libre se dice \"¡arriba!\""
	if SensoresCopiloto.aviso_terreno({&"arriba": false, &"izquierda": false, &"derecha": true, &"abajo": true}) != "COP_V_DERECHA":
		return "sin arriba ni izquierda se dice \"¡derecha!\""
	if SensoresCopiloto.aviso_terreno({}) != "COP_V_PARED":
		return "sin salida se dice \"¡pared al frente!\""
	if not is_equal_approx(SensoresCopiloto.alcance_terreno(1000.0), DatosCopiloto.TERRENO_MAX) \
			or not is_equal_approx(SensoresCopiloto.alcance_terreno(1.0), DatosCopiloto.TERRENO_MIN):
		return "el alcance del rayo de terreno debe quedar entre el mínimo y el máximo"
	var estado: Dictionary = _estado()
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	# Un muro bajo y ancho lejos de todo: por encima se pasa; por los lados y por abajo, no.
	var centro: Vector3 = Vector3(6000.0, 6000.0, 6000.0)
	var muro: StaticBody3D = StaticBody3D.new()
	muro.collision_layer = Capas.MUNDO
	muro.collision_mask = 0
	var forma: CollisionShape3D = CollisionShape3D.new()
	var caja: BoxShape3D = BoxShape3D.new()
	caja.size = Vector3(600.0, 300.0, 4.0)
	forma.shape = caja
	muro.add_child(forma)
	mision.add_child(muro)
	muro.global_position = centro + Vector3(0.0, -142.0, 0.0)
	await arbol.physics_frame
	await arbol.physics_frame
	Copiloto.reiniciar()
	var error: String = ""
	nave.vuelo.orientacion = Basis.IDENTITY
	nave.velocidad_mundo = Vector3(0.0, 0.0, -80.0)
	# Lejos todavía: nada.
	nave.global_transform = Transform3D(Basis.IDENTITY, centro + Vector3(0.0, 0.0, 300.0))
	Copiloto._sondear_terreno()
	Copiloto._sondear_terreno()
	_pasar(0.1)
	if not Copiloto.historial.is_empty():
		error = "con el muro a 300 m no debe avisar (%s)" % str(Copiloto.historial)
	# A menos de TERRENO_TIEMPO de chocar y acercándose (dos sondeos): "¡arriba!".
	nave.global_transform = Transform3D(Basis.IDENTITY, centro + Vector3(0.0, 0.0, 52.0))
	Copiloto._sondear_terreno()
	_pasar(0.05)
	if error.is_empty() and not Copiloto.historial.is_empty():
		error = "un solo sondeo no basta para avisar (evita falsos avisos al rozar)"
	nave.global_transform = Transform3D(Basis.IDENTITY, centro + Vector3(0.0, 0.0, 42.0))
	Copiloto._sondear_terreno()
	_pasar(0.1)
	if error.is_empty() and Copiloto.historial != ["COP_V_ARRIBA"]:
		error = "ante un muro bajo debe decir \"¡arriba!\" (%s)" % str(Copiloto.historial)
	# Enseguida no repite (espera de la categoría)...
	nave.global_transform = Transform3D(Basis.IDENTITY, centro + Vector3(0.0, 0.0, 36.0))
	Copiloto._sondear_terreno()
	nave.global_transform = Transform3D(Basis.IDENTITY, centro + Vector3(0.0, 0.0, 30.0))
	Copiloto._sondear_terreno()
	_pasar(0.5)
	if error.is_empty() and Copiloto.historial.size() != 1:
		error = "el aviso de terreno no debe repetirse antes de su espera (%s)" % str(Copiloto.historial)
	# ...y alejándose del muro (volando hacia atrás) tampoco avisa.
	Copiloto.reiniciar()
	nave.velocidad_mundo = Vector3(0.0, 0.0, 80.0)
	nave.global_transform = Transform3D(Basis.IDENTITY, centro + Vector3(0.0, 0.0, 30.0))
	Copiloto._sondear_terreno()
	Copiloto._sondear_terreno()
	_pasar(0.1)
	if error.is_empty() and not Copiloto.historial.is_empty():
		error = "volando en sentido contrario al muro no debe avisar (%s)" % str(Copiloto.historial)
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_zonas_escudo_y_municion(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	Copiloto.reiniciar()
	var paso: float = 1.0 / DatosCopiloto.SONDEO_HZ
	Copiloto.sondear(paso)
	_pasar(3.0)
	Copiloto.historial.clear()
	var error: String = ""
	# Daño por zonas (señal que la nave ya emite): ala izquierda humeando, luego ardiendo.
	nave.danos.registrar(Vector3(-2.0, 0.0, 0.2), nave.salud.vida_max * 0.3, nave.salud.vida_max)
	_pasar(2.0)
	if Copiloto.historial != ["COP_V_ZONA_ALA_IZQ_1"]:
		error = "debe avisar del ala izquierda dañada (%s)" % str(Copiloto.historial)
	# El aviso por la API pública (la señal nueva de Eventos) no repite lo ya dicho, y sí canta un estado peor.
	if error.is_empty() and Copiloto.avisar(&"zona_danada", {"zona": DatosDanoZonas.ALA_IZQ, "fraccion": 0.4}):
		error = "avisar() no debe repetir un estado de zona ya dicho"
	if error.is_empty() and not Copiloto.avisar(&"zona_danada", {"zona": DatosDanoZonas.MOTOR, "fraccion": 0.75}):
		error = "avisar(zona_danada) con el motor al 75 % de daño debe aceptarse"
	_pasar(2.5)
	if error.is_empty() and Copiloto.ultima != "COP_V_ZONA_MOTOR_2":
		error = "el motor ardiendo debe cantarse (%s)" % Copiloto.ultima
	nave.danos.reparar_todo()
	_pasar(1.5)
	if error.is_empty() and Copiloto.ultima != DatosCopiloto.REPARADO:
		error = "al reparar las zonas debe decir \"daños reparados\" (%s)" % Copiloto.ultima
	# Escudo: bajo, caído y restablecido (con rearme: no repite mientras siga abajo).
	Copiloto.historial.clear()
	Copiloto._reloj += 30.0
	nave.salud.escudo = nave.salud.escudo_max * 0.2
	Copiloto._sondear_salud()
	Copiloto._sondear_salud()
	_pasar(1.5)
	nave.salud.escudo = 0.0
	Copiloto._reloj += 10.0
	Copiloto._sondear_salud()
	_pasar(1.5)
	nave.salud.escudo = nave.salud.escudo_max
	Copiloto._reloj += 10.0
	Copiloto._sondear_salud()
	_pasar(1.5)
	if error.is_empty() and Copiloto.historial != ["COP_V_ESCUDO_BAJO", "COP_V_ESCUDO_CAIDO", "COP_V_ESCUDO_OK"]:
		error = "el escudo debe cantarse bajo, caído y restablecido, una vez cada uno (%s)" % str(Copiloto.historial)
	# Casco crítico.
	Copiloto.historial.clear()
	nave.salud.vida = nave.salud.vida_max * 0.2
	Copiloto._sondear_salud()
	_pasar(1.5)
	if error.is_empty() and Copiloto.historial != ["COP_V_CASCO"]:
		error = "debe avisar del casco crítico (%s)" % str(Copiloto.historial)
	nave.salud.vida = nave.salud.vida_max
	# Munición: último misil y misiles agotados; bengalas agotadas.
	Copiloto.historial.clear()
	Copiloto._reloj += 30.0
	nave.misiles = 3
	Copiloto._sondear_equipo()
	nave.misiles = 1
	Copiloto._sondear_equipo()
	_pasar(1.5)
	var espera_municion: float = float(DatosCopiloto.categoria(&"municion")["espera"])
	# Enseguida no insiste (los misiles se recargan solos: avisar cada vez cansaría)...
	nave.misiles = 0
	Copiloto._sondear_equipo()
	_pasar(1.5)
	if error.is_empty() and Copiloto.historial != ["COP_V_ULTIMO_MISIL"]:
		error = "la munición no debe cantarse dos veces seguidas (%s)" % str(Copiloto.historial)
	# ...pasada su espera, sí.
	Copiloto._reloj += espera_municion
	nave.misiles = 2
	Copiloto._sondear_equipo()
	nave.misiles = 0
	Copiloto._sondear_equipo()
	_pasar(1.5)
	Copiloto._reloj += espera_municion
	nave.equipo.bengalas = 0
	Copiloto._sondear_equipo()
	_pasar(1.5)
	if error.is_empty() and Copiloto.historial != ["COP_V_ULTIMO_MISIL", "COP_V_SIN_MISILES", "COP_V_SIN_BENGALAS"]:
		error = "la munición debe cantarse al quedar el último misil, sin misiles y sin bengalas (%s)" % str(Copiloto.historial)
	# Fin de la misión o muerte: se calla.
	Copiloto.decir(&"escudo", DatosCopiloto.ESCUDO_CAIDO)
	Eventos.jugador_muerto.emit()
	if error.is_empty() and (Copiloto.hablando() or Copiloto.cola.pendientes() > 0):
		error = "al morir el jugador el copiloto debe callarse"
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_enemigo_a_la_cola_y_derribos(arbol: SceneTree) -> String:
	var frente: Vector3 = Vector3.FORWARD
	if not SensoresCopiloto.a_la_cola(frente, Vector3(5.0, 0.0, 120.0), Vector3.FORWARD):
		return "un enemigo detrás y apuntando cuenta como a la cola"
	if SensoresCopiloto.a_la_cola(frente, Vector3(5.0, 0.0, 120.0), Vector3.BACK):
		return "un enemigo detrás que se aleja no está a la cola"
	if SensoresCopiloto.a_la_cola(frente, Vector3(0.0, 0.0, -120.0), Vector3.BACK):
		return "un enemigo delante no está a la cola"
	if SensoresCopiloto.a_la_cola(frente, Vector3(0.0, 0.0, DatosCopiloto.DETRAS_DISTANCIA + 50.0), Vector3.FORWARD):
		return "un enemigo lejos no cuenta"
	var estado: Dictionary = _estado()
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	Copiloto.reiniciar()
	var paso: float = 1.0 / DatosCopiloto.SONDEO_HZ
	Copiloto.sondear(paso)
	_pasar(2.0)
	Copiloto.historial.clear()
	var error: String = ""
	nave.vuelo.orientacion = Basis.IDENTITY
	var caza: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, nave.global_position - nave.frente() * 110.0), 0)
	caza.direccion = nave.frente()
	# Un vistazo no basta: tiene que seguir ahí DETRAS_TIEMPO segundos.
	Copiloto._sondear_enemigos(paso)
	_pasar(0.1)
	if Copiloto.historial.has(DatosCopiloto.DETRAS):
		error = "no debe avisar del enemigo a la cola al primer sondeo"
	var t: float = 0.0
	while t < DatosCopiloto.DETRAS_TIEMPO + paso:
		Copiloto._sondear_enemigos(paso)
		t += paso
	_pasar(1.5)
	if error.is_empty() and not Copiloto.historial.has(DatosCopiloto.DETRAS):
		error = "debe avisar del enemigo a las seis (%s)" % str(Copiloto.historial)
	# Derribos: confirma con variantes que rotan, pero no todos (espera de la categoría).
	Copiloto.historial.clear()
	Copiloto._reloj += 60.0
	Eventos.enemigo_destruido.emit(caza, true)
	_pasar(1.5)
	Eventos.enemigo_destruido.emit(caza, true)
	_pasar(1.5)
	Copiloto._reloj += float(DatosCopiloto.categoria(&"derribo")["espera"])
	Eventos.enemigo_destruido.emit(caza, true)
	_pasar(1.5)
	if error.is_empty() and Copiloto.historial != ["COP_V_DERRIBO_1", "COP_V_DERRIBO_2"]:
		error = "tres derribos seguidos: confirma el primero, calla el segundo y varía en el tercero (%s)" % str(Copiloto.historial)
	Eventos.enemigo_destruido.emit(caza, false)
	_pasar(0.5)
	if error.is_empty() and Copiloto.historial.size() != 2:
		error = "un derribo que no es del jugador no se canta"
	Base.cerrar(arbol, mision)
	_restaurar(estado)
	return error


func test_subtitulos_del_copiloto(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	var sub: Subtitulos = Subtitulos.new()
	arbol.root.add_child(sub)
	await arbol.process_frame
	# El aviso sale con su subtítulo (señal del copiloto) y con el nombre del copiloto.
	Copiloto.decir(&"escudo", DatosCopiloto.ESCUDO_CAIDO)
	_pasar(0.05)
	if not sub.mostrando_copiloto() or sub.clave_copiloto != DatosCopiloto.ESCUDO_CAIDO:
		error = "el aviso del copiloto debe verse en los subtítulos"
	elif not sub._etiqueta_cop.text.contains(TranslationServer.translate(DatosCopiloto.NOMBRE)) \
			or not sub._etiqueta_cop.text.contains(TranslationServer.translate(DatosCopiloto.ESCUDO_CAIDO)):
		error = "el subtítulo del copiloto debe llevar su nombre y el texto (%s)" % sub._etiqueta_cop.text
	# Con una línea de radio en pantalla, el del copiloto va ENCIMA y no la tapa.
	if error.is_empty():
		sub.mostrar(&"mendez", "RADIO_M1_001", 3.0)
		sub.mostrar_copiloto(DatosCopiloto.ROMPE, 0.8)
		await arbol.process_frame
		var radio_y: float = sub._etiqueta.position.y
		var cop_fin: float = sub._etiqueta_cop.position.y + sub._etiqueta_cop.size.y
		if not sub.mostrando() or not sub.mostrando_copiloto():
			error = "la línea de radio y el aviso deben verse a la vez"
		elif cop_fin > radio_y + 1.0:
			error = "el aviso del copiloto debe ir encima de la línea de radio (%.0f > %.0f)" % [cop_fin, radio_y]
	# Se va solo al terminar, sin llevarse la línea de radio.
	if error.is_empty():
		sub._process(0.8 + DatosVoces.COLA_PANTALLA + 0.05)
		sub._process(DatosVoces.SUBT_FUNDIDO + 0.05)
		if sub.mostrando_copiloto() or not sub.mostrando():
			error = "el aviso debe irse al acabar y dejar la línea de radio"
	# Al callarse el copiloto (muerte, fin de misión) su subtítulo se quita.
	if error.is_empty():
		sub.mostrar_copiloto(DatosCopiloto.ROMPE, 2.0)
		Copiloto.decir(&"escudo", DatosCopiloto.ESCUDO_BAJO_L)
		Copiloto.callar()
		if sub.mostrando_copiloto():
			error = "al callar el copiloto su subtítulo debe quitarse"
	# Subtítulos apagados: nada.
	if error.is_empty():
		sub.ocultar()
		Ajustes.cambiar("subtitulos", false)
		sub.mostrar_copiloto(DatosCopiloto.ROMPE, 0.8)
		if sub.visible:
			error = "con los subtítulos apagados el aviso no se ve"
	sub.free()
	_restaurar(estado)
	return error


func test_opciones_y_headless(arbol: SceneTree) -> String:
	var estado: Dictionary = _estado()
	var error: String = ""
	# En headless sin simular no suena nada: la muestra dura 0 y aun así la cola funciona con la duración estimada.
	Sonido.voces_simuladas = false
	if Copiloto.probar() != 0.0:
		error = "en headless la muestra del copiloto debe ser un no-op"
	Copiloto.decir(&"escudo", DatosCopiloto.ESCUDO_CAIDO)
	_pasar(0.05)
	if error.is_empty() and (not Copiloto.hablando() or Copiloto.ultima != DatosCopiloto.ESCUDO_CAIDO):
		error = "sin audio la cola debe seguir funcionando"
	# Con voces (simuladas) la línea dura lo que su archivo.
	Sonido.voces_simuladas = true
	Copiloto.reiniciar()
	var duracion: Array[float] = [0.0]
	var medir: Callable = func(_clave: String, _categoria: StringName, segundos: float) -> void: duracion[0] = segundos
	Copiloto.linea.connect(medir)
	Copiloto.decir(&"escudo", DatosCopiloto.ESCUDO_CAIDO)
	_pasar(0.05)
	Copiloto.linea.disconnect(medir)
	var audio: AudioStream = DatosVoces.cargar(DatosCopiloto.ESCUDO_CAIDO)
	if error.is_empty() and (audio == null or not is_equal_approx(duracion[0], audio.get_length())):
		error = "con voz, la línea debe durar lo que su audio (%.2f)" % duracion[0]
	Sonido.voces_simuladas = false
	# Opciones › Audio: volumen propio y nivel, en la cadena de foco (mando y teclado).
	var opciones: Opciones = Opciones.new()
	arbol.root.add_child(opciones)
	await arbol.process_frame
	if error.is_empty() and (not opciones._sliders_audio.has("vol_copiloto") or opciones._sel_copiloto == null):
		error = "Opciones › Audio debe tener el volumen y el nivel del copiloto"
	if error.is_empty():
		var deslizador: HSlider = opciones._sliders_audio["vol_copiloto"] as HSlider
		deslizador.value = 0.35
		if not is_equal_approx(Ajustes.volumen_copiloto(), 0.35):
			error = "el deslizador debe cambiar el volumen del copiloto (%.2f)" % Ajustes.volumen_copiloto()
		opciones._sel_copiloto.elegir_meta(DatosCopiloto.NIVEL_ESENCIAL)
		opciones._sel_copiloto.item_selected.emit(opciones._sel_copiloto.selected)
		if error.is_empty() and Ajustes.copiloto_nivel() != DatosCopiloto.NIVEL_ESENCIAL:
			error = "el selector debe cambiar el nivel del copiloto"
		var interfaz: Control = opciones._sliders_audio["vol_interfaz"] as Control
		if error.is_empty() and (interfaz.get_node_or_null(interfaz.focus_neighbor_bottom) != deslizador
				or deslizador.get_node_or_null(deslizador.focus_neighbor_bottom) != opciones._sel_copiloto
				or opciones._sel_copiloto.get_node_or_null(opciones._sel_copiloto.focus_neighbor_bottom) != opciones._btn_volver):
			error = "el volumen y el nivel del copiloto deben estar en la cadena de foco de la pestaña de audio"
	opciones.queue_free()
	await arbol.process_frame
	_restaurar(estado)
	return error
