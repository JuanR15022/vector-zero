class_name ControlBot
extends ControlFuente
## Bot que produce las mismas entradas que el jugador (ARQUITECTURA §9).
## Raíl: esquiva obstáculos con barridos de esfera hacia delante y se alinea con el enemigo más cercano por delante.
## En una bifurcación va al portal del lado `lado_bifurcacion` (o al de la rama con Núcleos en la ruta "explorar").
## Libre: sigue la ruta de waypoints del tramo (datos de la misión: puntos, blancos a destruir, Núcleos) y se desvía
## para pelear con los enemigos cercanos; sin ruta persigue al enemigo con mejor puntuación (distancia x ángulo)
## apuntando al punto de intercepción (también las partes atacables del jefe). Evita rocas, vuelve hacia el centro
## cerca del límite, usa turbo/freno/vuelta en U, barrel roll ante balas y misiles, y fija y lanza misiles.
## Fase 3A: prioriza por `Enemigo.prioridad_bot()` (proyectiles interceptables primero, partes de jefe antes que el
## núcleo, minas al final), evita blancos tras un escudo frontal (y flanquea al Portador antes de romperle el escudo),
## se aparta de rayos (guía o encendidos) con giro + turbo y barrel roll si lo van a tocar, hace barrel roll ante
## anillos de energía, vence las ondas gravitatorias con turbo y se aparta de las embestidas de jefe.

const DECISION_HZ: float = 20.0
const RAIL_ALCANCE: float = 120.0
const RADIO_SONDA: float = 3.4
const GANANCIA: float = 3.5
## Con ruta pendiente solo se desvía por enemigos a menos de esto (m).
const ENFRENTAR: float = 230.0
## Un waypoint se da por alcanzado a esta distancia; un paso que tarda más de PASO_MAX s se salta.
const PASO_RADIO: float = 40.0
const PASO_MAX: float = 60.0
## Pasado este tiempo en un mismo paso, solo combate lo que esté a menos de FOCO_CERCA m (y los proyectiles).
const FOCO_RUTA: float = 15.0
const FOCO_CERCA: float = 70.0
## v1.4 · En una rama-túnel del corredor solo ataca lo que tiene delante (cono, rad) y a menos de esto (m).
const TUNEL_CONO: float = 0.45
const TUNEL_ALCANCE: float = 320.0
## v1.4 · Recuperación en el corredor: sin avanzar RECUPERAR_AVANCE m en RECUPERAR_TRAS s, vuelve al eje RECUPERAR_ATRAS m
## por detrás del progreso (como mucho RECUPERAR_DURA s) y retoma la ruta.
const RECUPERAR_AVANCE: float = 30.0
const RECUPERAR_TRAS: float = 25.0
const RECUPERAR_ATRAS: float = 150.0
const RECUPERAR_DURA: float = 12.0
## Distancia del raíl a la que se prepara para la bifurcación y alcance para ir a por un Núcleo en el corredor.
const BIFURCACION_PREPARAR: float = 380.0
const NUCLEO_RAIL: float = 260.0
## Distancia máxima de tiro contra un blanco fijo (el láser llega a 260 m).
const TIRO_FIJO: float = 235.0
## Peligros: distancia a un rayo / al borde de un anillo a la que reacciona, y a una embestida de jefe.
const RAYO_APARTARSE: float = 32.0
const RAYO_ROLL: float = 12.0
## En raíl, metros que se aparta de lado ante un rayo.
const RAYO_LADO_RAIL: float = 14.0
const ONDA_ROLL: float = 14.0
const ONDA_SALIR: float = 110.0
const MISIL_HUIR: float = 170.0
## Distancia a la que se atiende (derriba) un proyectil interceptable.
const ORBE_CAZAR: float = 140.0
const ORBE_CONO: float = 0.6
## Barrel roll ante un misil que llegará en menos de MISIL_TIEMPO s (los i-frames duran 0,36 s) o una bala que pasará a
## menos de BALA_ROCE m en menos de BALA_TIEMPO s. MISIL_ROCE se suma a la proximidad del misil.
## Bomba EMP: enemigos por delante (alcance m y cono rad) para lanzarla; con EMP_GRUPO o más se lanza siempre.
const EMP_ALCANCE: float = 110.0
const EMP_CONO: float = 0.35
const EMP_GRUPO: int = 3
const MISIL_TIEMPO: float = 0.24
const MISIL_ROCE: float = 3.0
const BALA_TIEMPO: float = 0.22
const BALA_ROCE: float = 3.2
## Kamikaze en raíl: factor de distancia al elegir blanco (menor = antes), margen sobre su radio de explosión, segundos
## de anticipo y metros que se aparta de lado.
const KAMIKAZE_PRIORIDAD: float = 0.4
const KAMIKAZE_ROCE: float = 4.0
const KAMIKAZE_TIEMPO: float = 0.9
const KAMIKAZE_LADO: float = 14.0
## Límite de la zona libre: segundos de anticipo, fracción a la que vuelve al centro y a la que manda sobre la evasión.
const LIMITE_ANTICIPO: float = 1.6
const LIMITE_VOLVER: float = 0.8
const LIMITE_URGENTE: float = 0.97
## Contra partes de jefe se aparta antes (son grandes y el jefe puede arrastrar o embestir).
const ROMPER_JEFE: float = 55.0
const EMBESTIDA_APARTARSE: float = 140.0
## Segundos que intenta flanquear un escudo frontal antes de romperlo de frente; distancia detrás a la que va.
const FLANQUEO_MAX: float = 4.0
const FLANQUEO_DISTANCIA: float = 90.0
## v1.2 · Ariete: su placa no se rompe (el láser rebota), así que lo flanquea más tiempo antes de rendirse; y se aparta
## de su embestida a esta distancia (m), con este margen sobre su radio de choque (m) y estos segundos de anticipo.
const FLANQUEO_MAX_ARIETE: float = 5.0
const ARIETE_APARTARSE: float = 220.0
const ARIETE_ROCE: float = 9.0
const ARIETE_TIEMPO: float = 2.0
const BENGALA_DISTANCIA: float = 95.0
const BENGALA_TIEMPO: float = 1.15
const COLA_DISTANCIA: float = 80.0

## "normal" o "explorar" (secretos y coleccionables).
## v1.1 · Pasajes estrechos (solo con `usar_pasajes` o la ruta "pasajes"): si lo persigue alguien a quien lo estrecho
## le cuesta (conviene_pasaje) y tiene cerca la boca de un pasaje, lo cruza (aproximación alineada a
## PASAJE_ENTRADA m y al doble, boca, otra boca y salida) y no repite hasta pasados PASAJE_ESPERA s. Con la ruta
## "pasajes" (pista de persecución) hace de señuelo: no dispara y cruza los pasajes uno tras otro.
const PASAJE_ALCANCE: float = 340.0
const PASAJE_ENTRADA: float = 80.0
const PASAJE_LLEGADA: float = 26.0
const PASAJE_ESPERA: float = 14.0
const PASAJE_ESPERA_SENUELO: float = 0.5
const PASAJE_TIEMPO_MAX: float = 16.0
const PASAJE_CONO: float = 1.3

var ruta: StringName = &"normal"
## true = el bot de campaña también se mete por los pasajes estrechos cuando le conviene (`--con-pasajes`). Por defecto
## no: en las misiones juega como en la v1 (sus tiempos y muertes son la referencia de balance) y los pasajes se
## ejercitan en la pista de persecución (ruta "pasajes"). Con el desvío activo m6 pasaba de ~1000 a ~1500 s de juego y
## 4 de 20 partidas agotaban tiempo_max_bot.
var usar_pasajes: bool = false
## Portal de las bifurcaciones: -1 izquierdo, 1 derecho.
var lado_bifurcacion: int = -1
## v1.4: veces que se atascó en un corredor y volvió al eje para reintentar (informe del bot).
var recuperaciones: int = 0
var _atasco_d: float = -INF
var _atasco_t: float = 0.0
var _recuperar_t: float = 0.0
var _ruta_decidida: bool = false

