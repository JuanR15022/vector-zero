class_name RecorridoTransiciones
extends Node
## Recorrido automático de transiciones con ventana (v1.5): maneja el Flujo real como lo haría el jugador (emite las
## señales de cada pantalla) y deja que Traza anote cuánto tarda cada cambio y sus tirones. Mismo recorrido siempre:
## menú ↔ opciones / hangar / galería / récords / cinemáticas (ver una y saltarla) / campañas, y Jugar → cinemática
## inicial → briefing → Misión 1 → pausa → hangar → menú; las vueltas siguientes entran por Continuar.
## `-- --recorrido=transiciones --vueltas=5 --traza=...` · `--intro-entera` deja correr la cinemática inicial.
## `--aporrear`: cada pedido se repite (mismo frame, 2 y 8 frames después), las escenas se saltan en plena transición
## y se pide reiniciar durante la carga; al llegar a la misión comprueba que hay UNA sola.
## Sale con 0 si todo llegó, 3 si alguna transición no llegó en ESPERA_MAX s (el juego se quedó pegado) o hubo dos cargas.

const ESPERA_MAX: float = 60.0
const ESTABLE: float = 0.8

var flujo: Flujo = null
var argumentos: PackedStringArray = PackedStringArray()
var _vueltas: int = 1
var _intro_entera: bool = false
var _aporrear: bool = false
var _fallos: int = 0
var _ranura: String = "1"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for argumento: String in argumentos:
		if argumento.begins_with("--vueltas="):
			_vueltas = maxi(1, argumento.get_slice("=", 1).to_int())
		elif argumento == "--intro-entera":
			_intro_entera = true
		elif argumento == "--aporrear":
			_aporrear = true
	_correr.call_deferred()


## Emisión segura de la señal de una pantalla: si la pantalla ya no está (el cambio ya ocurrió), no hace nada.
func _s(pantalla: Callable, nombre: StringName, argumento: Variant = null) -> Callable:
	return func() -> void:
		var nodo: Object = pantalla.call()
		if nodo == null or not is_instance_valid(nodo):
			return
		if argumento == null:
			nodo.emit_signal(nombre)
		else:
			nodo.emit_signal(nombre, argumento)


func _correr() -> void:
	var menu: Callable = func() -> Object: return flujo._menu
	var hangar: Callable = func() -> Object: return flujo._hangar
	var ranuras: Callable = func() -> Object: return flujo._selector_ranuras
	var en_menu: Callable = func() -> bool: return flujo._menu != null
	# Salta la escena `id` (no la que venga detrás: aporreando, el pedido repetido llegaría a la siguiente).
	var saltar: Callable = func(id: StringName) -> void:
		if flujo._cinematica != null and flujo._cinematica.id_cinematica == id:
			flujo._cinematica.saltar()
	await _llegar("arranque>menu", Callable(), en_menu)
	for vuelta: int in range(_vueltas):
		var v: String = "v%d" % (vuelta + 1)
		Traza.nota("vuelta", v)
		await _ida_y_vuelta(v, "opciones", _s(menu, &"abrir_opciones"), func() -> bool: return flujo._opciones != null,
			_s(func() -> Object: return flujo._opciones, &"volver"))
		await _ida_y_vuelta(v, "hangar", _s(menu, &"abrir_hangar"), func() -> bool: return flujo._hangar != null, _s(hangar, &"volver"))
		await _ida_y_vuelta(v, "galeria", _s(menu, &"abrir_galeria"), func() -> bool: return flujo._galeria != null,
			_s(func() -> Object: return flujo._galeria, &"volver"))
		await _ida_y_vuelta(v, "records", _s(menu, &"abrir_records"), func() -> bool: return flujo._records != null,
			_s(func() -> Object: return flujo._records, &"volver"))
		# Ver una escena desde el menú de cinemáticas y saltarla: al saltar debe volver a la lista.
		await _llegar(v + " menu>cinematicas", _s(menu, &"abrir_cinematicas"), func() -> bool: return flujo._selector_cine != null)
		await _llegar(v + " cinematicas>escena", _s(func() -> Object: return flujo._selector_cine, &"reproducir", &"brief_m1"),
			func() -> bool: return flujo._cinematica != null, true)
		await _llegar(v + " escena>cinematicas", saltar.bind(&"brief_m1"), func() -> bool: return flujo._selector_cine != null and flujo._cinematica == null)
		await _llegar(v + " cinematicas>menu", _s(func() -> Object: return flujo._selector_cine, &"volver"), en_menu)
		if vuelta == 0:
			_ranura = Guardado.ranura_libre()
			await _llegar(v + " menu>campanas", _s(menu, &"abrir_ranuras", &"jugar"), func() -> bool: return flujo._selector_ranuras != null)
			await _llegar(v + " campanas>cine_intro", _s(ranuras, &"nueva", _ranura),
				func() -> bool: return flujo._cinematica != null and flujo._cinematica.id_cinematica == &"intro", true)
			if _intro_entera:
				await _ver_cine(v + " cine_intro")
			await _llegar(v + " cine_intro>briefing_m1", saltar.bind(&"intro"),
				func() -> bool: return flujo._cinematica != null and flujo._cinematica.id_cinematica != &"intro", true)
		else:
			await _llegar(v + " menu>campanas", _s(menu, &"abrir_ranuras", &"continuar"), func() -> bool: return flujo._selector_ranuras != null)
			await _llegar(v + " campanas>hangar", _s(ranuras, &"cargar", _ranura), func() -> bool: return flujo._hangar != null)
			await _llegar(v + " hangar>briefing_m1", _s(hangar, &"despegar", &"m1"), func() -> bool: return flujo._cinematica != null, true)
		await _llegar(v + " briefing_m1>mision", saltar.bind(&"brief_m1"), _mision_lista)
		var misiones: int = 0
		for hijo: Node in flujo.get_children():
			if hijo is Mision and not hijo.is_queued_for_deletion():
				misiones += 1
		if misiones != 1:
			_fallos += 1
			Traza.nota("DOBLE_CARGA", "%s: %d misiones" % [v, misiones])
		Traza.marca(v + " mision:vuelo_5s")
		await _esperar(5.0)
		await _llegar(v + " mision>pausa", _pausar, func() -> bool: return flujo._pausa.visible)
		await _llegar(v + " pausa>hangar", _s(func() -> Object: return flujo._pausa, &"volver_hangar"), func() -> bool: return flujo._hangar != null)
		await _llegar(v + " hangar>menu", _s(hangar, &"volver"), en_menu)
	Traza.nota("fin", "fallos=%d" % _fallos)
	Traza.cerrar()
	get_tree().quit(3 if _fallos > 0 else 0)


