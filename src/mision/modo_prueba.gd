class_name ModoPrueba
extends RefCounted
## MODO PRUEBA (código de la pausa, DatosCodigoPrueba): acceso total mientras dura y vuelta EXACTA al estado anterior.
##
## Activar: toma una foto del progreso (créditos, mejoras, naves, armas, pilotos, pinturas, récords...) y la guarda DENTRO de
## la sección "progreso" del guardado (clave `DatosCodigoPrueba.CLAVE_FOTO`); además guarda en memoria la foto de la nave en
## vuelo (datos, vida, escudo, misiles, EMP, bengalas, armas) y de la cartera del modo extra. Luego da todo: naves, armas,
## pilotos, pinturas y todas las misiones de campaña desbloqueados, mejoras 5/5/5 aplicadas a la nave en vuelo, vida y escudo llenos y créditos de sobra.
## Desactivar: devuelve el progreso, la cartera y la nave a la foto, byte a byte.
## Si el juego se cierra con el modo activo, `Progreso.normalizar` restaura la foto al leer el guardado.
## Mientras está activo (o si se activó durante la misión que termina) NO se registran récords, medallas, progreso ni
## logros: Progreso.registrar/registrar_record, Logros.permitido y Arcade lo consultan con `activo()`/`en_progreso()`.

const CLAVE: String = DatosCodigoPrueba.CLAVE_FOTO

## Foto en memoria de la nave en vuelo (la nave y su misión viven solo en esta sesión).
static var _foto_nave: Dictionary = {}
static var _ref_nave: WeakRef = null
## Foto en memoria de la cartera del modo extra (cuando no es el propio progreso).
static var _foto_cartera: Dictionary = {}
static var _ref_cartera: WeakRef = null
## Misión en la que se activó el modo (esa partida queda marcada aunque se desactive antes de terminar).
static var _ref_mision: WeakRef = null
static var _cartel: Node = null


# --- Consulta -------------------------------------------------------------------------------------------------------

## Autoloads por nombre (no por identificador): Progreso se compila mientras arrancan los propios autoloads (Guardado lo usa) y
## un identificador de autoload aquí no existiría todavía en ese momento (ni en scripts `-s` de herramientas).
static func _auto(nombre: String) -> Node:
	var arbol: SceneTree = Engine.get_main_loop() as SceneTree
	return arbol.root.get_node_or_null(nombre) if arbol != null else null


static func progreso() -> Dictionary:
	var g: Node = _auto("Guardado")
	if g == null:
		return {}
	var p: Variant = (g.get("datos") as Dictionary).get("progreso")
	return p as Dictionary if p is Dictionary else {}


## ¿Este progreso está en modo prueba? (la foto del estado anterior vive dentro de él)
static func en_progreso(p: Dictionary) -> bool:
	return p.get(CLAVE) is Dictionary


## ¿La partida guardada está en modo prueba ahora mismo?
static func activo() -> bool:
	return en_progreso(progreso())


## ¿La misión que está terminando se jugó (en parte) en modo prueba? Aunque ya se haya desactivado, no cuenta.
static func partida_marcada() -> bool:
	if _ref_mision == null:
		return false
	var m: Object = _ref_mision.get_ref() as Object
	var efectos: Node = _auto("Efectos")
	return m != null and is_instance_valid(m) and efectos != null and m == efectos.get("mision_actual")


## Hay que ignorar récords, progreso y logros.
static func bloquea_registro(p: Dictionary) -> bool:
	return en_progreso(p) or partida_marcada()


# --- Activar y desactivar ------------------------------------------------------------------------------------------

static func _guardar_disco() -> void:
	var g: Node = _auto("Guardado")
	if g != null:
		g.call("guardar")


## Activa el modo prueba. `mision` = la misión en curso (null si se activa fuera de una partida). false si ya estaba activo.
static func activar(mision: Object = null) -> bool:
	var p: Dictionary = progreso()
	if p.is_empty() or en_progreso(p):
		return false
	p[CLAVE] = {"version": DatosCodigoPrueba.VERSION_FOTO, "foto": p.duplicate(true)}
	_dar_todo(p)
	_ref_mision = weakref(mision) if mision != null else null
	_foto_nave = {}
	_ref_nave = null
	_foto_cartera = {}
	_ref_cartera = null
	if mision != null and is_instance_valid(mision):
		_dar_a_la_nave(mision)
		_dar_a_la_cartera(mision, p)
	_poner_cartel(true)
	_guardar_disco()
	return true