var _reloj: float = 0.0
var _blanco: Enemigo = null
var _objetivo_rail: Vector2 = Vector2.ZERO
var _esquive: float = 0.0
var _evasion: Vector3 = Vector3.ZERO
var _evasion_t: float = 0.0
var _romper_t: float = 0.0
var _misil_t: float = 0.0
var _misil_espera: float = 0.0
var _vuelta_espera: float = 0.0
var _barrel_espera: float = 0.0
var _lado: int = 1
var _tramo_ruta: Tramo = null
var _pasos: Array[Dictionary] = []
var _paso: int = 0
var _paso_t: float = 0.0
var _destino: Vector3 = Vector3.INF
var _fijo: BlancoFijo = null
var _protegido: bool = false
var _flanqueo_t: float = 0.0
var _flanqueo_blanco: Enemigo = null
var _flanqueo_lado: float = 1.0
var _visitados: Array[Comerciante] = []
var _consulta: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
var _rayo: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
## Pasajes estrechos cruzados enteros (informe del bot).
var pasajes_cruzados: int = 0
var _pasaje_puntos: Array[Vector3] = []
var _pasaje_fase: int = 0
var _pasaje_t: float = 0.0
var _pasaje_espera: float = 0.0
var _pasaje_turno: int = 0
## v1.2 · Destructible que le estorba en línea recta y que decidió romper a tiros (null = ninguno) y cuántos disparó.
var _rompiendo: Destructible = null
var destructibles_disparados: int = 0
## v1.2 · OVERSHOOT: con un perseguidor a la cola en la franja perfecta frena (una de cada DatosOvershoot.BOT_CADA
## ventanas, para que sea "a veces"), mantiene el freno BOT_FRENO_T s y espera BOT_ESPERA s. Con la ruta "overshoot"
## (pista de persecución de QA) lo intenta en todas. Contadores para el informe.
var overshoot_frenazos: int = 0
var _freno_overshoot: float = 0.0
var _overshoot_espera: float = 0.0
var _overshoot_ventanas: int = 0
var _overshoot_ultimo: int = 0
## v1.4 · SOBREVUELO y SIGILO (DatosSigilo BOT_*): sobrevuela para apuntar a un blanco fijo (con tope de tiempo) y, con el
## escudo a cero y el casco bajo, busca cobertura cerca, se esconde hasta recuperar escudo y sale. Contadores para el informe.
var sobrevuelos: int = 0
var escondidas: int = 0
var _hover_fijo_t: float = 0.0
var _hover_espera: float = 0.0
var _hover_fijo: bool = false
var _cobertura: Vector3 = Vector3.INF
var _cobertura_t: float = 0.0
var _cobertura_espera: float = 0.0
## v1.4 · freno libre: reserva con la que el bot dosifica turbo y freno como con la barra compartida de la v1.3 (ver
## _dosificar_freno): sin ella frenaba sin parar cerca de los blancos y era presa fácil de rayos y torretas (m3: 0 -> 4
## muertes; el jefe 3 no caía).
var _freno_reserva: float = 1.0
var _freno_agotado: bool = false
var _freno_pausa: float = 0.0
var _vuelta_prev: bool = false


func _ready() -> void:
	var sonda: SphereShape3D = SphereShape3D.new()
	sonda.radius = RADIO_SONDA
	_consulta.shape = sonda
	_consulta.collision_mask = Capas.OBSTACULOS
	_rayo.collision_mask = Capas.OBSTACULOS


func actualizar(delta: float, nave: Nave) -> void:
	_reloj -= delta
	_esquive -= delta
	_evasion_t -= delta
	_romper_t -= delta
	_misil_espera -= delta
	_vuelta_espera -= delta
	_barrel_espera -= delta
	_pasaje_espera -= delta
	_hover_espera -= delta
	_cobertura_espera -= delta
	_paso_t += delta
	if nave.mision == null:
		return
	if _reloj <= 0.0:
		_reloj = 1.0 / DECISION_HZ
		if nave.vuelo.modo == Vuelo.RAIL and nave.carril != null:
			_decidir_rail(nave)
		else:
			_decidir_libre(nave)
		_decidir_defensa(nave)
		# v1.4: si la defensa pide turbo (misil encima) estando en sobrevuelo, suelta el freno y sale (freno + turbo solo
		# avanzaría a paso lento, hacia lo que tenga delante).
		if turbo and freno and freno_presion >= DatosFreno.HOVER_PRESION:
			freno = false
		if not senuelo():
			_decidir_emp(nave)
			_decidir_misil(1.0 / DECISION_HZ, nave)
	if nave.vuelo.modo == Vuelo.RAIL and nave.carril != null:
		ejes = ((_objetivo_rail - nave.vuelo.pos_rail) / 4.0).limit_length(1.0)
		ejes.x = clampf(ejes.x - nave.vuelo.sesgo, -1.0, 1.0)
	else:
		_dirigir_libre(nave)
	if nave.vuelo.modo == Vuelo.LIBRE:
		_dosificar_freno(delta, nave)
	_decidir_overshoot(delta, nave)


## v1.4 · freno libre: el bot sigue pilotando como si turbo y freno compartieran la barra de la v1.3 (misma cuenta, con los
## números de la nave: el freno gasta `freno_gasto`, el turbo `turbo_gasto`, espera, recarga y bloqueo hasta el mínimo; la
## vuelta en U también la gasta). Así su balance de referencia no cambia con el freno libre del jugador. El freno a fondo del
## sobrevuelo (freno_presion 1) y el frenazo de overshoot no pasan por aquí.
func _dosificar_freno(delta: float, nave: Nave) -> void:
	var datos: Dictionary = nave.datos
	if _freno_agotado and _freno_reserva >= float(datos["turbo_minimo"]):
		_freno_agotado = false
	# La vuelta en U también pedía barra: sin reserva suficiente no la pide.
	if vuelta and _freno_reserva < float(datos["vuelta_turbo"]):
		vuelta = false
	var en_vuelta: bool = nave.vuelo.en_vuelta()
	if en_vuelta and not _vuelta_prev:
		_freno_reserva = maxf(0.0, _freno_reserva - float(datos["vuelta_turbo"]))
		_freno_pausa = float(datos["turbo_espera"])
	_vuelta_prev = en_vuelta
	if freno and freno_presion >= DatosFreno.HOVER_PRESION:
		return
	var puede: bool = not _freno_agotado and _freno_reserva > 0.0
	var con_turbo: bool = turbo and not freno and puede
	var con_freno: bool = freno and not turbo and puede
	if con_turbo or con_freno:
		var gasto: float = float(datos["turbo_gasto"]) * nave.vuelo.factor_gasto_turbo if con_turbo else float(datos["freno_gasto"])
		_freno_reserva = maxf(0.0, _freno_reserva - gasto * delta)
		_freno_pausa = float(datos["turbo_espera"])
		if _freno_reserva <= 0.0:
			_freno_agotado = true
			con_turbo = false
			con_freno = false
	else:
		_freno_pausa = maxf(0.0, _freno_pausa - delta)
		if _freno_pausa <= 0.0:
			_freno_reserva = minf(1.0, _freno_reserva + float(datos["turbo_recarga"]) * delta)
	turbo = con_turbo
	freno = con_freno


## Señuelo de la pista de persecución: no dispara y cruza los pasajes uno tras otro ("pasajes"; "overshoot" además frena
## en cada ventana perfecta para medir los overshoots por nivel).
func senuelo() -> bool:
	return ruta == &"pasajes" or ruta == &"overshoot"


## v1.2 · OVERSHOOT: frena para que el perseguidor se pase por delante (ver la cabecera de las variables).
func _decidir_overshoot(delta: float, nave: Nave) -> void:
	_overshoot_espera -= delta
	if _freno_overshoot > 0.0:
		_freno_overshoot -= delta
		freno = true
		turbo = false
		return
	if ruta == &"pasajes" or _overshoot_espera > 0.0 or nave.mision.overshoot == null:
		return
	var detector: Overshoot = nave.mision.overshoot
	if not detector.perfecta() or freno or nave.vuelo.freno_activo or not is_instance_valid(detector.perseguidor):
		return
	var id: int = detector.perseguidor.get_instance_id()
	if id == _overshoot_ultimo:
		return
	_overshoot_ultimo = id
	_overshoot_ventanas += 1
	if ruta != &"overshoot" and _overshoot_ventanas % DatosOvershoot.BOT_CADA != 0:
		return
	overshoot_frenazos += 1
	_freno_overshoot = DatosOvershoot.BOT_FRENO_T
	_overshoot_espera = DatosOvershoot.BOT_ESPERA
	freno = true
	turbo = false


# --- Raíl ------------------------------------------------------------------------------------------------------

func _decidir_rail(nave: Nave) -> void:
	var mision: Mision = nave.mision
	var marco: Transform3D = nave.carril.global_transform
	var inversa: Transform3D = marco.affine_inverse()
	var limite: Vector2 = Vector2(float(nave.datos["rail_ancho"]) - 2.0, float(nave.datos["rail_alto"]) - 2.0)
	var deseado: Vector2 = Vector2.ZERO
	_blanco = null
	var mejor: float = 450.0
	for enemigo: Enemigo in mision.enemigos:
		if not is_instance_valid(enemigo) or not enemigo.atacable():
			continue
		var local: Vector3 = inversa * enemigo.global_position
		if local.z > -25.0:
			continue
		var distancia: float = -local.z
		# Un Kamikaze que viene encima va primero (como lo haría un piloto: explota a 10 m).
		if enemigo is EnemigoKamikaze:
			distancia *= KAMIKAZE_PRIORIDAD
		if distancia < mejor:
			mejor = distancia
			_blanco = enemigo
			deseado = Vector2(local.x, local.y).clamp(-limite, limite)
	deseado = _rail_ruta(mision, inversa, limite, deseado)
	var frente: Vector3 = -marco.basis.z
	var espacio: PhysicsDirectSpaceState3D = nave.get_world_3d().direct_space_state
	if _esquive <= 0.0:
		_objetivo_rail = deseado
		if not _libre(espacio, nave.global_position, frente * RAIL_ALCANCE):
			_objetivo_rail = _hueco_rail(espacio, marco, nave.vuelo.pos_rail, deseado, limite)
			_esquive = 0.7
	elif not _libre(espacio, marco * Vector3(_objetivo_rail.x, _objetivo_rail.y, 0.0), frente * RAIL_ALCANCE):
		_objetivo_rail = _hueco_rail(espacio, marco, nave.vuelo.pos_rail, deseado, limite)
	_esquivar_kamikaze_rail(nave, inversa, limite)
	disparo = _blanco != null and nave.frente().angle_to(_blanco.global_position - nave.global_position) < 0.12
	turbo = false
	freno = false


