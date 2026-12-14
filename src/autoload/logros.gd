extends Node
## Logros (v1.2): evalúa el catálogo de DatosLogros contra el progreso guardado y guarda los conseguidos en su propia clave de
## Guardado.datos ("logros": {conseguidos: {id: marca de tiempo Unix}, contadores: {clave: n}}), sin tocar el esquema de
## Progreso ni el código del guardado: un guardado viejo no la tiene y se crea vacía al primer uso.
## Se evalúa cuando se guarda la partida (Guardado.guardado: tras cada misión, compra y Núcleo) y al terminar una misión
## (contadores propios, p. ej. derribos por MANIOBRA). Al conseguir uno: señal, aviso animado (toast, no en headless),
## sonido y llamada a la Plataforma (Steam si existe). No se otorgan en partidas del bot, con --inmortal ni con
## Guardado.persistir apagado (pruebas) ni en MODO PRUEBA: `permitido()`.

signal desbloqueado(id: StringName)

const CLAVE: String = "logros"
## Argumentos de línea de comandos del bot y de las pruebas de rendimiento: nunca dan logros.
const ARGS_SIN_LOGROS: Array[String] = ["--bot", "--perf", "--inmortal", "--jefe"]

var plataforma: Plataforma = Plataforma.new()
## Las pruebas lo apagan para no escribir el guardado del jugador.
var guardar_al_desbloquear: bool = true
## Las pruebas lo apagan para no tocar el sistema de avisos.
var avisos_activos: bool = true

var _evaluando: bool = false
var _cola: Array[StringName] = []
var _capa: CanvasLayer = null
var _mostrando: bool = false


func _ready() -> void:
	plataforma = detectar_plataforma()
	if not Guardado.guardado.is_connected(_al_guardar):
		Guardado.guardado.connect(_al_guardar)
	Eventos.mision_terminada.connect(_al_terminar_mision)
	Eventos.tramo_iniciado.connect(_al_iniciar_tramo)
	sincronizar_plataforma()


## La plataforma que toca en esta máquina: Steam si existe el singleton `Steam` (GodotSteam); si no, la nula.
func detectar_plataforma() -> Plataforma:
	if Engine.has_singleton(SteamOpcional.SINGLETON):
		return SteamOpcional.new()
	return Plataforma.new()


# --- Datos guardados ----------------------------------------------------------------------------------------------

## Almacén de logros dentro de `raiz` (Guardado.datos o un diccionario de prueba); lo crea o repara si falta.
func almacen(raiz: Dictionary) -> Dictionary:
	var a: Variant = raiz.get(CLAVE)
	if not a is Dictionary:
		a = {}
		raiz[CLAVE] = a
	var d: Dictionary = a
	if not d.get("conseguidos") is Dictionary:
		d["conseguidos"] = {}
	if not d.get("contadores") is Dictionary:
		d["contadores"] = {}
	return d


func conseguido_en(raiz: Dictionary, id: StringName) -> bool:
	return (almacen(raiz)["conseguidos"] as Dictionary).has(String(id))


func total_conseguidos(raiz: Dictionary) -> int:
	var n: int = 0
	for id: StringName in DatosLogros.ids():
		if conseguido_en(raiz, id):
			n += 1
	return n


func esta_conseguido(id: StringName) -> bool:
	return conseguido_en(Guardado.datos, id)


func cuantos() -> int:
	return total_conseguidos(Guardado.datos)


func contador(raiz: Dictionary, clave: String) -> int:
	return int((almacen(raiz)["contadores"] as Dictionary).get(clave, 0))


## Los logros no se otorgan en partidas del bot, con modo inmortal ni sin guardado real.
func permitido() -> bool:
	if not Guardado.persistir:
		return false
	# MODO PRUEBA (código de la pausa): sin logros mientras esté activo ni en la misión en la que se activó.
	if ModoPrueba.activo() or ModoPrueba.partida_marcada():
		return false
	if Juego.modo == DatosRelevo.MODO:
		return false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for a: String in args:
		for prohibido: String in ARGS_SIN_LOGROS:
			if a == prohibido or a.begins_with(prohibido + "="):
				return false
	return true


# --- Evaluación ---------------------------------------------------------------------------------------------------

