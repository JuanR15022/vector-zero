class_name EnemigoCanonera
extends Enemigo
## Cañonera Rayo (GDD §6): se acerca o se aleja hasta media distancia, se DETIENE y barre con un rayo continuo:
## línea guía fina 1,0 s (aviso) → rayo 1,2 s (24 DPS) que sigue despacio al jugador. Esquivable con barrel roll,
## cambiando de altura o con turbo.

var rayo: Rayo = null
var _deseada: Vector3 = Vector3.FORWARD
var _quieta: bool = false
var _enfriamiento: float = 1.5


func al_iniciar() -> void:
	direccion = -global_basis.z
	_deseada = direccion
	_enfriamiento = 1.2 + Juego.rng.randf() * 1.5


func disparando() -> bool:
	return rayo != null and is_instance_valid(rayo) and not rayo.is_queued_for_deletion()


## Parpadea solo mientras se ve la línea guía (el aviso); con el rayo encendido ya no.
func en_aviso() -> bool:
	return estado == &"aviso" and disparando() and rayo.en_guia()


func decidir() -> void:
	var j: Nave = jugador()
	if j == null:
		return
	var hacia: Vector3 = j.global_position - global_position
	var distancia: float = hacia.length()
	match estado:
		&"aviso":
			_quieta = true
			if not disparando():
				rayo = null
				_enfriamiento = float(datos["enfriamiento"]) / Juego.factor(&"cadencia")
				cambiar_estado(&"atacar")
		_:
			_quieta = false
			_deseada = hacia
			if distancia < float(datos["distancia_min"]):
				_deseada = -hacia
			elif distancia <= float(datos["distancia_max"]):
				_quieta = true
				if _enfriamiento <= 0.0 and direccion.dot(hacia.normalized()) > 0.9:
					disparar_rayo()
	if not _quieta:
		var normal: Vector3 = evasion(direccion)
		if normal != Vector3.ZERO:
			_deseada = _deseada.normalized() + normal * 1.5


func disparar_rayo() -> void:
	avisar_ataque(&"aviso_canonera")
	rayo = Rayo.new()
	rayo.name = "Rayo"
	rayo.configurar(mision, {"guia": float(datos["aviso"]), "duracion": float(datos["rayo_duracion"]), "dps": float(datos["dps"]),
		"alcance": float(datos["rayo_alcance"]), "ancho": float(datos["rayo_ancho"]), "modo": Rayo.SEGUIR,
		"giro": float(datos["rayo_giro"])}, direccion, Vector3(0, 0, -(float(datos["radio"]) + 1.0)))
	add_child(rayo)


func mover(delta: float) -> void:
	_enfriamiento -= delta
	var j: Nave = jugador()
	if disparando():
		direccion = rayo.direccion
	elif j != null and _quieta:
		direccion = Util3D.girar_hacia(direccion, j.global_position - global_position, float(datos["giro"]) * delta)
	else:
		direccion = Util3D.girar_hacia(direccion, _deseada, float(datos["giro"]) * delta)
		global_position += direccion * float(datos["velocidad"]) * delta
	global_basis = Util3D.mirando(direccion)