## Raíl: si un Kamikaze va a pasar a menos de su radio de explosión en el próximo instante, se aparta de lado dentro
## del corredor (al lado contrario de donde viene) mientras le dispara.
func _esquivar_kamikaze_rail(nave: Nave, inversa: Transform3D, limite: Vector2) -> void:
	for enemigo: Enemigo in nave.mision.enemigos:
		if not enemigo is EnemigoKamikaze or not is_instance_valid(enemigo) or not enemigo.vivo():
			continue
		var roce: float = float(enemigo.datos["radio_explosion"]) + KAMIKAZE_ROCE
		if not _impacto_en(nave.global_position, enemigo.global_position, enemigo.velocidad_mundo - nave.velocidad_mundo,
				roce, KAMIKAZE_TIEMPO):
			continue
		var local: Vector3 = inversa * enemigo.global_position
		var lado: Vector2 = nave.vuelo.pos_rail - Vector2(local.x, local.y)
		if lado.length_squared() < 0.25:
			lado = Vector2.RIGHT if nave.vuelo.pos_rail.x <= 0.0 else Vector2.LEFT
		var destino: Vector2 = (nave.vuelo.pos_rail + lado.normalized() * KAMIKAZE_LADO).clamp(-limite, limite)
		# Contra el borde del corredor: cruza al otro lado.
		if destino.distance_to(nave.vuelo.pos_rail) < KAMIKAZE_LADO * 0.4:
			destino = (nave.vuelo.pos_rail - lado.normalized() * KAMIKAZE_LADO * 1.5).clamp(-limite, limite)
		_objetivo_rail = destino
		_esquive = 0.4
		return


## Busca en una rejilla del corredor el punto libre más cercano a la nave (y luego al deseado).
func _hueco_rail(espacio: PhysicsDirectSpaceState3D, marco: Transform3D, actual: Vector2, deseado: Vector2, limite: Vector2) -> Vector2:
	var mejor: Vector2 = actual
	var mejor_costo: float = INF
	var frente: Vector3 = -marco.basis.z
	for ix: int in range(-4, 5):
		for iy: int in range(-3, 4):
			var candidato: Vector2 = Vector2(float(ix) / 4.0 * limite.x, float(iy) / 3.0 * limite.y)
			var costo: float = candidato.distance_to(actual) + candidato.distance_to(deseado) * 0.3
			if costo >= mejor_costo:
				continue
			if _libre(espacio, marco * Vector3(candidato.x, candidato.y, 0.0), frente * RAIL_ALCANCE):
				mejor = candidato
				mejor_costo = costo
	return mejor


## Bifurcación (lado del portal) y, en la ruta "explorar", Núcleos que estén por delante en el corredor.
func _rail_ruta(mision: Mision, inversa: Transform3D, limite: Vector2, deseado: Vector2) -> Vector2:
	var tramo_rail: TramoRail = mision.tramo_actual as TramoRail
	if tramo_rail == null:
		return deseado
	if tramo_rail.falta_decision() < BIFURCACION_PREPARAR:
		var lado: int = lado_bifurcacion
		if ruta == &"explorar" and tramo_rail.lado_con_coleccionables() != 0:
			lado = tramo_rail.lado_con_coleccionables()
		return Vector2(float(lado) * TramoRail.PORTAL_LADO, 0.0)
	if ruta == &"explorar":
		for coleccionable: Coleccionable in mision.coleccionables:
			if coleccionable.recogido:
				continue
			var local: Vector3 = inversa * coleccionable.global_position
			if local.z < 0.0 and -local.z < NUCLEO_RAIL and absf(local.x) < limite.x * 2.0 and absf(local.y) < limite.y * 2.0:
				return Vector2(local.x, local.y).clamp(-limite, limite)
	return deseado


func _libre(espacio: PhysicsDirectSpaceState3D, desde: Vector3, movimiento: Vector3) -> bool:
	_consulta.transform = Transform3D(Basis.IDENTITY, desde)
	_consulta.motion = movimiento
	var fracciones: PackedFloat32Array = espacio.cast_motion(_consulta)
	return fracciones.size() < 1 or fracciones[0] >= 1.0


# --- Libre -----------------------------------------------------------------------------------------------------

## Ruta de waypoints del tramo libre: deja en `_destino` (y `_fijo` si hay que destruir un blanco) el paso pendiente.
func _actualizar_ruta(mision: Mision, nave: Nave) -> void:
	var tramo_libre: Tramo = mision.tramo_actual
	if tramo_libre != _tramo_ruta:
		_tramo_ruta = tramo_libre
		_pasos = tramo_libre.ruta_bot(ruta) if tramo_libre != null else ([] as Array[Dictionary])
		_paso = 0
		_paso_t = 0.0
		_atasco_d = -INF
		_atasco_t = 0.0
		_recuperar_t = 0.0
		_ruta_decidida = false
	# v1.4 · CORREDOR: si el progreso no avanza RECUPERAR_AVANCE m en RECUPERAR_TRAS s (p. ej. quedó por fuera de una
	# rama-túnel empujando contra la pared hacia puntos que están dentro), vuelve al eje un poco atrás y reintenta.
	var rail_libre: TramoRail = tramo_libre as TramoRail
	if rail_libre != null and rail_libre.es_corredor() and not _ruta_decidida and rail_libre.ruta_decidida():
		# El tramo decidió la bifurcación (quizá otra rama que la de su ruta): rehace la ruta por la rama elegida; los
		# puntos ya rebasados se saltan solos ("d_eje").
		_ruta_decidida = true
		_pasos = rail_libre.ruta_bot(ruta)
		_paso = 0
		_paso_t = 0.0
	if rail_libre != null and rail_libre.es_corredor():
		var paso_t: float = 1.0 / DECISION_HZ
		if rail_libre.distancia > _atasco_d + RECUPERAR_AVANCE:
			_atasco_d = rail_libre.distancia
			_atasco_t = 0.0
		elif _recuperar_t <= 0.0:
			_atasco_t += paso_t
			if _atasco_t >= RECUPERAR_TRAS:
				_atasco_t = 0.0
				_recuperar_t = RECUPERAR_DURA
				recuperaciones += 1
		if _recuperar_t > 0.0:
			_recuperar_t -= paso_t
			_destino = rail_libre.marco(maxf(rail_libre.distancia - RECUPERAR_ATRAS, 0.0)).origin
			_fijo = null
			_protegido = false
			if nave.global_position.distance_to(_destino) < PASO_RADIO:
				_recuperar_t = 0.0
			return
	_destino = Vector3.INF
	_fijo = null
	_protegido = false
	var arena: TramoArena = tramo_libre as TramoArena
	while _paso < _pasos.size():
		var paso: Dictionary = _pasos[_paso]
		var hecho: bool = _paso_t > PASO_MAX
		if paso.has("disparar"):
			var blanco_fijo: BlancoFijo = arena.blanco_por_id(paso["disparar"]) if arena != null else null
			if blanco_fijo == null:
				hecho = true
			else:
				_fijo = blanco_fijo
				_destino = blanco_fijo.global_position
				_protegido = not blanco_fijo.atacable()
		elif paso.has("coleccionable"):
			hecho = hecho or mision.coleccionable_pendiente(int(paso["coleccionable"])) == null
			_destino = paso["p"]
		else:
			hecho = hecho or nave.global_position.distance_to(paso["p"]) < float(paso.get("radio", PASO_RADIO))
			# v1.4 · CORREDOR: un punto del eje ya rebasado (el progreso del tramo lo pasó) no se vuelve a buscar: a
			# velocidad de crucero se pasaba de largo y daba vueltas hasta tocarlo.
			var rail_ruta: TramoRail = tramo_libre as TramoRail
			if paso.has("d_eje") and rail_ruta != null and rail_ruta.distancia >= float(paso["d_eje"]):
				hecho = true
			_destino = paso["p"]
		if not hecho:
			return
		_paso += 1
		_paso_t = 0.0
		_destino = Vector3.INF
		_fijo = null
		_protegido = false
	# Fase 9C: con la ruta hecha, pasa por el comerciante (modo extra, o la ruta "explorar" en campaña).
	var tienda: Comerciante = _comerciante_pendiente(mision, nave)
	if tienda != null:
		_destino = tienda.global_position
		return
	# Ruta terminada: el portal de salida si ya está abierto; si no, lo que quede del objetivo principal.
	if arena == null:
		return
	if arena.portal_activo:
		_destino = arena.salida().origin
		return
	for valor: Variant in arena.blancos.values():
		var resto: BlancoFijo = valor as BlancoFijo
		if is_instance_valid(resto) and resto.activo():
			_fijo = resto
			_destino = resto.global_position
			return


