class_name PerfCapturas
extends Node
## Modo perf/capturas con VENTANA (tools/capturas.sh, tools/perf.sh): el bot juega una escena, guarda un PNG del viewport
## cada --cada segundos (si hay --capturas), mide los tiempos de frame y se cierra solo a los --segundos.
## `-- --perf --escena=prueba --capturas=<carpeta> --cada=<s> --segundos=<s> --informe=<json>
##  [--preset=bajo|medio|alto|ultra] [--camara=cerca] [--enemigos_extra=N] [--tramo=N] [--sin_precalentar] [--energia=<texto>]`
## --camara=cerca: capturas extra desde una camara fija a ~12 m de lado de la nave y de cada tipo de enemigo (revisar modelos).
## --enemigos_extra=N: prueba de estres, mantiene N enemigos vivos y fuerza explosiones continuas.
## --escena=prueba | mN (la mision desde el principio: raíl) | mN_zona (su zona abierta en vuelo libre) (fase 4A).
## --tramo=N: salta al tramo N de la misión al empezar (medir el tramo más cargado sin jugar los anteriores).
## --sin_precalentar: no espera al precalentado (autoload Precalentado) — sirve para medir el "antes".
## --energia=<texto>: estado de la batería que anota tools/perf.sh (AC / batería), solo se copia al informe.
## Fase 9B: además de fps medio / 1 % peor / máximo, lista cada pico > UMBRAL_PICO ms con su marca de tiempo, lo que
## ocurría (eventos de los últimos VENTANA_EVENTOS s: enemigo nuevo de un tipo, explosión, cambio de tramo, radio…),
## compilaciones de pipelines de ese frame y tiempos de proceso/físicas. Los primeros CALENTAMIENTO segundos tras la carga
## no cuentan en las estadísticas; sus picos se listan aparte ("picos_carga").

const CALENTAMIENTO: float = 1.5
const DISTANCIA_CERCA: float = 12.0
const UMBRAL_PICO: float = 25.0
const VENTANA_EVENTOS: float = 0.25
const MAX_PICOS: int = 200
const MONITORES_PIPELINE: Array[Performance.Monitor] = [
	Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH,
	Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW,
	Performance.PIPELINE_COMPILATIONS_SPECIALIZATION,
]

var argumentos: PackedStringArray = PackedStringArray()
var _carpeta: String = ""
var _cada: float = 2.0
var _segundos: float = 12.0
var _ruta_informe: String = "res://logs/perf.json"
var _cerca: bool = false
var _extra: int = 0
var _escena: String = "prueba"
var _tramo_inicial: int = -1
var _precalentar: bool = true
var _energia: String = ""
var _mision: Mision = null
var _inicio_us: int = 0
var _anterior_us: int = 0
var _carga_ms: float = 0.0
var _precalentado_ms: float = 0.0
var _midiendo: bool = false
var _proxima_captura: float = 0.0
var _numero_captura: int = 0
var _cerca_hecha: bool = false
var _ocupado: bool = false
var _tras_captura: int = 0
var _tiempos_ms: PackedFloat64Array = PackedFloat64Array()
var _llamadas: float = 0.0
var _primitivas: float = 0.0
var _max_enemigos: int = 0
var _capturas: Array[String] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _reloj_extra: float = 0.0
var _reloj_explosion: float = 0.0
var _terminado: bool = false
var _max_ms: float = 0.0
var _max_en_s: float = 0.0
var _transcurrido: float = 0.0
## Eventos recientes [t, texto] (anillo corto) y primeros de cada clase vistos.
var _eventos: Array[Array] = []
var _vistos: Dictionary = {}
var _nodos_frame: int = 0
var _pipelines_previo: PackedInt64Array = PackedInt64Array()
var _pipelines_total: PackedInt64Array = PackedInt64Array()
var _picos: Array[Dictionary] = []
var _picos_carga: Array[Dictionary] = []


