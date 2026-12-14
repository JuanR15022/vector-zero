class_name CampoAsteroides
extends Node3D
## Geometría de la misión: las rocas (esferas que reparten los tramos) y las piezas de los generadores de mundo (fase 4A,
## GeneradorMundo). Todo se dibuja con MultiMeshInstance3D (uno por malla + material + zona de CELDA_DIBUJO m, así lo
## lejano se recorta por frustum y por distancia) con materiales compartidos. Colisiones simples (esferas y cajas):
## las rocas activan su forma y las piezas su zona (un StaticBody3D por celda de CELDA_FISICA m) solo cerca de la nave;
## se revisa dos veces por segundo en el paso de física (B-007). El aspecto de las rocas depende del mundo.

const VARIANTES: int = 3
const RADIO_ACTIVO: float = 380.0
const REVISION: float = 0.5
const CELDA_DIBUJO: float = 500.0
const CELDA_FISICA: float = 300.0
## Distancia de dibujo de las piezas por preset (GDD §13.2: 850 / 1350 / 2000 m) + media celda.
const DIBUJO: Dictionary = {&"bajo": 1100.0, &"medio": 1350.0, &"alto": 2300.0}
const MAX_LUCES: int = 4
## Fase 12: decoración con alguna medida mayor que esto (m) se dibuja con el alcance "grande" (DatosDecoracion).
const TAMANO_GRANDE: float = 40.0
const CELDA_DETALLE: float = 400.0

## (x, y, z, radio) de cada roca: lo usan la misión (apariciones) y las pruebas.
var rocas: Array[Vector4] = []
## Todas las piezas de mundo de la misión (con colisión indexadas en rejilla).
var piezas: Piezas = Piezas.new()
var mundo: StringName = &""
var luces: Array[OmniLight3D] = []
var referencia: Node3D = null
var _cuerpo: StaticBody3D
var _formas: Array[CollisionShape3D] = []
## {"cuerpo": StaticBody3D, "caja": AABB}
var _zonas: Array[Dictionary] = []
var _reloj: float = 0.0
## v1.2 · Obstáculos destructibles (Destructible): los crea construir() a partir de lo que marcan los generadores y de algunas
## rocas sueltas. Su colisión se activa solo cerca de la nave, como la de las rocas.
var destructibles: Array[Destructible] = []
var fragmentos: Fragmentos = null
var rotos: int = 0
var rotos_por_jugador: int = 0
var _mision: Mision = null
var _defs_destructibles: Array[Dictionary] = []
## 1 = la roca `i` de `rocas` es destructible (no entra en el MultiMesh ni en las formas del cuerpo estático).
var _roca_destructible: PackedByteArray = PackedByteArray()
## Roca a la que corresponde cada forma de `_formas`.
var _formas_roca: PackedInt32Array = PackedInt32Array()
## v1.3 M: envolvente convexa (puntos) y radio máximo de cada malla unidad con colisión fiel (caché compartida).
static var _envolventes: Dictionary = {}
static var _radios: Dictionary = {}
var _giradores: Array[Node3D] = []
var _generadores: Array[GeneradorMundo] = []
var _luces_def: Array[Dictionary] = []
## v1.5 · Carga por etapas: ms que puede trabajar un paso troceable (rocas, piezas) antes de ceder el frame (0 = sin
## tope: construcción de golpe). El estado de un paso a medias vive en _tr_*.
var presupuesto_ms: float = 0.0
var _tr_i: int = -1
var _tr_grupos: Dictionary = {}
var _tr_fisicas: Dictionary = {}
var _tr_claves: Array = []
var _tr_variantes: Array[Array] = []
var _velocidades: PackedFloat32Array = PackedFloat32Array()


func construir(lista: Array[Vector4]) -> void:
	for paso: Callable in pasos_construir(lista):
		while bool(paso.call()):
			pass


