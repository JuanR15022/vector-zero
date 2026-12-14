extends RefCounted
## Pruebas de la física arcade pura (Vuelo): aceleración, topes, turbo, raíl, barrel roll con i-frames y vuelta en U.

const DT: float = 1.0 / 60.0


func _vuelo() -> Vuelo:
	return Vuelo.new(DatosNaves.nave(&"vector"))


func _pasos(vuelo: Vuelo, segundos: float, ejes: Vector2 = Vector2.ZERO, turbo: bool = false, freno: bool = false) -> void:
	for i: int in range(roundi(segundos / DT)):
		vuelo.paso(DT, ejes, 0.0, turbo, freno, 0, false)


func test_aceleracion_turbo_y_freno(_arbol: SceneTree) -> String:
	var vuelo: Vuelo = _vuelo()
	var base: float = float(vuelo.datos["velocidad_base"])
	var maxima: float = float(vuelo.datos["velocidad_turbo"])
	if not is_equal_approx(vuelo.velocidad, base):
		return "arranca a %f, no a la base" % vuelo.velocidad
	_pasos(vuelo, 0.1, Vector2.ZERO, true)
	if vuelo.velocidad <= base + 5.0:
		return "el turbo no acelera rápido: %f" % vuelo.velocidad
	_pasos(vuelo, 0.4, Vector2.ZERO, true)
	if not is_equal_approx(vuelo.velocidad, maxima):
		return "el turbo no llega al tope en 0,5 s: %f" % vuelo.velocidad
	# v1.4: sin llegar a fondo (a fondo y sostenido pasa a sobrevuelo: tests/test_manejo.gd).
	vuelo.freno_presion = DatosFreno.BOT_PRESION
	_pasos(vuelo, 1.5, Vector2.ZERO, false, true)
	if not is_equal_approx(vuelo.velocidad, float(vuelo.datos["velocidad_freno"])):
		return "el freno no llega a su velocidad: %f" % vuelo.velocidad
	if vuelo.fraccion_velocidad() > -0.99:
		return "fracción de freno incorrecta"
	return ""


func test_topes_de_velocidad_y_turbo(_arbol: SceneTree) -> String:
	var vuelo: Vuelo = _vuelo()
	var maxima: float = float(vuelo.datos["velocidad_turbo"])
	# 2,4 s de turbo seguido vacían la barra (GDD) y lo bloquean hasta recargar el mínimo.
	for i: int in range(150):
		vuelo.paso(DT, Vector2(1, 1), 0.0, true, false, 0, false)
		if vuelo.velocidad > maxima + 0.001:
			return "supera la velocidad máxima: %f" % vuelo.velocidad
		if vuelo.turbo_barra < 0.0 or vuelo.turbo_barra > 1.0:
			return "barra de turbo fuera de rango"
	if vuelo.turbo_activo or vuelo.turbo_barra > 0.0:
		return "el turbo sigue activo tras 2,5 s: barra %f" % vuelo.turbo_barra
	vuelo.paso(DT, Vector2.ZERO, 0.0, false, true, 0, false)
	# v1.4 · freno libre: el freno ya no depende de la barra de turbo.
	if not vuelo.freno_activo:
		return "el freno debe funcionar también con la barra de turbo vacía"
	var giro_max: float = float(vuelo.datos["giro_guinada"]) * float(vuelo.datos["factor_giro_freno"])
	if absf(vuelo.vel_angular.x) > giro_max + 0.001:
		return "giro por encima del tope"
	_pasos(vuelo, 2.0)
	if vuelo.turbo_barra < float(vuelo.datos["turbo_minimo"]):
		return "la barra no recarga: %f" % vuelo.turbo_barra
	return ""


func test_giro_libre_con_inercia_corta(_arbol: SceneTree) -> String:
	var vuelo: Vuelo = _vuelo()
	_pasos(vuelo, 0.3, Vector2(1, 0))
	var objetivo: float = float(vuelo.datos["giro_guinada"])
	if vuelo.vel_angular.x < objetivo * 0.9:
		return "tarda demasiado en llegar al giro: %f" % vuelo.vel_angular.x
	var frente: Vector3 = -vuelo.orientacion.z
	if frente.x <= 0.0:
		return "guiñada positiva no gira a la derecha"
	if vuelo.alabeo <= 0.0:
		return "girar a la derecha no alabea a la derecha"
	_pasos(vuelo, 0.4, Vector2.ZERO)
	if absf(vuelo.vel_angular.x) > objetivo * 0.05:
		return "la inercia del giro es larga: %f" % vuelo.vel_angular.x
	var antes: Vector3 = -vuelo.orientacion.z
	_pasos(vuelo, 0.3, Vector2(0, 1))
	if (-vuelo.orientacion.z).y <= antes.y:
		return "cabeceo positivo no sube el morro"
	if not vuelo.desplazamiento.is_finite() or vuelo.desplazamiento.length() < vuelo.velocidad * DT * 0.9:
		return "desplazamiento incorrecto"
	return ""