func _ready() -> void:
	for argumento: String in argumentos:
		var valor: String = argumento.get_slice("=", 1)
		if argumento.begins_with("--capturas="):
			_carpeta = valor
		elif argumento.begins_with("--cada="):
			_cada = maxf(0.05, valor.to_float())
		elif argumento.begins_with("--segundos="):
			_segundos = maxf(1.0, valor.to_float())
		elif argumento.begins_with("--informe="):
			_ruta_informe = valor if valor.is_absolute_path() else "res://" + valor
		elif argumento == "--camara=cerca":
			_cerca = true
		elif argumento.begins_with("--enemigos_extra="):
			_extra = maxi(0, valor.to_int())
		elif argumento.begins_with("--escena="):
			_escena = valor
		elif argumento.begins_with("--tramo="):
			_tramo_inicial = valor.to_int()
		elif argumento == "--sin_precalentar":
			_precalentar = false
		elif argumento.begins_with("--energia="):
			_energia = valor
	_rng.seed = 12345
	if not _carpeta.is_empty():
		DirAccess.make_dir_recursive_absolute(_carpeta)
	# Sin tope de fps ni vsync: se mide lo que el equipo da de verdad.
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_pipelines_previo.resize(MONITORES_PIPELINE.size())
	_pipelines_total.resize(MONITORES_PIPELINE.size())
	_conectar_eventos()
	var antes_us: int = Time.get_ticks_usec()
	_mision = Mision.new()
	_mision.name = "Mision"
	_mision.control = ControlBot.new()
	_mision.semilla = 1
	_mision.id_mision = StringName(_escena.trim_suffix("_zona"))
	if _escena.ends_with("_zona"):
		_mision.modo_juego = &"vuelo_libre"
	_mision.inmortal = true
	_mision.con_hud = true
	add_child(_mision)
	_mision.child_entered_tree.connect(_hijo_mision)
	if _tramo_inicial > 0 and _tramo_inicial < _mision.tramos.size():
		_mision._iniciar_tramo(_tramo_inicial, true)
	_carga_ms = float(Time.get_ticks_usec() - antes_us) / 1000.0
	# El autoload Precalentado arranca solo al montarse la misión (salvo con --sin_precalentar): se espera a que acabe.
	var precalentado: Node = get_node_or_null(^"/root/Precalentado")
	if precalentado != null and precalentado.has_method(&"ocupado"):
		var desde_us: int = Time.get_ticks_usec()
		if bool(precalentado.call(&"ocupado")):
			await Signal(precalentado, &"terminado")
		_precalentado_ms = float(Time.get_ticks_usec() - desde_us) / 1000.0
	_precalentar = precalentado != null and _precalentar
	_leer_pipelines(true)
	_eventos.clear()
	_midiendo = true
	_inicio_us = Time.get_ticks_usec()
	_anterior_us = _inicio_us
	_proxima_captura = _cada


func _process(delta: float) -> void:
	if _terminado or not _midiendo:
		return
	var ahora: int = Time.get_ticks_usec()
	_transcurrido = float(ahora - _inicio_us) / 1000000.0
	var frame_ms: float = float(ahora - _anterior_us) / 1000.0
	_anterior_us = ahora
	var compilaciones: PackedInt64Array = _leer_pipelines(false)
	var excluido: bool = _ocupado or _tras_captura > 0
	_tras_captura = maxi(_tras_captura - 1, 0)
	if frame_ms > UMBRAL_PICO and not excluido:
		_anotar_pico(frame_ms, compilaciones)
	if _transcurrido > CALENTAMIENTO and not excluido:
		_tiempos_ms.append(frame_ms)
		if frame_ms > _max_ms:
			_max_ms = frame_ms
			_max_en_s = _transcurrido
		_llamadas += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		_primitivas += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	_nodos_frame = 0
	_max_enemigos = maxi(_max_enemigos, _mision.enemigos.size())
	if _extra > 0:
		_estres(delta)
	if _transcurrido >= _proxima_captura and not _ocupado:
		_proxima_captura += _cada
		_guardar("captura_%03d.png" % _numero_captura)
		_numero_captura += 1
	if _cerca and not _cerca_hecha and _transcurrido >= _segundos * 0.5:
		_cerca_hecha = true
		_capturar_cerca()
	if _transcurrido >= _segundos and not _ocupado:
		_terminar()


# --- Contexto de los picos ------------------------------------------------------------------------------------

