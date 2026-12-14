extends RefCounted
## v1.5 · Bloque 6 (B-063): el stick y la cruceta en los menús (RepetidorStick). Cada prueba alimenta eventos con un reloj
## propio (sin esperar frames) y cuenta los pasos que el repetidor manda. Reproducen lo que Juan vio ("subir y bajar con el
## joystick falla") y los fallos que la auditoría V2.5 encontró en el navegador gemelo de null-runner (su B-067).

const ARRIBA: StringName = &"ui_up"
const ABAJO: StringName = &"ui_down"


func _nuevo(arbol: SceneTree) -> RepetidorStick:
	var rep: RepetidorStick = RepetidorStick.new()
	rep.solo_registrar = true
	rep.forzar_activo = true
	arbol.root.add_child(rep)
	return rep


func _mover(rep: RepetidorStick, ahora: float, y: float, x: float = 0.0, dispositivo: int = 0) -> void:
	rep.mover_eje(dispositivo, JOY_AXIS_LEFT_X, x, ahora)
	rep.mover_eje(dispositivo, JOY_AXIS_LEFT_Y, y, ahora)


func _cerrar(rep: RepetidorStick) -> void:
	rep.get_parent().remove_child(rep)
	rep.free()


## Un empujón hacia arriba y soltar: el muelle del stick rebota al otro lado (+0,6) antes de quedar en 0. Antes daba un
## paso arriba y otro abajo: el foco "sube y baja solo".
func test_rebote_al_soltar_no_da_un_paso_atras(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	var t: float = 10.0
	for valor: float in [-0.6, -1.0, -0.3, 0.1, 0.6, 0.2, 0.0]:
		_mover(rep, t, valor)
		t += 0.016
	rep.tic(t + 1.0)
	var pasos: Array[StringName] = rep.pasos.duplicate()
	_cerrar(rep)
	if pasos != [ARRIBA]:
		return "un empujón con rebote debe dar UN paso arriba, dio %s" % [pasos]
	return ""


## Cambiar de arriba a abajo a propósito (pasado el rebote) sí cuenta, también sin más eventos (stick quieto abajo).
func test_cambio_de_sentido_deliberado_cuenta(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	_mover(rep, 10.0, -1.0)
	_mover(rep, 10.05, 0.0)
	_mover(rep, 10.08, 0.9)
	rep.tic(10.1)
	rep.tic(10.4)
	var pasos: Array[StringName] = rep.pasos.duplicate()
	_cerrar(rep)
	if pasos != [ARRIBA, ABAJO]:
		return "arriba y luego abajo mantenido debe dar [arriba, abajo], dio %s" % [pasos]
	return ""


## Mantenido repite tras RETARDO cada INTERVALO, en tiempo real: con el juego a cámara lenta (foco, hit-stop) no se frena.
func test_repeticion_en_tiempo_real(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	var escala: float = Engine.time_scale
	Engine.time_scale = 0.1
	_mover(rep, 10.0, 1.0)
	var t: float = 10.0
	while t < 11.0:
		t += 0.016
		rep.tic(t)
	Engine.time_scale = escala
	var n: int = rep.pasos.size()
	_cerrar(rep)
	var esperados: int = 1 + int(floor((1.0 - RepetidorStick.RETARDO) / RepetidorStick.INTERVALO)) + 1
	if n < esperados - 1 or n > esperados + 1:
		return "1 s mantenido debe dar ~%d pasos (tiempo real), dio %d" % [esperados, n]
	return ""


## Diagonal clara (0,45 / 0,45: 0,64 de inclinación) navega por el eje dominante; antes no hacía nada.
func test_diagonal_navega(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	_mover(rep, 10.0, 0.47, 0.42)
	var pasos: Array[StringName] = rep.pasos.duplicate()
	_cerrar(rep)
	if pasos != [ABAJO]:
		return "la diagonal abajo-derecha (abajo dominante) debe dar un paso abajo, dio %s" % [pasos]
	return ""


## Desconectar el mando con el stick inclinado: el menú no sigue navegando solo.
func test_desconectar_con_stick_inclinado_para(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	_mover(rep, 10.0, 1.0)
	rep.al_conectar(0, false)
	rep.tic(12.0)
	var pasos: Array[StringName] = rep.pasos.duplicate()
	_cerrar(rep)
	if pasos != [ABAJO]:
		return "tras desconectar no debe haber más pasos, dio %s" % [pasos]
	return ""


## Un segundo mando en reposo (ruido pequeño) no corta la repetición del que está navegando.
func test_segundo_mando_no_corta_la_repeticion(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	_mover(rep, 10.0, 1.0, 0.0, 0)
	var t: float = 10.0
	while t < 11.0:
		t += 0.016
		_mover(rep, t, 0.03, -0.02, 1)
		rep.tic(t)
	var n: int = rep.pasos.size()
	_cerrar(rep)
	if n < 5:
		return "el ruido de otro mando cortó la repetición: %d pasos en 1 s" % n
	return ""


## La cruceta mantenida repite con el mismo ritmo que el stick (antes: un paso por pulsación y nada más).
func test_cruceta_mantenida_repite(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	rep.pulsar_cruceta(0, JOY_BUTTON_DPAD_DOWN, true, 10.0)
	var t: float = 10.0
	while t < 11.0:
		t += 0.016
		rep.tic(t)
	rep.pulsar_cruceta(0, JOY_BUTTON_DPAD_DOWN, false, t)
	rep.tic(t + 1.0)
	var n: int = rep.pasos.size()
	var todos_abajo: bool = rep.pasos.all(func(p: StringName) -> bool: return p == ABAJO)
	_cerrar(rep)
	if n < 5 or not todos_abajo:
		return "la cruceta mantenida 1 s debe repetir hacia abajo, dio %d pasos" % n
	return ""


## Un toque de cruceta = un paso; cruceta y stick a la vez no dan dobles.
func test_cruceta_y_stick_sin_dobles(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	rep.pulsar_cruceta(0, JOY_BUTTON_DPAD_UP, true, 10.0)
	_mover(rep, 10.01, -1.0)
	rep.pulsar_cruceta(0, JOY_BUTTON_DPAD_UP, false, 10.05)
	_mover(rep, 10.06, 0.0)
	rep.tic(10.3)
	var pasos: Array[StringName] = rep.pasos.duplicate()
	_cerrar(rep)
	if pasos != [ARRIBA]:
		return "cruceta + stick a la vez hacia arriba debe dar UN paso, dio %s" % [pasos]
	return ""


## Sin foco de interfaz (en vuelo) no hace nada: el stick es para pilotar.
func test_sin_foco_no_interviene(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	rep.forzar_activo = false
	var foco: Control = arbol.root.gui_get_focus_owner()
	if foco != null:
		foco.release_focus()
	_mover(rep, 10.0, 1.0)
	rep.pulsar_cruceta(0, JOY_BUTTON_DPAD_UP, true, 10.0)
	rep.tic(12.0)
	var n: int = rep.pasos.size()
	_cerrar(rep)
	if n != 0:
		return "sin foco no debe navegar, dio %d pasos" % n
	return ""


## Revisión Codex: se abre la pausa con el stick ya inclinado (pilotando): el foco no se mueve solo; cuenta cuando el stick
## vuelve al centro y se empuja otra vez.
func test_abrir_menu_con_stick_inclinado_no_mueve_el_foco(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	rep.forzar_activo = false
	var foco: Control = arbol.root.gui_get_focus_owner()
	if foco != null:
		foco.release_focus()
	_mover(rep, 10.0, 1.0)
	rep.tic(10.2)
	rep.forzar_activo = true
	rep.tic(10.5)
	rep.tic(11.5)
	var sin_pasos: bool = rep.pasos.is_empty()
	_mover(rep, 11.6, 0.0)
	_mover(rep, 11.8, 1.0)
	var pasos: Array[StringName] = rep.pasos.duplicate()
	_cerrar(rep)
	if not sin_pasos:
		return "con el stick inclinado al abrir el menú el foco se movió solo"
	if pasos != [ABAJO]:
		return "tras volver al centro, un empujón debe dar un paso, dio %s" % [pasos]
	return ""


## Revisión Codex: soltar la cruceta de un segundo mando no corta la repetición del primero.
func test_cruceta_de_otro_mando_no_corta_la_repeticion(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	rep.pulsar_cruceta(0, JOY_BUTTON_DPAD_DOWN, true, 10.0)
	rep.pulsar_cruceta(1, JOY_BUTTON_DPAD_DOWN, true, 10.1)
	rep.pulsar_cruceta(1, JOY_BUTTON_DPAD_DOWN, false, 10.15)
	var t: float = 10.15
	while t < 11.0:
		t += 0.016
		rep.tic(t)
	var n: int = rep.pasos.size()
	_cerrar(rep)
	if n < 5:
		return "la cruceta del segundo mando cortó la repetición del primero: %d pasos" % n
	return ""


## Revisión Codex (2.ª): pausa abierta con el stick inclinado, un toque de cruceta y soltarla: el stick (que aún no volvió
## al centro) no toma el control.
func test_soltar_cruceta_no_despierta_el_stick_inclinado(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	rep.forzar_activo = false
	var foco: Control = arbol.root.gui_get_focus_owner()
	if foco != null:
		foco.release_focus()
	_mover(rep, 10.0, 1.0)
	rep.tic(10.1)
	rep.forzar_activo = true
	rep.pulsar_cruceta(0, JOY_BUTTON_DPAD_DOWN, true, 10.2)
	rep.pulsar_cruceta(0, JOY_BUTTON_DPAD_DOWN, false, 10.25)
	var t: float = 10.25
	while t < 11.5:
		t += 0.016
		rep.tic(t)
	var pasos: Array[StringName] = rep.pasos.duplicate()
	_cerrar(rep)
	if pasos != [ABAJO]:
		return "un toque de cruceta con el stick inclinado debe dar UN paso, dio %d" % pasos.size()
	return ""


## Revisión Codex (2.ª): conectar o desconectar otro mando no corta la cruceta que se mantiene en el primero.
func test_conectar_otro_mando_no_corta_la_cruceta(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	rep.pulsar_cruceta(0, JOY_BUTTON_DPAD_DOWN, true, 10.0)
	rep.al_conectar(1, true)
	rep.al_conectar(1, false)
	var t: float = 10.0
	while t < 11.0:
		t += 0.016
		rep.tic(t)
	var n: int = rep.pasos.size()
	_cerrar(rep)
	if n < 5:
		return "conectar otro mando cortó la repetición de la cruceta: %d pasos" % n
	return ""


## Revisión Codex (3.ª): centrar el stick mientras la cruceta manda también cuenta como "volver al centro".
func test_centrar_con_la_cruceta_pulsada_cuenta(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	rep.forzar_activo = false
	var foco: Control = arbol.root.gui_get_focus_owner()
	if foco != null:
		foco.release_focus()
	_mover(rep, 10.0, 1.0)
	rep.tic(10.1)
	rep.forzar_activo = true
	rep.pulsar_cruceta(0, JOY_BUTTON_DPAD_UP, true, 10.2)
	_mover(rep, 10.3, 0.0)
	_mover(rep, 10.4, 1.0)
	rep.pulsar_cruceta(0, JOY_BUTTON_DPAD_UP, false, 10.5)
	rep.tic(10.55)
	rep.tic(10.7)
	var pasos: Array[StringName] = rep.pasos.duplicate()
	_cerrar(rep)
	if pasos != [ARRIBA, ABAJO]:
		return "tras centrar con la cruceta pulsada, el stick debe navegar al soltarla: %s" % [pasos]
	return ""


## Revisión Codex (4.ª): el primer empujón de otro mando navega aunque el anterior estuviera inclinado al abrir el menú.
func test_otro_mando_no_hereda_la_espera_de_centrado(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	rep.forzar_activo = false
	var foco: Control = arbol.root.gui_get_focus_owner()
	if foco != null:
		foco.release_focus()
	_mover(rep, 10.0, 1.0, 0.0, 0)
	rep.tic(10.1)
	rep.forzar_activo = true
	rep.tic(10.2)
	_mover(rep, 10.3, -1.0, 0.0, 1)
	var pasos: Array[StringName] = rep.pasos.duplicate()
	_cerrar(rep)
	if pasos != [ARRIBA]:
		return "el empujón del segundo mando debe dar un paso, dio %s" % [pasos]
	return ""


## Revisión Codex (7.ª): soltar la cruceta no arma la ventana de rebote: un empujón contrario del stick enseguida cuenta.
func test_soltar_cruceta_no_arma_el_rebote(arbol: SceneTree) -> String:
	var rep: RepetidorStick = _nuevo(arbol)
	rep.pulsar_cruceta(0, JOY_BUTTON_DPAD_DOWN, true, 10.0)
	rep.pulsar_cruceta(0, JOY_BUTTON_DPAD_DOWN, false, 10.05)
	_mover(rep, 10.09, -1.0, 0.0, 1)
	var pasos: Array[StringName] = rep.pasos.duplicate()
	_cerrar(rep)
	if pasos != [ABAJO, ARRIBA]:
		return "el empujón arriba tras soltar la cruceta abajo debe contar, dio %s" % [pasos]
	return ""
