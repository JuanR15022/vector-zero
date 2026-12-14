class_name TramoArena
extends Tramo
## Tramo de vuelo libre 360°: arena de combate o ZONA ABIERTA GRANDE (caja de hasta 1000-1600 m). Límites suaves
## (Limites), oleadas por tiempo/evento/despejada, blancos destructibles con objetivos (principal y opcionales),
## secretos, coleccionables, rescate y portal de salida al siguiente tramo. También aloja al jefe (fin = &"jefe").
## Las coordenadas de los datos son locales al centro de la zona; la base está nivelada con el rumbo de llegada.

const RESERVA_RUTA: float = 30.0
const RESERVA_BLANCO: float = 28.0
const RESERVA_COLECCIONABLE: float = 22.0
const RESERVA_RESCATE: float = 70.0
const RESERVA_PORTAL: float = 60.0
## Hueco libre alrededor de cada segmento de las rutas del bot (B-011).
const RESERVA_TRAYECTO: float = 16.0
## Distancia mínima a la nave para hacer aparecer enemigos sin posición fija.
const APARICION_LEJOS: float = 120.0

var centro: Vector3 = Vector3.ZERO
var base: Basis = Basis.IDENTITY
var limites: Limites
var objetivos: Objetivos = Objetivos.new()
## Blancos destructibles (balizas, extractores) por id.
var blancos: Dictionary = {}
var secretos: Secretos = null
var rescate: Rescate = null
## Desafíos de vuelo libre (anillos y balizas; solo en vuelo libre y si la misión los tiene).
var desafios: Desafios = null
var jefe: Jefe = null
var portal: MeshInstance3D = null
var portal_activo: bool = false
var vuelo_libre: bool = false
var _salida: Transform3D = Transform3D.IDENTITY
## Puntaje de jefe al entrar al tramo: al reintentar se restaura (el jefe vuelve entero y no debe sumar dos veces).
var _puntaje_jefe_entrada: int = -1
var _jefe_pendiente: bool = false
## Partes del jefe que el jugador ya rompió en este tramo: al reintentar vuelven rotas (B-024).
var _partes_rotas: Array[StringName] = []
var _tiene_salida: bool = false
var _comerciante_puesto: bool = false
## Generador del mundo de la misión (fase 4A; null en la escena de prueba y las arenas de jefe sueltas).
var generador: GeneradorMundo = null


func preparar(duenia: Mision, definicion: Dictionary, numero: int, entrada: Transform3D) -> void:
	super.preparar(duenia, definicion, numero, entrada)
	var frente: Vector3 = -entrada.basis.z.normalized()
	var plano: Vector3 = Vector3(frente.x, 0.0, frente.z)
	base = Util3D.mirando(plano if plano.length_squared() > 0.01 else frente)
	centro = entrada.origin + frente * float(datos.get("distancia_entrada", 300.0))
	var aviso: float = float(datos.get("aviso_limite", 0.85))
	var duro: float = float(datos.get("limite_duro", 1.35))
	if StringName(datos.get("forma", &"esfera")) == &"caja":
		limites = Limites.de_caja(centro, base, datos["tamano"], aviso, duro)
	else:
		limites = Limites.new(centro, float(datos["radio"]), aviso, duro)
	if datos.has("salida"):
		var def: Dictionary = datos["salida"]
		_tiene_salida = true
		_salida = Transform3D(Util3D.mirando(base * (def["dir"] as Vector3)), aglobal(def["en"]))
	else:
		_salida = Transform3D(base, centro)


func aglobal(local: Vector3) -> Vector3:
	return centro + base * local


func modo() -> int:
	return Mision.ARENA


func salida() -> Transform3D:
	return _salida


func tiene_salida() -> bool:
	return _tiene_salida


func ocupa(punto: Vector3, margen: float) -> bool:
	return limites.fraccion(punto) < 1.0 or punto.distance_to(centro) < limites.radio + margen


# --- Rocas ------------------------------------------------------------------------------------------------------

