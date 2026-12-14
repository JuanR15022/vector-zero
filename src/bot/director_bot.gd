class_name DirectorBot
extends Node
## Juega una misión N veces en headless con ControlBot y escribe un informe JSON:
## `-- --bot --mision=m1|prueba --partidas=N --informe=logs/bot.json [--semilla=S] [--inmortal] [--ruta=explorar]
## [--modo=vuelo_libre|arcade|infinito|asalto] [--rondas=N (infinito: termina ganado al superar la ronda N)]
## [--arma=<id de DatosRareza>] [--piloto=<id de DatosPilotos>] (balance: fuerza arma o piloto)
## [--ruta=desafios (solo vuelo libre: anillos y balizas)] [--dificultad=normal|dificil|pesadilla]
## [--con-pasajes (campaña: el bot también usa los pasajes estrechos)]
## [--ruta=pasajes | overshoot (pista de persecución: señuelo por los pasajes; "overshoot" además frena en cada ventana
## perfecta y comprueba la fracción de overshoots por nivel con DatosOvershoot.QA)]
## [--tiempo-real-max=S (s de reloj real por partida; por defecto DatosCampana.BOT_TIEMPO_REAL_MAX; 0 = sin límite)]`.
## Tiempo máximo: si una partida pasa de ese reloj real (cuelgue, PC suspendido), la corrida se corta, queda marcada como
## fallo en el informe ("tiempo_real_agotado" + un error) y el proceso sale con DatosCampana.BOT_CODIGO_RELOJ (124). `--jefe=jN` = arena de prueba de ese jefe (misión jefe_jN).
## Modo extra (fase 9C): `--modo=infinito|asalto` juega ese modo (la misión es el propio modo). El bot compra al
## comerciante (ControlBot.elegir_compras) y equipa lo que compra.
## Con ventana (no headless) muestra el HUD.
## Las bifurcaciones se toman según la semilla (impar: portal izquierdo; par: derecho); "explorar" busca Núcleos y
## secretos. Cuenta los errores de script/motor del registro y los eventos fuera del volumen / dentro de geometría
## (deben ser 0). El informe incluye Núcleos, secretos, opcionales, rescates, medalla y créditos que se ganarían.

class Registro extends Logger:
	var _errores: Array[String] = []
	var _mutex: Mutex = Mutex.new()

	func _log_error(_funcion: String, archivo: String, linea: int, codigo: String, detalle: String, _notificar: bool, tipo: int, _trazas: Array[ScriptBacktrace]) -> void:
		if tipo == Logger.ERROR_TYPE_WARNING:
			return
		_mutex.lock()
		_errores.append("%s:%d %s %s" % [archivo, linea, codigo, detalle])
		_mutex.unlock()

	func errores() -> Array[String]:
		_mutex.lock()
		var copia: Array[String] = _errores.duplicate()
		_mutex.unlock()
		return copia


var argumentos: PackedStringArray = PackedStringArray()
var _cantidad: int = 1
var _semilla: int = 1
var _inmortal: bool = false
var _id: StringName = &"prueba"
var _ruta_bot: StringName = &"normal"
var _modo: StringName = &"campana"
var _dificultad: StringName = &"normal"
var _ruta: String = "res://logs/bot.json"
var _mision: Mision = null
var _partidas: Array[Dictionary] = []
var _registro: Registro = Registro.new()
var _inicio_ms: int = 0
var _rondas: int = 0
var _compras: int = 0
var _usar_pasajes: bool = false
var _real_max: float = DatosCampana.BOT_TIEMPO_REAL_MAX
## Reloj del sistema (s) al empezar la partida en curso; < 0 = ninguna en curso.
var _inicio_reloj: float = -1.0
var _reloj_agotado: bool = false
var _fallos: Array[String] = []
var _saliendo: bool = false
## v1.2 · Pico de enemigos vivos a la vez en la partida en curso (informe: "enemigos_max") y eventos de VESPER.
var _pico_enemigos: int = 0
var _vesper: Dictionary = {}
var _vesper_conectado: bool = false


