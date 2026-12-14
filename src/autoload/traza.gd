extends Node
## Traza de transiciones (v1.5, autoload): con `-- --traza=<archivo.csv>` anota, por fase, cuánto duró, cuántos frames
## hubo, el frame más largo y cuántos pasaron de 50 y 100 ms (tirones visibles), más las compilaciones de pipelines.
## Las fases las abre quien conoce el flujo con `Traza.marca("menu>opciones")`; `Traza.paso("mision.entorno")` anota
## el tiempo de un paso síncrono desde el paso o la marca anterior (para saber QUÉ bloquea dentro de un frame largo).
## Sin el argumento no hace nada (ni un _process). Docs: docs/PERF-TRANSICIONES.md.

const MONITORES: Array[Performance.Monitor] = [
	Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH,
	Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW,
	Performance.PIPELINE_COMPILATIONS_SPECIALIZATION,
]

## Frames de este tamaño o más se anotan uno a uno (línea "tiron") con el último paso dado en ellos.
const TIRON_MS: float = 200.0

var activa: bool = false
var _archivo: FileAccess = null
var _fase: String = "arranque"
var _detalle: String = ""
var _fase_ini_us: int = 0
var _frames: int = 0
var _max_ms: float = 0.0
var _sobre_50: int = 0
var _sobre_100: int = 0
var _ultimo_us: int = 0
var _paso_us: int = 0
var _ultimo_paso: String = ""
var _pipelines_ini: int = 0
## Fases cerradas por marca(): se escriben en el siguiente _process (el frame en curso ya cuenta para la fase nueva).
var _por_cerrar: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var ruta: String = ""
	for argumento: String in OS.get_cmdline_user_args():
		if argumento.begins_with("--traza="):
			ruta = argumento.get_slice("=", 1)
	if ruta.is_empty():
		set_process(false)
		return
	_archivo = FileAccess.open(ruta, FileAccess.WRITE)
	if _archivo == null:
		set_process(false)
		return
	activa = true
	_archivo.store_line("tipo,t_ms,nombre,dur_ms,frames,max_frame_ms,sobre_50ms,sobre_100ms,pipelines,detalle")
	_fase_ini_us = 0
	_ultimo_us = Time.get_ticks_usec()
	_paso_us = _ultimo_us
	_pipelines_ini = _pipelines()
	nota("motor_listo", "primer autoload")


func _pipelines() -> int:
	var total: int = 0
	for monitor: Performance.Monitor in MONITORES:
		total += int(Performance.get_monitor(monitor))
	return total


## Abre una fase nueva (cierra la anterior). El frame en curso cuenta para la fase nueva.
func marca(nombre: String, detalle: String = "") -> void:
	if not activa:
		return
	var ahora: int = Time.get_ticks_usec()
	_por_cerrar.append({"nombre": _fase, "detalle": _detalle, "ini": _fase_ini_us, "fin": ahora})
	_fase = nombre
	_detalle = detalle
	_fase_ini_us = ahora
	_paso_us = ahora


## Tiempo de un paso síncrono desde el paso (o la marca) anterior.
func paso(nombre: String) -> void:
	if not activa:
		return
	var ahora: int = Time.get_ticks_usec()
	_archivo.store_line("paso,%d,%s,%.1f,,,,,," % [ahora / 1000, nombre, float(ahora - _paso_us) / 1000.0])
	_paso_us = ahora
	_ultimo_paso = nombre


## Empieza a contar un paso sin anotar nada (antes de una serie de paso()).
func paso_inicio() -> void:
	_paso_us = Time.get_ticks_usec()


func nota(nombre: String, detalle: String) -> void:
	if not activa:
		return
	_archivo.store_line("nota,%d,%s,,,,,,,%s" % [Time.get_ticks_usec() / 1000, nombre, detalle.replace(",", ";")])
	_archivo.flush()


func _process(_delta: float) -> void:
	var ahora: int = Time.get_ticks_usec()
	var ms: float = float(ahora - _ultimo_us) / 1000.0
	_ultimo_us = ahora
	if ms >= TIRON_MS:
		# Qué paso se acababa de dar cuando el frame se alargó (lo que no explican los pasos es dibujo: compilar shaders).
		_archivo.store_line("tiron,%d,%s,%.1f,,,,,,%s" % [ahora / 1000, _fase, ms, _ultimo_paso])
	_ultimo_paso = ""
	if _por_cerrar.is_empty():
		_sumar(ms)
		return
	# El frame que acaba de terminar es de la fase NUEVA: la marca va justo antes de la acción que pide el cambio, y el
	# trabajo de ese cambio (construir la pantalla, la misión...) ocurre en ese mismo frame.
	var compilados: int = _pipelines()
	for i: int in range(_por_cerrar.size()):
		var f: Dictionary = _por_cerrar[i]
		var primera: bool = i == 0
		_archivo.store_line("fase,%d,%s,%.1f,%d,%.1f,%d,%d,%d,%s" % [int(f["ini"]) / 1000, String(f["nombre"]),
			float(int(f["fin"]) - int(f["ini"])) / 1000.0, _frames if primera else 0, _max_ms if primera else 0.0,
			_sobre_50 if primera else 0, _sobre_100 if primera else 0, (compilados - _pipelines_ini) if primera else 0,
			String(f["detalle"]).replace(",", ";")])
	_archivo.flush()
	_por_cerrar.clear()
	_pipelines_ini = compilados
	_frames = 0
	_max_ms = 0.0
	_sobre_50 = 0
	_sobre_100 = 0
	_sumar(ms)


func _sumar(ms: float) -> void:
	_frames += 1
	_max_ms = maxf(_max_ms, ms)
	if ms > 50.0:
		_sobre_50 += 1
	if ms > 100.0:
		_sobre_100 += 1


## Cierra la fase en curso y el archivo (antes de salir).
func cerrar() -> void:
	if not activa:
		return
	marca("fin")
	_process(0.0)
	_archivo.close()
	activa = false
	set_process(false)
