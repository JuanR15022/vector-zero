extends Node
## Precalentado (fase 9B, autoload): quita los tirones de "primera vez" con ventana.
## 1) Al arrancar pide en segundo plano (ResourceLoader.load_threaded_*) los modelos glTF, efectos de sonido, retratos de
##    radio y shaders, y guarda referencias fuertes: los load() posteriores (primer enemigo de un tipo, primera línea de
##    radio, primer sonido) salen de la caché en vez de leer disco en mitad del combate.
## 2) Cuando se monta una Mision (cualquier flujo: campaña, vuelo libre, arcade, perf), tapa la pantalla con "Preparando…"
##    unos frames y dibuja delante de la cámara un enemigo de cada tipo y lo que Efectos quiera precalentar
##    (Efectos.precalentar(punto) si existe): se crean una vez sus nodos, materiales, partículas y pipelines. Luego los retira
##    sin puntaje y devuelve el RNG de juego a su estado (no cambia la partida).
## No-op en headless (bot y pruebas) y con `-- --sin_precalentar` (medición del "antes" en tools/perf.sh).

signal terminado
signal inicio_preparado

const CARPETAS: Array[String] = ["res://assets/audio/sfx", "res://assets/retratos", "res://src/arte/shaders"]
const EXTENSIONES: Array[String] = ["wav", "ogg", "png", "gdshader", "gltf", "glb", "tres"]
## Tipos que se pueden crear sueltos (los de jefe —torreta_fragata, misil_fragata, esfera, roca_jefe— los monta su jefe).
const TIPOS_ENEMIGO: Array[StringName] = [&"caza", &"torreta", &"kamikaze", &"enjambre", &"interceptor", &"minador",
	&"mina", &"portador", &"orbe", &"canonera", &"fragata", &"espectro",
	&"divisor", &"divisor_cria", &"ariete", &"bloqueador", &"francotirador", &"vesper"]
const FRAMES_DIBUJO: int = 4
## Enemigos de muestra que se crean por frame (v1.5: repartidos, la pantalla de carga no se congela).
const POR_FRAME: int = 3
const DISTANCIA: float = 70.0
const MARCA_INICIAL: String = "user://graficos_preparados.cfg"

var activo: bool = false
## v1.5: ya se precalentó una misión en esta sesión (los pipelines quedan compilados: repetirlo solo alarga la carga).
var hecho: bool = false
var _recursos: Array[Resource] = []
var _pendientes: PackedStringArray = PackedStringArray()
var _ocupado: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	activo = DisplayServer.get_name() != "headless" and not "--sin_precalentar" in OS.get_cmdline_user_args()
	if not activo:
		set_process(false)
		return
	for ruta: String in rutas_a_cargar():
		if ResourceLoader.load_threaded_request(ruta) == OK:
			_pendientes.append(ruta)
	get_tree().node_added.connect(_nodo_agregado)


func ocupado() -> bool:
	return _ocupado


func requiere_preparacion_inicial() -> bool:
	return activo and not OS.has_feature("editor") and marca_pendiente(MARCA_INICIAL, _huella_inicio())


func _huella_inicio() -> String:
	var exe: String = OS.get_executable_path()
	return str([Ajustes.version(), exe, FileAccess.get_modified_time(exe)])


static func marca_pendiente(ruta: String, huella: String) -> bool:
	var marca: ConfigFile = ConfigFile.new()
	return marca.load(ruta) != OK or marca.get_value("graficos", "ejecutable", "") != huella


static func marcar_preparacion(ruta: String, huella: String) -> Error:
	var marca: ConfigFile = ConfigFile.new()
	marca.set_value("graficos", "ejecutable", huella)
	return marca.save(ruta)