func generar_rocas(rocas: Array[Vector4], libre: Callable) -> void:
	var rng: RandomNumberGenerator = Juego.rng
	var reservas: Array[Vector4] = _reservas()
	var propias: Array[Vector4] = []
	# Con mundo, los gigantes son macizos de piezas del generador (con túneles donde pasa una ruta: B-011).
	generador = GeneradorMundo.crear(GeneradorMundo.mundo_de(mision, datos))
	if generador != null:
		generador.generar_arena(self, libre)
	for gigante: Vector4 in datos.get("gigantes", []) if generador == null else []:
		var p: Vector3 = aglobal(Vector3(gigante.x, gigante.y, gigante.z))
		propias.append(Vector4(p.x, p.y, p.z, gigante.w))
	var ruta: PackedVector3Array = _segmentos_ruta()
	var tamanos: Vector2 = datos["radio_asteroide"]
	var hueco: float = float(datos.get("hueco_centro", 60.0))
	var fuera: float = float(datos.get("rocas_fuera", 1.0))
	var entrada_rail: Vector3 = ancla.origin + ancla.basis.z * 40.0
	for i: int in range(int(datos.get("asteroides", 0))):
		for intento: int in range(10):
			var r: float = rng.randf_range(tamanos.x, tamanos.y)
			var punto: Vector3
			if limites.caja != Vector3.ZERO:
				var medio: Vector3 = limites.caja * fuera
				punto = aglobal(Vector3(rng.randf_range(-medio.x, medio.x), rng.randf_range(-medio.y, medio.y), rng.randf_range(-medio.z, medio.z)))
				if punto.distance_to(centro) < hueco + r:
					continue
			else:
				var dir: Vector3 = Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.6), rng.randf_range(-1, 1)).normalized()
				punto = centro + dir * rng.randf_range(hueco + r, limites.radio * fuera)
			if Mision.segmento_distancia(punto, entrada_rail, centro) < r + 30.0:
				continue
			if _tiene_salida and Mision.segmento_distancia(punto, _salida.origin + _salida.basis.z * 150.0,
					_salida.origin - _salida.basis.z * 700.0) < r + 40.0:
				continue
			if _solapa(punto, r + 8.0, propias) or _solapa(punto, r + 8.0, rocas) or _solapa(punto, r, reservas):
				continue
			if _cruza(punto, r + RESERVA_TRAYECTO, ruta) or (generador != null and generador.piezas.choca(punto, r + 4.0)):
				continue
			# v1.1: ninguna roca tapa el hueco ni las bocas de un pasaje estrecho.
			if generador != null and generador.en_pasaje(punto, r + 6.0):
				continue
			if not libre.call(punto, r):
				continue
			propias.append(Vector4(punto.x, punto.y, punto.z, r))
			break
	rocas.append_array(propias)


## Segmentos (a, b consecutivos) de las rutas del bot desde la entrada: ninguna roca los tapa (B-011).
func _segmentos_ruta() -> PackedVector3Array:
	var lista: PackedVector3Array = PackedVector3Array()
	for nombre: StringName in [&"normal", &"explorar"]:
		var previo: Vector3 = ancla.origin
		for paso: Dictionary in ruta_bot(nombre):
			lista.append_array(PackedVector3Array([previo, paso["p"]]))
			previo = paso["p"]
		if _tiene_salida:
			lista.append_array(PackedVector3Array([previo, _salida.origin]))
	return lista


static func _cruza(punto: Vector3, margen: float, segmentos: PackedVector3Array) -> bool:
	for i: int in range(0, segmentos.size() - 1, 2):
		if Mision.segmento_distancia(punto, segmentos[i], segmentos[i + 1]) < margen:
			return true
	return false


## Zonas que las rocas al azar no pueden tapar: ruta del bot, blancos, coleccionables, secretos, rescate y portal.
func _reservas() -> Array[Vector4]:
	var lista: Array[Vector4] = []
	var rutas: Dictionary = datos.get("ruta_bot", {})
	for nombre: Variant in rutas:
		for paso: Dictionary in rutas[nombre]:
			if paso.has("p"):
				var p: Vector3 = aglobal(paso["p"])
				lista.append(Vector4(p.x, p.y, p.z, RESERVA_RUTA))
	for def: Dictionary in datos.get("blancos", []):
		var b: Vector3 = aglobal(def["en"])
		lista.append(Vector4(b.x, b.y, b.z, RESERVA_BLANCO))
	for def: Dictionary in datos.get("coleccionables", []):
		var c: Vector3 = aglobal(def["en"])
		lista.append(Vector4(c.x, c.y, c.z, RESERVA_COLECCIONABLE))
	if datos.has("rescate"):
		var r: Vector3 = aglobal((datos["rescate"] as Dictionary)["en"])
		lista.append(Vector4(r.x, r.y, r.z, RESERVA_RESCATE))
	if _tiene_salida:
		lista.append(Vector4(_salida.origin.x, _salida.origin.y, _salida.origin.z, RESERVA_PORTAL))
	lista.append_array(Secretos.reservas(datos.get("secretos", []), aglobal))
	if bool(datos.get("zona_abierta", false)):
		lista.append_array(Desafios.reservas(mision.id_mision, aglobal))
	return lista


