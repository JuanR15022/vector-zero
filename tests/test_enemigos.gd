extends RefCounted
## Pruebas de los enemigos (GDD §6): cada tipo se crea con su clase, recibe daño, muere y suelta puntaje; escudo frontal
## del Portador (delante / detrás / perforante / aliados protegidos / rotura); torretas de la Fragata; minas del
## Minador; rayo de la Cañonera (guía → encendido, daño y esquiva) y proyectiles interceptables.
## Montan una arena de prueba real (jefe_j1) sin avanzar frames: se llama a los métodos a mano.

const TIPOS: Dictionary = {
	&"caza": "EnemigoCaza", &"torreta": "EnemigoTorreta", &"kamikaze": "EnemigoKamikaze", &"enjambre": "EnemigoEnjambre",
	&"interceptor": "EnemigoInterceptor", &"minador": "EnemigoMinador", &"mina": "EnemigoMina",
	&"portador": "EnemigoPortador", &"orbe": "EnemigoOrbe", &"canonera": "EnemigoCanonera", &"fragata": "EnemigoFragata",
	&"torreta_fragata": "EnemigoTorreta", &"misil_fragata": "EnemigoOrbe", &"espectro": "EnemigoEspectro",
	&"esfera": "EnemigoOrbe", &"roca_jefe": "EnemigoOrbe",
}


static func crear_mision(arbol: SceneTree, id: StringName = &"jefe_j1", vidas: int = -1) -> Mision:
	Juego.modo = &"campana"
	Juego.dificultad = &"normal"
	Juego.nave_elegida = &"vector"
	var mision: Mision = Mision.new()
	mision.id_mision = id
	mision.control = ControlFuente.new()
	mision.con_hud = false
	mision.vidas = vidas
	mision.semilla = 3
	arbol.root.add_child(mision)
	return mision


static func cerrar(arbol: SceneTree, mision: Mision) -> void:
	arbol.root.remove_child(mision)
	mision.free()


## Golpe del jugador que no esquiva nadie (explosión) ni para un escudo (perforante).
static func golpe(dano: float, desde: Vector3 = Vector3.ZERO, perforante: bool = true) -> Golpe:
	var g: Golpe = Golpe.new(dano, Golpe.EXPLOSION, null, desde)
	g.bando = Capas.BANDO_JUGADOR
	g.perforante = perforante
	return g


## Punto lejos de la nave (que el jugador no active minas ni choque con nada).
static func lejos(mision: Mision, k: int) -> Vector3:
	return mision.nave.global_position + Vector3(float(k) * 25.0, 400.0, -300.0)


func test_cada_tipo_se_crea_dana_muere_y_puntua(arbol: SceneTree) -> String:
	var mision: Mision = crear_mision(arbol)
	var error: String = ""
	var k: int = 0
	for tipo: StringName in TIPOS:
		k += 1
		var enemigo: Enemigo = mision.crear_enemigo(tipo, Transform3D(Basis.IDENTITY, lejos(mision, k)), 0)
		if enemigo.get_script().get_global_name() != TIPOS[tipo]:
			error = "%s se crea como %s" % [tipo, enemigo.get_script().get_global_name()]
			break
		if not enemigo in mision.enemigos or not enemigo.vivo() or enemigo.modelo == null:
			error = "%s no queda registrado, vivo y con visual" % tipo
			break
		var antes: float = enemigo.salud.vida + enemigo.salud.escudo
		enemigo.salud.recibir(golpe(5.0))
		if enemigo.salud.vida + enemigo.salud.escudo >= antes:
			error = "%s no recibe daño" % tipo
			break
		var derribos: int = mision.marcador.derribos
		var puntos: int = mision.marcador.puntos
		enemigo.salud.recibir(golpe(100000.0))
		if enemigo.vivo() or enemigo in mision.enemigos:
			error = "%s no muere" % tipo
			break
		if mision.marcador.derribos != derribos + 1 or mision.marcador.puntos <= puntos:
			error = "%s no suelta puntaje (%d → %d)" % [tipo, puntos, mision.marcador.puntos]
			break
		if int(DatosEnemigos.tipo(tipo)["puntaje"]) <= 0:
			error = "%s sin puntaje en los datos" % tipo
			break
	cerrar(arbol, mision)
	return error


func test_avisos_de_al_menos_0_4_s(_arbol: SceneTree) -> String:
	for tipo: StringName in DatosEnemigos.TIPOS:
		var datos: Dictionary = DatosEnemigos.tipo(tipo)
		if datos.has("aviso") and float(datos["aviso"]) < 0.4:
			return "%s avisa menos de 0,4 s" % tipo
	return ""


