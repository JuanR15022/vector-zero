class_name Sobrepaso
extends RefCounted
## v1.2 · OVERSHOOT: guion corto que mueve a un enemigo cuando el jugador frena con él pegado a la cola (lo crea el
## detector, src/mision/overshoot.gd). Mientras dura, el enemigo no piensa ni dispara (Enemigo._physics_process le cede el
## movimiento). Dos variantes:
## - pasa: se adelanta por encima de la nave en PASADA_T s hasta quedar PASADA_DELANTE m por delante, casi en la línea de
##   mira, y se queda expuesto EXPUESTO_T s derivando hacia delante (es el momento de derribarlo).
## - leído (los listos): frena también y se queda pegado a la cola LEIDO_T s.
## Las posiciones son relativas a un marco que sigue a la nave: en raíl, el carril (con el desvío lateral que tenía la nave
## al frenar: no persigue los movimientos del jugador dentro del corredor); en libre, la posición de la nave con la
## orientación que tenía al frenar.

var nave: Nave = null
var pasa: bool = true
var perfecto: bool = false
## Segundos transcurridos y duración total.
var t: float = 0.0
var duracion: float = 0.0
var _rel_inicio: Vector3 = Vector3.ZERO
var _rel_meta: Vector3 = Vector3.ZERO
var _base: Basis = Basis.IDENTITY
var _desvio_rail: Vector3 = Vector3.ZERO


func _init(jugador: Nave, enemigo: Node3D, se_pasa: bool, fue_perfecto: bool) -> void:
	nave = jugador
	pasa = se_pasa
	perfecto = fue_perfecto
	var en_rail: bool = nave.vuelo != null and nave.vuelo.modo == Vuelo.RAIL and nave.carril != null
	_base = nave.carril.global_basis.orthonormalized() if en_rail else nave.basis_vuelo().orthonormalized()
	if en_rail:
		_desvio_rail = Vector3(nave.vuelo.pos_rail.x, nave.vuelo.pos_rail.y, 0.0)
	_rel_inicio = _base.inverse() * (enemigo.global_position - _origen())
	_rel_meta = Vector3(_rel_inicio.x * DatosOvershoot.PASADA_LATERAL, DatosOvershoot.PASADA_ALTO, -DatosOvershoot.PASADA_DELANTE)
	duracion = DatosOvershoot.PASADA_T + DatosOvershoot.EXPUESTO_T if pasa else DatosOvershoot.LEIDO_T


## Punto de referencia del marco (se mueve con la nave / el carril).
func _origen() -> Vector3:
	if nave.vuelo != null and nave.vuelo.modo == Vuelo.RAIL and nave.carril != null:
		return nave.carril.global_transform * _desvio_rail
	return nave.global_position


## ¿Ya va por delante de la nave? (fase expuesta de la pasada).
func expuesto() -> bool:
	return pasa and t >= DatosOvershoot.PASADA_T


## Posición relativa (en el marco) a los `tiempo` s. Pública para las pruebas.
func relativa(tiempo: float) -> Vector3:
	if not pasa:
		return _rel_inicio
	if tiempo < DatosOvershoot.PASADA_T:
		var f: float = clampf(tiempo / DatosOvershoot.PASADA_T, 0.0, 1.0)
		var suave: float = f * f * (3.0 - 2.0 * f)
		var rel: Vector3 = _rel_inicio.lerp(_rel_meta, suave)
		# Arco: pasa por encima de la nave (no a través de ella).
		rel.y += sin(f * PI) * DatosOvershoot.PASADA_ALTO * 1.6
		return rel
	var e: float = tiempo - DatosOvershoot.PASADA_T
	var vaiven: float = sin(e * 3.1) * DatosOvershoot.EXPUESTO_VAIVEN
	return _rel_meta + Vector3(vaiven, vaiven * 0.4, -DatosOvershoot.EXPUESTO_DERIVA * e)


## Avanza `delta` s y coloca al enemigo. Devuelve false cuando el guion terminó (el enemigo vuelve a su IA).
func paso(enemigo: Node3D, delta: float) -> bool:
	if nave == null or not is_instance_valid(nave) or not nave.activa:
		return false
	t += delta
	if t >= duracion:
		return false
	enemigo.global_position = _origen() + _base * relativa(t)
	var frente: Vector3 = -_base.z
	if enemigo is Enemigo:
		(enemigo as Enemigo).direccion = frente
	enemigo.global_basis = Util3D.mirando(frente)
	return true