static func _solapa(punto: Vector3, margen: float, lista: Array[Vector4]) -> bool:
	for roca: Vector4 in lista:
		if punto.distance_to(Vector3(roca.x, roca.y, roca.z)) < roca.w + margen:
			return true
	return false


# --- Objetos ---------------------------------------------------------------------------------------------------

func poblar() -> void:
	vuelo_libre = mision.modo_juego == &"vuelo_libre"
	if not vuelo_libre:
		for def: Dictionary in datos.get("blancos", []):
			var blanco: BlancoFijo = BlancoFijo.new()
			blanco.configurar(def, mision)
			blanco.name = "Blanco_%s" % def["id"]
			add_child(blanco)
			blanco.global_position = aglobal(def["en"])
			blanco.destruido.connect(_blanco_destruido)
			blancos[def["id"]] = blanco
		objetivos.configurar(datos.get("objetivos", []))
		objetivos.cumplido.connect(_objetivo_cumplido)
	secretos = Secretos.new()
	secretos.name = "Secretos"
	secretos.mision = mision
	add_child(secretos)
	secretos.construir(datos.get("secretos", []), base, aglobal)
	secretos.encontrado.connect(mision.secreto_encontrado)
	for def: Dictionary in datos.get("coleccionables", []):
		mision.agregar_coleccionable(int(def["indice"]), aglobal(def["en"]))
	if vuelo_libre and bool(datos.get("zona_abierta", false)) and DatosDesafios.tiene(mision.id_mision):
		desafios = Desafios.new()
		desafios.name = "Desafios"
		add_child(desafios)
		desafios.construir(mision.id_mision, mision, base, aglobal)
		desafios.completado.connect(mision.desafio_completado)
	# Vuelo libre es exploración: sin rescate (sus escoltas dispararían aunque no haya patrullas; GDD §10.2).
	if not vuelo_libre and datos.has("rescate"):
		rescate = Rescate.new()
		rescate.name = "Rescate"
		add_child(rescate)
		var def_rescate: Dictionary = datos["rescate"]
		rescate.construir(def_rescate, mision, aglobal(def_rescate["en"]), indice)
		rescate.completado.connect(mision.rescate_completado)
	if _tiene_salida:
		var anillo: TorusMesh = TorusMesh.new()
		var radio: float = float((datos["salida"] as Dictionary).get("radio", 30.0))
		anillo.inner_radius = radio - 2.0
		anillo.outer_radius = radio
		portal = MeshInstance3D.new()
		portal.name = "PortalSalida"
		portal.mesh = anillo
		portal.material_override = Materiales.obtener(&"acento_jugador")
		portal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(portal)
		portal.global_transform = Transform3D(_salida.basis * Basis(Vector3.RIGHT, PI * 0.5), _salida.origin)
		portal.visible = false
		Efectos.registrar_portal(portal)


func _blanco_destruido(blanco: BlancoFijo) -> void:
	blancos.erase(blanco.id)
	oleadas.evento(blanco.id)
	objetivos.blanco_destruido(blanco.id)


func _objetivo_cumplido(id: StringName, opcional: bool) -> void:
	oleadas.evento(id)
	mision.objetivo_cumplido(id, opcional)


## Blanco destructible por id: blancos de objetivo, contenedores/compuertas de secretos o la jaula del rescate.
## null si ya no existe (destruido) o no hay ninguno con ese id.
func blanco_por_id(id: StringName) -> BlancoFijo:
	var encontrado: Variant = blancos.get(id)
	if encontrado == null and secretos != null:
		encontrado = secretos.blancos.get(id)
	if encontrado == null and desafios != null:
		encontrado = desafios.balizas.get(id)
	if encontrado == null and rescate != null and rescate.id == id:
		encontrado = rescate.jaula
	# Los destruidos quedan en los diccionarios como instancias liberadas: se comprueba antes de mirar su tipo.
	if encontrado == null or not is_instance_valid(encontrado):
		return null
	var blanco: BlancoFijo = encontrado as BlancoFijo
	if blanco != null and blanco.activo():
		return blanco
	return null