## v1.5: la construcción en pasos sueltos (rocas, piezas de cada generador, mallas, destructibles, luces), en el mismo
## orden de siempre. `construir` los corre seguidos; la carga por etapas de la misión, uno por frame.
func pasos_construir(lista: Array[Vector4]) -> Array[Callable]:
	rocas = lista
	_generadores = []
	_luces_def = []
	# Cada paso devuelve cierto si le falta trabajo (se le vuelve a llamar): rocas y piezas se trocean por presupuesto_ms.
	var pasos: Array[Callable] = [
		func() -> bool: _paso_reunir(); Traza.paso("campo.reunir"); return false,
		func() -> bool: var falta: bool = _construir_rocas(); Traza.paso("campo.rocas"); return falta,
		func() -> bool: _paso_piezas_generadores(); Traza.paso("campo.piezas_lista"); return false,
		func() -> bool: var falta: bool = _construir_piezas(); Traza.paso("campo.piezas_mallas"); return falta,
		func() -> bool: _construir_destructibles(); Traza.paso("campo.destructibles"); return false,
		func() -> bool: _paso_luces(); Traza.paso("campo.luces"); return false,
	]
	return pasos


func _sin_presupuesto(inicio_us: int) -> bool:
	return presupuesto_ms > 0.0 and float(Time.get_ticks_usec() - inicio_us) / 1000.0 >= presupuesto_ms


func _paso_reunir() -> void:
	var mision: Mision = get_parent() as Mision
	if mision != null:
		mundo = GeneradorMundo.mundo_de(mision, {})
		for t: Tramo in mision.tramos:
			var generador: GeneradorMundo = t.get("generador") as GeneradorMundo
			if generador != null:
				_generadores.append(generador)
	_mision = mision
	_reunir_destructibles(_generadores)


func _paso_piezas_generadores() -> void:
	for generador: GeneradorMundo in _generadores:
		for pieza: Dictionary in generador.piezas.lista:
			var copia: Dictionary = piezas.agregar(pieza["malla"], pieza["material"], pieza["t"], pieza["medidas"], int(pieza["colision"]),
				pieza["grupo"], bool(pieza.get("detalle", false)))
			if bool(pieza.get("destructible", false)):
				copia["destructible"] = true
		_luces_def.append_array(generador.luces)
		for def: Dictionary in generador.giratorios:
			_construir_girador(def)


func _paso_luces() -> void:
	for def: Dictionary in _luces_def.slice(0, MAX_LUCES):
		var omni: OmniLight3D = OmniLight3D.new()
		omni.light_color = def["color"]
		omni.light_energy = 2.2
		omni.omni_range = float(def["rango"])
		omni.shadow_enabled = false
		omni.position = def["p"]
		add_child(omni)
		luces.append(omni)
	_generadores = []
	_luces_def = []


# --- Rocas ------------------------------------------------------------------------------------------------------

## Aspecto de las rocas por mundo: [malla, material ("" = el de la malla), escala de la malla respecto al radio].
static func aspecto_rocas(id_mundo: StringName) -> Array[Array]:
	match id_mundo:
		&"asteroides":
			return [[&"roca_0", &"roca_ceniza", 1.0], [&"roca_3", &"", 1.0], [&"roca_1", &"roca_ceniza_oscura", 1.0],
				[&"roca_4", &"", 1.0], [&"roca_2", &"roca_ceniza", 1.0], [&"roca_5", &"", 1.0]]
		&"canon":
			return [[&"bloque_0", &"arenisca", 1.35], [&"bloque_1", &"arenisca_oscura", 1.35], [&"bloque_2", &"arenisca_clara", 1.35]]
		&"estacion":
			return [[&"caja", &"estacion_acero", 1.3], [&"bloque_1", &"estacion_blanco", 1.35], [&"caja", &"panel_solar", 1.2]]
		&"tormenta":
			return [[&"roca_0", &"isla_roca", 1.0], [&"roca_1", &"isla_musgo", 1.0], [&"roca_2", &"isla_roca", 1.0]]
		&"nodriza":
			return [[&"caja", &"grafito_claro", 1.3], [&"bloque_2", &"obsidiana", 1.35], [&"caja", &"torre_metal", 1.25]]
		&"final":
			return [[&"octaedro", &"poliedro_negro", 2.0], [&"octaedro", &"filigrana_oro", 1.4], [&"octaedro", &"poliedro_negro", 2.0]]
	return [[&"roca_0", &"", 1.0], [&"roca_1", &"", 1.0], [&"roca_2", &"", 1.0]]