func _comerciante_pendiente(mision: Mision, nave: Nave) -> Comerciante:
	if mision.modo_extra == null and ruta != &"explorar":
		return null
	for comerciante: Comerciante in mision.comerciantes:
		if not is_instance_valid(comerciante) or comerciante in _visitados:
			continue
		if nave.global_position.distance_to(comerciante.global_position) < comerciante.radio * 0.8:
			_visitados.append(comerciante)
			continue
		if comerciante.quedan_ofertas():
			return comerciante
	return null


## Qué compraría un piloto con `creditos` (índices de `ofertas`, máximo DatosTienda.COMPRAS_BOT): reparación si el
## casco va mal, luego el arma de mayor rareza que mejore la equipada en su ranura (prefiere DatosRareza.PREFERENCIA_BOT)
## y, si sobra, una mejora temporal. Nunca pinturas (son de lucimiento).
static func elegir_compras(ofertas: Array[Dictionary], creditos: int, nave: Nave) -> Array[int]:
	var elegidas: Array[int] = []
	var ranuras: Array[StringName] = []
	var quedan: int = creditos
	var casco_bajo: bool = nave != null and nave.salud.vida < nave.salud.vida_max * 0.6
	var orden: Array[int] = []
	for i: int in range(ofertas.size()):
		orden.append(i)
	orden.sort_custom(func(a: int, b: int) -> bool: return _valor_oferta(ofertas[a], casco_bajo, nave) > _valor_oferta(ofertas[b], casco_bajo, nave))
	# Si hay un arma que mejora y aún no alcanza, ahorra: solo repara el casco si hace falta.
	var ahorrar: bool = false
	for oferta: Dictionary in ofertas:
		if StringName(oferta.get("tipo", &"")) == &"arma" and _valor_oferta(oferta, false, nave) > 0.0 \
				and int(oferta.get("precio", 0)) > creditos:
			ahorrar = true
	for i: int in orden:
		var oferta: Dictionary = ofertas[i]
		var valor: float = _valor_oferta(oferta, casco_bajo, nave)
		if elegidas.size() >= DatosTienda.COMPRAS_BOT or valor <= 0.0:
			break
		var precio: int = int(oferta.get("precio", 0))
		if bool(oferta.get("comprada", false)) or precio > quedan:
			continue
		if ahorrar and StringName(oferta.get("tipo", &"")) == &"suministro" and valor < 100.0:
			continue
		# Una sola arma por ranura (la mejor, que va primero): comprar otra la cambiaría por una peor.
		if StringName(oferta.get("tipo", &"")) == &"arma":
			var ranura: StringName = StringName(DatosRareza.arma(StringName(oferta["id"])).get("ranura", &"primaria"))
			if ranura in ranuras:
				continue
			ranuras.append(ranura)
		elegidas.append(i)
		quedan -= precio
	return elegidas


static func _valor_oferta(oferta: Dictionary, casco_bajo: bool, nave: Nave) -> float:
	var id: StringName = StringName(oferta.get("id", &""))
	match StringName(oferta.get("tipo", &"")):
		&"suministro":
			if id == &"recarga_casco":
				return 100.0 if casco_bajo else 5.0
			return 10.0 if id in [&"mejora_dano_temp", &"municion_total"] else 3.0
		&"arma":
			# El bot tira a los blancos fijos desde TIRO_FIJO m: un arma que no llega (escopeta, 145 m) le impide cumplir
			# el objetivo de la zona y la convierte en una espiral de muertes (B-029: m6 con escopeta, 19 muertes y sin terminar).
			if float(DatosRareza.arma(id).get("alcance", INF)) < TIRO_FIJO:
				return 0.0
			var ranura: StringName = StringName(DatosRareza.arma(id).get("ranura", &"primaria"))
			var actual: StringName = &"laser_estandar"
			if nave != null:
				actual = nave.armas.arma_id if ranura == &"primaria" else nave.arma_secundaria
			# Mejora si sube de rareza, o si a igual rareza reemplaza a la de serie (precio 0).
			var de_serie: bool = int(DatosRareza.arma(actual).get("precio", 0)) <= 0
			if DatosRareza.orden_rareza(id) < DatosRareza.orden_rareza(actual) \
					or (DatosRareza.orden_rareza(id) == DatosRareza.orden_rareza(actual) and not de_serie):
				return 0.0
			var pref: int = DatosRareza.PREFERENCIA_BOT.find(id)
			return 50.0 + float(DatosRareza.orden_rareza(id)) * 10.0 - float(maxi(pref, 0))
	return 0.0


func _decidir_libre(nave: Nave) -> void:
	var mision: Mision = nave.mision
	var frente: Vector3 = nave.frente()
	_actualizar_ruta(mision, nave)
	var con_ruta: bool = _destino != Vector3.INF and not _protegido
	# v1.4 · CORREDOR: como un piloto que tiene que llegar, no se da la vuelta por lo que queda atrás (salvo que se le
	# eche encima): en vuelo libre el tramo ya no lo arrastra hacia delante.
	var tramo_rail: TramoRail = mision.tramo_actual as TramoRail
	var corredor: bool = con_ruta and tramo_rail != null and tramo_rail.es_corredor()
	var ruta_dir: Vector3 = (_destino - nave.global_position).normalized() if con_ruta else Vector3.ZERO
	var tunel: bool = corredor and tramo_rail.en_tunel()
	_blanco = null
	var mejor: float = INF
	var enemigo_cerca: float = INF
	for enemigo: Enemigo in mision.enemigos:
		if not is_instance_valid(enemigo) or not enemigo.atacable():
			continue
		var hacia: Vector3 = enemigo.global_position - nave.global_position
		if enemigo.cuenta_sigilo():
			enemigo_cerca = minf(enemigo_cerca, hacia.length())
		# v1.2: un Bloqueador que le quita radar y fijación se ataca aunque quede lejos de la ruta.
		var urgente: bool = enemigo is EnemigoBloqueador and (enemigo as EnemigoBloqueador).interfiriendo()
		if con_ruta and hacia.length() > ENFRENTAR and not urgente:
			continue
		if corredor and hacia.dot(ruta_dir) < 0.0 and hacia.length() > FOCO_CERCA and not urgente:
			continue
		# En una rama-túnel no se persigue nada: solo lo que tiene delante y cerca (se dispara sin salirse del eje).
		if tunel and (frente.angle_to(hacia) > TUNEL_CONO or hacia.length() > TUNEL_ALCANCE):
			continue
		# Los proyectiles interceptables vienen solos: se derriban cuando se acercan, no se persiguen por el mapa.
		# Si viene por detrás no se da la vuelta a perseguirlo (giraría sin fin): lo esquiva con el barrel roll.
		if enemigo is EnemigoOrbe and (hacia.length() > ORBE_CAZAR or frente.angle_to(hacia) > ORBE_CONO):
			continue
		# Si el paso de la ruta se alarga, o ya tiene a tiro el blanco del objetivo, deja de perseguir escoltas y solo
		# se defiende de lo que se le echa encima.
		var enfocado: bool = _paso_t > FOCO_RUTA or (_fijo != null and _fijo.global_position.distance_to(nave.global_position) < TIRO_FIJO)
		if con_ruta and enfocado and not enemigo is EnemigoOrbe and hacia.length() > FOCO_CERCA and not urgente:
			continue
		var puntos: float = hacia.length() * (1.0 + frente.angle_to(hacia) * 0.8) * enemigo.prioridad_bot()
		if enemigo is EnemigoKamikaze and enemigo.en_aviso():
			puntos *= KAMIKAZE_PRIORIDAD
		if enemigo.blindado_desde(nave.global_position):
			puntos *= 2.0
		if puntos < mejor:
			mejor = puntos
			_blanco = enemigo
	# Evasión de rocas: barrido de esfera por delante; si choca, se desvía por la normal. El blanco fijo al que se
	# dispara no cuenta como obstáculo (se rompe el ataque al estar cerca).
	_consulta.exclude = [_fijo.get_rid()] if _fijo != null and _blanco == null else []
	var espacio: PhysicsDirectSpaceState3D = nave.get_world_3d().direct_space_state
	var alcance: float = maxf(70.0, nave.vuelo.velocidad * 1.6)
	# v1.2: si lo único que le estorba en línea recta hacia su destino es un destructible que alcanza a romper antes de llegar,
	# le dispara y sigue recto en vez de rodearlo (no alarga la ruta).
	_rompiendo = _destructible_a_romper(nave, espacio, frente, alcance)
	if _rompiendo != null:
		var excluidos: Array[RID] = []
		for excluido: Variant in _consulta.exclude:
			excluidos.append(excluido)
		excluidos.append(_rompiendo.get_rid())
		_consulta.exclude = excluidos
	if not _libre(espacio, nave.global_position, frente * alcance):
		_rayo.from = nave.global_position
		_rayo.to = nave.global_position + frente * (alcance + RADIO_SONDA * 2.0)
		var choque: Dictionary = espacio.intersect_ray(_rayo)
		var normal: Vector3 = choque["normal"] if not choque.is_empty() else nave.basis_vuelo().y
		# Un rayo que nace dentro de una roca da normal (0,0,0): slide() exige una normal unitaria.
		if not normal.is_normalized():
			normal = nave.basis_vuelo().y
		_evasion = (frente.slide(normal).normalized() + normal * 1.2).normalized()
		_evasion_t = 0.5
	turbo = false
	freno = false
	# v1.4: las frenadas tácticas del bot no son "a fondo" (no entra en sobrevuelo sin querer).
	freno_presion = DatosFreno.BOT_PRESION
	var sobrevolando: bool = false
	if _blanco != null:
		var hacia: Vector3 = _blanco.global_position - nave.global_position
		var distancia: float = hacia.length()
		var angulo: float = frente.angle_to(hacia)
		turbo = distancia > 280.0 and angulo < 0.35
		freno = distancia < 110.0 and angulo > 0.5
		if _blanco is ParteJefe and distancia < ROMPER_JEFE:
			_romper_t = 1.0
		elif distancia < 35.0 and _blanco.tipo != &"torreta" and not _blanco is EnemigoOrbe:
			# Contra un proyectil interceptable no se rompe el ataque: se le dispara de frente (y el barrel roll
			# lo deja pasar si llega a tocar).
			_romper_t = 0.7
		if angulo > 2.4 and distancia < 220.0 and _vuelta_espera <= 0.0:
			vuelta = true
			_vuelta_espera = 3.0
	elif _destino != Vector3.INF:
		var hacia_destino: Vector3 = _destino - nave.global_position
		var lejos: float = hacia_destino.length()
		var giro: float = frente.angle_to(hacia_destino)
		turbo = lejos > 260.0 and giro < 0.3
		freno = lejos < 120.0 and giro > 0.6
		# v1.4: con el blanco fijo a tiro, sin enemigos encima ni misil cerca, se queda suspendido y le dispara (en vez de
		# pasadas). Con tope: si en BOT... s no lo rompe (tapado), vuelve a las pasadas un rato.
		if _fijo != null and not _protegido and _hover_espera <= 0.0 and lejos < DatosSigilo.BOT_HOVER_FIJO and lejos > 60.0 \
				and (giro < 0.5 or nave.vuelo.hover) and mision.amenaza_misil() > 220.0 and nave.salud.escudo > nave.salud.escudo_max * 0.3 \
				and enemigo_cerca > DatosSigilo.BOT_HOVER_DESPEJADO and not senuelo():
			sobrevolando = true
			freno = true
			turbo = false
			freno_presion = 1.0
		if _fijo != null and lejos < 45.0:
			_romper_t = 0.9
		if giro > 2.4 and lejos < 260.0 and _vuelta_espera <= 0.0 and _romper_t <= 0.0:
			vuelta = true
			_vuelta_espera = 3.0
	if tunel:
		vuelta = false
		turbo = false
		freno = false
	if sobrevolando:
		if not _hover_fijo:
			sobrevuelos += 1
		_hover_fijo_t += 1.0 / DECISION_HZ
		if _hover_fijo_t >= 7.0:
			_hover_espera = 12.0
			_hover_fijo_t = 0.0
	else:
		_hover_fijo_t = 0.0
	_hover_fijo = sobrevolando
	# v1.4: con el escudo a cero y el casco bajo, se esconde tras una cobertura cercana hasta recuperar escudo.
	if _tactica_cobertura(mision, nave, espacio):
		_blanco = null
		_fijo = null
		vuelta = false
		_romper_t = 0.0
		var a_cubierto: Vector3 = _cobertura - nave.global_position
		if a_cubierto.length() < 22.0 or nave.vuelo.hover:
			_destino = nave.global_position + frente * 60.0
			freno = true
			turbo = false
			freno_presion = 1.0
		else:
			_destino = _cobertura
			turbo = a_cubierto.length() > 120.0 and frente.angle_to(a_cubierto) < 0.3
			freno = false
	# v1.1: cruzando un pasaje estrecho manda el pasaje (ni blancos, ni turbo, ni vuelta en U; dentro, ni evasión).
	if _tactica_pasaje(mision, nave):
		_blanco = null
		_fijo = null
		_protegido = false
		_destino = _pasaje_puntos[_pasaje_fase]
		turbo = false
		freno = false
		vuelta = false
		_romper_t = 0.0
		if _pasaje_fase >= 2:
			_evasion_t = 0.0


