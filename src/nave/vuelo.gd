class_name Vuelo
extends RefCounted
## Física arcade PURA del caza (sin nodos, testeable). La nave le pasa la entrada y aplica el resultado.
## Modo LIBRE: orientación 360° (guiñada/cabeceo locales + nivelado automático suave), avance por `desplazamiento`.
## Modo RAIL: la nave se mueve en el plano local (x, y) de un carril que avanza solo; z = adelanto/retraso.

const LIBRE: int = 0
const RAIL: int = 1

var datos: Dictionary
var modo: int = LIBRE

## Orientación de vuelo (sin el alabeo visual). -Z es "adelante".
var orientacion: Basis = Basis.IDENTITY
var velocidad: float = 0.0
## x = guiñada (positivo = derecha), y = cabeceo (positivo = morro arriba), en rad/s.
var vel_angular: Vector2 = Vector2.ZERO

var turbo_barra: float = 1.0
var turbo_activo: bool = false
var freno_activo: bool = false
var _turbo_bloqueado: bool = false
var _turbo_espera: float = 0.0

## Raíl: posición y velocidad en el plano local del carril y adelanto en z (negativo = por delante).
var pos_rail: Vector2 = Vector2.ZERO
var vel_rail: Vector2 = Vector2.ZERO
var z_rail: float = 0.0

## Maniobras: tiempo restante y enfriamiento.
var barrel: float = 0.0
var barrel_dir: int = 0
var _barrel_enfriamiento: float = 0.0
var vuelta: float = 0.0
var _vuelta_dir: int = 1
var _vuelta_enfriamiento: float = 0.0
## Ángulos ya girados en la vuelta en U (medio rizo y medio tonel).
var _vuelta_rizo: float = 0.0
var _vuelta_tonel: float = 0.0

## Alabeo visual (rad, positivo = ala derecha abajo) y giro del barrel roll.
var alabeo: float = 0.0
var giro_barrel: float = 0.0

## Resultado del último paso en modo libre: cuánto se movió la nave (m).
var desplazamiento: Vector3 = Vector3.ZERO

## v1.3: los pone la Nave cada tick desde el daño por zonas y el aturdimiento (valores neutros = sin efecto).
## `sesgo`: tirón lateral en fracción del stick (negativo = izquierda). `factor_empuje` escala crucero y turbo.
## `factor_gasto_turbo` > 1 acorta el turbo.
var sesgo: float = 0.0
var factor_empuje: float = 1.0
var factor_gasto_turbo: float = 1.0
## Giro extra (rad) del modelo al girar fuerte: derrape SOLO visual (no cambia la trayectoria ni los disparos).
var derrape: float = 0.0
## v1.4 · daño por zonas que se siente (los pone la Nave; neutros = sin efecto): giro hacia cada lado (un ala rota gira peor
## hacia el lado sano), aceleración y tope de turbo del motor, alabeo que cuelga hacia el ala rota (rad) y "tos" del motor
## (factor instantáneo del empuje, 1 = sano).
var factor_giro_izq: float = 1.0
var factor_giro_der: float = 1.0
var factor_aceleracion: float = 1.0
var factor_turbo: float = 1.0
var alabeo_sesgo: float = 0.0
var tos: float = 1.0

## v1.4 · FRENO LIBRE y SOBREVUELO (DatosFreno). `freno_presion` (0..1) y `deriva` (desplazamiento lento pedido en
## sobrevuelo: x lateral, y vertical) los pone la Nave desde el ControlFuente antes de cada paso.
var freno_presion: float = 1.0
var deriva: Vector2 = Vector2.ZERO
## Calor de los frenos 0..1 (frenar mucho rato los calienta; calientes, la nave tarda más en recuperar velocidad).
var calor_freno: float = 0.0
## Segundos seguidos frenando en marcha (los primeros DatosFreno.CALOR_GRACIA no calientan).
var freno_seguido: float = 0.0
## Sobrevuelo activo, carga 0..1 para entrar (freno a fondo sostenido) y segundos que quedan de arranque en frío al salir.
var hover: bool = false
var hover_carga: float = 0.0
var arranque: float = 0.0
## Velocidad del desplazamiento lento en sobrevuelo (m/s; x lateral, y vertical, en ejes de la nave).
var vel_deriva: Vector2 = Vector2.ZERO


