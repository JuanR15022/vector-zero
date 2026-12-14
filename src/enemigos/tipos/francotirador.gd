class_name EnemigoFrancotirador
extends Enemigo
## Francotirador Aguja (v1.2, paquete P): nave larga y fina de acento blanco hielo que se queda LEJOS (300-520 m) y
## dispara un láser cargado. Aviso: una línea de puntería fina (Rayo) que se engrosa y sigue al jugador durante la
## carga con un zumbido que sube; los últimos "fijar_antes" s la línea SE QUEDA FIJA (parpadea) y luego sale el disparo
## instantáneo (~29 de daño). Contraataque: al ver que la línea se fija, un quiebro lateral (o un barrel roll, que la
## esquiva como a cualquier láser); o ir a por él: es frágil y se aparta despacio. El bot se aparta de la línea (Rayo en
## mision.rayos) y hace barrel roll si no le da tiempo.

var _mover_a: Vector3 = Vector3.ZERO
var _enfriamiento: float = 2.0
var rayo: Rayo = null
## Disparos completados (pruebas).
var disparos: int = 0

static var _mat_guia: StandardMaterial3D = null
static var _mat_disparo: StandardMaterial3D = null


func al_iniciar() -> void:
	direccion = -global_basis.z
	_enfriamiento = 1.5 + Juego.rng.randf() * 2.0
	cambiar_estado(&"apostarse")
	# Silueta de aguja: el modelo estirado a lo largo.
	if modelo != null:
		modelo.scale = Vector3(0.7, 0.7, 1.45)


static func materiales() -> Array[StandardMaterial3D]:
	if _mat_guia == null:
		_mat_guia = StandardMaterial3D.new()
		_mat_guia.albedo_color = Color(0.75, 0.92, 1.0)
		_mat_guia.emission_enabled = true
		_mat_guia.emission = Color(0.7, 0.9, 1.0)
		_mat_guia.emission_energy_multiplier = 5.0
		_mat_guia.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_disparo = _mat_guia.duplicate() as StandardMaterial3D
		_mat_disparo.albedo_color = Color(1.0, 1.0, 1.0)
		_mat_disparo.emission = Color(0.85, 0.97, 1.0)
		_mat_disparo.emission_energy_multiplier = 9.0
	return [_mat_guia, _mat_disparo]


func prioridad_bot() -> float:
	return float(datos.get("prioridad_bot", 0.7))


func cargando() -> bool:
	return rayo != null and is_instance_valid(rayo) and not rayo.is_queued_for_deletion()


func decidir() -> void:
	var j: Nave = jugador()
	if j == null:
		_mover_a = Vector3.ZERO
		return
	var desde_jugador: Vector3 = global_position - j.global_position
	var distancia: float = desde_jugador.length()
	# Se mantiene en su franja de distancia (se aparta si el jugador se le echa encima).
	var objetivo: float = clampf(distancia, float(datos["distancia_min"]), float(datos["distancia_max"]))
	var punto: Vector3 = j.global_position + desde_jugador.normalized() * objetivo
	_mover_a = punto - global_position
	if _mover_a.length() < 12.0:
		_mover_a = Vector3.ZERO
	else:
		var normal: Vector3 = evasion(_mover_a)
		if normal != Vector3.ZERO:
			_mover_a = _mover_a.normalized() + normal * 1.5
	match estado:
		&"entrar", &"apostarse":
			if _enfriamiento <= 0.0 and distancia < float(datos["alcance"]) * 0.95 and direccion.dot(-desde_jugador.normalized()) > 0.9:
				disparar()
		&"aviso":
			if not cargando():
				disparos += 1
				_enfriamiento = float(datos["enfriamiento"]) / Juego.factor(&"cadencia")
				cambiar_estado(&"apostarse")


## Empieza la carga: estado de aviso + Rayo con línea guía que se fija antes de disparar.
func disparar() -> Rayo:
	if mision == null:
		return null
	avisar_ataque(StringName(datos.get("sonido_aviso", &"aviso_rayo")))
	var mats: Array[StandardMaterial3D] = materiales()
	rayo = Rayo.new()
	rayo.name = "Disparo"
	var j: Nave = jugador()
	var dir: Vector3 = (j.global_position - global_position) if j != null else direccion
	rayo.configurar(mision, {
		"guia": float(datos["aviso"]),
		"duracion": float(datos["disparo_duracion"]),
		"dps": float(datos["dps"]),
		"alcance": float(datos["alcance"]),
		"ancho": float(datos["ancho"]),
		"modo": Rayo.SEGUIR,
		"giro": float(datos["rayo_giro"]),
		"fijar_antes": float(datos["fijar_antes"]),
		"carga_visible": true,
		"sonido_aviso": &"",
		"sonido": &"francotirador_disparo",
		"material_guia": mats[0],
		"material_activo": mats[1],
	}, dir, Vector3(0, 0, -float(datos["radio"]) * 1.2))
	add_child(rayo)
	return rayo


func mover(delta: float) -> void:
	_enfriamiento -= delta
	var j: Nave = jugador()
	if j != null:
		direccion = Util3D.girar_hacia(direccion, j.global_position - global_position, float(datos["giro"]) * delta)
	if _mover_a != Vector3.ZERO and not cargando():
		global_position += _mover_a.normalized() * float(datos["velocidad"]) * delta
	global_basis = Util3D.mirando(direccion)