## v1.4 · SIGILO: ¿se está escondiendo? Empieza con el escudo a cero y el casco por debajo de BOT_CASCO si hay enemigos (no
## contra jefes: no pierden el rastro) y encuentra un punto cercano, alcanzable en línea recta, que ningún enemigo cercano
## ve; termina al recuperar escudo, al pasar BOT_ESPERA_MAX s o si ya no quedan enemigos. Deja el punto en `_cobertura`.
func _tactica_cobertura(mision: Mision, nave: Nave, espacio: PhysicsDirectSpaceState3D) -> bool:
	var salud: Salud = nave.salud
	if _cobertura != Vector3.INF:
		_cobertura_t += 1.0 / DECISION_HZ
		# Sale al recuperar escudo, al agotar el tiempo o si, ya quieto, lo han visto (la cobertura no sirvió).
		var descubierto: bool = _cobertura_t > 4.0 and nave.vuelo.hover and nave.sigilo != null and nave.sigilo.con_vista > 0
		if mision.enemigos.is_empty() or _cobertura_t >= DatosSigilo.BOT_ESPERA_MAX + 5.0 or descubierto \
				or salud.escudo >= salud.escudo_max * DatosSigilo.BOT_ESCUDO_SALIR:
			_cobertura = Vector3.INF
			_cobertura_espera = DatosSigilo.BOT_ENFRIAMIENTO
			return false
		return true
	if _cobertura_espera > 0.0 or senuelo() or salud.inmortal or mision.jefe != null or mision.enemigos.is_empty():
		return false
	if salud.escudo > 0.0 or salud.vida > salud.vida_max * DatosSigilo.BOT_CASCO:
		return false
	# Se prueba como mucho una vez por segundo (BOT_DIRECCIONES barridos + BOT_ENEMIGOS rayos por candidato).
	_cobertura_espera = 1.0
	var punto: Vector3 = buscar_cobertura(mision, nave, espacio)
	if punto == Vector3.INF:
		return false
	_cobertura = punto
	_cobertura_t = 0.0
	escondidas += 1
	return true


## Punto cercano al que la nave llega en línea recta y que no ve ninguno de los BOT_ENEMIGOS enemigos más cercanos
## (Vector3.INF si no hay). Público para las pruebas.
func buscar_cobertura(mision: Mision, nave: Nave, espacio: PhysicsDirectSpaceState3D) -> Vector3:
	var origen: Vector3 = nave.global_position
	var cercanos: Array[Enemigo] = []
	for e: Enemigo in mision.enemigos:
		if not is_instance_valid(e) or not e.vivo() or not e.cuenta_sigilo():
			continue
		cercanos.append(e)
	if cercanos.is_empty():
		return Vector3.INF
	cercanos.sort_custom(func(a: Enemigo, b: Enemigo) -> bool:
		return a.global_position.distance_squared_to(origen) < b.global_position.distance_squared_to(origen))
	if cercanos.size() > DatosSigilo.BOT_ENEMIGOS:
		cercanos.resize(DatosSigilo.BOT_ENEMIGOS)
	for i: int in range(DatosSigilo.BOT_DIRECCIONES):
		var angulo: float = TAU * float(i) / float(DatosSigilo.BOT_DIRECCIONES)
		var dir: Vector3 = Vector3(cos(angulo), 0.25 if i % 2 == 0 else -0.25, sin(angulo)).normalized()
		for fraccion: float in [1.0, 0.6]:
			var candidato: Vector3 = origen + dir * DatosSigilo.BOT_RADIO * fraccion
			if mision.limites != null and mision.limites.fraccion(candidato) > LIMITE_VOLVER:
				continue
			if not _libre(espacio, origen, candidato - origen):
				continue
			var visto: bool = false
			for e: Enemigo in cercanos:
				_rayo.from = e.global_position
				_rayo.to = candidato
				if espacio.intersect_ray(_rayo).is_empty():
					visto = true
					break
			if not visto:
				return candidato
	return Vector3.INF