func _init(datos_nave: Dictionary) -> void:
	datos = datos_nave
	velocidad = float(datos["velocidad_base"])


func _f(clave: String) -> float:
	return float(datos[clave])


func esquivando() -> bool:
	return barrel > 0.0


## Segundos de invulnerabilidad a proyectiles que quedan: primeros `barrel_iframes` s del barrel roll
## y primeros `vuelta_iframes` s de la vuelta en U.
func iframes_proyectiles() -> float:
	var restante: float = 0.0
	if barrel > 0.0:
		restante = maxf(0.0, barrel - (_f("barrel_duracion") - _f("barrel_iframes")))
	if vuelta > 0.0:
		restante = maxf(restante, vuelta - (_f("vuelta_duracion") - _f("vuelta_iframes")))
	return restante


## Segundos que quedan de la ventana de desvío perfecto (primeros `barrel_desvio` s del barrel roll).
func desvio_restante() -> float:
	if barrel <= 0.0:
		return 0.0
	return maxf(0.0, barrel - (_f("barrel_duracion") - _f("barrel_desvio")))


func en_vuelta() -> bool:
	return vuelta > 0.0


## -1 (freno) .. 0 (base) .. 1 (turbo), para escalar el carril, el FOV y las líneas de velocidad.
func fraccion_velocidad() -> float:
	var base: float = _f("velocidad_base")
	if velocidad >= base:
		return clampf((velocidad - base) / (_f("velocidad_turbo") - base), 0.0, 1.0)
	return -clampf((base - velocidad) / (base - _f("velocidad_freno")), 0.0, 1.0)


func reiniciar(nueva_orientacion: Basis, nuevo_modo: int) -> void:
	modo = nuevo_modo
	orientacion = nueva_orientacion.orthonormalized()
	velocidad = _f("velocidad_base")
	vel_angular = Vector2.ZERO
	pos_rail = Vector2.ZERO
	vel_rail = Vector2.ZERO
	z_rail = 0.0
	barrel = 0.0
	vuelta = 0.0
	_vuelta_rizo = 0.0
	_vuelta_tonel = 0.0
	alabeo = 0.0
	derrape = 0.0
	giro_barrel = 0.0
	turbo_barra = 1.0
	_turbo_bloqueado = false
	calor_freno = 0.0
	freno_seguido = 0.0
	hover = false
	hover_carga = 0.0
	arranque = 0.0
	vel_deriva = Vector2.ZERO