## Progreso de una condición como (actual, objetivo). Todo logro se cumple con actual >= objetivo.
func progreso_de(cond: Dictionary, p: Dictionary, contadores: Dictionary) -> Vector2i:
	var misiones: Dictionary = p.get("misiones") as Dictionary if p.get("misiones") is Dictionary else {}
	for clave: String in cond:
		var valor: Variant = cond[clave]
		match clave:
			"mision":
				return Vector2i(1 if Progreso.completada(p, StringName(String(valor))) else 0, 1)
			"misiones":
				var n: int = 0
				for id: StringName in DatosCampana.ORDEN:
					if Progreso.completada(p, id):
						n += 1
				return Vector2i(n, int(valor))
			"mision_dif":
				var par: Array = valor
				return Vector2i(1 if Progreso.completada(p, StringName(String(par[0])), StringName(String(par[1]))) else 0, 1)
			"medalla_min":
				var par_m: Array = valor
				var minimo: int = DatosCampana.RANGOS.find(StringName(String(par_m[0])))
				var n_m: int = 0
				for id: StringName in DatosCampana.ORDEN:
					var f: Variant = misiones.get(String(id))
					if f is Dictionary and DatosCampana.RANGOS.find(StringName(String((f as Dictionary).get("medalla", "")))) >= minimo:
						n_m += 1
				return Vector2i(n_m, int(par_m[1]))
			"insignia":
				var par_i: Array = valor
				var n_i: int = 0
				for id: StringName in DatosCampana.ORDEN:
					var f: Variant = misiones.get(String(id))
					if f is Dictionary and (f as Dictionary).get("insignias") is Array \
							and String(par_i[0]) in ((f as Dictionary)["insignias"] as Array):
						n_i += 1
				return Vector2i(n_i, int(par_i[1]))
			"nucleos":
				return Vector2i(Progreso.total_nucleos(p), int(valor))
			"secretos":
				var n_s: int = 0
				for id: Variant in misiones:
					var f: Variant = misiones[id]
					if f is Dictionary and (f as Dictionary).get("secretos") is Array:
						n_s += ((f as Dictionary)["secretos"] as Array).size()
				return Vector2i(n_s, int(valor))
			"rescates":
				var n_r: int = 0
				for id: Variant in misiones:
					var f: Variant = misiones[id]
					if f is Dictionary and _verdadero((f as Dictionary).get("rescate")):
						n_r += 1
				return Vector2i(n_r, int(valor))
			"desafios":
				return Vector2i(Progreso.total_desafios(p), int(valor))
			"arcade_completo", "asalto_completo":
				return Vector2i(1 if _verdadero(p.get(clave)) else 0, 1)
			"jefe":
				return Vector2i(1 if String(valor) in _lista(p, "derrotados") else 0, 1)
			"jefes":
				var n_j: int = 0
				for jefe: Variant in DatosJefes.JEFES:
					if String(jefe) in _lista(p, "derrotados"):
						n_j += 1
				return Vector2i(n_j, int(valor))
			"arma_rareza":
				var par_a: Array = valor
				var n_a: int = 0
				for arma_id: Variant in _lista(p, "armas"):
					if String(DatosRareza.arma(StringName(String(arma_id))).get("rareza", "")) == String(par_a[0]):
						n_a += 1
				return Vector2i(n_a, int(par_a[1]))
			"pilotos":
				return Vector2i(Progreso.pilotos_desbloqueados(p).size(), int(valor))
			"galeria":
				return Vector2i(_lista(p, "galeria").size(), int(valor))
			"contador":
				var par_c: Array = valor
				return Vector2i(int(contadores.get(String(par_c[0]), 0)), int(par_c[1]))
	return Vector2i(0, 1)


static func _verdadero(valor: Variant) -> bool:
	return valor is bool and valor


static func _lista(p: Dictionary, clave: String) -> Array:
	return p.get(clave) as Array if p.get(clave) is Array else []


## Progreso de un logro concreto con el guardado dado.
func progreso_id(raiz: Dictionary, id: StringName) -> Vector2i:
	var ficha: Dictionary = DatosLogros.ficha(id)
	if ficha.is_empty() or not raiz.get("progreso") is Dictionary:
		return Vector2i(0, 1)
	return progreso_de(ficha["cond"] as Dictionary, raiz["progreso"] as Dictionary, almacen(raiz)["contadores"] as Dictionary)


## Evalúa todo el catálogo contra `raiz` (con su "progreso") y desbloquea lo que se cumpla. Devuelve los nuevos.
## No mira `permitido()`: lo hacen los manejadores de eventos (las pruebas llaman aquí directo).
func evaluar(raiz: Dictionary) -> Array[StringName]:
	var nuevos: Array[StringName] = []
	if not raiz.get("progreso") is Dictionary:
		return nuevos
	for id: StringName in DatosLogros.ids():
		if conseguido_en(raiz, id):
			continue
		var pr: Vector2i = progreso_id(raiz, id)
		if pr.x >= pr.y:
			desbloquear(raiz, id)
			nuevos.append(id)
	return nuevos


