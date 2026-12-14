extends RefCounted
## v1.2 · Pruebas de los obstáculos destructibles: se distinguen (material agrietado con brillo, `salud`), reciben daño de los
## disparos del jugador (no de los enemigos) y de misiles y explosiones, se rompen soltando fragmentos que se reciclan, los
## escombros dañan a un enemigo cercano, nunca hay uno en la ruta obligatoria (raíl, rutas del bot, blancos, Núcleos), la
## generación es determinista y el bot les dispara si le tapan el camino recto.

const Base: GDScript = preload("res://tests/test_enemigos.gd")
const Mundos: GDScript = preload("res://tests/test_mundos.gd")
const DT: float = 1.0 / 60.0
const MISIONES: Array[StringName] = [&"m1", &"m2", &"m3", &"m4", &"m5", &"m6"]
## Lejos de todo el mundo de la misión: ahí no hay más colisiones que las de la prueba.
const LEJOS: Vector3 = Vector3(0.0, 8000.0, 0.0)


## Destructible de prueba suelto en el espacio vacío (ligado al campo de la misión: usa sus fragmentos).
func _fixture(mision: Mision, donde: Vector3, radio: float = 8.0, tipo: StringName = &"extra") -> Destructible:
	var def: Dictionary = {"t": Transform3D(Basis.IDENTITY, donde), "medidas": Vector3.ONE * radio * 2.0, "escala": Vector3.ONE * radio,
		"malla": &"roca_0", "material": &"roca_ceniza", "colision": Piezas.ESFERA, "tipo": tipo, "grupo": &""}
	var d: Destructible = Destructible.new()
	d.construir(def, &"asteroides")
	d.campo = mision.campo
	d.mision = mision
	# El campo apagaría su colisión por estar lejos de la nave: en la prueba se queda activa.
	mision.campo.set_physics_process(false)
	mision.campo.add_child(d)
	return d


func _golpe(dano: float, bando: int = Capas.BANDO_JUGADOR, desde: Vector3 = Vector3.ZERO) -> Golpe:
	var g: Golpe = Golpe.new(dano, Golpe.LASER, null, desde)
	g.bando = bando
	return g


## Destructibles (de los generadores y marcados) de una misión sin escena: tapones, extra y rocas marcadas.
static func _de_generadores(mision: Mision) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for t: Tramo in mision.tramos:
		var generador: GeneradorMundo = t.get("generador") as GeneradorMundo
		if generador == null:
			continue
		for def: Dictionary in generador.destructibles:
			lista.append(def)
		for pieza: Dictionary in generador.piezas.lista:
			if bool(pieza.get("destructible", false)):
				lista.append(pieza)
	return lista


static func _firma(lista: Array[Dictionary]) -> String:
	var suma: Vector3 = Vector3.ZERO
	for def: Dictionary in lista:
		suma += (def["t"] as Transform3D).origin + (def["medidas"] as Vector3) * 0.31
	return "%d|%.2f|%.2f|%.2f" % [lista.size(), suma.x, suma.y, suma.z]