func _ready() -> void:
	OS.add_logger(_registro)
	if not _configurar():
		printerr("Argumentos del bot inválidos: ", argumentos)
		get_tree().quit(2)
		return
	_siguiente()


func _exit_tree() -> void:
	OS.remove_logger(_registro)


func _configurar() -> bool:
	for argumento: String in argumentos:
		var valor: String = argumento.get_slice("=", 1)
		if argumento.begins_with("--partidas="):
			if not valor.is_valid_int() or valor.to_int() <= 0:
				return false
			_cantidad = valor.to_int()
		elif argumento.begins_with("--semilla="):
			if not valor.is_valid_int():
				return false
			_semilla = valor.to_int()
		elif argumento == "--inmortal":
			_inmortal = true
		elif argumento.begins_with("--mision="):
			if not DatosCampana.tiene_nivel(StringName(valor)):
				return false
			_id = StringName(valor)
		elif argumento.begins_with("--jefe="):
			var arena: StringName = StringName(DatosMisionArenaJefe.PREFIJO + valor)
			if not DatosMisionArenaJefe.es_arena(arena):
				return false
			_id = arena
		elif argumento.begins_with("--modo="):
			if not valor in ["campana", "vuelo_libre", "arcade", "infinito", "asalto"]:
				return false
			_modo = StringName(valor)
			if _modo in DatosModoExtra.MODOS:
				_id = _modo
		elif argumento.begins_with("--arma="):
			# Balance (fase 9C): fuerza un arma de DatosRareza (primaria o secundaria según su ranura).
			if not DatosRareza.existe(StringName(valor)):
				return false
			if StringName(DatosRareza.arma(StringName(valor))["ranura"]) == &"secundaria":
				Juego.arma_secundaria = StringName(valor)
			else:
				Juego.arma_primaria = StringName(valor)
		elif argumento.begins_with("--mejoras="):
			# Balance (v1.5): todas las ramas del hangar a ese nivel (la "build fuerte" de docs/BALANCE.md es --mejoras=5).
			if not valor.is_valid_int() or valor.to_int() < 0 or valor.to_int() > DatosMejoras.NIVEL_MAX:
				return false
			var mejoras: Dictionary = (Guardado.datos["progreso"] as Dictionary)["mejoras"]
			for rama: String in DatosMejoras.RAMAS:
				mejoras[rama] = valor.to_int()
		elif argumento.begins_with("--piloto="):
			if not DatosPilotos.existe(StringName(valor)):
				return false
			Juego.piloto_elegido = StringName(valor)
		elif argumento.begins_with("--rondas="):
			if not valor.is_valid_int() or valor.to_int() <= 0:
				return false
			_rondas = valor.to_int()
		elif argumento.begins_with("--dificultad="):
			if not DatosDificultad.NIVELES.has(StringName(valor)):
				return false
			_dificultad = StringName(valor)
		elif argumento.begins_with("--ruta="):
			if not valor in ["normal", "explorar", "desafios", "pasajes", "overshoot"]:
				return false
			_ruta_bot = StringName(valor)
		elif argumento == "--con-pasajes":
			_usar_pasajes = true
		elif argumento.begins_with("--tiempo-real-max="):
			if not valor.is_valid_float() or valor.to_float() < 0.0:
				return false
			_real_max = valor.to_float()
		elif argumento.begins_with("--informe="):
			if valor.is_empty():
				return false
			_ruta = valor if valor.is_absolute_path() else "res://" + valor
	return true