## Marca el logro como conseguido (una sola vez), avisa a la plataforma y encola el aviso en pantalla.
func desbloquear(raiz: Dictionary, id: StringName) -> bool:
	if DatosLogros.ficha(id).is_empty() or conseguido_en(raiz, id):
		return false
	(almacen(raiz)["conseguidos"] as Dictionary)[String(id)] = int(Time.get_unix_time_from_system())
	plataforma.desbloquear_logro(id)
	desbloqueado.emit(id)
	if avisos_activos:
		_cola.append(id)
		_mostrar_siguiente()
	return true


## Cuenta lo que ocurre en una partida terminada que el progreso no guarda (derribos por MANIOBRA).
func registrar_resultado(raiz: Dictionary, r: Dictionary) -> void:
	var cont: Dictionary = almacen(raiz)["contadores"] as Dictionary
	var maniobras: int = maxi(0, int(r.get("maniobras", 0)))
	if maniobras > 0:
		cont["maniobras"] = int(cont.get("maniobras", 0)) + maniobras


## Reenvía a la plataforma lo ya conseguido (por si se logró sin Steam y luego se instala): no hace nada sin tienda.
func sincronizar_plataforma() -> void:
	if not plataforma.disponible():
		return
	for id: StringName in DatosLogros.ids():
		if esta_conseguido(id):
			plataforma.desbloquear_logro(id)
	plataforma.guardar_estadisticas()


func presencia_menu() -> void:
	plataforma.presencia(&"menu", tr("PRES_MENU"))


# --- Eventos ------------------------------------------------------------------------------------------------------

func _al_guardar(_ruta: String) -> void:
	if _evaluando or not permitido():
		return
	_evaluando = true
	var nuevos: Array[StringName] = evaluar(Guardado.datos)
	_evaluando = false
	if not nuevos.is_empty() and guardar_al_desbloquear:
		# Reentrante: el guardado vuelve a emitir `guardado` y `_evaluando` ya no está activo, pero no hay nada nuevo.
		Guardado.guardar()


func _al_terminar_mision(r: Dictionary) -> void:
	plataforma.presencia(&"menu", tr("PRES_MENU"))
	if not permitido():
		return
	var id: StringName = StringName(String(r.get("mision", "")))
	if id == &"prueba" or DatosMisionArenaJefe.es_arena(id):
		return
	registrar_resultado(Guardado.datos, r)
	# El progreso de esta partida aún no se ha registrado (lo hace Flujo y guarda: entonces vuelve a evaluarse); aquí
	# solo pueden saltar los logros de contadores.
	_evaluando = true
	evaluar(Guardado.datos)
	_evaluando = false


func _al_iniciar_tramo(_indice: int) -> void:
	plataforma.presencia(&"vuelo", tr("PRES_VUELO"))


# --- Aviso en pantalla --------------------------------------------------------------------------------------------

func _mostrar_siguiente() -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		_cola.clear()
		return
	if _mostrando or _cola.is_empty():
		return
	_mostrando = true
	var id: StringName = _cola.pop_front()
	if _capa == null:
		_capa = CanvasLayer.new()
		_capa.name = "CapaAvisosLogros"
		_capa.layer = 60
		add_child(_capa)
	var ancho: float = float(DatosLogros.GENERAL["toast_ancho"])
	var tarjeta: PanelContainer = AvisoLogro.tarjeta(id, ancho)
	tarjeta.theme = TemaUI.obtener()
	tarjeta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(tarjeta)
	# Arriba y centrado: las esquinas son del HUD (puntaje, escudo, armas, radio). Se coloca tras el primer cálculo de tamaño.
	await get_tree().process_frame
	if not is_instance_valid(tarjeta):
		_mostrando = false
		return
	var vista: Vector2 = get_viewport().get_visible_rect().size
	var destino: Vector2 = Vector2((vista.x - tarjeta.size.x) * 0.5, 22.0)
	tarjeta.position = destino - Vector2(0.0, 90.0)
	tarjeta.modulate.a = 0.0
	Sonido.efecto(&"ui_insignia")
	var tw: Tween = tarjeta.create_tween()
	tw.set_parallel(true)
	tw.tween_property(tarjeta, "position", destino, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(tarjeta, "modulate:a", 1.0, 0.25)
	tw.chain().tween_interval(float(DatosLogros.GENERAL["toast_segundos"]))
	tw.tween_property(tarjeta, "position", destino - Vector2(0.0, 40.0), 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(tarjeta, "modulate:a", 0.0, 0.4)
	await tw.finished
	if is_instance_valid(tarjeta):
		tarjeta.queue_free()
	_mostrando = false
	_mostrar_siguiente()
