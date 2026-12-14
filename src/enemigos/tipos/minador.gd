class_name EnemigoMinador
extends Enemigo
## Minador Panal (GDD §6): lento, se adelanta a la ruta del jugador y siembra minas de proximidad (hasta 3 vivas). Antes
## de soltar cada mina parpadea (aviso); la mina tiene su propio aviso antes de estallar. No dispara.

var _deseada: Vector3 = Vector3.FORWARD
var _enfriamiento: float = 1.5
var minas: Array[Enemigo] = []


func al_iniciar() -> void:
	direccion = -global_basis.z
	_deseada = direccion
	_enfriamiento = 1.0 + Juego.rng.randf() * 1.5


func minas_vivas() -> int:
	var vivas: Array[Enemigo] = []
	for mina: Enemigo in minas:
		if is_instance_valid(mina) and mina.vivo():
			vivas.append(mina)
	minas = vivas
	return minas.size()


func decidir() -> void:
	var j: Nave = jugador()
	if j == null:
		return
	# Se adelanta a donde va a estar el jugador, pero sin pegarse a él.
	var futuro: Vector3 = j.global_position + j.velocidad_mundo * float(datos["adelanto"])
	var hacia_jugador: Vector3 = j.global_position - global_position
	_deseada = futuro - global_position
	if hacia_jugador.length() < float(datos["distancia_min"]):
		_deseada = -hacia_jugador
	match estado:
		&"entrar", &"atacar":
			if _enfriamiento <= 0.0 and hacia_jugador.length() < float(datos["alcance"]) and minas_vivas() < int(datos["minas_max"]):
				avisar_ataque(&"aviso_panal")
		&"aviso":
			if tiempo_estado >= float(datos["aviso"]):
				soltar_mina()
				_enfriamiento = float(datos["enfriamiento"]) / Juego.factor(&"cadencia")
				cambiar_estado(&"atacar")
	var normal: Vector3 = evasion(direccion)
	if normal != Vector3.ZERO:
		_deseada = _deseada.normalized() + normal * 1.5


func soltar_mina() -> Enemigo:
	if mision == null:
		return null
	var punto: Vector3 = global_position - direccion * (float(datos["radio"]) + 3.0)
	var mina: Enemigo = mision.crear_enemigo(&"mina", Transform3D(global_basis, punto), tramo)
	minas.append(mina)
	return mina


func mover(delta: float) -> void:
	_enfriamiento -= delta
	direccion = Util3D.girar_hacia(direccion, _deseada, float(datos["giro"]) * delta)
	global_position += direccion * float(datos["velocidad"]) * delta
	global_basis = Util3D.mirando(direccion)