## Devuelve cierto si se quedó sin presupuesto y falta trabajo (se retoma donde iba).
func _construir_rocas() -> bool:
	var inicio_us: int = Time.get_ticks_usec()
	var aspecto: Array[Array] = aspecto_rocas(mundo)
	if _tr_i < 0:
		_cuerpo = StaticBody3D.new()
		_cuerpo.collision_layer = Capas.MUNDO
		_cuerpo.collision_mask = 0
		add_child(_cuerpo)
		_tr_variantes = []
		for v: int in range(aspecto.size()):
			_tr_variantes.append([])
		_tr_i = 0
	var por_variante: Array[Array] = _tr_variantes
	while _tr_i < rocas.size():
		var i: int = _tr_i
		_tr_i += 1
		if i % 16 == 15 and _sin_presupuesto(inicio_us):
			_tr_i = i
			return true
		if _roca_destructible[i] == 1:
			continue
		var roca: Vector4 = rocas[i]
		var centro: Vector3 = Vector3(roca.x, roca.y, roca.z)
		var v: int = i % aspecto.size()
		var giro: Basis = Basis.from_euler(Vector3(float(i) * 1.37, float(i) * 2.11, float(i) * 0.73))
		var malla_id: StringName = StringName(aspecto[v][0])
		var base: Basis = giro * Basis.from_scale(escala_tope(malla_id, Vector3.ONE * roca.w * float(aspecto[v][2]), roca.w))
		por_variante[v].append(Transform3D(base, centro))
		var forma: CollisionShape3D = CollisionShape3D.new()
		forma.shape = forma_visual(malla_id, base, roca.w)
		forma.position = centro
		_cuerpo.add_child(forma)
		_formas.append(forma)
		_formas_roca.append(i)
	var sombra_roca: bool = Ajustes.preset() == &"alto"
	for v: int in range(aspecto.size()):
		var transformadas: Array = por_variante[v]
		if not transformadas.is_empty():
			_multimalla(StringName(aspecto[v][0]), StringName(aspecto[v][1]), transformadas, sombra_roca)
	_tr_variantes = []
	_tr_i = -1
	return false


## v1.3 M: ¿la malla tiene colisión fiel (envolvente convexa de lo que se ve)?
static func malla_fiel(malla: StringName) -> bool:
	for prefijo: String in DatosColisiones.MALLAS_FIELES:
		if String(malla).begins_with(prefijo):
			return true
	return false


## Radio máximo de los vértices de la malla unidad (1 si no es fiel o no tiene vértices).
static func radio_malla(malla: StringName) -> float:
	if not malla_fiel(malla):
		return 1.0
	_envolvente(malla)
	return float(_radios.get(malla, 1.0))


static func _envolvente(malla: StringName) -> PackedVector3Array:
	if _envolventes.has(malla):
		return _envolventes[malla]
	var puntos: PackedVector3Array = PackedVector3Array()
	var obtenida: Mesh = Mallas.obtener(malla)
	if obtenida != null:
		var convexa: ConvexPolygonShape3D = obtenida.create_convex_shape(true, false)
		if convexa != null:
			puntos = convexa.points
	var radio: float = 0.0
	for p: Vector3 in puntos:
		radio = maxf(radio, p.length())
	_envolventes[malla] = puntos
	_radios[malla] = radio if radio > 0.001 else 1.0
	return puntos


## Escala de dibujo con tope: la malla nunca sobresale más de DatosColisiones.ROCA_VISUAL_MAX * radio del centro.
static func escala_tope(malla: StringName, escala: Vector3, radio: float) -> Vector3:
	var alcance: float = radio_malla(malla) * maxf(escala.x, maxf(escala.y, escala.z))
	var tope: float = DatosColisiones.ROCA_VISUAL_MAX * radio
	if malla_fiel(malla) and alcance > tope and alcance > 0.0:
		return escala * (tope / alcance)
	return escala