func test_rail_limites_suaves(_arbol: SceneTree) -> String:
	var vuelo: Vuelo = _vuelo()
	vuelo.reiniciar(Basis.IDENTITY, Vuelo.RAIL)
	var ancho: float = float(vuelo.datos["rail_ancho"])
	var alto: float = float(vuelo.datos["rail_alto"])
	for i: int in range(300):
		vuelo.paso(DT, Vector2(1, -1), 0.0, false, false, 0, false)
		if vuelo.pos_rail.x > ancho + 0.001 or vuelo.pos_rail.y < -alto - 0.001:
			return "sale del rectángulo: %s" % vuelo.pos_rail
	if vuelo.pos_rail.x < ancho - 1.0 or vuelo.pos_rail.y > -alto + 1.0:
		return "no llega al borde: %s" % vuelo.pos_rail
	_pasos(vuelo, 1.0, Vector2.ZERO, true)
	if vuelo.z_rail > -float(vuelo.datos["rail_adelanto_turbo"]) * 0.9:
		return "el turbo no adelanta en z: %f" % vuelo.z_rail
	vuelo.paso(DT, Vector2.ZERO, 0.0, false, false, 0, true)
	if vuelo.en_vuelta():
		return "la vuelta en U no debe existir en raíl"
	return ""


func test_barrel_roll_iframes(_arbol: SceneTree) -> String:
	var vuelo: Vuelo = _vuelo()
	var duracion: float = float(vuelo.datos["barrel_duracion"])
	vuelo.paso(DT, Vector2.ZERO, 0.0, false, false, 1, false)
	if not vuelo.esquivando():
		return "el barrel roll no empieza"
	var salud: Salud = Salud.new()
	salud.configurar(100.0, 0.0)
	var tiempo: float = DT
	var con_iframes: float = 0.0
	var con_desvio: float = 0.0
	var choque_probado: bool = false
	while vuelo.esquivando():
		salud.esquiva = vuelo.iframes_proyectiles()
		salud.desvio = vuelo.desvio_restante()
		if salud.esquiva > 0.0:
			con_iframes += DT
			if salud.recibir(Golpe.new(10.0, Golpe.LASER)) != 0.0:
				salud.free()
				return "un láser atraviesa los i-frames a los %f s" % tiempo
			# B-005: el choque se prueba DURANTE los i-frames del barrel roll (no los esquiva).
			if not choque_probado:
				choque_probado = true
				if salud.recibir(Golpe.new(10.0, Golpe.CHOQUE)) <= 0.0:
					salud.free()
					return "los choques no deben esquivarse"
		if salud.desvio > 0.0:
			con_desvio += DT
		vuelo.paso(DT, Vector2.ZERO, 0.0, false, false, 0, false)
		tiempo += DT
	if absf(tiempo - duracion) > DT * 1.5:
		salud.free()
		return "el barrel roll dura %f s y no %f" % [tiempo, duracion]
	if absf(con_iframes - float(vuelo.datos["barrel_iframes"])) > DT * 1.5:
		salud.free()
		return "i-frames de %f s y no %f" % [con_iframes, float(vuelo.datos["barrel_iframes"])]
	if absf(con_desvio - float(vuelo.datos["barrel_desvio"])) > DT * 1.5:
		salud.free()
		return "ventana de desvío de %f s" % con_desvio
	# B-005: al terminar el barrel roll no quedan i-frames (sin forzar la esquiva ni avanzar el reloj).
	var restantes: float = vuelo.iframes_proyectiles()
	salud.esquiva = maxf(0.0, restantes)
	var despues: float = salud.recibir(Golpe.new(10.0, Golpe.LASER))
	salud.free()
	if not choque_probado:
		return "no hubo i-frames para probar el choque"
	if restantes != 0.0 or despues <= 0.0:
		return "los i-frames siguen tras el barrel roll: %f" % restantes
	# Enfriamiento: no se puede encadenar en el tick siguiente.
	vuelo.paso(DT, Vector2.ZERO, 0.0, false, false, -1, false)
	if vuelo.esquivando():
		return "barrel roll sin enfriamiento"
	return ""


func test_vuelta_en_u(_arbol: SceneTree) -> String:
	var vuelo: Vuelo = _vuelo()
	var antes: Vector3 = -vuelo.orientacion.z
	vuelo.paso(DT, Vector2.ZERO, 0.0, false, false, 0, true)
	_pasos(vuelo, float(vuelo.datos["vuelta_duracion"]) + 0.2)
	var despues: Vector3 = -vuelo.orientacion.z
	if antes.dot(despues) > -0.99:
		return "la vuelta en U no invierte el rumbo: %f" % antes.dot(despues)
	if vuelo.orientacion.y.dot(Vector3.UP) < 0.95:
		return "la vuelta en U no termina derecha (falta el medio tonel)"
	if vuelo.turbo_barra > 1.0 - float(vuelo.datos["vuelta_turbo"]) + 0.2:
		return "la vuelta en U no gasta turbo"
	return ""