func _conectar_eventos() -> void:
	get_tree().node_added.connect(_nodo_nuevo)
	Eventos.tramo_iniciado.connect(func(i: int) -> void: _evento("cambio de tramo %d" % i))
	Eventos.enemigo_destruido.connect(func(e: Node3D, _j: bool) -> void:
		_evento("explosión (%s)" % String(e.get(&"tipo")) if e != null else "explosión"))
	Eventos.objetivo_cumplido.connect(func(id: StringName) -> void: _evento("objetivo %s" % id))
	Eventos.secreto_encontrado.connect(func(id: StringName) -> void: _evento("secreto %s" % id))
	Eventos.coleccionable.connect(func(id: StringName) -> void: _evento("coleccionable %s" % id))
	Eventos.rescate.connect(func(id: StringName) -> void: _evento("rescate %s" % id))
	Eventos.jefe_fase.connect(func(f: int) -> void: _evento("jefe fase %d" % f))
	Eventos.radio.connect(func(id: StringName) -> void: _evento("radio %s" % id))
	Eventos.mision_terminada.connect(func(_r: Dictionary) -> void: _evento("fin de misión (guardado)"))


func _evento(texto: String) -> void:
	if not _midiendo:
		return
	_eventos.append([_transcurrido, texto])
	if _eventos.size() > 64:
		_eventos.pop_front()


func _nodo_nuevo(nodo: Node) -> void:
	_nodos_frame += 1
	if not _midiendo:
		return
	var guion: Script = nodo.get_script() as Script
	var clase: String = String(guion.get_global_name()) if guion != null else ""
	if clase.is_empty():
		clase = nodo.get_class()
	if not _vistos.has(clase):
		_vistos[clase] = _transcurrido
		_evento("primer %s" % clase)


func _hijo_mision(nodo: Node) -> void:
	if nodo is Enemigo:
		var tipo: String = String((nodo as Enemigo).tipo)
		var clave: String = "enemigo:" + tipo
		if not _vistos.has(clave):
			_vistos[clave] = _transcurrido
			_evento("primer enemigo %s" % tipo)


func _leer_pipelines(reiniciar: bool) -> PackedInt64Array:
	var delta_compilaciones: PackedInt64Array = PackedInt64Array()
	delta_compilaciones.resize(MONITORES_PIPELINE.size())
	for i: int in range(MONITORES_PIPELINE.size()):
		var valor: int = int(Performance.get_monitor(MONITORES_PIPELINE[i]))
		if not reiniciar:
			delta_compilaciones[i] = maxi(valor - _pipelines_previo[i], 0)
			_pipelines_total[i] += delta_compilaciones[i]
		_pipelines_previo[i] = valor
	return delta_compilaciones


func _anotar_pico(frame_ms: float, compilaciones: PackedInt64Array) -> void:
	var lista: Array[Dictionary] = _picos if _transcurrido > CALENTAMIENTO else _picos_carga
	# Al log también (con --verbose se ve qué imprimió el motor justo antes).
	print("Pico t=%.2f s %.1f ms" % [_transcurrido, frame_ms])
	if lista.size() >= MAX_PICOS:
		return
	var recientes: Array[String] = []
	for ev: Array in _eventos:
		if _transcurrido - float(ev[0]) <= VENTANA_EVENTOS:
			recientes.append("%.2f %s" % [float(ev[0]), String(ev[1])])
	lista.append({
		"t": snappedf(_transcurrido, 0.01),
		"ms": snappedf(frame_ms, 0.1),
		"pipelines": {"canvas": compilaciones[0], "mesh": compilaciones[1], "surface": compilaciones[2],
			"draw": compilaciones[3], "especializacion": compilaciones[4]},
		"proceso_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1),
		"fisica_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1),
		"nodos_nuevos": _nodos_frame,
		"enemigos": _mision.enemigos.size(),
		"tramo": _mision.tramo,
		"eventos": recientes,
	})


# --- Capturas y estrés ----------------------------------------------------------------------------------------

func _guardar(nombre: String) -> void:
	if _carpeta.is_empty():
		return
	var imagen: Image = get_viewport().get_texture().get_image()
	var ruta: String = _carpeta.path_join(nombre)
	# Leer la textura de la GPU frena el frame siguiente: esos frames no cuentan.
	_tras_captura = 2
	if imagen != null and imagen.save_png(ruta) == OK:
		_capturas.append(ruta)
	else:
		printerr("No se pudo guardar la captura ", ruta)