## Forma de colisión de una roca/pieza dibujada con 'malla' y la base (giro + escala) 'base': envolvente convexa de lo que
## se ve si la malla es fiel; si no, la esfera de siempre de radio 'radio'. La forma va SIN giro (los puntos ya lo llevan).
static func forma_visual(malla: StringName, base: Basis, radio: float) -> Shape3D:
	var unidad: PackedVector3Array = _envolvente(malla) if malla_fiel(malla) else PackedVector3Array()
	if unidad.size() < 4:
		var esfera: SphereShape3D = SphereShape3D.new()
		esfera.radius = radio
		return esfera
	var puntos: PackedVector3Array = PackedVector3Array()
	puntos.resize(unidad.size())
	for i: int in range(unidad.size()):
		puntos[i] = base * unidad[i]
	var convexa: ConvexPolygonShape3D = ConvexPolygonShape3D.new()
	convexa.points = puntos
	return convexa


func _multimalla(malla: StringName, material: StringName, transformadas: Array, sombra: bool) -> MultiMeshInstance3D:
	var multimalla: MultiMesh = MultiMesh.new()
	multimalla.transform_format = MultiMesh.TRANSFORM_3D
	multimalla.mesh = Mallas.obtener(malla)
	multimalla.instance_count = transformadas.size()
	for k: int in range(transformadas.size()):
		multimalla.set_instance_transform(k, transformadas[k])
	var dibujo: MultiMeshInstance3D = MultiMeshInstance3D.new()
	dibujo.multimesh = multimalla
	if material != &"":
		dibujo.material_override = Materiales.mundo(material)
	if not sombra:
		dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dibujo)
	return dibujo


# --- Piezas -----------------------------------------------------------------------------------------------------

## Escala de la malla unidad respecto a las medidas de la pieza (las rocas tienen radio 1; el resto, lado 1).
static func escala_malla(malla: StringName) -> float:
	return 0.5 if String(malla).begins_with("roca_") else 1.0