func test_se_distinguen_material_y_salud(arbol: SceneTree) -> String:
	for id: StringName in DatosDestructibles.ESTILO:
		var estilo: Dictionary = DatosDestructibles.estilo(id)
		for clave: String in ["mallas", "material", "forma", "tamano", "fragmento", "grieta", "gravedad"]:
			if not estilo.has(clave):
				return "el estilo de %s no tiene %s" % [id, clave]
		for malla: StringName in estilo["mallas"]:
			if Mallas.obtener(malla) == null:
				return "%s: la malla %s no existe" % [id, malla]
		if Mallas.obtener(StringName(estilo["fragmento"])) == null:
			return "%s: la malla de fragmento no existe" % id
	var material: ShaderMaterial = Materiales.destructible(&"roca_ceniza", Color(0.45, 0.9, 1.0))
	if material.shader != Materiales.SHADER_DESTRUCTIBLE:
		return "el material destructible no usa su shader"
	if Materiales.destructible(&"roca_ceniza", Color(0.45, 0.9, 1.0)) != material:
		return "el material destructible no se comparte"
	if Materiales.mundo(&"roca_ceniza") == material:
		return "el material destructible es el mismo que el de la roca normal"
	# En escena: el cuerpo tiene Salud (los disparos lo reconocen) y la roca normal no.
	var mision: Mision = Base.crear_mision(arbol, &"m1")
	var d: Destructible = _fixture(mision, LEJOS)
	var error: String = ""
	if Capas.salud_de(d) == null or not Capas.salud_de(d).viva():
		error = "el destructible no expone su Salud"
	elif d.collision_layer != Capas.MUNDO:
		error = "el destructible no está en la capa MUNDO"
	elif not (d.get_child(1) as MeshInstance3D).material_override is ShaderMaterial:
		error = "el destructible no se dibuja con el material agrietado"
	elif Capas.salud_de(mision.campo._cuerpo) != null:
		error = "la roca normal no debería tener Salud"
	elif d.salud.ignora_bando != Capas.BANDO_ENEMIGO:
		error = "los disparos enemigos deberían ignorarlo"
	Base.cerrar(arbol, mision)
	return error


func test_generacion_determinista_y_por_mundo(_arbol: SceneTree) -> String:
	var tapones: int = 0
	for id: StringName in MISIONES:
		var mision: Mision = Mundos.construir(id)
		var lista: Array[Dictionary] = _de_generadores(mision)
		var extras: int = 0
		var marcadas: int = 0
		for def: Dictionary in lista:
			match StringName(def.get("tipo", &"roca")):
				&"tapon":
					tapones += 1
				&"extra":
					extras += 1
				_:
					marcadas += 1
		print("Destructibles %s: %d extra, %d rocas marcadas, %d tapones de pasaje (generadores)" % [id, extras, marcadas, lista.size() - extras - marcadas])
		if lista.size() < 8:
			mision.free()
			return "%s: pocos destructibles (%d)" % [id, lista.size()]
		var otra: Mision = Mundos.construir(id)
		var igual: bool = _firma(lista) == _firma(_de_generadores(otra))
		otra.free()
		mision.free()
		if not igual:
			return "%s: la generación de destructibles no es determinista" % id
	if tapones < 3:
		return "casi no hay tapones de pasaje (%d)" % tapones
	# La pista de persecución no lleva ninguno (mide el pilotaje contra el terreno).
	var pista: Mision = Mundos.construir(DatosMisionPersecucion.ID)
	var hay: int = _de_generadores(pista).size()
	pista.free()
	if hay != 0:
		return "la pista de persecución no debe tener destructibles (%d)" % hay
	return ""