## Un paso de simulación. `ejes`: x guiñada / desplazamiento lateral, y cabeceo / vertical (-1..1).
## `alabeo_manual` -1..1 (Q/E mantenido); `pedir_barrel` -1/0/1; `pedir_vuelta` solo en libre.
func paso(delta: float, ejes: Vector2, alabeo_manual: float, turbo: bool, freno: bool, pedir_barrel: int, pedir_vuelta: bool) -> void:
	ejes = ejes.limit_length(1.0)
	if sesgo != 0.0:
		ejes.x = clampf(ejes.x + sesgo, -1.0, 1.0)
	_paso_turbo(delta, turbo, freno)
	_paso_hover(delta, ejes)
	_paso_maniobras(delta, pedir_barrel, pedir_vuelta)
	var objetivo: float = _f("velocidad_base") * factor_empuje * tos
	if hover:
		# Sobrevuelo: quieta, o a paso lento hacia delante con freno + turbo.
		objetivo = DatosFreno.HOVER_AVANCE if turbo else 0.0
	elif turbo_activo:
		objetivo = _f("velocidad_turbo") * factor_empuje * factor_turbo * tos
	elif freno_activo:
		objetivo = _f("velocidad_freno")
	var tasa: float = _f("desaceleracion")
	if hover and objetivo < velocidad:
		tasa = minf(tasa, DatosFreno.HOVER_FRENADA) if velocidad <= _f("velocidad_freno") else tasa
	elif objetivo > velocidad:
		# Recuperar velocidad: motor tocado, frenos calientes y arranque en frío la alargan (nunca la impiden).
		tasa = _f("aceleracion") * factor_aceleracion * tos * (1.0 - DatosFreno.CALOR_PERDIDA * calor_freno)
		if arranque > 0.0:
			tasa *= lerpf(1.0, DatosFreno.ARRANQUE_FACTOR, clampf(arranque / DatosFreno.ARRANQUE_T, 0.0, 1.0))
	velocidad = move_toward(velocidad, objetivo, tasa * delta)
	if modo == RAIL:
		_paso_rail(delta, ejes)
	else:
		_paso_libre(delta, ejes)
	var objetivo_alabeo: float
	if modo == RAIL:
		objetivo_alabeo = vel_rail.x / _f("rail_velocidad_lateral") * _f("alabeo_max")
	else:
		objetivo_alabeo = vel_angular.x / _f("giro_guinada") * _f("alabeo_max")
	objetivo_alabeo += clampf(alabeo_manual, -1.0, 1.0) * _f("alabeo_manual") + alabeo_sesgo
	if hover:
		objetivo_alabeo += vel_deriva.x / DatosFreno.HOVER_DERIVA * DatosFreno.HOVER_ALABEO
	alabeo = lerpf(alabeo, objetivo_alabeo, 1.0 - exp(-_f("alabeo_respuesta") * delta))
	var objetivo_derrape: float = 0.0
	if modo == LIBRE and vuelta <= 0.0:
		objetivo_derrape = clampf(-vel_angular.x * float(DatosColisiones.REALISMO["derrape_ganancia"]),
			-float(DatosColisiones.REALISMO["derrape_max"]), float(DatosColisiones.REALISMO["derrape_max"]))
	derrape = lerpf(derrape, objetivo_derrape, 1.0 - exp(-float(DatosColisiones.REALISMO["derrape_respuesta"]) * delta))
	if barrel > 0.0:
		giro_barrel = float(barrel_dir) * TAU * (1.0 - barrel / _f("barrel_duracion"))
	else:
		giro_barrel = 0.0


func _paso_turbo(delta: float, turbo: bool, freno: bool) -> void:
	if _turbo_bloqueado and turbo_barra >= _f("turbo_minimo"):
		_turbo_bloqueado = false
	var puede: bool = not _turbo_bloqueado and turbo_barra > 0.0
	# v1.4 · FRENO LIBRE: el freno ya no depende de la barra de turbo (antes la gastaba y, con la barra vacía o bloqueada
	# tras usar el turbo, no frenaba: en pleno combate "a veces no frena") ni se anula si también se pulsa el turbo: manda
	# el freno. El turbo no entra durante el arranque en frío tras un sobrevuelo.
	freno_activo = freno
	turbo_activo = turbo and not freno and puede and arranque <= 0.0
	if freno_activo and not hover and velocidad > 1.0:
		freno_seguido += delta
		if freno_seguido > DatosFreno.CALOR_GRACIA:
			calor_freno = minf(1.0, calor_freno + delta / DatosFreno.CALOR_LLENAR)
	else:
		freno_seguido = 0.0
		calor_freno = maxf(0.0, calor_freno - delta / DatosFreno.CALOR_ENFRIAR)
	if turbo_activo:
		turbo_barra = maxf(0.0, turbo_barra - _f("turbo_gasto") * factor_gasto_turbo * delta)
		_turbo_espera = _f("turbo_espera")
		if turbo_barra <= 0.0:
			_turbo_bloqueado = true
			turbo_activo = false
	else:
		_turbo_espera = maxf(0.0, _turbo_espera - delta)
		if _turbo_espera <= 0.0:
			turbo_barra = minf(1.0, turbo_barra + _f("turbo_recarga") * delta)


