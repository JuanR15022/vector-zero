class_name Principal
extends Node
## Arranque. Con ventana: flujo Hangar → Misión → Resultados (ui/flujo.gd; el menú principal llega en la fase 6).
## `-- --mision=m1|prueba` salta el hangar. R reinicia, Esc pausa.
## `-- --bot --mision=m1 --partidas=N --informe=logs/bot.json [--ruta=explorar]` juega con el bot en headless.
## `-- --jefe=j1..j6 [--inmortal]`: arena de prueba del jefe con el bot peleando (con o sin ventana; equivale a
## `--bot --mision=jefe_jN`).
## `-- --perf ...` mide fps y guarda capturas con ventana (bot/perf_capturas.gd, tools/capturas.sh).


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Traza.nota("autoloads_listos", "escena principal")
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	var jefe: bool = false
	for argumento: String in argumentos:
		jefe = jefe or argumento.begins_with("--jefe=")
	if "--bot" in argumentos or jefe:
		var director: DirectorBot = DirectorBot.new()
		director.name = "DirectorBot"
		director.argumentos = argumentos
		add_child(director)
		return
	if "--perf" in argumentos:
		var perf: PerfCapturas = PerfCapturas.new()
		perf.name = "PerfCapturas"
		perf.argumentos = argumentos
		add_child(perf)
		return
	if Precalentado.requiere_preparacion_inicial():
		# La escena principal aún se está montando. La tapa tiene que llegar al árbol antes de renderizar las muestras.
		Precalentado.preparar_inicio.call_deferred()
		await Precalentado.inicio_preparado
	var flujo: Flujo = Flujo.new()
	flujo.name = "Flujo"
	add_child(flujo)
	if "--recorrido=transiciones" in argumentos:
		var recorrido: RecorridoTransiciones = RecorridoTransiciones.new()
		recorrido.name = "RecorridoTransiciones"
		recorrido.flujo = flujo
		recorrido.argumentos = argumentos
		add_child(recorrido)