## Nunca hay uno en la ruta obligatoria: ni en el corredor del raíl (ni la banda de torretas), ni en las rutas del bot (normal y
## explorar), ni sobre blancos, Núcleos o el portal de salida; los tapones solo cierran una boca de pasaje opcional.
func test_nunca_en_la_ruta_obligatoria(arbol: SceneTree) -> String:
	for id: StringName in MISIONES:
		var mision: Mision = Base.crear_mision(arbol, id)
		var campo: CampoAsteroides = mision.campo
		var total: int = campo.cantidad_destructibles()
		print("Destructibles %s: %d en la misión (tope %d), fragmentos máx. %d" % [id, total, DatosDestructibles.MAX_POR_MISION,
			campo.fragmentos.capacidad if campo.fragmentos != null else 0])
		var error: String = ""
		if total < 8 or total > DatosDestructibles.MAX_POR_MISION:
			error = "%s: %d destructibles (de 8 a %d)" % [id, total, DatosDestructibles.MAX_POR_MISION]
		for d: Destructible in campo.destructibles:
			if not error.is_empty():
				break
			var p: Vector3 = d.position
			# Para las cajas (tapones, módulos) cuenta su semilado menor: las reservas miden la distancia a su superficie.
			var r: float = d.radio if d.forma_colision == Piezas.ESFERA else minf(d.medidas.x, minf(d.medidas.y, d.medidas.z)) * 0.5
			for t: Tramo in mision.tramos:
				var rail: TramoRail = t as TramoRail
				if rail != null and rail.ocupa(p, r):
					error = "%s: un destructible (%s) dentro del corredor del raíl en %s" % [id, d.tipo, p.round()]
					break
				var arena: TramoArena = t as TramoArena
				if arena == null:
					continue
				for segmento: PackedVector3Array in Mundos.segmentos(arena):
					var cercano: Vector3 = Geometry3D.get_closest_point_to_segment(p, segmento[0], segmento[1])
					if cercano.distance_to(p) < r + 8.0:
						error = "%s: un destructible (%s, r=%.0f) sobre la ruta del bot en %s" % [id, d.tipo, r, p.round()]
						break
				for def: Dictionary in arena.datos.get("blancos", []):
					if p.distance_to(arena.aglobal(def["en"])) < r + GeneradorMundo.RESERVA_BLANCO - 1.0:
						error = "%s: un destructible tapa un blanco en %s" % [id, p.round()]
				for def: Dictionary in arena.datos.get("coleccionables", []):
					if p.distance_to(arena.aglobal(def["en"])) < r + GeneradorMundo.RESERVA_NUCLEO - 1.0:
						error = "%s: un destructible tapa un Núcleo en %s" % [id, p.round()]
				if arena.tiene_salida() and p.distance_to(arena.salida().origin) < r + GeneradorMundo.RESERVA_PORTAL:
					error = "%s: un destructible junto al portal de salida" % id
			if d.tipo == &"tapon":
				var pasaje_ok: bool = false
				for t2: Tramo in mision.tramos:
					var gen: GeneradorMundo = t2.get("generador") as GeneradorMundo
					if gen == null:
						continue
					for pasaje: Dictionary in gen.pasajes:
						if StringName(pasaje["id"]) == d.grupo and bool(pasaje["tapon"]) and gen.en_pasaje(p, 1.0):
							pasaje_ok = true
				if not pasaje_ok:
					error = "%s: un tapón que no está en la boca de un pasaje" % id
		Base.cerrar(arbol, mision)
		if not error.is_empty():
			return error
	return ""


func test_rotura_fragmentos_se_reciclan_y_tope(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol, &"m1")
	var campo: CampoAsteroides = mision.campo
	var fragmentos: Fragmentos = campo.fragmentos
	var d: Destructible = _fixture(mision, LEJOS, 9.0)
	var error: String = ""
	if fragmentos == null or fragmentos.capacidad != DatosDestructibles.fragmentos_max():
		error = "el pool de fragmentos no tiene la capacidad del preset"
	# Se agrieta de a poco: el brillo sube con el daño y a cada cuarto de vida sueltan esquirlas.
	d.salud.recibir(_golpe(d.salud.vida_max * 0.3))
	if error.is_empty() and (d.esta_roto or fragmentos.cantidad_activos() < DatosDestructibles.FRAGMENTOS_GRIETA):
		error = "al agrietarse no suelta esquirlas (%d)" % fragmentos.cantidad_activos()
	var antes: int = campo.rotos
	d.salud.recibir(_golpe(d.salud.vida_max))
	if error.is_empty() and (not d.esta_roto or d.collision_layer != 0 or (d.get_child(1) as MeshInstance3D).visible):
		error = "al romperse sigue en pie o con colisión"
	if error.is_empty() and campo.rotos != antes + 1:
		error = "no se cuenta la rotura"
	if error.is_empty() and fragmentos.cantidad_activos() < DatosDestructibles.FRAGMENTOS_MIN:
		error = "al romperse no sueltan fragmentos (%d)" % fragmentos.cantidad_activos()
	if error.is_empty() and Destructible.vivos.has(d):
		error = "un destructible roto sigue en la lista de vivos"
	# Se reciclan: todos caducan solos.
	for _i: int in range(int(DatosDestructibles.FRAGMENTOS_DURACION * 1.3 / DT)):
		fragmentos.avanzar(DT)
	if error.is_empty() and fragmentos.cantidad_activos() != 0:
		error = "los fragmentos no se borran solos (%d vivos)" % fragmentos.cantidad_activos()
	# Tope: muchas roturas seguidas nunca pasan de la capacidad (se reciclan los más viejos).
	for k: int in range(60):
		fragmentos.lanzar(LEJOS + Vector3(float(k), 0.0, 0.0), 12, 1.0, Color.GRAY, 20.0)
	if error.is_empty() and fragmentos.cantidad_activos() > fragmentos.capacidad:
		error = "más fragmentos que la capacidad (%d > %d)" % [fragmentos.cantidad_activos(), fragmentos.capacidad]
	if error.is_empty() and fragmentos.cantidad_activos() != fragmentos.capacidad:
		error = "no se aprovecha el pool lleno (%d/%d)" % [fragmentos.cantidad_activos(), fragmentos.capacidad]
	# Idempotente: romper dos veces no cuenta dos.
	d.romper(_golpe(1.0))
	if error.is_empty() and campo.rotos != antes + 1:
		error = "romper dos veces cuenta dos"
	Base.cerrar(arbol, mision)
	return error