## Mantiene `_extra` enemigos vivos delante de la nave y fuerza explosiones (estres de particulas y de IA).
func _estres(delta: float) -> void:
	var nave: Nave = _mision.nave
	if nave == null or not nave.activa:
		return
	var base: Basis = nave.basis_vuelo()
	_reloj_extra -= delta
	if _reloj_extra <= 0.0:
		_reloj_extra = 0.25
		var faltan: int = mini(_extra - _mision.enemigos.size(), 6)
		for i: int in range(maxi(faltan, 0)):
			var tipo: StringName = &"caza"
			var sorteo: float = _rng.randf()
			if sorteo > 0.75:
				tipo = &"kamikaze"
			elif sorteo > 0.5:
				tipo = &"torreta"
			var punto: Vector3 = nave.global_position + base * Vector3(_rng.randf_range(-70, 70), _rng.randf_range(-35, 35), -_rng.randf_range(90.0, 220.0))
			for intento: int in range(4):
				if not _mision.campo.ocupado(punto, 10.0):
					break
				punto += base.y * 14.0
			_mision.crear_enemigo(tipo, Transform3D(Util3D.mirando(nave.global_position - punto), punto), _mision.tramo)
	_reloj_explosion -= delta
	if _reloj_explosion <= 0.0:
		_reloj_explosion = 0.2
		var donde: Vector3 = nave.global_position + base * Vector3(_rng.randf_range(-40, 40), _rng.randf_range(-20, 20), -_rng.randf_range(30.0, 120.0))
		_mision.explosiones.crear(donde, _rng.randf_range(4.0, 9.0))


func _capturar_cerca() -> void:
	_ocupado = true
	var camara: Camera3D = Camera3D.new()
	camara.fov = 45.0
	camara.near = 0.1
	camara.far = 3000.0
	add_child(camara)
	camara.current = true
	var nave: Nave = _mision.nave
	for i: int in range(4):
		var centro: Vector3 = nave.get_global_transform_interpolated().origin
		var b: Basis = nave.basis_vuelo()
		camara.global_position = centro + b.x * DISTANCIA_CERCA + b.y * 1.0
		camara.look_at(centro, b.y)
		await get_tree().process_frame
	_guardar("cerca_nave.png")
	# Vista 3/4 trasera de la nave, para ver tambien la estela.
	for i: int in range(4):
		var centro: Vector3 = nave.get_global_transform_interpolated().origin
		var b: Basis = nave.basis_vuelo()
		camara.global_position = centro + b * Vector3(-7.0, 3.5, 9.0)
		camara.look_at(centro, b.y)
		await get_tree().process_frame
	_guardar("cerca_nave_atras.png")
	var b0: Basis = nave.basis_vuelo()
	var tipos: Array[StringName] = [&"caza", &"torreta", &"kamikaze"]
	for k: int in range(tipos.size()):
		var tipo: StringName = tipos[k]
		var punto: Vector3 = nave.global_position + b0 * Vector3(float(k - 1) * 60.0, 25.0, -90.0)
		var enemigo: Enemigo = _mision.crear_enemigo(tipo, Transform3D(Util3D.mirando(nave.global_position - punto), punto), _mision.tramo)
		var radio: float = float(enemigo.datos["radio"])
		# Congelado: pose estable y sin destello de aviso.
		enemigo.set_physics_process(false)
		enemigo.salud.inmortal = true
		for i: int in range(4):
			if is_instance_valid(enemigo):
				var b: Basis = enemigo.global_basis
				camara.global_position = enemigo.global_position + b * Vector3(radio * 3.2, radio * 1.1, -radio * 3.4)
				camara.look_at(enemigo.global_position, Vector3.UP)
			await get_tree().process_frame
		_guardar("cerca_%s.png" % String(tipo))
		for i: int in range(3):
			if is_instance_valid(enemigo):
				camara.global_position = enemigo.global_position + enemigo.global_basis * Vector3(radio * 4.5, radio * 0.5, 0.0)
				camara.look_at(enemigo.global_position, Vector3.UP)
			await get_tree().process_frame
		_guardar("cerca_%s_lado.png" % String(tipo))
		if is_instance_valid(enemigo):
			enemigo.retirar()
	camara.current = false
	camara.queue_free()
	if _mision.camara != null:
		_mision.camara.current = true
	_tras_captura = 2
	_ocupado = false


# --- Informe --------------------------------------------------------------------------------------------------

