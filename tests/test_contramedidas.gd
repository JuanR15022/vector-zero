extends RefCounted
## Pruebas de contramedidas y esquiva de misiles (fase 10 Top Gun):
## - Munición y recarga automática de bengalas.
## - Desvío de misiles enemigos hacia las bengalas del jugador.
## - Barrel roll, giro cerrado y turbo perpendicular en ventana vs fuera de ventana.
## - Remapeo y glifos de "bengalas" y "vista_trasera" en los 3 dispositivos (teclado, PlayStation, Xbox) + cámara trasera.

const Base: GDScript = preload("res://tests/test_enemigos.gd")


func test_municion_y_recarga_bengalas(_arbol: SceneTree) -> String:
	var equipo: EquipoNave = EquipoNave.new(DatosNaves.nave(&"vector"))
	var tope: int = int(DatosArmas.CONTRAMEDIDAS["cargas_max"])
	if equipo.bengalas != tope or not equipo.puede_bengalas():
		return "las bengalas no inician llenas (%d != %d)" % [equipo.bengalas, tope]
	if not equipo.usar_bengalas() or equipo.bengalas != tope - 1:
		return "no gastó una bengala al soltarla"
	if equipo.puede_bengalas():
		return "debe respetar el enfriamiento entre ráfagas"
	equipo.avanzar(float(DatosArmas.CONTRAMEDIDAS["enfriamiento"]) + 0.05)
	if not equipo.puede_bengalas():
		return "no habilitó la siguiente bengala tras el enfriamiento"
	while equipo.bengalas > 0:
		equipo.usar_bengalas()
		equipo.avanzar(float(DatosArmas.CONTRAMEDIDAS["enfriamiento"]) + 0.05)
	if equipo.usar_bengalas():
		return "permitió soltar bengalas con 0 cargas"
	var tiempo_total: float = float(DatosArmas.CONTRAMEDIDAS["recarga"]) * float(tope) + 0.5
	var pasos: int = int(ceilf(tiempo_total / 0.1))
	for _i: int in range(pasos):
		equipo.avanzar(0.1)
	if equipo.bengalas != tope or equipo.bengala_recarga != 0.0:
		return "no recargó todas las bengalas (%d/%d)" % [equipo.bengalas, tope]
	return ""