func test_disparo_del_jugador_rompe_y_el_enemigo_no(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol, &"m1")
	var d: Destructible = _fixture(mision, LEJOS + Vector3(0.0, 0.0, -300.0), 8.0)
	# Dos frames de física: el cuerpo nuevo entra al espacio de consultas.
	await arbol.physics_frame
	await arbol.physics_frame
	var salida: Vector3 = d.global_position + Vector3(0.0, 0.0, 120.0)
	var error: String = ""
	# El enemigo no le hace nada (aunque el rayo lo toque).
	var vida: float = d.salud.vida
	mision.pool_enemigos.disparar(salida, Vector3(0.0, 0.0, -240.0), 30.0, null)
	for _i: int in range(70):
		await arbol.physics_frame
	if d.salud.vida != vida:
		error = "un disparo enemigo dañó al destructible"
	# El del jugador sí: unos pocos disparos lo rompen y el puntaje sube un poco.
	var puntos: int = mision.marcador.puntos
	var intentos: int = 0
	while error.is_empty() and not d.esta_roto and intentos < 40:
		intentos += 1
		mision.pool_jugador.disparar(salida, Vector3(0.0, 0.0, -240.0), 14.0, mision.nave)
		for _i: int in range(8):
			await arbol.physics_frame
	if error.is_empty() and not d.esta_roto:
		error = "los disparos del jugador no lo rompen (vida %.0f)" % d.salud.vida
	if error.is_empty() and intentos > 14:
		error = "cuesta demasiado romperlo (%d disparos)" % intentos
	if error.is_empty() and mision.marcador.puntos != puntos + d.puntos:
		error = "el puntaje por romperlo no es el de los datos (%d → %d)" % [puntos, mision.marcador.puntos]
	Base.cerrar(arbol, mision)
	return error