func _terminar() -> void:
	_terminado = true
	var ordenados: PackedFloat64Array = _tiempos_ms.duplicate()
	ordenados.sort()
	var n: int = ordenados.size()
	var total_ms: float = 0.0
	for t: float in ordenados:
		total_ms += t
	var medio_ms: float = total_ms / maxf(float(n), 1.0)
	var maximo: float = ordenados[n - 1] if n > 0 else 1.0
	var p99: float = _percentil(ordenados, 0.99)
	# "1 % peor" al estilo de los medidores de juegos: media de los frames del 1 % más lento.
	var peor_1: float = _media_cola(ordenados, 0.01)
	var tamano: Vector2i = DisplayServer.window_get_size()
	var preset_grafico: String = String(Ajustes.preset_grafico())
	var informe: Dictionary = {
		"version": 2,
		"escena": _escena,
		"tramo_inicial": _tramo_inicial,
		"preset": preset_grafico,
		"grafico": ",".join(PackedStringArray(Ajustes._grafico_forzado.keys().map(func(k: Variant) -> String:
			return "%s:%s" % [k, Ajustes._grafico_forzado[k]]))),
		"ventana": "%dx%d" % [tamano.x, tamano.y],
		"adaptador": RenderingServer.get_video_adapter_name(),
		"proveedor": RenderingServer.get_video_adapter_vendor(),
		"api": RenderingServer.get_video_adapter_api_version(),
		"energia": _energia,
		"precalentado": _precalentar,
		"carga_ms": snappedf(_carga_ms, 0.1),
		"precalentado_ms": snappedf(_precalentado_ms, 0.1),
		"segundos": _segundos,
		"calentamiento": CALENTAMIENTO,
		"frames": n,
		"fps": {"min": snappedf(1000.0 / maxf(maximo, 0.001), 0.1), "p1": snappedf(1000.0 / maxf(p99, 0.001), 0.1),
			"peor_1": snappedf(1000.0 / maxf(peor_1, 0.001), 0.1), "medio": snappedf(1000.0 / maxf(medio_ms, 0.001), 0.1)},
		"frame_ms": {"medio": snappedf(medio_ms, 0.01), "p50": snappedf(_percentil(ordenados, 0.5), 0.01),
			"p95": snappedf(_percentil(ordenados, 0.95), 0.01), "p99": snappedf(p99, 0.01), "max": snappedf(maximo, 0.01)},
		"frame_max_en_s": snappedf(_max_en_s, 0.01),
		"umbral_pico_ms": UMBRAL_PICO,
		"picos": _picos.size(),
		"lista_picos": _picos,
		"picos_carga": _picos_carga,
		"pipelines": {"canvas": _pipelines_total[0], "mesh": _pipelines_total[1], "surface": _pipelines_total[2],
			"draw": _pipelines_total[3], "especializacion": _pipelines_total[4]},
		"draw_calls_medio": snappedf(_llamadas / maxf(float(n), 1.0), 1.0),
		"primitivas_medio": snappedf(_primitivas / maxf(float(n), 1.0), 1.0),
		"enemigos_extra": _extra,
		"enemigos_max_vivos": _max_enemigos,
		"derribos": _mision.marcador.derribos,
		"muertes": _mision.muertes,
		"capturas": _capturas,
	}
	DirAccess.make_dir_recursive_absolute(_ruta_informe.get_base_dir())
	var archivo: FileAccess = FileAccess.open(_ruta_informe, FileAccess.WRITE)
	if archivo != null:
		archivo.store_string(JSON.stringify(informe, "\t"))
		archivo.close()
	var fps: Dictionary = informe["fps"]
	print("Perf: %s preset=%s frames=%d fps medio=%.1f peor1%%=%.1f min=%.1f max=%.1f ms picos>%d ms=%d (enemigos max %d) [%s]" % [
		_escena, informe["preset"], n, float(fps["medio"]), float(fps["peor_1"]), float(fps["min"]), maximo, int(UMBRAL_PICO),
		_picos.size(), _max_enemigos, informe["adaptador"]])
	get_tree().quit(0)


static func _percentil(ordenados: PackedFloat64Array, fraccion: float) -> float:
	if ordenados.is_empty():
		return 0.0
	return ordenados[clampi(int(floor(fraccion * float(ordenados.size()))), 0, ordenados.size() - 1)]


## Media del `fraccion` final (los frames más lentos) de una lista ordenada de menor a mayor.
static func _media_cola(ordenados: PackedFloat64Array, fraccion: float) -> float:
	var n: int = ordenados.size()
	if n == 0:
		return 0.0
	var cuantos: int = maxi(1, int(ceil(float(n) * fraccion)))
	var suma: float = 0.0
	for i: int in range(n - cuantos, n):
		suma += ordenados[i]
	return suma / float(cuantos)