## Devuelve cierto si se quedó sin presupuesto y falta trabajo (se retoma donde iba).
func _construir_piezas() -> bool:
	if piezas.vacia():
		return false
	var inicio_us: int = Time.get_ticks_usec()
	if _tr_i < 0:
		_tr_grupos = {}
		_tr_fisicas = {}
		_tr_claves = []
		_tr_i = 0
	var grupos: Dictionary = _tr_grupos
	var fisicas: Dictionary = _tr_fisicas
	while _tr_i < piezas.lista.size():
		if _tr_i % 16 == 15 and _sin_presupuesto(inicio_us):
			return true
		var pieza: Dictionary = piezas.lista[_tr_i]
		_tr_i += 1
		if bool(pieza.get("destructible", false)):
			continue
		var t: Transform3D = pieza["t"]
		var medidas: Vector3 = pieza["medidas"]
		# La decoración se agrupa en celdas de CELDA_DETALLE m: el alcance se mide desde el centro de la celda, así que la celda
		# tiene que ser bastante menor que el alcance (ver DatosDecoracion.ALCANCE_DETALLE) para que nada cercano desaparezca.
		var celda: Vector3i = Vector3i((t.origin / (CELDA_DETALLE if bool(pieza.get("detalle", false)) else CELDA_DIBUJO)).floor())
		# Fase 12: la decoración pequeña se dibuja con alcance corto y sin sombra; la grande, con el alcance de fondo.
		var alcance_tipo: int = 0
		if bool(pieza.get("detalle", false)):
			alcance_tipo = 2 if maxf(medidas.x, maxf(medidas.y, medidas.z)) > TAMANO_GRANDE else 1
		var clave: String = "%s|%s|%s|%d" % [pieza["malla"], pieza["material"], celda, alcance_tipo]
		if not grupos.has(clave):
			var con_sombra: bool = int(pieza["colision"]) != Piezas.SIN_COLISION and alcance_tipo != 1 and (Ajustes.preset() == &"alto" or maxf(medidas.x, maxf(medidas.y, medidas.z)) >= 20.0)
			grupos[clave] = {"malla": pieza["malla"], "material": pieza["material"], "lista": [],
				"sombra": con_sombra, "alcance": alcance_tipo}
		var escala: Vector3 = medidas * escala_malla(pieza["malla"])
		var fiel: bool = int(pieza["colision"]) == Piezas.ESFERA and malla_fiel(pieza["malla"])
		if fiel:
			escala = escala_tope(pieza["malla"], escala, medidas.x * 0.5)
		((grupos[clave] as Dictionary)["lista"] as Array).append(Transform3D(t.basis * Basis.from_scale(escala), t.origin))
		if int(pieza["colision"]) == Piezas.SIN_COLISION:
			continue
		var zona: Vector3i = Vector3i((t.origin / CELDA_FISICA).floor())
		if not fisicas.has(zona):
			var cuerpo: StaticBody3D = StaticBody3D.new()
			cuerpo.collision_layer = Capas.MUNDO
			cuerpo.collision_mask = 0
			add_child(cuerpo)
			fisicas[zona] = {"cuerpo": cuerpo, "caja": Piezas.caja_global(pieza)}
		var registro: Dictionary = fisicas[zona]
		registro["caja"] = (registro["caja"] as AABB).merge(Piezas.caja_global(pieza))
		var forma: CollisionShape3D = CollisionShape3D.new()
		if fiel:
			# v1.3 M: envolvente de lo que se ve (los puntos llevan giro y escala; la forma solo se traslada).
			forma.shape = forma_visual(pieza["malla"], t.basis * Basis.from_scale(escala), medidas.x * 0.5)
			forma.position = t.origin
		elif int(pieza["colision"]) == Piezas.ESFERA:
			var esfera: SphereShape3D = SphereShape3D.new()
			esfera.radius = medidas.x * 0.5
			forma.shape = esfera
			forma.transform = t
		else:
			var caja: BoxShape3D = BoxShape3D.new()
			caja.size = medidas
			forma.shape = caja
			forma.transform = t
		(registro["cuerpo"] as StaticBody3D).add_child(forma)
	var alcance: float = float(DIBUJO.get(Ajustes.preset(), 1600.0))
	var alcances: Array[float] = [alcance, minf(DatosDecoracion.alcance_detalle(), alcance), minf(DatosDecoracion.alcance_grande(), alcance)]
	if _tr_claves.is_empty():
		_tr_claves = grupos.keys()
	while not _tr_claves.is_empty():
		if _sin_presupuesto(inicio_us):
			return true
		var grupo: Dictionary = grupos[_tr_claves.pop_front()]
		var dibujo: MultiMeshInstance3D = _multimalla(grupo["malla"], grupo["material"], grupo["lista"], bool(grupo["sombra"]))
		dibujo.visibility_range_end = alcances[int(grupo["alcance"])]
	for zona: Vector3i in fisicas:
		_zonas.append(fisicas[zona])
	_tr_grupos = {}
	_tr_fisicas = {}
	_tr_i = -1
	return false


func cantidad_piezas() -> int:
	return piezas.lista.size()


# --- Maquinaria que gira (fase 12) -------------------------------------------------------------------------------

## Un pivote (Node3D) por girador con una MeshInstance3D por pieza; gira en _process (sin colisión: el generador ya dejó
## libre su barrido).
func _construir_girador(def: Dictionary) -> void:
	var pivote: Node3D = Node3D.new()
	pivote.name = "Girador%d" % _giradores.size()
	pivote.transform = def["t"]
	add_child(pivote)
	for pieza: Dictionary in def["piezas"]:
		var malla: MeshInstance3D = MeshInstance3D.new()
		malla.mesh = Mallas.obtener(pieza["malla"])
		var local: Transform3D = pieza["t"]
		var escala: Vector3 = (pieza["medidas"] as Vector3) * escala_malla(pieza["malla"])
		malla.transform = Transform3D(local.basis * Basis.from_scale(escala), local.origin)
		malla.material_override = Materiales.mundo(pieza["material"])
		malla.visibility_range_end = float(DIBUJO.get(Ajustes.preset(), 1600.0))
		pivote.add_child(malla)
	_giradores.append(pivote)
	_velocidades.append(float(def["vel"]))