func test_escudo_frontal_del_portador(arbol: SceneTree) -> String:
	var mision: Mision = crear_mision(arbol)
	var punto: Vector3 = lejos(mision, 0)
	# Mira hacia -Z: "delante" es -Z.
	var portador: EnemigoPortador = mision.crear_enemigo(&"portador", Transform3D(Basis.IDENTITY, punto), 0) as EnemigoPortador
	var error: String = ""
	var vida: float = portador.salud.vida
	var escudo: float = portador.escudo_frontal
	portador.salud.recibir(golpe(20.0, punto + Vector3(0, 0, -50), false))
	if portador.salud.vida != vida or portador.escudo_frontal != escudo - 20.0:
		error = "por delante no lo para el escudo: vida %f escudo %f" % [portador.salud.vida, portador.escudo_frontal]
	if error.is_empty() and not portador.blindado_desde(punto + Vector3(0, 0, -50)):
		error = "no se declara blindado por delante"
	portador.salud.recibir(golpe(20.0, punto + Vector3(0, 0, 50), false))
	if error.is_empty() and portador.salud.vida != vida - 20.0:
		error = "por detrás no pasa a la vida"
	portador.salud.recibir(golpe(10.0, punto + Vector3(0, 0, -50), true))
	if error.is_empty() and portador.salud.vida != vida - 30.0:
		error = "el perforante no atraviesa el escudo"
	# Aliado cercano protegido: por delante del Portador su daño lo absorbe el escudo.
	var aliado: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, punto + Vector3(12, 0, 0)), 0)
	portador._actualizar_protegidos()
	if error.is_empty() and (aliado.protector != portador or not aliado in portador.protegidos):
		error = "no protege al aliado cercano"
	var vida_aliado: float = aliado.salud.vida
	aliado.salud.recibir(golpe(10.0, punto + Vector3(12, 0, -60), false))
	if error.is_empty() and aliado.salud.vida != vida_aliado:
		error = "el aliado protegido recibe daño por delante"
	aliado.salud.recibir(golpe(10.0, punto + Vector3(12, 0, 60), false))
	if error.is_empty() and aliado.salud.vida != vida_aliado - 10.0:
		error = "el aliado protegido no recibe daño por detrás"
	# Rotura: lo que sobra pasa a la vida y deja de proteger.
	var restante: float = portador.escudo_frontal
	vida = portador.salud.vida
	portador.salud.recibir(golpe(restante + 15.0, punto + Vector3(0, 0, -50), false))
	if error.is_empty() and (portador.escudo_activo() or portador.salud.vida != vida - 15.0):
		error = "el escudo no se rompe o no pasa lo que sobra"
	if error.is_empty() and (aliado.protector != null or portador.blindado_desde(punto + Vector3(0, 0, -50))):
		error = "roto el escudo sigue protegiendo"
	cerrar(arbol, mision)
	return error


func test_torretas_de_la_fragata(arbol: SceneTree) -> String:
	var mision: Mision = crear_mision(arbol)
	var fragata: EnemigoFragata = mision.crear_enemigo(&"fragata", Transform3D(Basis.IDENTITY, lejos(mision, 0)), 0) as EnemigoFragata
	fragata.crear_torretas()
	fragata.crear_torretas()
	var error: String = ""
	if fragata.torretas.size() != 2 or fragata.torretas_vivas() != 2:
		error = "no crea 2 torretas (una sola vez): %d" % fragata.torretas.size()
	for torreta: Enemigo in fragata.torretas:
		if error.is_empty() and (not torreta in mision.enemigos or int(torreta.datos["puntaje"]) != 200):
			error = "la torreta no es un enemigo de 200 puntos"
	# Se mueven con el casco.
	fragata.global_position += Vector3(30, 0, 0)
	fragata.mover(0.0)
	var esperado: Vector3 = fragata.global_transform * (fragata.datos["torretas"][0] as Vector3)
	if error.is_empty() and fragata.torretas[0].global_position.distance_to(esperado) > 0.01:
		error = "las torretas no siguen al casco"
	var derribos: int = mision.marcador.derribos
	fragata.torretas[0].salud.recibir(golpe(1000.0))
	if error.is_empty() and (fragata.torretas_vivas() != 1 or mision.marcador.derribos != derribos + 1):
		error = "destruir una torreta no cuenta"
	var salva: Array[Enemigo] = fragata.salva()
	if error.is_empty() and (salva.size() != 4 or not salva[0] is EnemigoOrbe or not salva[0].atacable()):
		error = "la salva no son 4 misiles interceptables"
	var otra: Enemigo = fragata.torretas[1]
	fragata.salud.recibir(golpe(100000.0))
	if error.is_empty() and (otra.vivo() or mision.marcador.derribos != derribos + 2):
		error = "al caer el casco la torreta restante no estalla sin puntaje"
	cerrar(arbol, mision)
	return error