func _siguiente() -> void:
	if _partidas.size() >= _cantidad:
		_salir()
		return
	_inicio_ms = Time.get_ticks_msec()
	_inicio_reloj = Time.get_unix_time_from_system()
	_pico_enemigos = 0
	_vesper = {}
	if not _vesper_conectado:
		_vesper_conectado = true
		Eventos.vesper_aparece.connect(_anotar_vesper.bind(&"aparece"))
		Eventos.vesper_retirada.connect(_anotar_vesper.bind(&"retirada"))
		Eventos.vesper_derribado.connect(_anotar_vesper.bind(&"derribado"))
	Juego.modo = _modo
	Juego.dificultad = _dificultad
	Juego.nave_elegida = &"vector"
	var control: ControlBot = ControlBot.new()
	control.ruta = _ruta_bot
	control.usar_pasajes = _usar_pasajes
	var semilla: int = _semilla + _partidas.size()
	control.lado_bifurcacion = -1 if semilla % 2 != 0 else 1
	_mision = Mision.new()
	_mision.name = "Mision"
	_mision.id_mision = _id
	_mision.modo_juego = _modo
	_mision.control = control
	_mision.semilla = semilla
	_mision.inmortal = _inmortal
	# Arcade (GDD §10.1): nave base sin mejoras (Juego.datos_nave) y vidas contadas; sin vidas, la partida termina.
	if _modo == &"arcade":
		_mision.vidas = int(DatosCampana.ARCADE["vidas"])
	_mision.con_hud = DisplayServer.get_name() != "headless"
	_mision.tiempo_max = float(DatosCampana.definicion(_id)["tiempo_max_bot"])
	_mision.terminada.connect(_al_terminar)
	_mision.tienda_abierta.connect(_al_abrir_tienda)
	_mision.derrota.connect(_al_ser_derrotado)
	add_child(_mision)
	if _mision.modo_extra != null:
		_mision.modo_extra.ronda_max = _rondas


## El bot en la tienda: compra lo que elige y cierra (sin pausa: en headless no hay interfaz).
func _al_abrir_tienda(comerciante: Comerciante) -> void:
	var nave: Nave = _mision.nave
	for indice: int in ControlBot.elegir_compras(comerciante.ofertas, int(_mision.cartera.get("creditos", 0)), nave):
		var oferta: Dictionary = comerciante.ofertas[indice]
		if bool(_mision.comprar(indice)["ok"]):
			_compras += 1
			print("  tienda t=%.0f: compra %s (%s) por %d cr" % [_mision.tiempo, String(oferta["id"]), String(oferta["tipo"]),
				int(oferta["precio"])])
	_mision.cerrar_tienda.call_deferred()


## v1.4 · Sin naves en campaña: el bot hace lo que un jugador que quiere terminar la misión, seguir desde el último
## punto de control (con su costo). El informe cuenta las derrotas aparte de las muertes.
func _al_ser_derrotado(info: Dictionary) -> void:
	print("  derrota %d t=%.0f tramo=%d: sigue desde el punto de control (tramo %d)" % [int(info.get("derrotas", 0)), _mision.tiempo,
		int(info.get("tramo", 0)) + 1, int(info.get("tramo_control", 0)) + 1])
	_mision.continuar_tras_derrota.call_deferred()