## Con la tapa ya dibujada, renderiza el hangar, los primeros planos y una misión real en pausa.
## Usa el mismo mundo y preset que el juego para que el renderer prepare las variantes que se verán después.
func preparar_inicio() -> void:
	_ocupado = true
	var huella: String = _huella_inicio()
	var tapa: PantallaCarga = PantallaCarga.new()
	tapa.preparando_graficos = true
	add_child(tapa)
	await RenderingServer.frame_post_draw
	Traza.nota("preparando_graficos", "inicio")
	while not _pendientes.is_empty():
		await get_tree().process_frame

	var hangar: Hangar = Hangar.new()
	hangar.process_mode = Node.PROCESS_MODE_DISABLED
	add_child(hangar)
	await RenderingServer.frame_post_draw
	hangar.queue_free()
	await get_tree().process_frame
	for id_cine: StringName in [&"intro", &"brief_m1"]:
		var escena: Cinematica = Cinematica.new()
		escena.modo_manual = true
		escena.process_mode = Node.PROCESS_MODE_DISABLED
		escena.configurar(id_cine)
		add_child(escena)
		await RenderingServer.frame_post_draw
		escena.queue_free()
		await get_tree().process_frame

	var arbol: SceneTree = get_tree()
	var pausa_previa: bool = arbol.paused
	var semilla_previa: int = Juego.rng.seed
	var estado_previo: int = Juego.rng.state
	var mision_previa: StringName = Juego.mision_actual
	arbol.paused = true
	var muestra: Mision = Mision.new()
	muestra.carga_gradual = true
	muestra.id_mision = &"m1"
	muestra.modo_juego = &"arcade"
	muestra.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(muestra)
	await muestra.construida
	await precalentar_mision(muestra, true, false)
	await RenderingServer.frame_post_draw
	muestra.queue_free()
	await arbol.process_frame
	Juego.rng.seed = semilla_previa
	Juego.rng.state = estado_previo
	Juego.mision_actual = mision_previa
	Efectos.mision_actual = null
	Efectos.fx_nave = null
	Efectos.mundo = null
	Efectos.restos = null
	arbol.paused = pausa_previa
	marcar_preparacion(MARCA_INICIAL, huella)
	tapa.queue_free()
	_ocupado = false
	Traza.nota("preparando_graficos", "fin")
	inicio_preparado.emit()


## Rutas que se cargan al arrancar: modelos (Modelos.VISUALES y rocas) y todo lo de CARPETAS.
static func rutas_a_cargar() -> PackedStringArray:
	var rutas: PackedStringArray = PackedStringArray()
	for ficha: Variant in Modelos.VISUALES.values():
		var ruta: String = String((ficha as Dictionary).get("ruta", ""))
		if not ruta.is_empty() and not ruta in rutas and ResourceLoader.exists(ruta):
			rutas.append(ruta)
	for ruta: String in Modelos.ROCAS:
		if not ruta in rutas and ResourceLoader.exists(ruta):
			rutas.append(ruta)
	for carpeta: String in CARPETAS:
		if not DirAccess.dir_exists_absolute(carpeta):
			continue
		for archivo: String in ResourceLoader.list_directory(carpeta):
			if archivo.get_extension() in EXTENSIONES:
				rutas.append(carpeta.path_join(archivo))
	return rutas


func _process(_delta: float) -> void:
	_recoger_cargas(false)
	if _pendientes.is_empty():
		set_process(false)


## Pasa a _recursos lo que ya cargó en segundo plano (o, con `esperar`, espera a todo).
func _recoger_cargas(esperar: bool) -> void:
	var quedan: PackedStringArray = PackedStringArray()
	for ruta: String in _pendientes:
		var estado: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(ruta)
		if estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS and not esperar:
			quedan.append(ruta)
			continue
		if estado == ResourceLoader.THREAD_LOAD_LOADED or estado == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var recurso: Resource = ResourceLoader.load_threaded_get(ruta)
			if recurso != null:
				_recursos.append(recurso)
	_pendientes = quedan


func _nodo_agregado(nodo: Node) -> void:
	# v1.5: con carga por etapas (Flujo) quien monta la misión llama a precalentar_mision cuando está construida.
	if nodo is Mision and not (nodo as Mision).carga_gradual:
		nodo.ready.connect(_mision_lista.bind(nodo as Mision), CONNECT_ONE_SHOT)


## Se reserva ya (ocupado() = true) pero se precalienta en diferido: quien montó la misión termina antes de colocarla
## (p. ej. perf salta a otro tramo) y los enemigos de prueba salen delante de la cámara definitiva.
func _mision_lista(mision: Mision) -> void:
	if not activo or _ocupado:
		return
	_ocupado = true
	precalentar_mision.call_deferred(mision, true)