## v1.4 · SOBREVUELO: en vuelo libre, el freno a fondo sostenido HOVER_SOSTENER s detiene la nave y la deja suspendida
## mientras se mantenga pisado (con cualquier presión). Al soltarlo arranca en frío.
func _paso_hover(delta: float, ejes: Vector2) -> void:
	if arranque > 0.0 and not hover:
		arranque = maxf(0.0, arranque - delta)
	if modo != LIBRE:
		hover = false
		hover_carga = 0.0
		return
	if hover:
		if not freno_activo:
			hover = false
			hover_carga = 0.0
			arranque = DatosFreno.ARRANQUE_T
			turbo_activo = false
		return
	if freno_activo and freno_presion >= DatosFreno.HOVER_PRESION and vuelta <= 0.0:
		# Frenar a fondo girando a tope es un viraje cerrado, no querer pararse: la carga espera (no sube ni baja).
		if ejes.length() <= DatosFreno.HOVER_STICK_MAX:
			hover_carga = minf(1.0, hover_carga + delta / DatosFreno.HOVER_SOSTENER)
		if hover_carga >= 1.0:
			hover = true
	else:
		hover_carga = maxf(0.0, hover_carga - delta * DatosFreno.HOVER_DESCARGA)


func _paso_maniobras(delta: float, pedir_barrel: int, pedir_vuelta: bool) -> void:
	_barrel_enfriamiento = maxf(0.0, _barrel_enfriamiento - delta)
	_vuelta_enfriamiento = maxf(0.0, _vuelta_enfriamiento - delta)
	if barrel > 0.0:
		barrel = maxf(0.0, barrel - delta)
		if barrel <= 0.0:
			_barrel_enfriamiento = _f("barrel_enfriamiento")
	elif pedir_barrel != 0 and _barrel_enfriamiento <= 0.0 and vuelta <= 0.0:
		barrel = _f("barrel_duracion")
		barrel_dir = signi(pedir_barrel)
	if vuelta > 0.0:
		vuelta = maxf(0.0, vuelta - delta)
		if vuelta <= 0.0:
			_vuelta_enfriamiento = _f("vuelta_enfriamiento")
			vel_angular = Vector2.ZERO
	elif pedir_vuelta and modo == LIBRE and _vuelta_enfriamiento <= 0.0 and barrel <= 0.0 			and turbo_barra >= _f("vuelta_turbo"):
		vuelta = _f("vuelta_duracion")
		turbo_barra -= _f("vuelta_turbo")
		_turbo_espera = _f("turbo_espera")
		_vuelta_rizo = 0.0
		_vuelta_tonel = 0.0
		# El medio tonel final gira hacia el lado al que ya se estaba girando (o a la derecha).
		_vuelta_dir = -1 if vel_angular.x < 0.0 else 1


func _paso_libre(delta: float, ejes: Vector2) -> void:
	var factor: float = 1.0
	if hover:
		factor = DatosFreno.HOVER_GIRO
	elif freno_activo:
		factor = _f("factor_giro_freno")
	elif turbo_activo:
		factor = _f("factor_giro_turbo")
	# v1.4: un ala dañada gira peor (sobre todo hacia el lado sano) y cabecea algo más lento.
	var lado: float = factor_giro_der if ejes.x > 0.0 else factor_giro_izq
	var objetivo: Vector2 = Vector2(ejes.x * _f("giro_guinada") * lado, ejes.y * _f("giro_cabeceo") * maxf(factor_giro_izq, factor_giro_der)) * factor
	if vuelta > 0.0 or _vuelta_tonel < PI and _vuelta_rizo > 0.0:
		_paso_vuelta(delta)
	else:
		vel_angular = vel_angular.lerp(objetivo, 1.0 - exp(-_f("respuesta_giro") * delta))
		orientacion = orientacion * Basis(Vector3.UP, -vel_angular.x * delta) * Basis(Vector3.RIGHT, vel_angular.y * delta)
		_nivelar(delta)
	orientacion = orientacion.orthonormalized()
	var lateral: Vector3 = Vector3.ZERO
	if barrel > 0.0:
		lateral = orientacion.x * float(barrel_dir) * _empuje_barrel()
	# v1.4 · sobrevuelo: desplazamiento lento lateral / vertical (al salir se apaga solo, con la misma inercia).
	var deriva_obj: Vector2 = deriva.limit_length(1.0) * DatosFreno.HOVER_DERIVA if hover else Vector2.ZERO
	vel_deriva = vel_deriva.lerp(deriva_obj, 1.0 - exp(-DatosFreno.HOVER_DERIVA_RESPUESTA * delta))
	if not hover and vel_deriva.length_squared() < 0.01:
		vel_deriva = Vector2.ZERO
	lateral += orientacion.x * vel_deriva.x + orientacion.y * vel_deriva.y
	desplazamiento = (-orientacion.z * velocidad + lateral) * delta


