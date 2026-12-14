class_name ArmasNave
extends RefCounted
## Armas primarias de la nave (GDD §3 + fase 9C armas por rareza): dispara usando la ficha de DatosRareza equipada
## (estándar, ráfaga, perdigonada, rebote, perforante, cadena eléctrica, explosivo o crítico por combo) manteniendo
## `cadencia` compatible con el gatillo analógico.

var datos: Dictionary = DatosArmas.LASER
## Escalón temporal del láser (DatosArmas.LASER_NIVELES; lo pone la nave desde su EquipoNave).
var nivel: Dictionary = DatosArmas.LASER_NIVELES[0]
var arma_id: StringName = &"laser_estandar"
var arma_datos: Dictionary = DatosRareza.arma(&"laser_estandar")
var dano: float = 14.0
var cadencia: float = 6.5
var bono_dano_temp: float = 1.0
var bono_cadencia_piloto: float = 1.0
## v1.4: cadencia con la zona de armas dañada (1 = sana). La pone la Nave cada tick.
var factor_cadencia_zona: float = 1.0
var combo_actual: int = 0
var disparos: int = 0
var _enfriamiento: float = 0.0
var _rafaga_restante: int = 0
var _rafaga_reloj: float = 0.0


func configurar(datos_nave: Dictionary) -> void:
	dano = float(datos_nave["laser_dano"])
	cadencia = float(datos_nave["laser_cadencia"])
	equipar(arma_id)


func equipar(id: StringName) -> void:
	if DatosRareza.existe(id) and StringName(DatosRareza.arma(id).get("ranura", &"primaria")) == &"primaria":
		arma_id = id
	else:
		arma_id = &"laser_estandar"
	arma_datos = DatosRareza.arma(arma_id)
	_rafaga_restante = 0
	_rafaga_reloj = 0.0


func actualizar(delta: float, disparando: bool, origen: Transform3D, vel_nave: Vector3, candidatos: Array[Enemigo], pool: PoolProyectiles, quien: Node) -> int:
	_enfriamiento = maxf(-0.05, _enfriamiento - delta)
	if pool == null:
		return 0
	var lanzados: int = 0
	if _rafaga_restante > 0:
		_rafaga_reloj -= delta
		if _rafaga_reloj <= 0.0:
			_rafaga_restante -= 1
			_rafaga_reloj = float(arma_datos.get("intervalo_rafaga", 0.055))
			lanzados += _disparar_salva(origen, vel_nave, candidatos, pool, quien)
	if not disparando or _enfriamiento > 0.0:
		return lanzados
	var cad_efec: float = maxf(0.5, cadencia * float(arma_datos.get("cadencia_factor", 1.0)) * bono_cadencia_piloto * factor_cadencia_zona)
	_enfriamiento += 1.0 / cad_efec
	lanzados += _disparar_salva(origen, vel_nave, candidatos, pool, quien)
	if StringName(arma_datos.get("mecanica", &"estandar")) == &"rafaga":
		_rafaga_restante = maxi(0, int(arma_datos.get("pulsos_rafaga", 3)) - 1)
		_rafaga_reloj = float(arma_datos.get("intervalo_rafaga", 0.055))
	return lanzados


