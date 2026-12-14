class_name Foco
extends Node
## v1.2 · FOCO: cámara lenta sutil mientras el jugador mantiene el botón de fijar misiles. v1.4: basta con que haya enemigos
## vivos (no hace falta un blanco en el cono), el medidor apenas espera y se recarga rápido (más con enemigos cerca y con
## cada derribo), hay tutorial la primera vez y el HUD lo enseña siempre con su botón (MedidorFoco).
## Hijo de la nave. Lee SOLO el ControlFuente de la nave (misil mantenido) y su Fijacion; no toca Input.
## - Medidor (DatosFoco): se gasta mientras está activo, espera `RETARDO` s al soltar y se recarga; si se agota no se
##   vuelve a entrar hasta recuperar `REENTRADA`.
## - Engine.time_scale suavizado a DatosFoco.ESCALA_MIN × intensidad, tinte de pantalla (EfectosPantalla.foco_nivel) y
##   sonido amortiguado (Sonido.amortiguar). La intensidad sale de Ajustes (0 = apagado: sin efecto alguno).
## - La escala SIEMPRE se restaura: al pausar, morir, terminar la misión, abrir la tienda, salir del árbol o apagar la opción
##   (en el acto, sin suavizar). Respeta el hit-stop y la cámara lenta de remate de Efectos (no los pisa).
## - El bot no lo usa (su balance no cambia) salvo que se fuerce con `forzar`. En headless la lógica corre pero el tiempo
##   real del motor no se toca (`aplica_tiempo`).

signal agotado()

var nave: Nave = null
## 0 a 1: lo que queda en el medidor.
var medidor: float = 1.0
## Está activo ahora (el jugador mantiene la fijación y queda medidor).
var activo: bool = false
## Escala de tiempo que le toca ahora (1 = normal).
var escala: float = 1.0
## Agotado: espera a recuperar DatosFoco.REENTRADA para volver a entrar.
var bloqueado: bool = false
## true = actúa como si el jugador mantuviera la fijación (hook público para el bot / las pruebas).
var forzar: bool = false
## true = el bot también puede usarlo (por defecto no: sus tiempos son la referencia de balance).
var permitir_bot: bool = false
## false = no toca Engine.time_scale, el tinte ni el sonido (headless, pruebas de lógica).
var aplica_tiempo: bool = true
## Fuerza del efecto 0..1 (suavizada): la leen el tinte y el sonido.
var nivel: float = 0.0
## Segundos totales con el foco activo (lo registran las pruebas y el bot).
var tiempo_activo: float = 0.0
## v1.2 · OVERSHOOT: cámara lenta breve (`pulso`) que usa esta misma escala de tiempo SIN gastar el medidor: segundos
## reales que le quedan y escala mínima pedida.
var pulso_t: float = 0.0
var _pulso_escala: float = 1.0
var _retardo: float = 0.0
var _escrito: float = 1.0
var _nivel_enviado: float = 0.0
## v1.4: factor de recarga (1 = base; sube con enemigos cerca) y reloj del conteo de enemigos.
var factor_recarga: float = 1.0
var _conteo_t: float = 0.0
## v1.4 · Tutorial: segundos que le quedan al aviso del HUD, veces mostrado y pausa hasta el siguiente.
var tutorial_t: float = 0.0
var tutoriales_mostrados: int = 0
## true = no enseña el tutorial (pruebas). El bot nunca lo ve.
var sin_tutorial: bool = false
var _tutorial_pausa: float = 0.0
var _uso_tutorial: float = 0.0
var _activo_prev: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	aplica_tiempo = not Efectos.es_headless()
	Eventos.enemigo_destruido.connect(_al_derribo)


func _exit_tree() -> void:
	liberar()


## ¿Hay intensidad > 0 en Opciones? (0 = apagado).
static func intensidad() -> float:
	return Ajustes.foco_intensidad()


func _process(delta: float) -> void:
	# `delta` ya viene escalado por Engine.time_scale: el medidor corre en tiempo real.
	var dt_real: float = delta / maxf(Engine.time_scale, 0.05) if Engine.time_scale < 0.99 else delta
	if _debe_soltar():
		liberar()
		return
	_contar_enemigos(dt_real)
	avanzar(dt_real, _quiere())
	_tutorial(dt_real)
	if activo != _activo_prev:
		_activo_prev = activo
		Eventos.foco_cambio.emit(activo)
	_aplicar()