func test_misil_se_desvia_a_la_bengala(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.vuelo.orientacion = Basis.IDENTITY
	nave.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	nave.velocidad_mundo = Vector3(0.0, 0.0, -52.0)
	var datos_m: Dictionary = {"dano": 15.0, "velocidad": 75.0, "giro": 1.2, "vida": 5.0, "proximidad": 4.0}
	var misil: Misil = mision.misiles_enemigos.lanzar(Vector3(0.0, 0.0, 110.0), Vector3.FORWARD, nave, datos_m, null)
	var error: String = ""
	if misil == null or mision.amenaza_misil() >= 200.0:
		error = "no se registró el misil enemigo entrante"
	elif not nave._soltar_bengalas() or mision.bengalas.activas(Capas.BANDO_JUGADOR) <= 0:
		error = "la nave no soltó señuelos de bengala"
	else:
		var dt: float = 1.0 / 60.0
		# Se registra el desvío mientras vuela: al autodestruirse, apagar() limpia su estado.
		var desviado: bool = false
		var motivo: StringName = &""
		for _t: int in range(90):
			mision.bengalas._physics_process(dt)
			if misil.activo:
				misil._physics_process(dt)
				if misil.desviado_a_bengala:
					desviado = true
					motivo = misil.motivo_fallo
		if not desviado or motivo != &"bengala":
			error = "el misil no se desvió a la bengala (%s)" % motivo
		elif nave.salud.dano_total > 0.0:
			error = "el misil desviado hizo daño al jugador"
	Base.cerrar(arbol, mision)
	return error


func test_barrel_roll_en_ventana_y_fuera_de_ventana(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
	nave.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	nave.velocidad_mundo = Vector3.ZERO
	var datos_m: Dictionary = {"dano": 15.0, "velocidad": 70.0, "giro": 1.2, "vida": 5.0, "proximidad": 4.0}
	var error: String = ""
	var dt: float = 1.0 / 60.0

	# Fuera de ventana (180 m): el barrel roll NO hace fallar al misil todavía.
	var misil_lejos: Misil = mision.misiles_enemigos.lanzar(Vector3(0.0, 0.0, 180.0), Vector3.FORWARD, nave, datos_m, null)
	nave.vuelo.paso(dt, Vector2.ZERO, 0.0, false, false, 1, false)
	misil_lejos._physics_process(dt)
	if misil_lejos.perdido:
		error = "barrel roll fuera de ventana hizo fallar al misil"
	misil_lejos.apagar()

	# En ventana (35 m): el barrel roll SÍ hace fallar al misil y pasa sin dañar.
	if error.is_empty():
		var misil_cerca: Misil = mision.misiles_enemigos.lanzar(Vector3(0.0, 0.0, 35.0), Vector3.FORWARD, nave, datos_m, null)
		misil_cerca._physics_process(dt)
		if not misil_cerca.perdido or misil_cerca.motivo_fallo != &"barrel":
			error = "barrel roll en ventana no hizo fallar al misil (%s)" % misil_cerca.motivo_fallo
		for _t: int in range(60):
			if misil_cerca.activo:
				misil_cerca._physics_process(dt)
		if error.is_empty() and nave.salud.dano_total > 0.0:
			error = "el misil fallado dañó al jugador"

	# Giro suave en ventana (media palanca): volar normal NO hace fallar al misil.
	if error.is_empty():
		nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
		for _t: int in range(30):
			nave.vuelo.paso(dt, Vector2(0.5, 0.0), 0.0, false, false, 0, false)
		var misil_suave: Misil = mision.misiles_enemigos.lanzar(Vector3(35.0, 0.0, 0.0), Vector3.LEFT, nave, datos_m, null)
		misil_suave._physics_process(dt)
		if misil_suave.perdido:
			error = "un giro suave hizo fallar al misil (%s, %.2f rad/s)" % [misil_suave.motivo_fallo, nave.vuelo.vel_angular.length()]
		misil_suave.apagar()

	# Giro cerrado en ventana (35 m): palanca a fondo ~0,35 s.
	if error.is_empty():
		nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
		for _t: int in range(20):
			nave.vuelo.paso(dt, Vector2(1.0, 0.0), 0.0, false, false, 0, false)
		var misil_giro: Misil = mision.misiles_enemigos.lanzar(Vector3(35.0, 0.0, 0.0), Vector3.LEFT, nave, datos_m, null)
		misil_giro._physics_process(dt)
		if not misil_giro.perdido or misil_giro.motivo_fallo != &"giro":
			error = "giro cerrado en ventana no hizo fallar al misil (%s)" % misil_giro.motivo_fallo
		misil_giro.apagar()

	# Turbo perpendicular en ventana (35 m).
	if error.is_empty():
		nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
		nave.vuelo.paso(dt, Vector2.ZERO, 0.0, true, false, 0, false)
		var misil_turbo: Misil = mision.misiles_enemigos.lanzar(Vector3(35.0, 0.0, 0.0), Vector3.LEFT, nave, datos_m, null)
		misil_turbo._physics_process(dt)
		if not misil_turbo.perdido or misil_turbo.motivo_fallo != &"turbo":
			error = "turbo perpendicular en ventana no hizo fallar al misil (%s)" % misil_turbo.motivo_fallo
		misil_turbo.apagar()

	Base.cerrar(arbol, mision)
	return error


## En raíl ir de lado a toda velocidad no basta: la esquiva exige un cambio de rumbo lateral en la ventana.
func test_esquiva_en_rail_exige_cambio_de_rumbo(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.RAIL)
	nave.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	nave.velocidad_mundo = Vector3.ZERO
	var lateral: float = float(nave.datos["rail_velocidad_lateral"])
	nave.vuelo.vel_rail = Vector2(lateral, 0.0)
	var datos_m: Dictionary = {"dano": 15.0, "velocidad": 70.0, "giro": 1.2, "vida": 5.0, "proximidad": 4.0}
	var dt: float = 1.0 / 60.0
	var error: String = ""
	var misil: Misil = mision.misiles_enemigos.lanzar(Vector3(0.0, 0.0, 40.0), Vector3.FORWARD, nave, datos_m, null)
	for _t: int in range(6):
		misil._physics_process(dt)
	if misil.perdido:
		error = "ir de lado constante en raíl hizo fallar al misil (%s)" % misil.motivo_fallo
	else:
		# Quiebre: invierte el lateral de golpe dentro de la ventana.
		nave.vuelo.vel_rail = Vector2(-lateral * 0.95, 0.0)
		misil._physics_process(dt)
		if not misil.perdido or misil.motivo_fallo != &"giro":
			error = "el quiebre lateral en raíl no hizo fallar al misil (%s)" % misil.motivo_fallo
	misil.apagar()
	Base.cerrar(arbol, mision)
	return error


## Desviado a una bengala, el misil sigue al señuelo mientras cae (no a un punto congelado).
func test_misil_desviado_sigue_al_senuelo(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	nave.vuelo.reiniciar(Basis.IDENTITY, Vuelo.LIBRE)
	nave.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	nave.velocidad_mundo = Vector3(0.0, 0.0, -52.0)
	var datos_m: Dictionary = {"dano": 15.0, "velocidad": 60.0, "giro": 1.2, "vida": 5.0, "proximidad": 4.0}
	var misil: Misil = mision.misiles_enemigos.lanzar(Vector3(0.0, 0.0, 110.0), Vector3.FORWARD, nave, datos_m, null)
	var error: String = ""
	if not nave._soltar_bengalas():
		error = "la nave no soltó bengalas"
	else:
		var dt: float = 1.0 / 60.0
		var primero: Vector3 = Vector3.INF
		var movido: bool = false
		for _t: int in range(40):
			mision.bengalas._physics_process(dt)
			if not misil.activo:
				break
			misil._physics_process(dt)
			if misil.desviado_a_bengala and misil.activo:
				if primero == Vector3.INF:
					primero = misil._punto_senuelo
				elif misil._punto_senuelo.distance_to(primero) > 0.5:
					movido = true
		if primero == Vector3.INF:
			error = "el misil no se desvió a la bengala"
		elif not movido:
			error = "el punto del señuelo quedó congelado tras el desvío"
	Base.cerrar(arbol, mision)
	return error


func test_remapeo_y_glifos_bengalas_y_vista_trasera(arbol: SceneTree) -> String:
	for accion: StringName in [&"bengalas", &"vista_trasera"]:
		if not accion in Ajustes.ACCIONES_REMAP:
			return "falta %s en Ajustes.ACCIONES_REMAP" % accion
		if not InputMap.has_action(accion):
			return "falta %s en InputMap" % accion
		if Ajustes.evento_actual(accion, false) == null:
			return "falta enlace de teclado para %s" % accion
		if Ajustes.evento_actual(accion, true) == null:
			return "falta enlace de mando para %s" % accion

	var ev_ben_ps: String = IconosEntrada.texto_evento(Ajustes.evento_actual(&"bengalas", true), Dispositivos.PLAYSTATION)
	var ev_ben_xb: String = IconosEntrada.texto_evento(Ajustes.evento_actual(&"bengalas", true), Dispositivos.XBOX)
	var ev_vis_ps: String = IconosEntrada.texto_evento(Ajustes.evento_actual(&"vista_trasera", true), Dispositivos.PLAYSTATION)
	var ev_vis_xb: String = IconosEntrada.texto_evento(Ajustes.evento_actual(&"vista_trasera", true), Dispositivos.XBOX)
	var ev_ben_tec: String = IconosEntrada.texto_evento(Ajustes.evento_actual(&"bengalas", false), Dispositivos.TECLADO)
	var ev_vis_tec: String = IconosEntrada.texto_evento(Ajustes.evento_actual(&"vista_trasera", false), Dispositivos.TECLADO)
	if ev_ben_ps.is_empty() or ev_ben_xb.is_empty() or ev_ben_ps == ev_ben_xb or ev_ben_tec.is_empty():
		return "glifos de bengalas incompletos (%s / %s / %s)" % [ev_ben_tec, ev_ben_ps, ev_ben_xb]
	if ev_vis_ps.is_empty() or ev_vis_xb.is_empty() or ev_vis_ps == ev_vis_xb or ev_vis_tec.is_empty():
		return "glifos de vista_trasera incompletos (%s / %s / %s)" % [ev_vis_tec, ev_vis_ps, ev_vis_xb]

	var aviso: IconosEntrada = IconosEntrada.aviso(&"bengalas", "HUD_BENGALAS")
	arbol.root.add_child(aviso)
	var familia_orig: StringName = Dispositivos.tipo_actual
	var mando_orig: int = Dispositivos.mando_actual
	Dispositivos._cambiar(Dispositivos.PLAYSTATION, 0)
	var txt_ps: String = aviso._tecla.text
	Dispositivos._cambiar(Dispositivos.XBOX, 0)
	var txt_xb: String = aviso._tecla.text
	Dispositivos._cambiar(Dispositivos.TECLADO, -1)
	var txt_tec: String = aviso._tecla.text
	Dispositivos._cambiar(familia_orig, mando_orig)
	aviso.free()
	if txt_ps == txt_xb or txt_tec.is_empty():
		return "el aviso no actualiza los glifos de los 3 dispositivos"

	var mision: Mision = Base.crear_mision(arbol)
	mision.nave.control.vista_trasera = true
	mision.camara._process(0.2)
	var mez_on: float = mision.camara._mezcla_trasera
	mision.nave.control.vista_trasera = false
	mision.camara._process(0.2)
	var mez_off: float = mision.camara._mezcla_trasera
	Base.cerrar(arbol, mision)
	if mez_on <= 0.0 or mez_off >= mez_on:
		return "la cámara trasera no responde suavemente a vista_trasera"
	return ""