# --- Ciclo -----------------------------------------------------------------------------------------------------

func iniciar(desde_checkpoint: bool) -> void:
	super.iniciar(desde_checkpoint)
	var nave: Nave = mision.nave
	if not desde_checkpoint:
		# Transición continua: la nave suelta el carril y sigue volando con su rumbo y velocidad.
		nave.entrar_libre(nave.basis_vuelo(), limites)
	mision.limites = limites
	mision.centro_arena = centro
	var lista: Array = datos.get("patrullas", []) if vuelo_libre else datos.get("oleadas", [])
	if vuelo_libre and not Juego.patrullas:
		lista = []
	# Reintento en la misma zona: lo ya derrotado no se repite (como los blancos destruidos), también con fin por
	# oleadas; lo que quedaba vivo o pendiente vuelve a salir, así la zona no se completa sola (B-026, B-029).
	if desde_checkpoint and not lista.is_empty() and oleadas.lista == lista:
		oleadas.reintentar()
	else:
		oleadas.configurar(lista)
	if rescate != null:
		rescate.activar()
	if StringName(datos.get("fin", &"")) == &"jefe" and not vuelo_libre:
		if _puntaje_jefe_entrada < 0:
			_puntaje_jefe_entrada = mision.puntaje_jefe
		if not desde_checkpoint:
			_partes_rotas.clear()
		# Las partes ya rotas conservan su puntaje (no se vuelven a romper).
		mision.puntaje_jefe = _puntaje_jefe_entrada + _partes_rotas.size() * DatosPuntaje.PARTE_JEFE
		_jefe_pendiente = false
		_crear_jefe()
	_actualizar_portal()
	_poner_comerciante()


func _crear_jefe() -> void:
	if jefe != null and is_instance_valid(jefe):
		jefe.retirar()
	jefe = Jefe.new()
	jefe.name = "Jefe"
	jefe.configurar(datos["jefe"], mision, centro, base, indice)
	add_child(jefe)
	# Un misil en vuelo puede rematar al jefe con la nave ya derribada: no se cierra el tramo estando muerto.
	jefe.derrotado.connect(func(_j: Jefe) -> void:
		if mision.nave.activa:
			terminar()
		else:
			_jefe_pendiente = true)
	mision.jefe = jefe
	jefe.derrotado.connect(func(j: Jefe) -> void: mision.registrar_derrotado(j.id))
	for parte: ParteJefe in jefe.partes:
		parte.destruido.connect(func(enemigo: Enemigo, por_jugador: bool) -> void:
			var rota: ParteJefe = enemigo as ParteJefe
			if por_jugador and not rota.es_nucleo and not rota.id_parte in _partes_rotas:
				_partes_rotas.append(rota.id_parte))
	jefe.quitar_partes(_partes_rotas)


func avanzar(delta: float) -> void:
	super.avanzar(delta)
	# El reloj de los opcionales no corre con la nave derribada.
	if mision.nave.activa:
		objetivos.avanzar(delta)
	for oleada: Dictionary in oleadas.avanzar(delta, 0.0, tiempo, vivos_de_oleada()):
		_aparecer(oleada)
	if rescate != null:
		rescate.avanzar()
	_actualizar_portal()
	if not mision.nave.activa:
		if desafios != null:
			desafios.reiniciar_traza()
		return
	if desafios != null:
		desafios.avanzar(delta, mision.nave.global_position)
	match StringName(datos.get("fin", &"oleadas")):
		&"jefe":
			if _jefe_pendiente:
				_jefe_pendiente = false
				terminar()
		&"tiempo":
			# v1.1 (pista de persecución del bot): la zona termina a los "duracion" segundos.
			if tiempo >= float(datos.get("duracion", 180.0)):
				terminar()
		&"oleadas":
			# En vuelo libre la zona no se cierra por oleadas (sin patrullas no habría ninguna).
			if not vuelo_libre and oleadas.todas_lanzadas() and vivos_de_oleada() == 0:
				terminar()
		&"salida":
			var radio: float = float((datos["salida"] as Dictionary).get("radio", 30.0))
			if portal_activo and mision.nave.global_position.distance_to(_salida.origin) <= radio:
				terminar()