## v1.1: ¿está cruzando (o empieza a cruzar) un pasaje estrecho? Deja el punto siguiente en _pasaje_puntos[_pasaje_fase].
func _tactica_pasaje(mision: Mision, nave: Nave) -> bool:
	var arena: TramoArena = mision.tramo_actual as TramoArena
	if arena == null or arena.generador == null or arena.generador.pasajes.is_empty():
		_pasaje_puntos.clear()
		return false
	var posicion: Vector3 = nave.global_position
	if _pasaje_puntos.is_empty():
		if _pasaje_espera > 0.0:
			return false
		var lista: Array[Dictionary] = arena.generador.pasajes
		var entra: Vector3 = Vector3.INF
		var sale: Vector3 = Vector3.INF
		if senuelo():
			var turno: Dictionary = lista[_pasaje_turno % lista.size()]
			_pasaje_turno += 1
			var a_t: Vector3 = turno["a"]
			var b_t: Vector3 = turno["b"]
			var por_b: bool = posicion.distance_to(b_t) < posicion.distance_to(a_t)
			entra = b_t if por_b else a_t
			sale = a_t if por_b else b_t
		elif usar_pasajes and conviene_pasaje(_niveles_perseguidores(mision)):
			var mejor: float = PASAJE_ALCANCE
			for pasaje: Dictionary in lista:
				for invertido: bool in [false, true]:
					var boca: Vector3 = pasaje["b"] if invertido else pasaje["a"]
					var otra: Vector3 = pasaje["a"] if invertido else pasaje["b"]
					var entrada: Vector3 = boca + (boca - otra).normalized() * PASAJE_ENTRADA
					var lejos: float = posicion.distance_to(entrada)
					if lejos < mejor and nave.frente().angle_to(entrada - posicion) < PASAJE_CONO:
						mejor = lejos
						entra = boca
						sale = otra
		if entra == Vector3.INF:
			return false
		var eje: Vector3 = (sale - entra).normalized()
		_pasaje_puntos = [entra - eje * PASAJE_ENTRADA * 2.0, entra - eje * PASAJE_ENTRADA, entra, sale, sale + eje * PASAJE_ENTRADA * 0.6]
		# Si ya está más cerca de la boca que la aproximación lejana, empieza por la cercana.
		_pasaje_fase = 1 if posicion.distance_to(entra) < PASAJE_ENTRADA * 2.0 else 0
		_pasaje_t = 0.0
	_pasaje_t += 1.0 / DECISION_HZ
	if posicion.distance_to(_pasaje_puntos[_pasaje_fase]) < PASAJE_LLEGADA:
		_pasaje_fase += 1
		if _pasaje_fase >= _pasaje_puntos.size():
			pasajes_cruzados += 1
			_pasaje_puntos.clear()
			_pasaje_espera = PASAJE_ESPERA_SENUELO if senuelo() else PASAJE_ESPERA
			return false
	if _pasaje_t > PASAJE_TIEMPO_MAX:
		_pasaje_puntos.clear()
		_pasaje_espera = PASAJE_ESPERA_SENUELO if senuelo() else PASAJE_ESPERA
		return false
	return true


## Niveles de pilotaje de los enemigos que lo persiguen ahora mismo.
func _niveles_perseguidores(mision: Mision) -> Array[StringName]:
	var niveles: Array[StringName] = []
	for enemigo: Enemigo in mision.enemigos:
		var caza: EnemigoCaza = enemigo as EnemigoCaza
		if caza != null and is_instance_valid(caza) and caza.vivo() and caza.persiguiendo() and caza.pilotaje != null:
			niveles.append(caza.pilotaje.nivel)
	return niveles


## ¿Vale la pena desviarse por un pasaje estrecho? Solo si lo persigue alguien a quien lo estrecho le cuesta
## (DatosPilotaje.DESPISTABLES: novato o medio). A un as no se le despista así: cruzar por cruzar solo alarga la misión
## (con "cualquier perseguidor" el bot cruzaba 50 veces por misión).
static func conviene_pasaje(niveles: Array[StringName]) -> bool:
	for nivel: StringName in niveles:
		if nivel in DatosPilotaje.DESPISTABLES:
			return true
	return false


## v1.2: el destructible más cercano que tapa el camino recto hacia el destino (o hacia el punto del pasaje que cruza) y
## que alcanza a romper a tiros antes de llegar a él, o null. Solo si no persigue a ningún enemigo y la ruta apunta hacia él, y
## solo si, sin él, el camino queda libre (si hay otra roca detrás, esquiva como siempre). O(destructibles) cada decisión.
func _destructible_a_romper(nave: Nave, espacio: PhysicsDirectSpaceState3D, frente: Vector3, alcance: float) -> Destructible:
	if Destructible.vivos.is_empty() or _blanco != null:
		return null
	var meta: Vector3 = _pasaje_puntos[_pasaje_fase] if not _pasaje_puntos.is_empty() else _destino
	if meta == Vector3.INF or frente.angle_to(meta - nave.global_position) > DatosDestructibles.BOT_CONO:
		return null
	var mejor: Destructible = null
	var mejor_t: float = INF
	for destructible: Destructible in Destructible.vivos:
		var hacia: Vector3 = destructible.global_position - nave.global_position
		var t: float = hacia.dot(frente)
		if t <= 0.0 or t > DatosDestructibles.BOT_ALCANCE_TIRO:
			continue
		if (hacia - frente * t).length() > destructible.radio + RADIO_SONDA + 1.5:
			continue
		if t < mejor_t:
			mejor_t = t
			mejor = destructible
	if mejor == null:
		return null
	var hasta_impacto: float = maxf(mejor_t - mejor.radio - RADIO_SONDA, 0.0) / maxf(nave.vuelo.velocidad, 1.0)
	var para_romper: float = mejor.salud.vida / DatosDestructibles.BOT_DPS + DatosDestructibles.BOT_APUNTAR
	if para_romper > hasta_impacto:
		return null
	# Solo si, quitándolo del camino, el barrido queda libre (la ruta también esquiva lo que hubiera detrás).
	var antes: Array = _consulta.exclude
	_consulta.exclude = [mejor.get_rid()] if antes.is_empty() else antes + [mejor.get_rid()]
	var libre_sin_el: bool = _libre(espacio, nave.global_position, frente * alcance)
	_consulta.exclude = antes
	return mejor if libre_sin_el else null


func _dirigir_libre(nave: Nave) -> void:
	var deseado: Vector3 = nave.frente()
	var mision: Mision = nave.mision
	disparo = false
	if _blanco != null and is_instance_valid(_blanco) and _blanco.atacable():
		var rapidez: float = float(DatosArmas.LASER["velocidad"])
		var punto: Vector3 = Util3D.intercepcion(nave.global_position, _blanco.global_position,
			_blanco.velocidad_mundo - nave.velocidad_mundo, rapidez)
		deseado = punto - nave.global_position
		var distancia: float = deseado.length()
		disparo = distancia < 480.0 and nave.frente().angle_to(deseado) < 0.08
		if _blanco is EnemigoCaza and not (_blanco is EnemigoEnjambre) and distancia > 160.0 and distancia < 260.0 and nave.frente().angle_to(deseado) > 0.9:
			var detras_caza: Vector3 = _blanco.global_position - (_blanco as EnemigoCaza).direccion * COLA_DISTANCIA * 0.65
			deseado = detras_caza - nave.global_position
		# Conserva el intento ante un Portador mientras intercepta un orbe. Volver a elegirlo no reinicia el flanqueo.
		var blindado: Enemigo = _blanco if (_blanco is EnemigoPortador or _blanco is EnemigoAriete) else null
		if blindado != null and blindado != _flanqueo_blanco:
			_flanqueo_blanco = _blanco
			_flanqueo_t = 0.0
			if _blanco is EnemigoPortador:
				_flanqueo_lado = -1.0 if _blanco.global_basis.x.dot(nave.frente()) < 0.0 else 1.0
		# v1.2: lo mismo con la placa del Ariete (más tiempo: no se rompe) salvo si embiste (entonces manda apartarse).
		var tope_flanqueo: float = FLANQUEO_MAX_ARIETE if _blanco is EnemigoAriete else FLANQUEO_MAX
		if blindado != null and blindado.blindado_desde(nave.global_position) and _flanqueo_t < tope_flanqueo \
				and not (blindado is EnemigoAriete and (blindado as EnemigoAriete).embistiendo()):
			_flanqueo_t += 1.0 / float(Engine.physics_ticks_per_second)
			var detras: Vector3 = blindado.global_position - blindado.direccion * FLANQUEO_DISTANCIA + Vector3.UP * 20.0
			if blindado is EnemigoPortador:
				detras = _punto_flanqueo_portador(blindado as EnemigoPortador, _flanqueo_lado)
			deseado = detras - nave.global_position
			disparo = false
		if _romper_t > 0.0:
			deseado = nave.frente() + nave.basis_vuelo().y * 0.6
	elif _destino != Vector3.INF:
		deseado = _destino - nave.global_position
		if _fijo != null and is_instance_valid(_fijo):
			var distancia_fijo: float = deseado.length()
			var tolerancia: float = atan2(_fijo.medidas().length() * 0.25, maxf(distancia_fijo, 1.0))
			disparo = not _protegido and distancia_fijo < TIRO_FIJO and nave.frente().angle_to(deseado) < tolerancia
		if _romper_t > 0.0:
			deseado = nave.frente() + nave.basis_vuelo().y * 0.6
	# Un piloto no deja de apretar el gatillo si el blanco del objetivo le pasa por delante mientras pelea.
	if not disparo and _fijo != null and is_instance_valid(_fijo) and not _protegido:
		var al_fijo: Vector3 = _fijo.global_position - nave.global_position
		var margen: float = atan2(_fijo.medidas().length() * 0.3, maxf(al_fijo.length(), 1.0))
		disparo = al_fijo.length() < TIRO_FIJO and nave.frente().angle_to(al_fijo) < margen
	# v1.2: dispara al destructible que quiere abrir (si lo tiene al frente) y no acelera hacia él.
	if _rompiendo != null and is_instance_valid(_rompiendo) and _rompiendo.entero() and _blanco == null:
		var al_estorbo: Vector3 = _rompiendo.global_position - nave.global_position
		if nave.frente().angle_to(al_estorbo) < atan2(_rompiendo.radio * 0.8, maxf(al_estorbo.length(), 1.0)) + 0.05:
			disparo = true
			destructibles_disparados += 1
		turbo = false
	# Límite de la zona: como un piloto que ve el aviso, mira dónde estará en LIMITE_ANTICIPO s (a 95 m/s con turbo
	# no da la vuelta en los pocos metros que quedan hasta el límite duro, sobre todo en vertical: zonas de 400-550 m
	# de alto). Si ya está en el borde, ni la evasión de rocas lo saca más afuera.
	var borde: float = 0.0
	if mision.limites != null:
		var futuro: Vector3 = nave.global_position + nave.velocidad_mundo * LIMITE_ANTICIPO
		borde = maxf(mision.limites.fraccion(nave.global_position), mision.limites.fraccion(futuro))
	var al_centro: Vector3 = Vector3.ZERO
	if mision.limites != null:
		al_centro = (mision.limites.punto_regreso(nave.global_position) - nave.global_position).normalized()
	if borde > LIMITE_VOLVER:
		deseado = deseado.normalized() + al_centro * 1.5
		# Sin turbo mientras el morro apunte hacia fuera (gira más cerrado y no se pasa).
		if nave.frente().dot(al_centro) < 0.0:
			turbo = false
	if _evasion_t > 0.0:
		deseado = _evasion
		if borde > LIMITE_URGENTE:
			deseado = deseado.normalized() + al_centro * 2.0
	if senuelo():
		# Señuelo de la pista de persecución: no dispara (los perseguidores solo caen si se estrellan).
		disparo = false
	if _cobertura != Vector3.INF:
		# Escondido no dispara (disparar delata).
		disparo = false
	var local: Vector3 = nave.vuelo.orientacion.inverse() * deseado.normalized()
	var guinada: float = atan2(local.x, -local.z)
	var cabeceo: float = atan2(local.y, Vector2(local.x, local.z).length())
	# v1.4: como un piloto, compensa con el stick el tirón de un ala dañada.
	ejes = Vector2(clampf(guinada * GANANCIA - nave.vuelo.sesgo, -1.0, 1.0), clampf(cabeceo * GANANCIA, -1.0, 1.0))