func _disparar_salva(origen: Transform3D, vel_nave: Vector3, candidatos: Array[Enemigo], pool: PoolProyectiles, quien: Node) -> int:
	var mecanica: StringName = StringName(arma_datos.get("mecanica", &"estandar"))
	var rapidez: float = float(nivel.get("velocidad", datos["velocidad"])) * float(arma_datos.get("velocidad_factor", 1.0))
	var frente: Vector3 = -origen.basis.z.normalized()
	var blanco: Enemigo = elegir_asistido(origen.origin, frente, candidatos)
	var lanzados: int = 0
	var haces: int = int(nivel.get("haces", 2))
	var separacion: float = float(datos["separacion"]) + float(nivel.get("ancho", 0.0))
	var dano_haz: float = dano * float(nivel.get("dano", 1.0)) * float(arma_datos.get("dano_factor", 1.0)) * bono_dano_temp
	var extra: Dictionary = _extra_proyectil(mecanica, rapidez)

	if mecanica == &"perdigon":
		var perdigones: int = int(arma_datos.get("perdigones", 5)) + maxi(0, haces - 2)
		var disp: float = float(arma_datos.get("dispersion", 0.11))
		for k: int in range(perdigones):
			var frac: float = (-1.0 + 2.0 * float(k) / float(maxi(1, perdigones - 1)))
			var dir_p: Vector3 = (frente + origen.basis.x * frac * disp + origen.basis.y * Juego.rng.randf_range(-disp * 0.4, disp * 0.4)).normalized()
			var salida_p: Vector3 = origen * Vector3(frac * 0.9, -0.15, -2.5)
			if pool.disparar_avanzado(salida_p, dir_p * rapidez + vel_nave, dano_haz, quien, extra) >= 0:
				lanzados += 1
	else:
		for k: int in range(haces):
			# 2 haces: -1 y 1; 3 haces: -1, 0 y 1.
			var lado: float = -1.0 + 2.0 * float(k) / float(maxi(1, haces - 1))
			var salida: Vector3 = origen * Vector3(separacion * lado, -0.15, -2.6)
			var direccion: Vector3 = frente
			if blanco != null:
				direccion = (Util3D.intercepcion(salida, blanco.global_position, blanco.velocidad_mundo - vel_nave, rapidez) - salida).normalized()
			if pool.disparar_avanzado(salida, direccion * rapidez + vel_nave, dano_haz, quien, extra) >= 0:
				lanzados += 1
	disparos += 1
	Sonido.efecto(DatosRareza.sonido_de_arma(arma_id), origen.origin)
	Efectos.disparo_laser(origen, haces, separacion, nivel)
	return lanzados


func _extra_proyectil(mecanica: StringName, rapidez: float) -> Dictionary:
	var extra: Dictionary = {}
	if arma_datos.has("alcance"):
		extra["vida"] = float(arma_datos["alcance"]) / maxf(rapidez, 1.0)
	match mecanica:
		&"rebote":
			extra["rebotes"] = int(arma_datos.get("rebotes", 2))
			extra["especial"] = &"rebote"
		&"perforante":
			extra["perforante"] = true
			extra["rebotes"] = int(arma_datos.get("perforaciones", 2))
		&"cadena":
			extra["especial"] = &"cadena"
		&"explosivo":
			extra["especial"] = &"explosivo"
			extra["radio_area"] = float(arma_datos.get("radio_area", 14.0))
		&"critico_combo":
			var prob: float = minf(float(arma_datos.get("critico_max", 0.45)),
				float(arma_datos.get("critico_base", 0.15)) + float(combo_actual) * float(arma_datos.get("critico_por_combo", 0.015)))
			if Juego.rng.randf() < prob:
				extra["critico"] = true
				extra["especial"] = &"critico_combo"
	return extra


## Enemigo más alineado con el morro dentro del cono de asistencia (o null).
func elegir_asistido(desde: Vector3, frente: Vector3, candidatos: Array[Enemigo]) -> Enemigo:
	var mejor: Enemigo = null
	var mejor_angulo: float = float(datos["asistencia_cono"])
	var alcance: float = float(datos["asistencia_alcance"])
	for enemigo: Enemigo in candidatos:
		# Solo lo que se puede dañar: nada de curvar el tiro hacia un núcleo de jefe protegido.
		if not is_instance_valid(enemigo) or not enemigo.atacable():
			continue
		var hacia: Vector3 = enemigo.global_position - desde
		var distancia: float = hacia.length()
		if distancia > alcance or distancia < 1.0:
			continue
		var angulo: float = frente.angle_to(hacia)
		if angulo < mejor_angulo:
			mejor_angulo = angulo
			mejor = enemigo
	return mejor