## Vuelta en U tipo Immelmann: medio rizo (cabeceo 180°) en el 60 % del tiempo y medio tonel (180°) en el resto.
## Se avanza por ángulo restante para terminar exactamente invertido y derecho.
func _paso_vuelta(delta: float) -> void:
	var duracion: float = _f("vuelta_duracion")
	if _vuelta_rizo < PI:
		var tasa: float = PI / (duracion * 0.6)
		var paso_rizo: float = minf(tasa * delta, PI - _vuelta_rizo)
		_vuelta_rizo += paso_rizo
		vel_angular = Vector2(0.0, tasa)
		orientacion = orientacion * Basis(Vector3.RIGHT, paso_rizo)
	else:
		var tasa_tonel: float = PI / (duracion * 0.4)
		var paso_tonel: float = minf(tasa_tonel * delta, PI - _vuelta_tonel)
		_vuelta_tonel += paso_tonel
		vel_angular = Vector2.ZERO
		orientacion = orientacion * Basis(Vector3.BACK, float(_vuelta_dir) * paso_tonel)
		if _vuelta_tonel >= PI:
			_vuelta_rizo = 0.0
			_vuelta_tonel = 0.0


## Lleva el "arriba" de la nave hacia el arriba del mundo (sin tocar el rumbo), salvo mirando casi en vertical.
func _nivelar(delta: float) -> void:
	var frente: Vector3 = -orientacion.z
	var vertical: float = frente.dot(Vector3.UP)
	if absf(vertical) > 0.94:
		return
	var deseado: Vector3 = (Vector3.UP - frente * vertical).normalized()
	var actual: Vector3 = orientacion.y
	var angulo: float = atan2(frente.dot(actual.cross(deseado)), actual.dot(deseado))
	var paso_max: float = clampf(_f("nivelado") * delta, 0.0, 1.0)
	orientacion = Basis(frente, angulo * paso_max) * orientacion


func _paso_rail(delta: float, ejes: Vector2) -> void:
	var lateral_max: float = _f("rail_velocidad_lateral")
	var lado_rail: float = factor_giro_der if ejes.x > 0.0 else factor_giro_izq
	vel_rail = vel_rail.lerp(Vector2(ejes.x * lado_rail, ejes.y) * lateral_max, 1.0 - exp(-_f("rail_respuesta") * delta))
	var mover: Vector2 = vel_rail
	if barrel > 0.0:
		mover.x += float(barrel_dir) * _empuje_barrel()
	var limites: Vector2 = Vector2(_f("rail_ancho"), _f("rail_alto"))
	var borde: float = _f("rail_borde")
	for eje: int in range(2):
		# Borde suave: hacia la pared la velocidad baja en proporción a lo que queda de margen.
		var hacia_fuera: bool = signf(mover[eje]) == signf(pos_rail[eje]) and pos_rail[eje] != 0.0
		var margen: float = limites[eje] - absf(pos_rail[eje])
		if hacia_fuera and margen < borde:
			var escala: float = clampf(margen / borde, 0.0, 1.0)
			mover[eje] *= escala
			if eje == 0:
				vel_rail.x *= escala
			else:
				vel_rail.y *= escala
	pos_rail += mover * delta
	pos_rail = pos_rail.clamp(-limites, limites)
	var objetivo_z: float = 0.0
	if turbo_activo:
		objetivo_z = -_f("rail_adelanto_turbo")
	elif freno_activo:
		objetivo_z = -_f("rail_retraso_freno")
	z_rail = lerpf(z_rail, objetivo_z, 1.0 - exp(-_f("rail_respuesta_z") * delta))
	vel_angular = Vector2.ZERO
	desplazamiento = Vector3.ZERO


