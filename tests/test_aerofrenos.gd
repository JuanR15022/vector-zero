extends RefCounted
## v1.2 · AEROFRENOS: animación por resorte (abre suave con un leve rebote y cierra), bisagras sobre la silueta de cada nave,
## estado en la nave real (headless: sin mallas ni efectos), vibración de cámara vía estrés, indicador del HUD y sonido.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const DT: float = 1.0 / 60.0


func _animar(frenos: Aerofrenos, frenando: bool, segundos: float) -> float:
	var maximo: float = 0.0
	for _i: int in range(roundi(segundos / DT)):
		frenos.actualizar(frenando, DT)
		maximo = maxf(maximo, frenos.apertura)
	return maximo


func test_resorte_abre_suave_y_cierra(_arbol: SceneTree) -> String:
	var pos: float = 0.0
	var vel: float = 0.0
	var a_los_005: float = -1.0
	var maximo: float = 0.0
	for i: int in range(60):
		var r: Vector2 = Aerofrenos.paso_resorte(pos, vel, 1.0, DatosAerofrenos.RIGIDEZ_ABRIR, DatosAerofrenos.AMORTIGUACION, DT)
		pos = r.x
		vel = r.y
		maximo = maxf(maximo, pos)
		if i == 2:
			a_los_005 = pos
	if a_los_005 <= 0.0 or a_los_005 >= 0.6:
		return "la apertura debe empezar suave (a los 0,05 s va en %.2f)" % a_los_005
	if maximo < 1.0 or maximo > 1.15:
		return "el resorte debe rebotar un poco al abrirse del todo (máximo %.3f)" % maximo
	if absf(pos - 1.0) > 0.02:
		return "a 1 s no quedó abierto (%.3f)" % pos
	# Paso grande (tirón de 0,25 s): sigue estable.
	var grande: Vector2 = Aerofrenos.paso_resorte(0.0, 0.0, 1.0, DatosAerofrenos.RIGIDEZ_ABRIR, DatosAerofrenos.AMORTIGUACION, 0.25)
	if grande.x < 0.5 or grande.x > 1.2:
		return "con un paso de 0,25 s el resorte se desestabiliza (%.3f)" % grande.x
	return ""


