class_name EnemigoPortador
extends Enemigo
## Portador Égida (GDD §6): escudero lento con ESCUDO FRONTAL (`escudo_frontal` puntos) que encara al jugador. Los
## golpes que llegan por delante los absorbe el escudo (también los dirigidos a los 2 aliados que protege, si están a
## menos de `radio_proteccion`); por detrás o con un golpe perforante pasan directo a la vida. Roto el escudo, queda
## expuesto. Arco de carga 0,80 s → orbe lento e interceptable.

var escudo_frontal: float = 0.0
var protegidos: Array[Enemigo] = []
var _mover_a: Vector3 = Vector3.ZERO
var _enfriamiento: float = 1.5
var _reloj_proteccion: float = 0.0
var _visual_escudo: MeshInstance3D = null


func al_iniciar() -> void:
	direccion = -global_basis.z
	escudo_frontal = float(datos["escudo_frontal"]) * Juego.factor(&"vida")
	_enfriamiento = 1.0 + Juego.rng.randf() * 1.5
	_visual_escudo = MeshInstance3D.new()
	_visual_escudo.name = "EscudoFrontal"
	_visual_escudo.mesh = Mallas.obtener(&"escudo_frontal")
	_visual_escudo.material_override = Materiales.obtener(&"escudo_enemigo")
	_visual_escudo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var radio: float = float(datos["radio"])
	# El casquete (cúpula hacia +Y) se gira para mirar hacia -Z, un poco por delante del casco.
	_visual_escudo.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled_local(Vector3(radio * 1.5, radio * 0.6, radio * 1.5)),
		Vector3(0, 0, -radio * 0.9))
	add_child(_visual_escudo)


func escudo_activo() -> bool:
	return escudo_frontal > 0.0


## ¿Un golpe desde `desde` contra `protegido` lo para el escudo? (delante del Portador y protegido cerca).
func cubre(desde: Vector3, protegido: Enemigo) -> bool:
	if not escudo_activo() or not vivo():
		return false
	if protegido != self and protegido.global_position.distance_to(global_position) > float(datos["radio_proteccion"]):
		return false
	var hacia: Vector3 = desde - global_position
	if hacia.length_squared() < 0.0001:
		return false
	return hacia.normalized().dot(direccion) > float(datos["cono_escudo"])


func blindado_desde(desde: Vector3) -> bool:
	return cubre(desde, self)


func filtrar_golpe(golpe: Golpe, dano: float) -> float:
	return absorber(golpe, dano, self)


func absorber(golpe: Golpe, dano: float, protegido: Enemigo) -> float:
	if golpe.perforante or not cubre(_origen_golpe(golpe), protegido):
		return dano
	escudo_frontal -= dano
	_destello = 0.06
	Sonido.efecto(&"impacto_escudo", golpe.posicion)
	if escudo_frontal > 0.0:
		return 0.0
	# Se rompe: lo que sobra del golpe pasa.
	var sobra: float = -escudo_frontal
	escudo_frontal = 0.0
	_romper_escudo()
	return sobra


func _origen_golpe(golpe: Golpe) -> Vector3:
	if golpe.origen is Node3D and is_instance_valid(golpe.origen):
		return (golpe.origen as Node3D).global_position
	return golpe.posicion


func _romper_escudo() -> void:
	if _visual_escudo != null:
		_visual_escudo.visible = false
	if mision != null:
		mision.explosiones.crear(global_position + direccion * float(datos["radio"]), float(datos["radio"]))
	Sonido.efecto(&"escudo_roto", global_position)
	_soltar_protegidos()


func _soltar_protegidos() -> void:
	for aliado: Enemigo in protegidos:
		if is_instance_valid(aliado) and aliado.protector == self:
			aliado.protector = null
	protegidos.clear()


## Elige hasta N aliados cercanos sin protector (solo tipos con "protegible" en sus datos). O(N·enemigos) a 1 Hz.
func _actualizar_protegidos() -> void:
	_soltar_protegidos()
	if mision == null or not escudo_activo():
		return
	var radio: float = float(datos["radio_proteccion"])
	var maximo: int = int(datos["protegidos"])
	while protegidos.size() < maximo:
		var mejor: Enemigo = null
		var mejor_d: float = radio
		for aliado: Enemigo in mision.enemigos:
			if not is_instance_valid(aliado) or aliado == self or not aliado.vivo() or aliado.protector != null \
					or not bool(aliado.datos.get("protegible", false)):
				continue
			var d: float = aliado.global_position.distance_to(global_position)
			if d < mejor_d:
				mejor_d = d
				mejor = aliado
		if mejor == null:
			break
		mejor.protector = self
		protegidos.append(mejor)


func decidir() -> void:
	_reloj_proteccion -= 1.0 / DatosEnemigos.IA_HZ
	if _reloj_proteccion <= 0.0:
		_reloj_proteccion = float(datos["proteccion_cada"])
		_actualizar_protegidos()
	var j: Nave = jugador()
	if j == null:
		_mover_a = Vector3.ZERO
		return
	var desde_jugador: Vector3 = global_position - j.global_position
	var distancia: float = desde_jugador.length()
	# Se queda a media distancia con el escudo hacia el jugador.
	var punto: Vector3 = j.global_position + desde_jugador.normalized() * float(datos["distancia"])
	_mover_a = punto - global_position
	if _mover_a.length() < 12.0:
		_mover_a = Vector3.ZERO
	else:
		var normal: Vector3 = evasion(_mover_a)
		if normal != Vector3.ZERO:
			_mover_a = _mover_a.normalized() + normal * 1.5
	match estado:
		&"entrar", &"atacar":
			if _enfriamiento <= 0.0 and distancia < float(datos["alcance"]) and direccion.dot(-desde_jugador.normalized()) > 0.85:
				avisar_ataque(&"aviso_carga")
		&"aviso":
			if tiempo_estado >= float(datos["aviso"]):
				lanzar_orbe()
				_enfriamiento = float(datos["enfriamiento"]) / Juego.factor(&"cadencia")
				cambiar_estado(&"atacar")


func lanzar_orbe() -> Enemigo:
	if mision == null:
		return null
	var punto: Vector3 = global_position + direccion * (float(datos["radio"]) + 3.0)
	Sonido.efecto(&"orbe", punto)
	return mision.crear_enemigo(StringName(datos["orbe"]), Transform3D(Util3D.mirando(direccion), punto), tramo)


func mover(delta: float) -> void:
	_enfriamiento -= delta
	var j: Nave = jugador()
	if j != null:
		direccion = Util3D.girar_hacia(direccion, j.global_position - global_position, float(datos["giro"]) * delta)
	if _mover_a != Vector3.ZERO:
		global_position += _mover_a.normalized() * float(datos["velocidad"]) * delta
	global_basis = Util3D.mirando(direccion)


func al_morir() -> void:
	_soltar_protegidos()