func test_misiles_y_explosiones_los_rompen(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol, &"m1")
	var a: Destructible = _fixture(mision, LEJOS, 8.0)
	var b: Destructible = _fixture(mision, LEJOS + Vector3(400.0, 0.0, 0.0), 8.0)
	var c: Destructible = _fixture(mision, LEJOS + Vector3(-400.0, 0.0, 0.0), 8.0)
	var error: String = ""
	# Explosión grande (derribo grande): daña lo cercano y no lo lejano.
	mision.explosiones.crear(a.global_position + Vector3(4.0, 0.0, 0.0), 12.0)
	if a.salud.vida >= a.salud.vida_max:
		error = "una explosión grande pegada no lo daña"
	elif b.salud.vida < b.salud.vida_max or c.salud.vida < c.salud.vida_max:
		error = "una explosión daña lo que está lejos"
	# Una explosión pequeña (explosiones.crear(…, 3.5) de cada misil) no cuenta aparte.
	var antes: float = b.salud.vida
	mision.explosiones.crear(b.global_position, 3.5)
	if error.is_empty() and b.salud.vida != antes:
		error = "las explosiones chicas no deberían dañar (el misil ya golpea directo)"
	# Misil del jugador: el impacto directo y el área.
	var misil: Misil = mision.misiles_jugador.misiles[0]
	misil.lanzar(b.global_position + Vector3(0.0, 0.0, 30.0), Vector3.FORWARD, null, {"dano": 55.0, "dano_area": 25.0, "velocidad": 110.0, "giro": 3.0,
		"vida": 3.0, "radio_explosion": 9.0}, mision.nave)
	misil.tocado = b
	misil._detonar(b.global_position + Vector3(0.0, 0.0, 8.0))
	if error.is_empty() and b.salud.vida > b.salud.vida_max - 54.0:
		error = "el impacto directo de un misil no le hace el daño del misil (%.0f)" % (b.salud.vida_max - b.salud.vida)
	# El misil enemigo no lo toca.
	misil.lanzar(c.global_position + Vector3(0.0, 0.0, 30.0), Vector3.FORWARD, null, {"dano": 55.0, "velocidad": 110.0, "giro": 3.0, "vida": 3.0},
		mision.nave)
	misil.bando = Capas.BANDO_ENEMIGO
	misil.tocado = c
	misil._detonar(c.global_position)
	if error.is_empty() and c.salud.vida < c.salud.vida_max:
		error = "un misil enemigo dañó un destructible"
	Base.cerrar(arbol, mision)
	return error


func test_escombros_danan_al_enemigo_cercano(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol, &"m1")
	var d: Destructible = _fixture(mision, LEJOS, 8.0)
	var vecino: Destructible = _fixture(mision, LEJOS + Vector3(16.0, 0.0, 0.0), 6.0)
	var cerca: Enemigo = mision.crear_enemigo(&"torreta", Transform3D(Basis.IDENTITY, LEJOS + Vector3(0.0, 14.0, 0.0)), 0)
	var lejos: Enemigo = mision.crear_enemigo(&"torreta", Transform3D(Basis.IDENTITY, LEJOS + Vector3(0.0, 300.0, 0.0)), 0)
	var vida_cerca: float = cerca.salud.vida + cerca.salud.escudo
	var vida_lejos: float = lejos.salud.vida + lejos.salud.escudo
	var vida_vecino: float = vecino.salud.vida
	var nave_lejos: float = mision.nave.salud.vida + mision.nave.salud.escudo
	d.romper(_golpe(100.0))
	var error: String = ""
	if mision.campo.fragmentos.cantidad_pendientes() < 2:
		error = "al romperse no quedan golpes de escombros en camino (%d)" % mision.campo.fragmentos.cantidad_pendientes()
	# Aún no llegaron (los escombros tardan distancia / velocidad); luego sí.
	if error.is_empty() and cerca.salud.vida + cerca.salud.escudo < vida_cerca:
		error = "el daño de los escombros llega al instante"
	for _i: int in range(60):
		mision.campo.fragmentos.avanzar(DT)
	if error.is_empty() and (cerca.salud.vida + cerca.salud.escudo >= vida_cerca or cerca.salud.dano_total <= 0.0) and cerca.vivo():
		error = "los escombros no dañan a un enemigo a 14 m"
	if error.is_empty() and lejos.salud.vida + lejos.salud.escudo != vida_lejos:
		error = "los escombros dañan a un enemigo a 300 m"
	if error.is_empty() and vecino.salud.vida >= vida_vecino:
		error = "los escombros no dañan al destructible vecino (reacción en cadena)"
	if error.is_empty() and mision.nave.salud.vida + mision.nave.salud.escudo != nave_lejos:
		error = "los escombros dañan a la nave que está lejos"
	# Al jugador solo si está encima y lo rompió él.
	if error.is_empty():
		var e2: Destructible = _fixture(mision, LEJOS + Vector3(0.0, 0.0, -500.0), 8.0)
		mision.nave.global_position = e2.global_position + Vector3(0.0, 6.0, 0.0)
		mision.nave.salud.iframes = 0.0
		var nave_antes: float = mision.nave.salud.vida + mision.nave.salud.escudo
		e2.romper(_golpe(100.0))
		for _i: int in range(60):
			mision.campo.fragmentos.avanzar(DT)
		var perdido: float = nave_antes - (mision.nave.salud.vida + mision.nave.salud.escudo)
		if perdido <= 0.0:
			error = "la nave pegada a la roca no recibe nada de los escombros"
		elif perdido > DatosDestructibles.ESCOMBROS_JUGADOR_DANO * 2.0:
			error = "los escombros dañan demasiado a la nave (%.1f)" % perdido
	Base.cerrar(arbol, mision)
	return error