func _actualizar_portal() -> void:
	var activo_ahora: bool = _tiene_salida and (vuelo_libre or objetivos.principal_cumplido())
	if activo_ahora and not portal_activo and activo:
		mision.cartel(tr("HUD_PORTAL"))
	portal_activo = activo_ahora
	if portal != null:
		portal.visible = portal_activo


func vigilar(posicion: Vector3) -> void:
	if secretos != null:
		secretos.vigilar(posicion)


func _aparecer(oleada: Dictionary) -> void:
	oleadas.actual = int(oleada.get("_indice", -1))
	var rng: RandomNumberGenerator = Juego.rng
	var nave_pos: Vector3 = mision.nave.global_position
	# Reintento (B-029): los que sobrevivieron vuelven con la vida que tenían.
	var heridos: Dictionary = (oleada.get("_salud", {}) as Dictionary).duplicate(true)
	for grupo: Dictionary in oleada["grupos"]:
		var tipo: StringName = grupo["tipo"]
		var radio_enemigo: float = float(DatosEnemigos.tipo(tipo)["radio"])
		for k: int in range(int(grupo["cantidad"])):
			var punto: Vector3 = centro
			for intento: int in range(12):
				if grupo.has("en"):
					var dispersion: float = float(grupo.get("dispersion", 60.0))
					punto = aglobal(grupo["en"]) + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.5), rng.randf_range(-1, 1)) * dispersion
				else:
					var dir: Vector3 = Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.5), rng.randf_range(-1, 1)).normalized()
					var alcance: float = minf(limites.radio, 450.0)
					var lejos: float = alcance * (rng.randf_range(0.2, 0.55) if tipo == &"torreta" else rng.randf_range(0.5, 0.8))
					punto = centro + dir * lejos
				if not mision.campo.ocupado(punto, radio_enemigo + 6.0) and punto.distance_to(nave_pos) > APARICION_LEJOS \
						and limites.fraccion(punto) < limites.aviso:
					break
			var nuevo: Enemigo = mision.crear_enemigo(tipo, Transform3D(Util3D.mirando(nave_pos - punto), punto), indice)
			var fracciones: Array = heridos.get(tipo, [])
			if not fracciones.is_empty() and nuevo.salud != null:
				nuevo.salud.vida = maxf(1.0, nuevo.salud.vida_max * float(fracciones.pop_back()))
			registrar_oleada(nuevo)


## Modo extra (fase 9C): hace aparecer estos grupos ya (como una oleada del tramo) y devuelve los enemigos creados.
func aparecer_grupos(grupos: Array[Dictionary]) -> Array[Enemigo]:
	# Se purgan antes los caídos: así la lista no se recorta en medio de la aparición y el corte de abajo vale.
	var vivos: Array[Enemigo] = []
	for e: Enemigo in de_oleada:
		if is_instance_valid(e) and e.vivo():
			vivos.append(e)
	de_oleada = vivos
	var antes: int = de_oleada.size()
	_aparecer({"grupos": grupos, "_indice": -1})
	var nuevos: Array[Enemigo] = []
	for i: int in range(antes, de_oleada.size()):
		nuevos.append(de_oleada[i])
	return nuevos


## Modo extra: jefe suelto en el centro de la arena (sin cerrar el tramo al derrotarlo: lo decide ModoExtra).
func crear_jefe_extra(jefe_id: StringName) -> Jefe:
	if jefe != null and is_instance_valid(jefe):
		jefe.retirar()
	jefe = Jefe.new()
	jefe.name = "Jefe_%s" % jefe_id
	jefe.configurar(jefe_id, mision, centro, base, indice)
	add_child(jefe)
	mision.jefe = jefe
	return jefe