## Velocidad lateral del barrel roll para recorrer `barrel_desplazamiento` m en `barrel_duracion` s.
func _empuje_barrel() -> float:
	return _f("barrel_desplazamiento") / _f("barrel_duracion")


## Inclinación del morro en raíl según hacia dónde se mueve en el plano (solo visual y para apuntar).
func basis_rail() -> Basis:
	var lateral_max: float = _f("rail_velocidad_lateral")
	var guinada: float = -vel_rail.x / lateral_max * 0.3
	var cabeceo: float = vel_rail.y / lateral_max * _f("cabeceo_rail_max")
	return Basis(Vector3.UP, guinada) * Basis(Vector3.RIGHT, cabeceo)


## Clasifica un choque (v1.3, ver DatosColisiones). `vel_mov`: vector de movimiento de la nave (m/s), `normal`: normal de la
## superficie, `nivel`: ficha de DatosDificultad. Devuelve {"clase": roce | medio | frontal, "cos": 0..1, "vn": m/s contra la
## pared, "dano": casco+escudo que quita (ya con dificultad y tope), "velocidad": fracción de velocidad que queda, "rebote",
## "aturdir": s, "trauma", "chispas"}. El daño de roce y medio parte de `dano_raspado` de la nave.
static func evaluar_choque(vel_mov: Vector3, normal: Vector3, ficha: Dictionary, nivel: Dictionary) -> Dictionary:
	var rapidez: float = vel_mov.length()
	var vn: float = maxf(0.0, -vel_mov.dot(normal))
	var coseno: float = clampf(vn / maxf(rapidez, 0.001), 0.0, 1.0)
	var clase: StringName = &"medio"
	if coseno < DatosColisiones.ROCE_COS:
		clase = &"roce"
	elif coseno >= DatosColisiones.FRONTAL_COS and vn >= DatosColisiones.FRONTAL_VN_MIN:
		clase = &"frontal"
	var base: Dictionary = DatosColisiones.CLASES[clase] as Dictionary
	var dano: float
	if clase == &"frontal":
		dano = (float(base["dano_base"]) + float(base["dano_por_ms"]) * (vn - DatosColisiones.FRONTAL_VN_MIN)) * float(nivel.get("choque_dano", 1.0))
		var total_max: float = float(ficha.get("vida", 100.0)) + float(ficha.get("escudo", 0.0))
		dano = minf(dano, total_max * float(nivel.get("choque_tope", 0.35)))
	else:
		dano = float(ficha.get("dano_raspado", 6.0)) * float(base["dano_factor"])
	var velocidad_resto: float = float(base["velocidad"])
	if velocidad_resto < 0.0:
		velocidad_resto = float(ficha.get("choque_velocidad", 0.7))
	var rebote: float = float(base["rebote"])
	if rebote < 0.0:
		rebote = float(ficha.get("rebote", 0.55))
	return {"clase": clase, "cos": coseno, "vn": vn, "dano": dano, "velocidad": velocidad_resto, "rebote": rebote,
		"aturdir": float(base["aturdir"]) * float(nivel.get("choque_aturdimiento", 1.0)), "trauma": float(base["trauma"]),
		"chispas": int(base["chispas"])}


## Alabeo visual total (giro + manual + barrel roll).
func alabeo_visual() -> float:
	return alabeo + giro_barrel