func test_aerofrenos_en_la_nave_headless(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var frenos: Aerofrenos = nave.aerofrenos
	var error: String = ""
	if frenos == null or frenos.get_parent() != nave.modelo:
		error = "la nave no tiene aerofrenos colgados de su modelo"
	elif frenos.bisagras.size() != 4:
		error = "deben ser 4 paneles (2 por ala, arriba y abajo), hay %d" % frenos.bisagras.size()
	elif frenos.get_child_count() != 4 or frenos.bisagras[0].get_child_count() != 0:
		error = "en headless solo deben existir las bisagras (sin mallas)"
	if error.is_empty():
		var maximo: float = _animar(frenos, true, 0.6)
		if not frenos.abiertos() or absf(frenos.apertura - 1.0) > 0.08 or maximo > 1.15:
			error = "al frenar no se abren (apertura %.2f, máximo %.2f)" % [frenos.apertura, maximo]
		else:
			var angulo: float = frenos.angulo()
			var arriba: float = frenos.bisagras[0].rotation.x
			var abajo: float = frenos.bisagras[1].rotation.x
			if absf(angulo - DatosAerofrenos.ANGULO_MAX) > 0.12 or arriba > -0.5 or abajo < 0.5 or absf(arriba + abajo) > 0.001:
				error = "los paneles no se abren en tijera (arriba %.2f, abajo %.2f, ángulo %.2f)" % [arriba, abajo, angulo]
	if error.is_empty():
		_animar(frenos, false, 0.8)
		if frenos.abiertos() or frenos.apertura != 0.0 or frenos.bisagras[0].rotation.x != 0.0:
			error = "al soltar el freno no se cierran del todo (%.3f)" % frenos.apertura
	if error.is_empty():
		# En la nave real: el vuelo con el freno activo los abre en _physics_process.
		nave.control.freno = true
		for _i: int in range(30):
			nave._physics_process(DT)
		if not nave.vuelo.freno_activo or nave.aerofrenos.apertura < 0.8:
			error = "frenando en vuelo los paneles no se abren (%.2f)" % nave.aerofrenos.apertura
		nave.control.freno = false
	Base.cerrar(arbol, mision)
	return error


func test_se_colocan_en_cada_silueta(arbol: SceneTree) -> String:
	for id: StringName in DatosNaves.NAVES:
		var modelo: Node3D = Modelos.visual_nave(id)
		arbol.root.add_child(modelo)
		var frenos: Aerofrenos = Aerofrenos.crear(modelo)
		var mitad: Vector3 = modelo.get_meta(&"mitad", DatosAerofrenos.MITAD_DEFECTO) as Vector3
		var error: String = ""
		if frenos.mitad != mitad or frenos.bisagras.size() != 4:
			error = "%s: los aerofrenos no leen la silueta" % id
		else:
			for bisagra: Node3D in frenos.bisagras:
				var p: Vector3 = bisagra.position
				if absf(p.x) > mitad.x or absf(p.y) > mitad.y or absf(p.z) > mitad.z or absf(p.x) < mitad.x * 0.2:
					error = "%s: un panel queda fuera de la silueta (%s, mitad %s)" % [id, p, mitad]
					break
		arbol.root.remove_child(modelo)
		modelo.free()
		if not error.is_empty():
			return error
	return ""


func test_vibracion_por_estres(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var error: String = ""
	var cerrado: float = nave.estres()
	_animar(nave.aerofrenos, true, 0.6)
	var abierto: float = nave.estres()
	if cerrado != 0.0:
		error = "sin freno ni daño la nave no debe tener estrés (%.2f)" % cerrado
	elif absf(abierto - DatosAerofrenos.VIBRACION) > 0.03:
		error = "con los aerofrenos abiertos el estrés debe ser la vibración de datos (%.3f)" % abierto
	elif DatosAerofrenos.VIBRACION > 0.3:
		error = "la vibración de los aerofrenos debe ser leve"
	Base.cerrar(arbol, mision)
	return error


func test_indicador_hud(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var indicador: IndicadorFreno = IndicadorFreno.crear(mision)
	arbol.root.add_child(indicador)
	var error: String = ""
	mision.overshoot.reiniciar()
	indicador.avanzar(1.0)
	if indicador.debe_verse() or indicador.opacidad != 0.0:
		error = "sin freno ni perseguidor el indicador no debe verse"
	if error.is_empty():
		_animar(mision.nave.aerofrenos, true, 0.3)
		indicador.avanzar(DatosAerofrenos.HUD_FUNDIDO + 0.05)
		if not indicador.debe_verse() or indicador.opacidad < 0.99 or indicador.apertura() < 0.5:
			error = "frenando el indicador debe aparecer con la apertura de los paneles (%.2f)" % indicador.opacidad
	if error.is_empty():
		_animar(mision.nave.aerofrenos, false, 1.0)
		indicador.avanzar(DatosAerofrenos.HUD_FUNDIDO + 0.05)
		if indicador.opacidad > 0.0:
			error = "al soltar el freno el indicador debe desvanecerse"
	if error.is_empty():
		indicador.mostrar_tutorial()
		indicador.avanzar(0.1)
		if not indicador.debe_verse() or indicador.tutorial_t <= 0.0:
			error = "el aviso del tutorial debe hacer visible el indicador"
		indicador.avanzar(DatosOvershoot.TUTORIAL_T + 0.5)
		if indicador.tutorial_t > 0.0 or indicador.debe_verse():
			error = "el aviso del tutorial debe apagarse solo"
	for clave: String in ["HUD_FRENA", "HUD_AEROFRENOS", "HUD_COLA"]:
		if error.is_empty() and tr(clave) == clave:
			error = "falta la traducción de %s" % clave
	arbol.root.remove_child(indicador)
	indicador.free()
	Base.cerrar(arbol, mision)
	return error


func test_sonidos_de_aire(_arbol: SceneTree) -> String:
	for id: StringName in [&"aerofreno", &"sobrepaso", &"hud_overshoot", &"hud_frena"]:
		if not DatosAudio.EFECTOS.has(id):
			return "falta el efecto %s en DatosAudio" % id
		var ficha: Array = DatosAudio.EFECTOS[id]
		if not ResourceLoader.exists(String(ficha[0])):
			return "no existe el archivo de %s (%s)" % [id, ficha[0]]
		if float(ficha[2]) != 0.0:
			return "%s no debe variar el tono (consumiría Juego.rng)" % id
	return ""