## Motivos para soltar el foco en el acto (sin suavizar): pausa, nave caída, misión terminada, tienda abierta.
func _debe_soltar() -> bool:
	if nave == null or not is_instance_valid(nave) or not nave.activa:
		return true
	if is_inside_tree() and get_tree().paused:
		return true
	var m: Mision = nave.mision
	if m != null and (m.finalizada or m.tienda_actual != null):
		return true
	return intensidad() <= 0.0


## ¿El jugador pide el foco ahora? (fijación mantenida con algo que fijar, o `forzar`).
func _quiere() -> bool:
	if nave == null or not is_instance_valid(nave) or nave.control == null:
		return false
	if nave.control is ControlBot and not permitir_bot and not forzar:
		return false
	if forzar:
		return true
	if not nave.control.misil:
		return false
	var fij: Fijacion = nave.fijacion
	if not fij.blancos.is_empty() or (fij.blanco_cola != null and is_instance_valid(fij.blanco_cola)):
		return true
	if DatosFoco.REQUIERE_BLANCO:
		return false
	# v1.4: basta mantener el botón con algún enemigo vivo en la misión.
	return not DatosFoco.REQUIERE_ENEMIGOS or (nave.mision != null and not nave.mision.enemigos.is_empty())


## v1.4: cada RECARGA_CONTEO s cuenta los enemigos cercanos (un recorrido): con más enemigos, el medidor se recarga antes.
func _contar_enemigos(dt: float) -> void:
	_conteo_t -= dt
	if _conteo_t > 0.0:
		return
	_conteo_t = DatosFoco.RECARGA_CONTEO
	factor_recarga = factor_por_enemigos(enemigos_cerca(DatosFoco.RECARGA_RADIO))


func enemigos_cerca(radio: float) -> int:
	if nave == null or not is_instance_valid(nave) or nave.mision == null:
		return 0
	var cerca: int = 0
	var r2: float = radio * radio
	for e: Enemigo in nave.mision.enemigos:
		if is_instance_valid(e) and e.vivo() and e.global_position.distance_squared_to(nave.global_position) <= r2:
			cerca += 1
	return cerca


static func factor_por_enemigos(cerca: int) -> float:
	return minf(DatosFoco.RECARGA_FACTOR_MAX, 1.0 + DatosFoco.RECARGA_POR_ENEMIGO * float(cerca))


## v1.4: cada derribo del jugador devuelve parte del medidor.
func _al_derribo(_enemigo: Node3D, por_jugador: bool) -> void:
	if por_jugador:
		cargar(DatosFoco.RECARGA_DERRIBO)


func cargar(fraccion: float) -> void:
	medidor = minf(1.0, medidor + maxf(0.0, fraccion))


## v1.4 · Tutorial "MANTÉN [fijar]: CÁMARA LENTA" (DatosFoco): con un jugador humano y un enemigo cerca, hasta que la usa.
func _tutorial(dt: float) -> void:
	tutorial_t = maxf(0.0, tutorial_t - dt)
	if sin_tutorial or nave == null or nave.control == null or nave.control is ControlBot or tutorial_visto():
		tutorial_t = 0.0
		return
	if activo:
		_uso_tutorial += dt
		if _uso_tutorial >= DatosFoco.TUTORIAL_USO:
			tutorial_t = 0.0
			marcar_tutorial()
		return
	_tutorial_pausa = maxf(0.0, _tutorial_pausa - dt)
	if tutorial_t > 0.0 or _tutorial_pausa > 0.0 or enemigos_cerca(DatosFoco.TUTORIAL_DISTANCIA) == 0:
		return
	tutorial_t = DatosFoco.TUTORIAL_T
	_tutorial_pausa = DatosFoco.TUTORIAL_T + DatosFoco.TUTORIAL_PAUSA
	tutoriales_mostrados += 1
	Sonido.efecto(&"hud_foco")
	if tutoriales_mostrados >= DatosFoco.TUTORIAL_VECES:
		marcar_tutorial()