func _al_terminar(resultado: Dictionary) -> void:
	var registro: Dictionary = resultado.duplicate(true)
	registro["partida"] = _partidas.size() + 1
	registro["semilla"] = _mision.semilla
	registro["ms_reales"] = Time.get_ticks_msec() - _inicio_ms
	# Créditos que daría la partida a un progreso nuevo (el bot no guarda nada).
	registro["creditos"] = Progreso.registrar(Progreso.nuevo(), resultado)
	# v1.1: pasajes estrechos que cruzó el bot (el registro por nivel de pilotaje ya viene en el resultado).
	var bot: ControlBot = _mision.control as ControlBot
	registro["pasajes_cruzados"] = bot.pasajes_cruzados if bot != null else 0
	registro["recuperaciones"] = bot.recuperaciones if bot != null else 0
	# v1.2: frenazos del bot para provocar un overshoot (los intentos y overshoots por nivel van en "pilotaje").
	registro["overshoot_frenazos"] = bot.overshoot_frenazos if bot != null else 0
	registro["enemigos_max"] = _pico_enemigos
	registro["vesper"] = _vesper.duplicate()
	# v1.3: si la partida no se completó, qué enemigos seguían vivos (tipo, % de vida, distancia al jugador): sirve para
	# ver contra quién se quedó atascado el bot.
	var vivos: Array[String] = []
	if not bool(registro.get("completada", false)):
		for e: Enemigo in _mision.enemigos:
			if is_instance_valid(e) and e.vivo() and e.salud != null:
				var d: float = e.global_position.distance_to(_mision.nave.global_position) if _mision.nave != null else -1.0
				vivos.append("%s %d%% %dm" % [String(e.tipo), int(100.0 * e.salud.vida / maxf(e.salud.vida_max, 1.0)), int(d)])
	registro["vivos_al_final"] = vivos
	_partidas.append(registro)
	print("Partida %d (%s, %s): completada=%s tiempo=%.1f s tramo=%d/%d muertes=%d derribos=%d puntaje=%d dano=%.0f choques=%d fuera=%d dentro=%d" % [
		registro["partida"], String(_id), String(_ruta_bot), str(registro["completada"]), float(registro["tiempo"]),
		int(registro["tramo"]) + 1, int(registro["tramos"]), int(registro["muertes"]),
		int(registro["derribos"]), int(registro["puntaje"]), float(registro["dano_recibido"]), int(registro["choques"]),
		int(registro["fuera_volumen"]), int(registro["dentro_geometria"])])
	print("  naves: perdidas=%d derrotas=%d continuaciones=%d quedan=%d/%d" % [int(registro.get("naves_perdidas", 0)),
		int(registro.get("derrotas", 0)), int(registro.get("continuaciones", 0)), int(registro.get("vidas", -1)),
		int(registro.get("vidas_max", 0))])
	print("  desafios=%s recogibles=%s inicio_tramos=%s" % [str(registro.get("desafios", [])), str(registro.get("recogibles", [])),
		str(registro.get("inicio_tramos", []))])
	print("  ramas=%s nucleos=%s secretos=%s opcionales=%s rescates=%s medalla=%s insignias=%s creditos=%d" % [
		str(registro["ramas"]), str(registro["nucleos"]), str(registro["secretos"]), str(registro["opcionales"]),
		str(registro["rescates"]), String(registro["medalla"]) if not String(registro["medalla"]).is_empty() else "-",
		str(registro["insignias"]), int((registro["creditos"] as Dictionary)["total"])])
	var fuentes: Dictionary = registro.get("dano_fuentes", {})
	var claves: Array = fuentes.keys()
	claves.sort_custom(func(x: Variant, y: Variant) -> bool: return float(fuentes[x]) > float(fuentes[y]))
	var texto: PackedStringArray = PackedStringArray()
	for clave: Variant in claves.slice(0, 6):
		texto.append("%s %.0f" % [String(clave), float(fuentes[clave])])
	print("  dano por fuente: ", ", ".join(texto))
	print("  enemigos_max=%d vesper=%s" % [int(registro["enemigos_max"]), str(registro["vesper"])])
	if not vivos.is_empty():
		print("  vivos al final: ", ", ".join(PackedStringArray(vivos.slice(0, 12))))
	print("  pasajes cruzados=%d maniobras=%d recuperaciones en corredor=%d pilotaje=%s" % [int(registro["pasajes_cruzados"]),
		int(registro.get("maniobras", 0)), int(registro.get("recuperaciones", 0)), texto_pilotaje(registro.get("pilotaje", {}))])
	print("  overshoot: frenazos=%d intentos=%d overshoots=%d por nivel: %s" % [int(registro["overshoot_frenazos"]),
		int(registro.get("overshoot_intentos", 0)), int(registro.get("overshoots", 0)), texto_overshoot(registro.get("pilotaje", {}))])
	if registro.has("modo_extra"):
		print("  modo extra %s: ronda=%d superadas=%d victoria=%s compras=%d arma=%s/%s piloto=%s" % [
			String(registro["modo_extra"]), int(registro["ronda"]), int(registro["rondas_superadas"]),
			str(registro["victoria"]), int(registro["compras"]), String(registro["arma_primaria"]),
			String(registro["arma_secundaria"]), String(registro["piloto"])])
	for muerte: Dictionary in registro.get("detalle_muertes", []):
		print("  muerte t=%.0f tramo=%d %s de %s" % [float(muerte["t"]), int(muerte["tramo"]) + 1, String(muerte["tipo"]), String(muerte["de"])])
	_cerrar.call_deferred()


