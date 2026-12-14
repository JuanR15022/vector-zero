class_name DanosZonas
extends RefCounted
## Estado de daño por zonas de la nave del jugador (alas, motor, cabina; DatosDanoZonas). Lógica pura y testeable: la Nave le
## pasa cada golpe que llegó al casco y lee de aquí las consecuencias (tirón lateral, empuje, turbo, atasco del cañón) y el
## estado de cada zona para el humo, el fuego y la silueta del HUD. Todo es reversible (`reparar_*`).

## Una zona cambió de estado (0 intacta, 1 humea, 2 arde, 3 destruida). Al subir de estado se avisa; al reparar, `reparado`.
signal estado_cambiado(zona: StringName, estado: int)
signal reparado()

var dano: Dictionary = {}


func _init() -> void:
	reparar_todo()


## Suma daño de casco a la zona que toca el golpe. `local` = posición/dirección del golpe en el sistema de la nave.
## Devuelve la zona tocada.
func registrar(local: Vector3, al_casco: float, vida_max: float, factor_dificultad: float = 1.0) -> StringName:
	var zona: StringName = DatosDanoZonas.zona_de(local)
	if al_casco <= 0.0 or vida_max <= 0.0:
		return zona
	var antes: int = estado(zona)
	dano[zona] = minf(1.0, float(dano[zona]) + al_casco / vida_max * DatosDanoZonas.ESCALA_DANO * factor_dificultad)
	var despues: int = estado(zona)
	if despues != antes:
		estado_cambiado.emit(zona, despues)
	return zona


func valor(zona: StringName) -> float:
	return float(dano.get(zona, 0.0))


func estado(zona: StringName) -> int:
	return DatosDanoZonas.estado_de(valor(zona))


func severidad(zona: StringName) -> float:
	return DatosDanoZonas.severidad(valor(zona))


func hay_dano() -> bool:
	for zona: StringName in DatosDanoZonas.ZONAS:
		if valor(zona) > 0.0:
			return true
	return false


## El peor estado de todas las zonas (0..3).
func peor_estado() -> int:
	var peor: int = 0
	for zona: StringName in DatosDanoZonas.ZONAS:
		peor = maxi(peor, estado(zona))
	return peor


## Tirón lateral en fracción del stick (negativo = hacia la izquierda): un ala dañada hace que la nave caiga de ese lado.
func sesgo() -> float:
	return (severidad(DatosDanoZonas.ALA_DER) - severidad(DatosDanoZonas.ALA_IZQ)) * float(DatosDanoZonas.EFECTOS["ala_sesgo"])


## v1.4: factor del giro hacia la izquierda / derecha (1 = sano). Un ala rota gira peor, sobre todo hacia el lado sano.
func factor_giro(hacia_derecha: bool) -> float:
	var lejos: float = severidad(DatosDanoZonas.ALA_IZQ if hacia_derecha else DatosDanoZonas.ALA_DER)
	var cerca: float = severidad(DatosDanoZonas.ALA_DER if hacia_derecha else DatosDanoZonas.ALA_IZQ)
	return maxf(0.3, 1.0 - lejos * float(DatosDanoZonas.EFECTOS["ala_giro_lejos"]) - cerca * float(DatosDanoZonas.EFECTOS["ala_giro_cerca"]))


## v1.4: alabeo (rad, positivo = ala derecha abajo) que cuelga hacia el ala rota.
func alabeo_sesgo() -> float:
	return (severidad(DatosDanoZonas.ALA_DER) - severidad(DatosDanoZonas.ALA_IZQ)) * float(DatosDanoZonas.EFECTOS["ala_alabeo"])


## v1.4: factores del motor: aceleración y tope extra del turbo (1 = sano).
func factor_aceleracion() -> float:
	return 1.0 - severidad(DatosDanoZonas.MOTOR) * float(DatosDanoZonas.EFECTOS["motor_aceleracion"])


func factor_turbo() -> float:
	return 1.0 - severidad(DatosDanoZonas.MOTOR) * float(DatosDanoZonas.EFECTOS["motor_turbo"])


## v1.4: segundos entre toses del motor (INF = motor sano: no tose).
func tos_cada() -> float:
	var s: float = severidad(DatosDanoZonas.MOTOR)
	if s <= 0.0:
		return INF
	return lerpf(float(DatosDanoZonas.EFECTOS["motor_tos_cada_max"]), float(DatosDanoZonas.EFECTOS["motor_tos_cada_min"]), s)


## v1.4: factor de la cadencia del láser (1 = armas sanas).
func factor_cadencia() -> float:
	return 1.0 - severidad(DatosDanoZonas.ARMAS) * float(DatosDanoZonas.EFECTOS["armas_cadencia"])


## v1.4: estática del HUD 0..1 (cabina dañada).
func estatica() -> float:
	return severidad(DatosDanoZonas.CABINA)


## Factor de las velocidades de crucero y turbo (1 = motor sano).
func factor_empuje() -> float:
	return 1.0 - severidad(DatosDanoZonas.MOTOR) * float(DatosDanoZonas.EFECTOS["motor_empuje"])


## Factor del gasto de turbo (1 = sano; mayor = el turbo dura menos).
func factor_gasto_turbo() -> float:
	return 1.0 + severidad(DatosDanoZonas.MOTOR) * float(DatosDanoZonas.EFECTOS["motor_gasto_turbo"])


## Probabilidad por segundo de que el cañón se encasquille (v1.4: zona de armas; antes la cabina).
func prob_fallo() -> float:
	return severidad(DatosDanoZonas.ARMAS) * float(DatosDanoZonas.EFECTOS["armas_fallo_prob"])


func duracion_fallo() -> float:
	return float(DatosDanoZonas.EFECTOS["armas_fallo_duracion"])


## Estrés 0..1 para la sacudida de la cámara por el motor tocado.
func estres() -> float:
	return severidad(DatosDanoZonas.MOTOR)


func reparar_todo() -> void:
	var habia: bool = not dano.is_empty() and hay_dano()
	for zona: StringName in DatosDanoZonas.ZONAS:
		dano[zona] = 0.0
	if habia:
		reparado.emit()


## Quita esa fracción (0..1) del daño de cada zona (Célula de Reparación, habilidad, entre tramos).
func reparar_fraccion(fraccion: float) -> void:
	if fraccion <= 0.0 or not hay_dano():
		return
	if fraccion >= 1.0:
		reparar_todo()
		return
	for zona: StringName in DatosDanoZonas.ZONAS:
		var antes: int = estado(zona)
		dano[zona] = float(dano[zona]) * (1.0 - fraccion)
		if estado(zona) != antes:
			estado_cambiado.emit(zona, estado(zona))
	reparado.emit()


## Estado para el HUD / hangar: {zona: {"dano": 0..1, "estado": 0..3, "nombre": clave tr, "texto": clave tr del estado}}.
func resumen() -> Dictionary:
	var salida: Dictionary = {}
	for zona: StringName in DatosDanoZonas.ZONAS:
		var e: int = estado(zona)
		salida[zona] = {"dano": valor(zona), "estado": e, "nombre": String(DatosDanoZonas.NOMBRES[zona]),
			"texto": DatosDanoZonas.ESTADOS[e]}
	return salida