## Precalienta la misión recién montada (tapada por una pantalla de carga). Emite `terminado` al acabar.
## v1.5: los enemigos de muestra se crean de POR_FRAME en POR_FRAME (la pantalla de carga sigue animándose) y con
## `con_tapa` = false no pone su propia tapa (la pone quien llama: Flujo con su pantalla de carga).
func precalentar_mision(mision: Mision, reservado: bool = false, con_tapa: bool = true) -> void:
	if not activo or (_ocupado and not reservado) or not is_instance_valid(mision):
		if reservado:
			_ocupado = false
			terminado.emit()
		return
	_ocupado = true
	var tapa: CanvasLayer = _crear_tapa() if con_tapa else null
	if tapa != null:
		add_child(tapa)
	Traza.paso_inicio()
	_recoger_cargas(true)
	Traza.paso("precalentado.recursos")
	var estado_rng: int = Juego.rng.state
	var maestro: int = AudioServer.get_bus_index(&"Master")
	var silenciado: bool = AudioServer.is_bus_mute(maestro)
	AudioServer.set_bus_mute(maestro, true)
	var camara: Camera3D = get_viewport().get_camera_3d()
	var base: Transform3D = camara.global_transform if camara != null else mision.nave.global_transform
	var creados: Array[Enemigo] = []
	for i: int in range(TIPOS_ENEMIGO.size()):
		var columna: float = float(i % 4) - 1.5
		var fila: float = floorf(float(i) / 4.0) - 1.0
		var punto: Vector3 = base * Vector3(columna * 22.0, fila * 16.0, -DISTANCIA)
		var enemigo: Enemigo = mision.crear_enemigo(TIPOS_ENEMIGO[i], Transform3D(Util3D.mirando(base.origin - punto), punto), mision.tramo)
		enemigo.set_physics_process(false)
		enemigo.salud.inmortal = true
		creados.append(enemigo)
		if i % POR_FRAME == POR_FRAME - 1:
			Traza.paso("precalentado.enemigos_%d" % (i + 1))
			await get_tree().process_frame
			if not is_instance_valid(mision) or not mision.is_inside_tree():
				break
	if not is_instance_valid(mision) or not mision.is_inside_tree():
		# La misión se quitó a media carga: se suelta todo sin tocarla.
		Juego.rng.state = estado_rng
		AudioServer.set_bus_mute(maestro, silenciado)
		if tapa != null:
			tapa.queue_free()
		_ocupado = false
		terminado.emit()
		return
	var punto_fx: Vector3 = base * Vector3(0.0, 0.0, -DISTANCIA * 0.6)
	if Efectos.has_method(&"precalentar"):
		Efectos.call(&"precalentar", punto_fx)
	Traza.paso("precalentado.efectos")
	if mision.pool_jugador != null:
		mision.pool_jugador.disparar_avanzado(punto_fx, Vector3.FORWARD * 0.1, 0.0, null, {"vida": 1.0})
	if mision.pool_enemigos != null:
		mision.pool_enemigos.disparar_avanzado(punto_fx, Vector3.FORWARD * 0.1, 0.0, null, {"vida": 1.0})
	for i: int in range(FRAMES_DIBUJO):
		await get_tree().process_frame
	for enemigo: Enemigo in creados:
		if is_instance_valid(enemigo):
			enemigo.retirar()
	if is_instance_valid(mision):
		if mision.pool_jugador != null:
			mision.pool_jugador.limpiar()
		if mision.pool_enemigos != null:
			mision.pool_enemigos.limpiar()
	if Efectos.has_method(&"limpiar_precalentado"):
		Efectos.call(&"limpiar_precalentado")
	await get_tree().process_frame
	Juego.rng.state = estado_rng
	AudioServer.set_bus_mute(maestro, silenciado)
	if tapa != null:
		tapa.queue_free()
	_ocupado = false
	hecho = true
	terminado.emit()


func _crear_tapa() -> CanvasLayer:
	# Fase 13: pantalla de carga con estilo (src/ui/pantalla_carga.gd).
	var capa: CanvasLayer = PantallaCarga.new()
	capa.name = "TapaPrecalentado"
	return capa