## Vuelve exactamente al estado anterior (progreso, cartera y nave). false si no estaba activo.
static func desactivar(_mision: Object = null) -> bool:
	var p: Dictionary = progreso()
	if not en_progreso(p):
		return false
	var foto: Variant = (p[CLAVE] as Dictionary).get("foto")
	p.clear()
	if foto is Dictionary:
		p.merge((foto as Dictionary).duplicate(true), true)
	_restaurar_cartera()
	_restaurar_nave(_mision)
	_foto_nave = {}
	_foto_cartera = {}
	_ref_nave = null
	_ref_cartera = null
	_poner_cartel(false)
	_guardar_disco()
	return true


## Lo que da el modo: todo desbloqueado, mejoras al máximo y créditos.
static func _dar_todo(p: Dictionary) -> void:
	p["creditos"] = DatosCodigoPrueba.CREDITOS
	var mejoras: Dictionary = {}
	for rama: String in DatosMejoras.RAMAS:
		mejoras[rama] = DatosMejoras.NIVEL_MAX
	p["mejoras"] = mejoras
	var naves: Array = []
	for id: StringName in DatosNaves.ORDEN:
		naves.append(String(id))
	p["naves"] = naves
	var armas: Array = []
	for aid: StringName in DatosRareza.ORDEN:
		armas.append(String(aid))
	p["armas"] = armas
	var pilotos: Array = []
	for pid: StringName in DatosPilotos.ORDEN:
		pilotos.append(String(pid))
	p["pilotos"] = pilotos
	var pinturas: Array = []
	for pint: StringName in DatosNaves.PINTURAS_ORDEN:
		pinturas.append(String(pint))
	p["pinturas"] = pinturas
	# v1.3: todas las misiones de campaña abiertas (la foto guarda las que había).
	var abiertas: Array = []
	for mid: StringName in DatosCampana.ORDEN:
		abiertas.append(String(mid))
	p["misiones_desbloqueadas"] = abiertas


# --- Nave en vuelo -----------------------------------------------------------------------------------------------------

static func _dar_a_la_nave(mision: Object) -> void:
	var n: Object = mision.get("nave") as Object
	if n == null or not is_instance_valid(n) or n.salud == null or n.equipo == null:
		return
	_ref_nave = weakref(n)
	_foto_nave = {
		"datos": n.datos.duplicate(true),
		"vida": n.salud.vida, "escudo": n.salud.escudo,
		"vida_max": n.salud.vida_max, "escudo_max": n.salud.escudo_max,
		"espera": n.salud.escudo_espera, "recarga": n.salud.escudo_recarga,
		"salvaguarda": n.salud.salvaguarda, "desvio": n.salud.desvio_factor,
		"misiles": n.misiles, "emp": n.equipo.emp, "emp_max": n.equipo.emp_max,
		"bengalas": n.equipo.bengalas, "bengalas_max": n.equipo.bengalas_max,
		"primaria": n.armas.arma_id, "secundaria": n.arma_secundaria,
		"fijacion": n.fijacion.intervalo_factor,
	}
	var niveles: Dictionary = {}
	for rama: String in DatosMejoras.RAMAS:
		niveles[rama] = DatosMejoras.NIVEL_MAX
	var datos: Dictionary = DatosMejoras.aplicar(DatosNaves.nave(StringName(_auto("Juego").get("nave_elegida"))), niveles)
	datos = DatosPilotos.aplicar_pasivo(datos, n.piloto_id)
	datos["escudo_espera"] = float(datos["escudo_espera"]) * float(_auto("Juego").call("factor", &"espera_escudo"))
	_aplicar_datos(n, datos)
	n.salud.salvaguarda = true


## Pone unos datos de vuelo nuevos en la nave en vuelo (sin recrearla) y llena vida, escudo y munición.
static func _aplicar_datos(n: Object, datos: Dictionary) -> void:
	n.datos = datos
	n.vuelo.datos = datos
	n.salud.configurar(float(datos["vida"]), float(datos["escudo"]), float(datos["escudo_espera"]), float(datos["escudo_recarga"]))
	n.salud.desvio_factor = float(datos["desvio_dano"])
	n.armas.configurar(datos)
	n.fijacion.intervalo_factor = float(datos.get("fijacion_factor", 1.0))
	n.misiles = int(datos["misiles_cargador"])
	n.equipo.emp_max = int(datos.get("emp_max", 3))
	n.equipo.emp = n.equipo.emp_max
	n.equipo.bengalas_max = int(datos.get("bengalas_max", int(DatosArmas.CONTRAMEDIDAS["cargas_max"])))
	n.equipo.bengalas = n.equipo.bengalas_max
	# Refresca los datos del misil (daño y recarga con las mejoras).
	n.equipar_arma(n.arma_secundaria)