func _process(delta: float) -> void:
	for i: int in range(_giradores.size()):
		_giradores[i].rotate_object_local(Vector3.BACK, _velocidades[i] * delta)


func cantidad_giradores() -> int:
	return _giradores.size()


# --- Colisión cerca de la nave -------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_reloj -= delta
	if _reloj > 0.0 or referencia == null or not is_instance_valid(referencia):
		return
	_reloj = REVISION
	activar_cerca(referencia.global_position)


func activar_cerca(posicion: Vector3) -> void:
	for i: int in range(_formas.size()):
		var roca: Vector4 = rocas[_formas_roca[i]]
		var lejos: bool = posicion.distance_to(Vector3(roca.x, roca.y, roca.z)) > RADIO_ACTIVO + roca.w
		if _formas[i].disabled != lejos:
			_formas[i].disabled = lejos
	for zona: Dictionary in _zonas:
		var capa: int = Capas.MUNDO if (zona["caja"] as AABB).grow(RADIO_ACTIVO).has_point(posicion) else 0
		var cuerpo: StaticBody3D = zona["cuerpo"]
		if cuerpo.collision_layer != capa:
			cuerpo.collision_layer = capa
	for destructible: Destructible in destructibles:
		destructible.activar_colision(posicion.distance_to(destructible.position) <= RADIO_ACTIVO + destructible.radio)


## ¿Hay roca o pieza de mundo a menos de `margen` del punto?
func ocupado(punto: Vector3, margen: float) -> bool:
	for roca: Vector4 in rocas:
		if punto.distance_to(Vector3(roca.x, roca.y, roca.z)) < roca.w + margen:
			return true
	for destructible: Destructible in destructibles:
		if destructible.entero() and punto.distance_to(destructible.position) < destructible.radio + margen:
			return true
	return piezas.choca(punto, margen)


# --- Destructibles (v1.2) -------------------------------------------------------------------------------------------

## Junta lo que será destructible: tapones y extra de los generadores, rocas que ya puso el generador (marcadas) y algunas
## rocas sueltas de las zonas y del borde del raíl (nunca las que están dentro del corredor del raíl). Tope: MAX_POR_MISION
## (primero tapones y extra, luego las marcadas y al final las sueltas; lo que no cabe sigue siendo roca normal).
func _reunir_destructibles(generadores: Array[GeneradorMundo]) -> void:
	_defs_destructibles.clear()
	_roca_destructible.resize(rocas.size())
	_roca_destructible.fill(0)
	if _mision == null or not DatosDestructibles.activa_en(_mision.id_mision) or DatosDestructibles.estilo(mundo).is_empty():
		return
	var estilo: Dictionary = DatosDestructibles.estilo(mundo)
	var cupo: int = DatosDestructibles.MAX_POR_MISION
	for tipo: StringName in [&"tapon", &"extra"]:
		for generador: GeneradorMundo in generadores:
			for def: Dictionary in generador.destructibles:
				if StringName(def["tipo"]) != tipo or cupo <= 0:
					continue
				_defs_destructibles.append(_def_de_pieza(def, tipo, estilo))
				cupo -= 1
	for generador: GeneradorMundo in generadores:
		for pieza: Dictionary in generador.piezas.lista:
			if not bool(pieza.get("destructible", false)):
				continue
			if cupo > 0:
				_defs_destructibles.append(_def_de_pieza(pieza, &"roca", estilo))
				cupo -= 1
			else:
				pieza.erase("destructible")
	var entorno: Dictionary = _mision.definicion.get("entorno", {})
	var azar: RandomNumberGenerator = RandomNumberGenerator.new()
	azar.seed = hash([int(entorno.get("semilla_mundo", 1)), "rocas_destructibles"])
	var aspecto: Array[Array] = aspecto_rocas(mundo)
	for i: int in range(rocas.size()):
		var roca: Vector4 = rocas[i]
		if roca.w < DatosDestructibles.RADIO_MIN_ROCA or roca.w > DatosDestructibles.RADIO_MAX_ROCA:
			continue
		if azar.randf() >= DatosDestructibles.FRACCION_ROCAS or cupo <= 0:
			continue
		var centro: Vector3 = Vector3(roca.x, roca.y, roca.z)
		if _en_corredor_del_rail(centro, roca.w) or _junto_a_reserva_de_zona(centro, roca.w):
			continue
		var v: int = i % aspecto.size()
		var giro: Basis = Basis.from_euler(Vector3(float(i) * 1.37, float(i) * 2.11, float(i) * 0.73))
		var material: StringName = StringName(aspecto[v][1])
		_defs_destructibles.append({"t": Transform3D(giro, centro), "medidas": Vector3.ONE * roca.w * 2.0, "escala": Vector3.ONE * roca.w * float(aspecto[v][2]),
			"malla": StringName(aspecto[v][0]), "material": material if material != &"" else StringName(estilo["material"]),
			"colision": Piezas.ESFERA, "tipo": &"roca", "grupo": &""})
		_roca_destructible[i] = 1
		cupo -= 1