## "novato: 5 pasos, 2 dudan, 0 rodean, 3 siguen, 1 roces, 2 choques; medio: ..." (registro de Mision.pilotaje).
static func texto_pilotaje(pilotaje: Dictionary) -> String:
	var partes: PackedStringArray = PackedStringArray()
	for nivel: String in ["novato", "medio", "as", "otros"]:
		if not pilotaje.has(nivel):
			continue
		var f: Dictionary = pilotaje[nivel]
		partes.append("%s: %d persecuciones, %d pasos, %d dudan, %d rodean, %d siguen, %d roces, %d choques" % [nivel,
			int(f.get("persecuciones", 0)), int(f.get("estrechos", 0)), int(f.get("dudas", 0)), int(f.get("rodeos", 0)),
			int(f.get("seguidos", 0)), int(f.get("roces", 0)), int(f.get("choques", 0))])
	return "; ".join(partes) if not partes.is_empty() else "-"


## v1.2: "novato: 3 colas, 12 ventanas, 5 intentos, 4 overshoots, 1 leídos; medio: ..." (registro de Mision.pilotaje).
static func texto_overshoot(pilotaje: Dictionary) -> String:
	var partes: PackedStringArray = PackedStringArray()
	for nivel: String in ["novato", "medio", "as"]:
		if not pilotaje.has(nivel):
			continue
		var f: Dictionary = pilotaje[nivel]
		partes.append("%s: %d colas en raíl, %d ventanas, %d intentos, %d overshoots, %d leídos" % [nivel, int(f.get("colas_rail", 0)),
			int(f.get("overshoot_ventanas", 0)), int(f.get("overshoot_intentos", 0)), int(f.get("overshoots", 0)),
			int(f.get("overshoot_leidos", 0))])
	return "; ".join(partes) if not partes.is_empty() else "-"


## v1.2: "" si la fracción de intentos de overshoot que salen bien queda en los márgenes de DatosOvershoot.QA para cada
## nivel; si no, el motivo. `detalle` (salida): la fracción de cada nivel.
static func veredicto_overshoot(total: Dictionary, detalle: PackedStringArray) -> String:
	var qa: Dictionary = DatosOvershoot.QA
	var motivo: String = ""
	for nivel: StringName in DatosPilotaje.NIVELES:
		var f: Dictionary = total.get(String(nivel), {})
		var intentos: int = int(f.get("overshoot_intentos", 0))
		var bien: int = int(f.get("overshoots", 0))
		var tasa: float = float(bien) / float(maxi(intentos, 1))
		detalle.append("%s %d %% (%d/%d)" % [nivel, roundi(tasa * 100.0), bien, intentos])
		if intentos < int(qa["intentos_min"]):
			motivo = "pocos intentos de overshoot contra nivel %s (%d)" % [nivel, intentos]
		elif nivel == &"novato" and tasa < float(qa["novato_min"]):
			motivo = "los novatos se pasan solo en el %d %% de los intentos (debe ser casi siempre)" % roundi(tasa * 100.0)
		elif nivel == &"medio" and (tasa < float(qa["medio_min"]) or tasa > float(qa["medio_max"])):
			motivo = "los de nivel medio se pasan en el %d %% de los intentos (debe ser a veces)" % roundi(tasa * 100.0)
		elif nivel == &"as" and tasa > float(qa["as_max"]):
			motivo = "los ases se pasan en el %d %% de los intentos (debe ser casi nunca)" % roundi(tasa * 100.0)
	return motivo