func test_minador_suelta_minas(arbol: SceneTree) -> String:
	var mision: Mision = crear_mision(arbol)
	var minador: EnemigoMinador = mision.crear_enemigo(&"minador", Transform3D(Basis.IDENTITY, lejos(mision, 0)), 0) as EnemigoMinador
	var error: String = ""
	for i: int in range(3):
		minador.soltar_mina()
	if minador.minas_vivas() != 3 or not minador.minas[0] is EnemigoMina or minador.minas[0].estado != &"armada":
		error = "no suelta minas armadas"
	# Una mina con el jugador cerca avisa y luego estalla.
	var mina: EnemigoMina = minador.minas[0] as EnemigoMina
	mina.global_position = mision.nave.global_position + Vector3(0, 0, -8)
	mina.decidir()
	if error.is_empty() and not mina.en_aviso():
		error = "la mina no avisa al acercarse el jugador"
	var dano: float = mision.nave.salud.dano_total
	mina.cerebro.tiempo = 1.0
	mina.decidir()
	if error.is_empty() and (mina.vivo() or mision.nave.salud.dano_total <= dano):
		error = "la mina no estalla tras el aviso"
	cerrar(arbol, mision)
	return error


func test_rayo_de_la_canonera(arbol: SceneTree) -> String:
	var mision: Mision = crear_mision(arbol)
	var nave: Nave = mision.nave
	var punto: Vector3 = nave.global_position + Vector3(0, 0, -150)
	var canonera: EnemigoCanonera = mision.crear_enemigo(&"canonera", Transform3D(Util3D.mirando(nave.global_position - punto), punto), 0) as EnemigoCanonera
	canonera.disparar_rayo()
	var rayo: Rayo = canonera.rayo
	var error: String = ""
	if not rayo in mision.rayos or not rayo.en_guia() or not canonera.en_aviso():
		error = "el rayo no empieza con la línea guía (aviso)"
	var dano: float = nave.salud.dano_total
	rayo._physics_process(0.5)
	if error.is_empty() and nave.salud.dano_total != dano:
		error = "la línea guía hace daño"
	rayo._physics_process(0.6)
	rayo._physics_process(0.2)
	if error.is_empty() and (not rayo.activo() or nave.salud.dano_total <= dano):
		error = "el rayo encendido no daña al jugador en su línea"
	nave.salud.esquiva = 5.0
	dano = nave.salud.dano_total
	rayo._physics_process(0.2)
	if error.is_empty() and nave.salud.dano_total != dano:
		error = "el barrel roll no esquiva el rayo"
	canonera.remove_child(rayo)
	rayo.free()
	if error.is_empty() and rayo in mision.rayos:
		error = "el rayo no se da de baja al terminar"
	cerrar(arbol, mision)
	return error


func test_orbe_interceptable_estalla_y_se_esquiva(arbol: SceneTree) -> String:
	var mision: Mision = crear_mision(arbol)
	var nave: Nave = mision.nave
	var orbe: EnemigoOrbe = mision.crear_enemigo(&"orbe", Transform3D(Basis.IDENTITY, nave.global_position + Vector3(0, 0, -3)), 0) as EnemigoOrbe
	var error: String = ""
	nave.salud.esquiva = 5.0
	orbe.mover(0.01)
	if not orbe.vivo():
		error = "estalla contra una nave que hace barrel roll"
	nave.salud.esquiva = 0.0
	var dano: float = nave.salud.dano_total
	orbe.mover(0.01)
	if error.is_empty() and (orbe.vivo() or nave.salud.dano_total <= dano):
		error = "no estalla por proximidad"
	cerrar(arbol, mision)
	return error


## Regla 10 (revisión final): los números de persecución y evasión del caza viven en DatosEnemigos.CAZA_IA y el quiebre
## evasivo los usa.
func test_caza_ia_en_datos(arbol: SceneTree) -> String:
	var ia: Dictionary = DatosEnemigos.CAZA_IA
	for clave: String in ["persecucion_distancia_min", "detras_dot", "persecucion_frente_max", "persecucion_prob_frente",
			"bengalas_salva", "evasion_duracion", "evasion_esquiva", "evasion_velocidad"]:
		if not ia.has(clave):
			return "falta %s en DatosEnemigos.CAZA_IA" % clave
	var mision: Mision = crear_mision(arbol)
	var caza: EnemigoCaza = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, lejos(mision, 1)), 0) as EnemigoCaza
	caza._iniciar_evasion_misil()
	var error: String = ""
	if not is_equal_approx(caza._evasion_roll_t, float(ia["evasion_duracion"])) \
			or caza.salud.esquiva < float(ia["evasion_esquiva"]):
		error = "el quiebre evasivo no usa CAZA_IA"
	cerrar(arbol, mision)
	return error