## Una roca suelta de zona respeta RESERVA_BLANCO de TramoArena (28 m), menos que la de GeneradorMundo (40 m): si queda
## en ese margen junto a un blanco, un Núcleo o el portal sigue siendo roca normal (un destructible nunca tapa un blanco).
func _junto_a_reserva_de_zona(centro: Vector3, radio: float) -> bool:
	for t: Tramo in _mision.tramos:
		var arena: TramoArena = t as TramoArena
		if arena == null:
			continue
		for def: Dictionary in arena.datos.get("blancos", []):
			if centro.distance_to(arena.aglobal(def["en"])) < radio + GeneradorMundo.RESERVA_BLANCO:
				return true
		for def: Dictionary in arena.datos.get("coleccionables", []):
			if centro.distance_to(arena.aglobal(def["en"])) < radio + GeneradorMundo.RESERVA_NUCLEO:
				return true
		if arena.tiene_salida() and centro.distance_to(arena.salida().origin) < radio + GeneradorMundo.RESERVA_PORTAL:
			return true
	return false


## Las rocas dentro del corredor del raíl son obstáculos de la ruta obligatoria: se esquivan, no se rompen.
func _en_corredor_del_rail(centro: Vector3, radio: float) -> bool:
	for t: Tramo in _mision.tramos:
		if t is TramoRail and t.ocupa(centro, radio):
			return true
	return false


static func _def_de_pieza(pieza: Dictionary, tipo: StringName, estilo: Dictionary) -> Dictionary:
	var material: StringName = StringName(pieza["material"])
	var malla: StringName = StringName(pieza["malla"])
	var medidas: Vector3 = pieza["medidas"]
	return {"t": pieza["t"], "medidas": medidas, "escala": medidas * escala_malla(malla), "malla": malla,
		"material": material if material != &"" else StringName(estilo["material"]), "colision": int(pieza["colision"]), "tipo": tipo,
		"grupo": pieza.get("grupo", &"")}


func _construir_destructibles() -> void:
	if _defs_destructibles.is_empty():
		return
	var estilo: Dictionary = DatosDestructibles.estilo(mundo)
	fragmentos = Fragmentos.new()
	fragmentos.name = "Fragmentos"
	fragmentos.mision = _mision
	fragmentos.configurar(DatosDestructibles.fragmentos_max(), StringName(estilo["fragmento"]), float(estilo["gravedad"]))
	fragmentos.poner_brillo(DatosDestructibles.color_grieta(mundo))
	add_child(fragmentos)
	for def: Dictionary in _defs_destructibles:
		var destructible: Destructible = Destructible.new()
		destructible.construir(def, mundo)
		destructible.campo = self
		destructible.mision = _mision
		add_child(destructible)
		destructibles.append(destructible)
	_defs_destructibles.clear()


func cantidad_destructibles() -> int:
	return destructibles.size()


## Destructibles que siguen enteros.
func destructibles_enteros() -> int:
	var n: int = 0
	for destructible: Destructible in destructibles:
		if destructible.entero():
			n += 1
	return n