## Comerciante de campaña (fase 9C): una vez por Zona Abierta, a un lado del camino entrada→centro, en un hueco sin
## rocas ni piezas del mundo. Devuelve Vector3.INF si no encontró sitio.
func punto_comerciante() -> Vector3:
	var conf: Dictionary = DatosTienda.COMERCIANTE
	var camino: Vector3 = ancla.origin.lerp(centro, float(conf["fraccion"]))
	var lado: Vector3 = base.x * float(conf["lado"])
	var arriba: Vector3 = Vector3.UP * float(conf["alto"])
	var hueco: float = float(conf["hueco"])
	for candidato: Vector3 in [camino + lado + arriba, camino - lado + arriba, camino + lado * 1.5 - arriba,
			camino - lado * 1.5 - arriba, camino + arriba * 3.0]:
		if mision.campo != null and mision.campo.ocupado(candidato, hueco):
			continue
		if generador != null and generador.piezas.choca(candidato, hueco):
			continue
		if limites.fraccion(candidato) >= limites.aviso:
			continue
		return candidato
	return Vector3.INF


func _poner_comerciante() -> void:
	# Ni en el modo extra (tiene su propio comerciante) ni en arcade ni en Relevo (nave base sin compras, B-033).
	if _comerciante_puesto or mision.modo_juego in DatosModoExtra.MODOS or mision.modo_juego in [&"arcade", DatosRelevo.MODO]:
		return
	_comerciante_puesto = true
	if not bool(datos.get("zona_abierta", false)) or not mision.id_mision in (DatosTienda.COMERCIANTE["misiones"] as Array):
		return
	var donde: Vector3 = punto_comerciante()
	if donde != Vector3.INF:
		mision.agregar_comerciante(donde, float(DatosTienda.COMERCIANTE["radio"]))


func revivir() -> void:
	var nave: Nave = mision.nave
	nave.revivir(ancla)
	nave.entrar_libre(Util3D.mirando(centro - ancla.origin), limites)
	nave.reset_physics_interpolation()
	mision.camara.ajustar_a_nave()
	if desafios != null:
		desafios.reiniciar_traza()
	iniciar(true)


func texto_hud() -> String:
	if mision != null and mision.modo_relevo != null:
		return mision.modo_relevo.texto_hud()
	if jefe != null and is_instance_valid(jefe):
		return ""
	if portal_activo and not vuelo_libre:
		return tr("HUD_PORTAL")
	if desafios != null and desafios.corriendo():
		return desafios.texto_hud()
	return objetivos.texto()


func ruta_bot(ruta: StringName) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if ruta == &"desafios" and desafios != null:
		# Bot de prueba de los desafíos: el circuito de anillos (pasando por el centro) y luego las balizas.
		for punto: Vector3 in desafios.anillos:
			lista.append({"p": punto, "radio": float(DatosDesafios.GENERAL["radio_anillo"]) * 0.5})
		for id: Variant in desafios.balizas.keys():
			lista.append({"disparar": StringName(id), "p": (desafios.balizas[id] as BlancoFijo).global_position})
		return lista
	var rutas: Dictionary = datos.get("ruta_bot", {})
	var pasos: Array = rutas.get(String(ruta), rutas.get("normal", []))
	for paso: Dictionary in pasos:
		var item: Dictionary = {}
		if paso.has("p"):
			item["p"] = aglobal(paso["p"])
		if paso.has("disparar"):
			item["disparar"] = StringName(paso["disparar"])
			item["p"] = _posicion_blanco(StringName(paso["disparar"]))
		if paso.has("coleccionable"):
			item["coleccionable"] = int(paso["coleccionable"])
			for def: Dictionary in datos.get("coleccionables", []):
				if int(def["indice"]) == int(paso["coleccionable"]):
					item["p"] = aglobal(def["en"])
		if item.has("p"):
			lista.append(item)
	return lista


func _posicion_blanco(id: StringName) -> Vector3:
	for def: Dictionary in datos.get("blancos", []):
		if StringName(def["id"]) == id:
			return aglobal(def["en"])
	for def: Dictionary in datos.get("secretos", []):
		if StringName(def["id"]) == id:
			if def.has("compuerta"):
				var dir: Vector3 = base * (def.get("dir", Vector3.FORWARD) as Vector3)
				return aglobal(def["en"]) - dir.normalized() * float(def["largo"]) * 0.5
			return aglobal(def["en"])
	if datos.has("rescate") and StringName((datos["rescate"] as Dictionary)["id"]) == id:
		return aglobal((datos["rescate"] as Dictionary)["en"]) + Vector3(0, 6.0, 0)
	return centro