static func _punto_flanqueo_portador(portador: EnemigoPortador, lado: float) -> Vector3:
	var desde: Vector3 = portador.global_position
	return desde + portador.global_basis.x * (DatosCampana.BOT_PORTADOR_LADO * lado) - portador.direccion * (FLANQUEO_DISTANCIA * 0.5)


# --- Defensa y misiles -----------------------------------------------------------------------------------------

func _decidir_defensa(nave: Nave) -> void:
	_decidir_peligros(nave)
	var mision: Mision = nave.mision
	var solto_bengalas: bool = _intentar_bengalas(nave)
	if _barrel_espera > 0.0 or nave.vuelo.esquivando():
		return
	var peligro: bool = false if solto_bengalas else _misil_inminente(nave)
	if not peligro:
		# Solo las balas que de verdad van a pasar rozando la nave en el próximo instante (no cualquiera que se acerque:
		# rodar por una que falla deja el barrel roll en enfriamiento cuando llega la buena).
		var pool: PoolProyectiles = mision.pool_enemigos
		for indice: int in pool.activos:
			if _impacto_en(nave.global_position, pool.posiciones[indice], pool.velocidades[indice] - nave.velocidad_mundo,
					BALA_ROCE, BALA_TIEMPO):
				peligro = true
				break
	if not peligro:
		# Proyectiles interceptables (orbes, misiles de fragata, esferas) que se le echan encima.
		for enemigo: Enemigo in mision.enemigos:
			# Por tiempo de llegada, como los misiles: el orbe que persigue por detrás cierra despacio.
			if enemigo is EnemigoOrbe and is_instance_valid(enemigo) and enemigo.vivo():
				var roce: float = float(enemigo.datos["proximidad"]) + float(nave.datos["radio_colision"]) + MISIL_ROCE
				if _impacto_en(nave.global_position, enemigo.global_position, enemigo.velocidad_mundo - nave.velocidad_mundo,
						roce, MISIL_TIEMPO):
					peligro = true
					break
	if peligro:
		barrel = _lado
		_lado = -_lado
		_barrel_espera = 0.8


func _intentar_bengalas(nave: Nave) -> bool:
	if nave.equipo == null or not nave.equipo.puede_bengalas() or nave.mision.misiles_enemigos == null:
		return false
	for cohete: Misil in nave.mision.misiles_enemigos.misiles:
		if not cohete.activo or cohete.perdido or cohete.objetivo != nave:
			continue
		var dist: float = cohete.global_position.distance_to(nave.global_position)
		if dist <= BENGALA_DISTANCIA or _impacto_en(nave.global_position, cohete.global_position,
				cohete.direccion * cohete.rapidez - nave.velocidad_mundo, cohete.proximidad + MISIL_ROCE, BENGALA_TIEMPO):
			bengalas = true
			return true
	return false


## ¿Algún misil guiado contra la nave llegará en menos de MISIL_TIEMPO s? Se mide por tiempo de llegada (distancia /
## velocidad de cierre), no por distancia: un misil que persigue por detrás cierra a 20 m/s y rodar a 45 m sería
## gastar el barrel roll 2 s antes del impacto (antes moría casi siempre por misil).
func _misil_inminente(nave: Nave) -> bool:
	var ventana_justa: float = float(DatosArmas.ESQUIVA_MISIL["ventana_distancia"]) * 0.72
	for cohete: Misil in nave.mision.misiles_enemigos.misiles:
		if not cohete.activo or cohete.perdido or cohete.objetivo != nave:
			continue
		if cohete.global_position.distance_to(nave.global_position) <= ventana_justa:
			return true
		if _impacto_en(nave.global_position, cohete.global_position, cohete.direccion * cohete.rapidez - nave.velocidad_mundo,
				cohete.proximidad + MISIL_ROCE, MISIL_TIEMPO):
			return true
	return false


## ¿Un proyectil en `desde` con velocidad `relativa` (respecto a la nave) pasa a menos de `roce` m de `nave_pos`
## dentro de los próximos `tiempo` s?
static func _impacto_en(nave_pos: Vector3, desde: Vector3, relativa: Vector3, roce: float, tiempo: float) -> bool:
	var hacia: Vector3 = nave_pos - desde
	if hacia.length_squared() <= roce * roce:
		return true
	var v2: float = relativa.length_squared()
	if v2 < 0.01:
		return false
	var t: float = hacia.dot(relativa) / v2
	if t <= 0.0 or t > tiempo:
		return false
	return (desde + relativa * t).distance_to(nave_pos) <= roce


## Rayos (guía o encendidos), anillos/ondas y embestidas de jefe: se aparta en perpendicular con turbo y hace barrel
## roll si el golpe es inminente. En raíl solo el barrel roll.
func _decidir_peligros(nave: Nave) -> void:
	var mision: Mision = nave.mision
	var posicion: Vector3 = nave.global_position
	var libre: bool = not (nave.vuelo.modo == Vuelo.RAIL and nave.carril != null)
	var inminente: bool = false
	for rayo: Rayo in mision.rayos:
		if not is_instance_valid(rayo) or (not rayo.activo() and rayo.falta_encender() > 0.7):
			continue
		var distancia: float = rayo.distancia_a(posicion)
		if distancia > RAYO_APARTARSE:
			continue
		if libre:
			var cercano: Vector3 = Geometry3D.get_closest_point_to_segment(posicion, rayo.origen(), rayo.fin())
			var fuera: Vector3 = posicion - cercano
			if fuera.length_squared() < 1.0:
				fuera = nave.basis_vuelo().y
			_evasion = (fuera.normalized() + nave.frente() * 0.3).normalized()
			_evasion_t = 0.35
			turbo = true
		else:
			# Raíl: se aparta de lado dentro del corredor (como un piloto), al lado contrario de la línea del rayo.
			var marco: Transform3D = nave.carril.global_transform
			var cerca_rail: Vector3 = Geometry3D.get_closest_point_to_segment(posicion, rayo.origen(), rayo.fin())
			var lejos: Vector3 = marco.basis.inverse() * (posicion - cerca_rail)
			var lado: Vector2 = Vector2(lejos.x, lejos.y)
			if lado.length_squared() < 0.25:
				lado = Vector2.RIGHT if nave.vuelo.pos_rail.x <= 0.0 else Vector2.LEFT
			var limite: Vector2 = Vector2(float(nave.datos["rail_ancho"]) - 2.0, float(nave.datos["rail_alto"]) - 2.0)
			var destino: Vector2 = (nave.vuelo.pos_rail + lado.normalized() * RAYO_LADO_RAIL).clamp(-limite, limite)
			# Si el borde del corredor no deja apartarse, cruza al otro lado.
			if destino.distance_to(nave.vuelo.pos_rail) < RAYO_LADO_RAIL * 0.4:
				destino = (nave.vuelo.pos_rail - lado.normalized() * RAYO_LADO_RAIL * 2.0).clamp(-limite, limite)
			_objetivo_rail = destino
			_esquive = 0.5
		if distancia < RAYO_ROLL and (rayo.activo() or rayo.falta_encender() < 0.15):
			inminente = true
	for onda: Onda in mision.ondas:
		if not is_instance_valid(onda):
			continue
		if onda.tiron > 0.0 and libre:
			# Onda gravitatoria: turbo para no dejarse arrastrar y, si ya está cerca del centro, sale hacia fuera.
			turbo = true
			var desde_centro: Vector3 = posicion - onda.global_position
			if desde_centro.length() < ONDA_SALIR:
				_evasion = (desde_centro.normalized() + nave.frente() * 0.5).normalized()
				_evasion_t = 0.35
		if not onda.golpeo and absf(onda.distancia_borde(posicion)) < ONDA_ROLL:
			inminente = true
	# Misil guiado detrás: turbo para dejarlo atrás (va más lento que la nave con turbo y se apaga solo).
	if libre and mision.amenaza_misil() < MISIL_HUIR:
		turbo = true
	if libre and not senuelo():
		_esquivar_kamikaze_libre(nave)
	_apartarse_de_arietes(nave, libre)
	var jefe: Jefe = mision.jefe
	if libre and jefe != null and is_instance_valid(jefe) and jefe.embistiendo():
		var hacia_nave: Vector3 = posicion - jefe.global_position
		if hacia_nave.length() < EMBESTIDA_APARTARSE:
			var carga: Vector3 = -jefe.global_basis.z
			var lado: Vector3 = hacia_nave - carga * hacia_nave.dot(carga)
			if lado.length_squared() < 1.0:
				lado = carga.cross(Vector3.UP)
			_evasion = lado.normalized()
			_evasion_t = 0.35
			turbo = true
	if inminente and _barrel_espera <= 0.0 and not nave.vuelo.esquivando():
		barrel = _lado
		_lado = -_lado
		_barrel_espera = 0.8