## Suma de los registros de pilotaje de varias partidas.
static func sumar_pilotaje(partidas: Array) -> Dictionary:
	var total: Dictionary = {}
	for partida: Variant in partidas:
		var pilotaje: Dictionary = (partida as Dictionary).get("pilotaje", {})
		for nivel: Variant in pilotaje:
			if not total.has(String(nivel)):
				total[String(nivel)] = {}
			var destino: Dictionary = total[String(nivel)]
			var origen: Dictionary = pilotaje[nivel]
			for clave: Variant in origen:
				destino[String(clave)] = int(destino.get(String(clave), 0)) + int(origen[clave])
	return total


## Pista de persecución: "" si los choques por nivel quedan en los márgenes de DatosPilotaje.QA; si no, el motivo.
## `detalle` (salida): texto con la fracción de pasos estrechos que acabó en choque en cada nivel.
static func veredicto_pilotaje(total: Dictionary, detalle: PackedStringArray) -> String:
	var qa: Dictionary = DatosPilotaje.QA
	var motivo: String = ""
	for nivel: StringName in DatosPilotaje.NIVELES:
		var f: Dictionary = total.get(String(nivel), {})
		var pasos: int = int(f.get("estrechos", 0))
		var choques: int = int(f.get("choques", 0))
		var tasa: float = float(choques) / float(maxi(pasos, 1))
		detalle.append("%s %d %% (%d/%d)" % [nivel, roundi(tasa * 100.0), choques, pasos])
		if pasos < int(qa["pasos_min"]):
			motivo = "pocos pasos estrechos de nivel %s (%d)" % [nivel, pasos]
		elif nivel == &"novato" and (tasa < float(qa["novato_min"]) or tasa > float(qa["novato_max"])):
			motivo = "los novatos se estrellan en el %d %% de los pasos (debe ser a veces)" % roundi(tasa * 100.0)
		elif nivel != &"novato" and tasa > float(qa[String(nivel) + "_max"]):
			motivo = "los de nivel %s se estrellan en el %d %% de los pasos (debe ser casi nunca)" % [nivel, roundi(tasa * 100.0)]
	return motivo


func _process(_delta: float) -> void:
	if _mision != null and is_instance_valid(_mision):
		_pico_enemigos = maxi(_pico_enemigos, _mision.enemigos.size())
	if _mision != null and vigilar_reloj(Time.get_unix_time_from_system()):
		_salir()


## ¿La partida en curso se pasó del tiempo real máximo? `ahora`: reloj del sistema (s).
func reloj_agotado(ahora: float) -> bool:
	return _real_max > 0.0 and _inicio_reloj >= 0.0 and ahora - _inicio_reloj >= _real_max


## Vigila el reloj real de la partida en curso. Si se agotó, marca la corrida como fallida (una sola vez) y devuelve
## true: quien llama corta la corrida con _salir().
func vigilar_reloj(ahora: float) -> bool:
	if _reloj_agotado or not reloj_agotado(ahora):
		return false
	_reloj_agotado = true
	_fallos.append("tiempo real agotado: la partida %d (%s, semilla %d) pasó de %.0f s de reloj" % [_partidas.size() + 1,
		String(_id), _semilla + _partidas.size(), _real_max])
	return true


## v1.2: cuenta los eventos de VESPER de la partida en curso (aparece / retirada / derribado).
func _anotar_vesper(enemigo: Node3D, evento: StringName) -> void:
	var clave: String = String(evento)
	if evento == &"retirada" and enemigo is EnemigoVesper and (enemigo as EnemigoVesper).retirada_forzada:
		clave = "retirada_forzada"
	_vesper[clave] = int(_vesper.get(clave, 0)) + 1


func _cerrar() -> void:
	if is_instance_valid(_mision):
		remove_child(_mision)
		_mision.free()
	_mision = null
	_siguiente()