## Si la ventana perdió el foco, la pausa automática ya la abrió: no se alterna dos veces.
func _pausar() -> void:
	if flujo._mision != null and not flujo._pausa.visible and not get_tree().paused:
		flujo._alternar_pausa()


func _mision_lista() -> bool:
	if flujo._mision == null or flujo._cinematica != null or flujo._mision.nave == null:
		return false
	# Compatible con la build de antes (sin carga por etapas): allí la misión está lista al montarse.
	if "construccion_lista" in flujo._mision and not bool(flujo._mision.get("construccion_lista")):
		return false
	if "_cargando" in flujo and bool(flujo.get("_cargando")):
		return false
	return flujo._mision.is_node_ready() and not Precalentado.ocupado()


func _ida_y_vuelta(v: String, nombre: String, ir: Callable, llegada: Callable, volver: Callable) -> void:
	await _llegar("%s menu>%s" % [v, nombre], ir, llegada)
	await _llegar("%s %s>menu" % [v, nombre], volver, func() -> bool: return flujo._menu != null)


## Deja correr la cinemática entera anotando una fase por plano (los cortes de plano construyen su escenario).
func _ver_cine(nombre: String) -> void:
	var cine: Cinematica = flujo._cinematica
	if cine == null:
		return
	var id: StringName = cine.id_cinematica
	cine.plano_cambiado.connect(func(indice: int) -> void: Traza.marca("%s:plano_%d" % [nombre, indice + 1]))
	Traza.marca("%s:plano_1" % nombre)
	var limite: int = Time.get_ticks_msec() + int((DatosCinematicas.duracion_total(id) + 30.0) * 1000.0)
	# Hasta 0,6 s antes del final: el salto lo da el paso siguiente del recorrido.
	while is_instance_valid(cine) and flujo._cinematica == cine and Time.get_ticks_msec() < limite \
			and cine._reloj_global < DatosCinematicas.duracion_total(id) - 0.6:
		await get_tree().process_frame


## Pide un cambio (accion) y espera a que llegue (llegada() cierto y la transición libre). Luego 0,8 s de fase "estable".
## `sin_esperar`: lo que se llega a ver es una escena; aporreando, el paso siguiente (saltarla) no espera a que la
## transición termine de abrirse.
func _llegar(nombre: String, accion: Callable, llegada: Callable, sin_esperar: bool = false) -> void:
	# Como un jugador: no se pulsa mientras la transición anterior sigue en pantalla (aporreando, sí).
	var limite_previo: int = Time.get_ticks_msec() + int(ESPERA_MAX * 1000.0)
	while not _aporrear and flujo._transicion.esta_ocupada() and Time.get_ticks_msec() < limite_previo:
		await get_tree().process_frame
	Traza.marca(nombre)
	if accion.is_valid():
		accion.call()
		if _aporrear:
			accion.call()
			_repetir(accion, 2)
			_repetir(accion, 8)
			_reiniciar_si_carga(5)
	var limite: int = Time.get_ticks_msec() + int(ESPERA_MAX * 1000.0)
	var llego: bool = false
	while Time.get_ticks_msec() < limite:
		await get_tree().process_frame
		if bool(llegada.call()) and (not flujo._transicion.esta_ocupada() or (_aporrear and sin_esperar)):
			llego = true
			break
	if not llego:
		_fallos += 1
		Traza.nota("PEGADO", nombre)
		Traza.cerrar()
		get_tree().quit(3)
		# quit() llega al final del frame: no se sigue con el recorrido.
		await get_tree().create_timer(3600.0).timeout
	Traza.marca(nombre + ":estable")
	if not (_aporrear and sin_esperar):
		await _esperar(ESTABLE)


func _repetir(accion: Callable, frames: int) -> void:
	for i: int in range(frames):
		await get_tree().process_frame
	accion.call()


## Aporreando: pide reiniciar la misión en plena carga (R o doble toque en "Reintentar").
func _reiniciar_si_carga(frames: int) -> void:
	for i: int in range(frames):
		await get_tree().process_frame
	if "_cargando" in flujo and bool(flujo.get("_cargando")):
		flujo._reiniciar()


func _esperar(segundos: float) -> void:
	var limite: int = Time.get_ticks_msec() + int(segundos * 1000.0)
	while Time.get_ticks_msec() < limite:
		await get_tree().process_frame