static func tutorial_visto() -> bool:
	var vistos: Variant = Guardado.datos.get("tutoriales", {})
	return vistos is Dictionary and bool((vistos as Dictionary).get(DatosFoco.TUTORIAL_CLAVE, false))


static func marcar_tutorial() -> void:
	var vistos: Variant = Guardado.datos.get("tutoriales", {})
	var tabla: Dictionary = vistos if vistos is Dictionary else {}
	tabla[DatosFoco.TUTORIAL_CLAVE] = true
	Guardado.datos["tutoriales"] = tabla
	Guardado.guardar()


## Un paso de `dt` segundos REALES: gasta o recarga el medidor y suaviza el nivel y la escala. Pública para las pruebas.
func avanzar(dt: float, quiere: bool) -> void:
	var fuerza: float = intensidad()
	if bloqueado and medidor >= DatosFoco.REENTRADA:
		bloqueado = false
	activo = quiere and fuerza > 0.0 and not bloqueado and medidor > 0.0
	if activo:
		medidor = maxf(0.0, medidor - dt / DatosFoco.DURACION)
		tiempo_activo += dt
		_retardo = DatosFoco.RETARDO
		if medidor <= 0.0:
			bloqueado = true
			activo = false
			agotado.emit()
	else:
		_retardo = maxf(0.0, _retardo - dt)
		if _retardo <= 0.0:
			medidor = minf(1.0, medidor + dt / DatosFoco.RECARGA * factor_recarga)
	var ritmo: float = DatosFoco.SUAVE_ENTRADA if activo else DatosFoco.SUAVE_SALIDA
	var objetivo: float = 1.0 if activo else 0.0
	nivel = lerpf(nivel, objetivo, 1.0 - exp(-ritmo * dt))
	if not activo and nivel < 0.004:
		nivel = 0.0
	escala = 1.0 - (1.0 - DatosFoco.ESCALA_MIN) * fuerza * nivel
	if nivel == 0.0:
		escala = 1.0
	if pulso_t > 0.0:
		pulso_t = maxf(0.0, pulso_t - dt)
		# Sale suave en el último cuarto del pulso. Con el foco apagado en Accesibilidad (fuerza 0) no hay pulso.
		var salida: float = clampf(pulso_t / maxf(DatosOvershoot.LENTA_T * 0.25, 0.01), 0.0, 1.0)
		escala = minf(escala, 1.0 - (1.0 - _pulso_escala) * fuerza * salida)


## v1.2 · OVERSHOOT: cámara lenta breve de `segundos` reales a `escala_min` (por la intensidad del foco de Opciones), sin
## tocar el medidor. El bot no la usa (no es un jugador) salvo con `permitir_bot`.
func pulso(escala_min: float, segundos: float) -> void:
	if intensidad() <= 0.0:
		return
	if nave != null and is_instance_valid(nave) and nave.control is ControlBot and not permitir_bot:
		return
	pulso_t = maxf(pulso_t, segundos)
	_pulso_escala = clampf(escala_min, 0.2, 1.0)


## Suelta el foco YA: escala 1, sin tinte ni sonido amortiguado. Idempotente.
func liberar() -> void:
	activo = false
	nivel = 0.0
	escala = 1.0
	pulso_t = 0.0
	_retardo = maxf(_retardo, 0.0)
	_aplicar()


## Escribe el efecto en el motor (tiempo, tinte y sonido). No pisa un hit-stop ni una cámara lenta de remate en curso.
func _aplicar() -> void:
	if not aplica_tiempo:
		return
	if absf(nivel - _nivel_enviado) > 0.003 or (nivel == 0.0 and _nivel_enviado != 0.0):
		_nivel_enviado = nivel
		EfectosPantalla.foco_nivel = nivel * (0.5 if Ajustes.reducir_destellos() else 1.0) * intensidad() if nivel > 0.0 else 0.0
		Sonido.amortiguar(nivel * intensidad())
	if escala == 1.0 and _escrito == 1.0:
		return
	if int(Efectos.get(&"_escala_hasta_us")) > 0:
		return
	Engine.time_scale = escala
	_escrito = escala