func test_el_bot_dispara_al_destructible_que_le_tapa_el_camino(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol, &"m1")
	var d: Destructible = _fixture(mision, LEJOS + Vector3(0.0, 0.0, -300.0), 8.0)
	await arbol.physics_frame
	await arbol.physics_frame
	var bot: ControlBot = ControlBot.new()
	bot._ready()
	var espacio: PhysicsDirectSpaceState3D = mision.nave.get_world_3d().direct_space_state
	var frente: Vector3 = Vector3.FORWARD
	mision.nave.vuelo.velocidad = 52.0
	mision.nave.global_position = d.global_position + Vector3(0.0, 0.0, 150.0)
	var error: String = ""
	bot._destino = d.global_position + Vector3(0.0, 0.0, -200.0)
	if bot._destructible_a_romper(mision.nave, espacio, frente, 120.0) != d:
		error = "el bot no decide romper el destructible que le tapa el camino recto"
	# Un destino hacia otro lado: no hay nada que romper (rodea, como siempre).
	bot._destino = mision.nave.global_position + Vector3(300.0, 0.0, 0.0)
	if error.is_empty() and bot._destructible_a_romper(mision.nave, espacio, frente, 120.0) != null:
		error = "el bot rompe un destructible que no está en su camino"
	# Si persigue a un enemigo, no (primero el combate).
	bot._destino = d.global_position + Vector3(0.0, 0.0, -200.0)
	bot._blanco = mision.crear_enemigo(&"torreta", Transform3D(Basis.IDENTITY, LEJOS + Vector3(900.0, 0.0, 0.0)), 0)
	if error.is_empty() and bot._destructible_a_romper(mision.nave, espacio, frente, 120.0) != null:
		error = "el bot rompe destructibles en vez de pelear"
	bot._blanco = null
	# Demasiado cerca para romperlo a tiempo: esquiva como siempre.
	mision.nave.global_position = d.global_position + Vector3(0.0, 0.0, 20.0)
	if error.is_empty() and bot._destructible_a_romper(mision.nave, espacio, frente, 120.0) != null:
		error = "a 20 m el bot ya no alcanza a romperlo y debería esquivarlo"
	# Con algo duro detrás del camino, no se mete: esquiva.
	mision.nave.global_position = d.global_position + Vector3(0.0, 0.0, 150.0)
	var pared: StaticBody3D = StaticBody3D.new()
	pared.collision_layer = Capas.MUNDO
	var forma: CollisionShape3D = CollisionShape3D.new()
	var caja: BoxShape3D = BoxShape3D.new()
	caja.size = Vector3(60.0, 60.0, 4.0)
	forma.shape = caja
	pared.add_child(forma)
	mision.add_child(pared)
	pared.global_position = d.global_position + Vector3(0.0, 0.0, -30.0)
	await arbol.physics_frame
	await arbol.physics_frame
	mision.nave.global_position = d.global_position + Vector3(0.0, 0.0, 150.0)
	bot._destino = d.global_position + Vector3(0.0, 0.0, -200.0)
	if error.is_empty() and bot._destructible_a_romper(mision.nave, mision.nave.get_world_3d().direct_space_state, frente, 200.0) != null:
		error = "el bot rompe un destructible con una pared detrás: debería esquivar"
	bot.free()
	Base.cerrar(arbol, mision)
	return error