static func _restaurar_nave(_mision: Object) -> void:
	if _ref_nave == null or _foto_nave.is_empty():
		return
	var n: Object = _ref_nave.get_ref() as Object
	if n == null or not is_instance_valid(n) or n.salud == null:
		return
	var f: Dictionary = _foto_nave
	var datos: Dictionary = (f["datos"] as Dictionary).duplicate(true)
	n.datos = datos
	n.vuelo.datos = datos
	n.salud.vida_max = float(f["vida_max"])
	n.salud.escudo_max = float(f["escudo_max"])
	n.salud.vida = minf(float(f["vida"]), n.salud.vida_max)
	n.salud.escudo = minf(float(f["escudo"]), n.salud.escudo_max)
	n.salud.escudo_espera = float(f["espera"])
	n.salud.escudo_recarga = float(f["recarga"])
	n.salud.salvaguarda = bool(f["salvaguarda"])
	n.salud.desvio_factor = float(f["desvio"])
	n.salud.cambio.emit(n.salud.vida, n.salud.escudo)
	n.armas.configurar(datos)
	n.fijacion.intervalo_factor = float(f["fijacion"])
	n.misiles = int(f["misiles"])
	n.equipo.emp_max = int(f["emp_max"])
	n.equipo.emp = int(f["emp"])
	n.equipo.bengalas_max = int(f["bengalas_max"])
	n.equipo.bengalas = int(f["bengalas"])
	n.equipar_arma(StringName(f["primaria"]))
	n.equipar_arma(StringName(f["secundaria"]))


## Cambia al arma siguiente de la ranura (&"primaria" o &"secundaria") en la nave en vuelo; devuelve su id (&"" sin nave).
static func ciclar_arma(mision: Object, ranura: StringName) -> StringName:
	if mision == null or not is_instance_valid(mision) or mision.nave == null or not is_instance_valid(mision.nave):
		return &""
	var lista: Array[StringName] = DatosRareza.armas_de_ranura(ranura)
	if lista.is_empty():
		return &""
	var actual: StringName = mision.nave.arma_secundaria if ranura == &"secundaria" else mision.nave.armas.arma_id
	var siguiente: StringName = lista[(maxi(lista.find(actual), 0) + 1) % lista.size()]
	mision.nave.equipar_arma(siguiente)
	return siguiente


# --- Cartera del modo extra ----------------------------------------------------------------------------------------

## En el modo extra la cartera de la tienda es de la partida (no el progreso): también se llena y luego se devuelve.
static func _dar_a_la_cartera(mision: Object, p: Dictionary) -> void:
	var c: Dictionary = mision.cartera
	if c.is_empty() or is_same(c, p):
		return
	_ref_cartera = weakref(mision)
	_foto_cartera = c.duplicate(true)
	c["creditos"] = DatosCodigoPrueba.CREDITOS


static func _restaurar_cartera() -> void:
	if _ref_cartera == null or _foto_cartera.is_empty():
		return
	var m: Object = _ref_cartera.get_ref() as Object
	if m == null or not is_instance_valid(m):
		return
	m.cartera.clear()
	m.cartera.merge(_foto_cartera.duplicate(true), true)


# --- Al arrancar -----------------------------------------------------------------------------------------------------

## Si el guardado se cerró con el modo prueba activo, devuelve el progreso a la foto (lo llama Progreso.normalizar). La foto
## vive en la propia sección, así que el progreso se rehace en el mismo diccionario.
static func restaurar_al_arrancar(p: Dictionary) -> bool:
	if not en_progreso(p):
		return false
	var foto: Variant = (p[CLAVE] as Dictionary).get("foto")
	if foto is Dictionary:
		var copia: Dictionary = (foto as Dictionary).duplicate(true)
		p.clear()
		p.merge(copia, true)
	else:
		p.erase(CLAVE)
	return true


# --- Cartel "MODO PRUEBA" ----------------------------------------------------------------------------------------------

## El cartel vive en la raíz (por encima de pausa, resultados y hangar) mientras el modo esté activo.
static func _poner_cartel(mostrar: bool) -> void:
	if mostrar:
		if _cartel != null and is_instance_valid(_cartel):
			return
		var arbol: SceneTree = Engine.get_main_loop() as SceneTree
		if arbol == null:
			return
		_cartel = (load("res://src/ui/cartel_modo_prueba.gd") as GDScript).new() as Node
		_cartel.name = "CartelModoPrueba"
		arbol.root.add_child(_cartel)
	elif _cartel != null:
		if is_instance_valid(_cartel):
			if _cartel.get_parent() != null:
				_cartel.get_parent().remove_child(_cartel)
			_cartel.free()
		_cartel = null


static func cartel_visible() -> bool:
	return _cartel != null and is_instance_valid(_cartel)


## Para pruebas: suelta la memoria del modo (sin tocar el progreso).
static func olvidar() -> void:
	_foto_nave = {}
	_foto_cartera = {}
	_ref_nave = null
	_ref_cartera = null
	_ref_mision = null
	_poner_cartel(false)