## Se aparta desde la sirena si viene de frente, o al prever que la carga pasará por su radio de explosión.
func _esquivar_kamikaze_libre(nave: Nave) -> void:
	var posicion: Vector3 = nave.global_position
	var amenaza: EnemigoKamikaze = null
	var cerca: float = INF
	for enemigo: Enemigo in nave.mision.enemigos:
		var kamikaze: EnemigoKamikaze = enemigo as EnemigoKamikaze
		if not is_instance_valid(kamikaze) or not kamikaze.vivo():
			continue
		var desde: Vector3 = kamikaze.global_position
		var hacia: Vector3 = posicion - desde
		var distancia: float = hacia.length()
		if distancia >= cerca:
			continue
		var roce: float = float(kamikaze.datos["radio_explosion"]) + DatosCampana.BOT_KAMIKAZE_MARGEN
		var avisa: bool = kamikaze.en_aviso() and distancia < DatosCampana.BOT_KAMIKAZE_AVISO \
			and kamikaze.direccion.dot(hacia.normalized()) > 0.7
		var carga: Vector3 = kamikaze.direccion * float(kamikaze.datos["velocidad_carga"])
		var alcanza: bool = kamikaze.estado == &"carga" and _impacto_en(posicion, desde, carga - nave.velocidad_mundo,
			roce, DatosCampana.BOT_KAMIKAZE_ANTICIPO)
		if avisa or alcanza:
			amenaza = kamikaze
			cerca = distancia
	if amenaza == null:
		return
	var lado: Vector3 = (posicion - amenaza.global_position).slide(amenaza.direccion)
	if lado.length_squared() < 1.0:
		lado = amenaza.direccion.cross(nave.basis_vuelo().y)
		if lado.is_zero_approx():
			lado = nave.basis_vuelo().x
	var frente: Vector3 = nave.frente()
	var alcance: float = maxf(RAIL_ALCANCE, nave.vuelo.velocidad * DatosCampana.BOT_KAMIKAZE_ANTICIPO)
	var espacio: PhysicsDirectSpaceState3D = nave.get_world_3d().direct_space_state
	for signo: float in [1.0, -1.0]:
		var salida: Vector3 = (lado.normalized() * signo + frente).normalized()
		if _libre(espacio, posicion, salida * alcance):
			_evasion = salida
			_evasion_t = DatosCampana.BOT_KAMIKAZE_EVASION
			freno = false
			turbo = true
			vuelta = false
			return


## v1.2 · Ariete que brama o embiste hacia la nave: se aparta de lado de su línea de carga con turbo (en raíl, de lado
## dentro del corredor). El barrel roll no sirve contra un choque.
func _apartarse_de_arietes(nave: Nave, libre: bool) -> void:
	var posicion: Vector3 = nave.global_position
	for enemigo: Enemigo in nave.mision.enemigos:
		var ariete: EnemigoAriete = enemigo as EnemigoAriete
		if ariete == null or not is_instance_valid(ariete) or not ariete.vivo() or not (ariete.embistiendo() or ariete.en_aviso()):
			continue
		var hacia_nave: Vector3 = posicion - ariete.global_position
		if hacia_nave.length() > ARIETE_APARTARSE:
			continue
		var carga: Vector3 = ariete.direccion
		var roce: float = float(ariete.datos["radio_choque"]) + ARIETE_ROCE
		var velocidad: Vector3 = carga * float(ariete.datos["velocidad_carga"])
		if ariete.embistiendo() and not _impacto_en(posicion, ariete.global_position, velocidad - nave.velocidad_mundo, roce, ARIETE_TIEMPO):
			continue
		if ariete.en_aviso() and carga.dot(hacia_nave.normalized()) < 0.85:
			continue
		var lado: Vector3 = hacia_nave - carga * hacia_nave.dot(carga)
		if lado.length_squared() < 1.0:
			lado = carga.cross(nave.basis_vuelo().y)
		if libre:
			_evasion = (lado.normalized() + nave.frente() * 0.2).normalized()
			_evasion_t = 0.35
			turbo = true
		else:
			var marco: Transform3D = nave.carril.global_transform
			var local: Vector3 = marco.basis.inverse() * lado
			var dir2: Vector2 = Vector2(local.x, local.y)
			if dir2.length_squared() < 0.01:
				dir2 = Vector2.RIGHT if nave.vuelo.pos_rail.x <= 0.0 else Vector2.LEFT
			var limite: Vector2 = Vector2(float(nave.datos["rail_ancho"]) - 2.0, float(nave.datos["rail_alto"]) - 2.0)
			_objetivo_rail = (nave.vuelo.pos_rail + dir2.normalized() * KAMIKAZE_LADO).clamp(-limite, limite)
			_esquive = 0.4
		return


## Bomba EMP (botón especial) como la usaría un piloto: contra un grupo por delante, contra un élite (Espectro) o una
## fragata encima, o para limpiar una lluvia de balas/misiles cuando el casco va mal. La bomba estalla sola junto al
## primer enemigo o al llegar a su alcance.
func _decidir_emp(nave: Nave) -> void:
	if nave.bomba == null or nave.bomba.activa or not nave.equipo.puede_emp():
		return
	var mision: Mision = nave.mision
	var frente: Vector3 = nave.frente()
	var delante: int = 0
	var elite: bool = false
	for enemigo: Enemigo in mision.enemigos:
		if not is_instance_valid(enemigo) or not enemigo.atacable():
			continue
		var hacia: Vector3 = enemigo.global_position - nave.global_position
		if hacia.length() > EMP_ALCANCE or frente.angle_to(hacia) > EMP_CONO:
			continue
		delante += 1
		if enemigo.tipo in [&"espectro", &"fragata", &"canonera", &"vesper", &"ariete", &"bloqueador"] or enemigo is ParteJefe:
			elite = true
	var apurado: bool = nave.salud.vida < nave.salud.vida_max * 0.5 and nave.salud.escudo <= 0.0
	var amenazas: int = 0
	if apurado:
		for indice: int in mision.pool_enemigos.activos:
			if mision.pool_enemigos.posiciones[indice].distance_to(nave.global_position) < float(DatosArmas.EMP["radio"]):
				amenazas += 1
		if mision.amenaza_misil() < float(DatosArmas.EMP["radio"]):
			amenazas += 3
	if delante >= EMP_GRUPO or (elite and delante >= 1) or (apurado and (delante >= 1 or amenazas >= 3)):
		especial = true


func _decidir_misil(paso: float, nave: Nave) -> void:
	if misil:
		_misil_t -= paso
		if _misil_t <= 0.0 or nave.fijacion.blancos.size() >= maxi(nave.fijacion.maximo, 1):
			misil = false
			_misil_espera = 2.5
		return
	if _misil_espera > 0.0:
		return
	for enemigo: Enemigo in nave.mision.enemigos:
		if not is_instance_valid(enemigo) or not enemigo.atacable():
			continue
		var hacia: Vector3 = enemigo.global_position - nave.global_position
		if hacia.length() < float(DatosArmas.FIJACION["alcance"]) and nave.frente().angle_to(hacia) < float(DatosArmas.FIJACION["cono"]):
			misil = true
			_misil_t = 1.0
			return