## Informe de la corrida. Los fallos propios del director (tiempo real agotado) cuentan como errores.
func armar_informe() -> Dictionary:
	var errores: Array[String] = _registro.errores()
	errores.append_array(_fallos)
	var completadas: int = 0
	var fuera: int = 0
	var dentro: int = 0
	var muertes: int = 0
	var derribos: int = 0
	var nucleos: int = 0
	var secretos: int = 0
	var derrotas: int = 0
	for partida: Dictionary in _partidas:
		derrotas += int(partida.get("derrotas", 0))
		nucleos += (partida["nucleos"] as Array).size()
		secretos += (partida["secretos"] as Array).size()
		completadas += 1 if bool(partida["completada"]) else 0
		fuera += int(partida["fuera_volumen"])
		dentro += int(partida["dentro_geometria"])
		muertes += int(partida["muertes"])
		derribos += int(partida["derribos"])
	var informe: Dictionary = {
		"version": 2,
		"mision": String(_id),
		"ruta": String(_ruta_bot),
		"dificultad": String(_dificultad),
		"inmortal": _inmortal,
		"partidas": _partidas,
		"resumen": {"total": _partidas.size(), "completadas": completadas, "muertes": muertes, "derrotas": derrotas, "derribos": derribos,
			"fuera_volumen": fuera, "dentro_geometria": dentro, "nucleos": nucleos, "secretos": secretos,
			"errores": errores.size(), "compras": _compras, "pilotaje": sumar_pilotaje(_partidas)},
		"errores": errores,
		"tiempo_real_agotado": _reloj_agotado,
	}
	return informe


func _salir() -> void:
	# quit() se aplica al final del frame: si en ese frame termina además la partida, no se escribe el informe dos veces.
	if _saliendo:
		return
	_saliendo = true
	var informe: Dictionary = armar_informe()
	var errores: Array = informe["errores"]
	var resumen: Dictionary = informe["resumen"]
	DirAccess.make_dir_recursive_absolute(_ruta.get_base_dir())
	var archivo: FileAccess = FileAccess.open(_ruta, FileAccess.WRITE)
	if archivo != null:
		archivo.store_string(JSON.stringify(informe, "\t"))
		archivo.close()
	for error: Variant in errores:
		print("Error registrado: ", String(error))
	if _reloj_agotado:
		print("Bot: TIEMPO REAL AGOTADO (%.0f s por partida): corrida cortada y marcada como fallo" % _real_max)
	print("Pilotaje (%s, %s): %s" % [String(_id), String(_ruta_bot), texto_pilotaje(sumar_pilotaje(_partidas))])
	print("Overshoot (%s, %s): %s" % [String(_id), String(_ruta_bot), texto_overshoot(sumar_pilotaje(_partidas))])
	if _id == DatosMisionPersecucion.ID and _ruta_bot == &"overshoot":
		var detalle_o: PackedStringArray = PackedStringArray()
		var motivo_o: String = veredicto_overshoot(sumar_pilotaje(_partidas), detalle_o)
		if motivo_o.is_empty():
			print("Overshoot OK: se pasan por intento: %s" % ", ".join(detalle_o))
		else:
			print("Overshoot FALLA: %s [%s]" % [motivo_o, ", ".join(detalle_o)])
	elif _id == DatosMisionPersecucion.ID:
		var detalle: PackedStringArray = PackedStringArray()
		var motivo: String = veredicto_pilotaje(sumar_pilotaje(_partidas), detalle)
		if motivo.is_empty():
			print("Pilotaje OK: choques por paso estrecho: %s" % ", ".join(detalle))
		else:
			print("Pilotaje FALLA: %s [%s]" % [motivo, ", ".join(detalle)])
	print("Bot: %d/%d completadas; %d fuera de volumen; %d dentro de geometria; %d errores (%s, %s)" % [
		int(resumen["completadas"]), _partidas.size(), int(resumen["fuera_volumen"]), int(resumen["dentro_geometria"]),
		errores.size(), String(_id), String(_ruta_bot)])
	_inicio_reloj = -1.0
	get_tree().quit(DatosCampana.BOT_CODIGO_RELOJ if _reloj_agotado else 0)
