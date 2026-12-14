class_name EnemigoAriete
extends Enemigo
## Ariete Bisonte (v1.2, paquete P): nave pesada con BLINDAJE FRONTAL ámbar. De frente el láser rebota (los misiles,
## las explosiones y los golpes perforantes sí entran); por los lados y por detrás recibe daño normal.
## Acecha encarando al jugador a media distancia; con el jugador a tiro BRAMA (aviso 0,9 s: el motor se enciende y la
## placa parpadea) y EMBISTE en línea casi recta a 118 m/s. Si te toca, choque de 26. Al pasarse de largo frena y gira
## despacio unos segundos: ese es el momento de flanquearlo y darle por la cola.
## Contraataque: apartarse de lado al oír el bramido (el barrel roll no sirve: es un choque) y disparar a la cola, o
## fijarlo con misiles. El bot lo flanquea y se aparta de la carga.

var _deseada: Vector3 = Vector3.FORWARD
var _enfriamiento: float = 1.5
var _choco: bool = false
var _placa: MeshInstance3D = null
## Láseres que el blindaje paró (pruebas y estadística).
var rebotes: int = 0

static var _mat_placa: StandardMaterial3D = null
static var _mat_placa_aviso: StandardMaterial3D = null


func al_iniciar() -> void:
	direccion = -global_basis.z
	var j: Nave = jugador()
	if j != null:
		direccion = (j.global_position - global_position).normalized()
	_deseada = direccion
	_enfriamiento = 1.2 + Juego.rng.randf() * 1.2
	cambiar_estado(&"acechar")
	_placa = MeshInstance3D.new()
	_placa.name = "Blindaje"
	_placa.mesh = Mallas.obtener(&"escudo_frontal")
	_placa.material_override = material_placa(false)
	_placa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var radio: float = float(datos["radio"])
	_placa.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled_local(Vector3(radio * 1.25, radio * 0.45, radio * 1.1)),
		Vector3(0, 0, -radio * 0.85))
	add_child(_placa)


## Material de la placa (ámbar; más brillante mientras brama). Compartido por todos los Arietes.
static func material_placa(aviso: bool) -> StandardMaterial3D:
	if _mat_placa == null:
		_mat_placa = StandardMaterial3D.new()
		_mat_placa.albedo_color = Color(1.0, 0.78, 0.1, 0.45)
		_mat_placa.emission_enabled = true
		_mat_placa.emission = Color(1.0, 0.72, 0.08)
		_mat_placa.emission_energy_multiplier = 1.8
		_mat_placa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_placa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_placa.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat_placa_aviso = _mat_placa.duplicate() as StandardMaterial3D
		_mat_placa_aviso.albedo_color = Color(1.0, 0.9, 0.35, 0.8)
		_mat_placa_aviso.emission_energy_multiplier = 5.0
	return _mat_placa_aviso if aviso else _mat_placa


func embistiendo() -> bool:
	return estado == &"carga"


func expuesto() -> bool:
	return estado == &"recuperar"


## ¿Un disparo desde "desde" pega en la placa? (cono frontal respecto a hacia dónde mira).
func cubre(desde: Vector3, protegido: Enemigo) -> bool:
	if protegido != self or not vivo():
		return false
	var hacia: Vector3 = desde - global_position
	if hacia.length_squared() < 0.0001:
		return false
	return hacia.normalized().dot(direccion) > float(datos["cono_blindaje"])


func blindado_desde(desde: Vector3) -> bool:
	return cubre(desde, self)


func filtrar_golpe(golpe: Golpe, dano: float) -> float:
	if golpe.perforante or golpe.tipo != Golpe.LASER:
		return dano
	var origen: Vector3 = golpe.posicion
	if golpe.origen is Node3D and is_instance_valid(golpe.origen):
		origen = (golpe.origen as Node3D).global_position
	if not cubre(origen, self):
		return dano
	rebotes += 1
	Sonido.efecto(&"impacto_escudo", golpe.posicion)
	if mision != null:
		Efectos.emitir_restos(golpe.posicion, direccion * 10.0, 3, 0.25, Color(1.0, 0.8, 0.2))
	return 0.0


func prioridad_bot() -> float:
	# Embistiendo hay que apartarse, no dispararle; expuesto es el mejor momento.
	return 0.6 if expuesto() else 1.0


func decidir() -> void:
	var j: Nave = jugador()
	if j == null:
		# Sin jugador (derribado): no sigue embistiendo a ciegas con el rumbo viejo.
		if estado == &"carga" or estado == &"aviso":
			cambiar_estado(&"recuperar")
		return
	var hacia: Vector3 = j.global_position - global_position
	var distancia: float = hacia.length()
	match estado:
		&"acechar", &"entrar":
			# Se queda a media distancia encarándolo (la placa siempre hacia él).
			var punto: Vector3 = j.global_position - hacia.normalized() * float(datos["distancia"])
			_deseada = hacia
			var mover_a: Vector3 = punto - global_position
			if mover_a.length() > 15.0:
				_deseada = hacia.normalized() * 0.7 + mover_a.normalized() * 0.3
			var normal: Vector3 = evasion(direccion)
			if normal != Vector3.ZERO:
				_deseada = _deseada.normalized() + normal * 1.5
			if _enfriamiento <= 0.0 and distancia < float(datos["alcance_carga"]) and direccion.dot(hacia.normalized()) > 0.9:
				avisar_ataque(StringName(datos.get("sonido_aviso", &"aviso_carga")))
		&"aviso":
			# Apunta adonde estará el jugador y fija el rumbo al terminar el bramido.
			_deseada = Util3D.intercepcion(global_position, j.global_position, j.velocidad_mundo, float(datos["velocidad_carga"])) - global_position
			if tiempo_estado >= float(datos["aviso"]):
				_choco = false
				cambiar_estado(&"carga")
		&"carga":
			# Casi recto: corrige muy poco (lo esquiva quien se aparta de lado).
			_deseada = hacia
			if tiempo_estado >= float(datos["carga_max"]) or (distancia > 60.0 and direccion.dot(hacia.normalized()) < -0.2):
				cambiar_estado(&"recuperar")
		&"recuperar":
			_deseada = hacia
			if tiempo_estado >= float(datos["recuperar"]):
				_enfriamiento = float(datos["enfriamiento"]) / Juego.factor(&"cadencia")
				cambiar_estado(&"acechar")


func mover(delta: float) -> void:
	_enfriamiento -= delta
	var rapidez: float = float(datos["velocidad"])
	var giro: float = float(datos["giro"])
	match estado:
		&"aviso":
			rapidez *= 0.35
			giro *= 1.6
		&"carga":
			rapidez = float(datos["velocidad_carga"])
			giro = float(datos["giro_carga"])
		&"recuperar":
			rapidez = float(datos["velocidad_recuperar"])
			giro = float(datos["giro_recuperar"])
	direccion = Util3D.girar_hacia(direccion, _deseada, giro * delta)
	var paso: Vector3 = direccion * rapidez * delta
	if estado == &"carga":
		var j: Nave = jugador()
		if j != null and not _choco and global_position.distance_to(j.global_position) < float(datos["radio_choque"]):
			_choco = true
			var golpe: Golpe = Golpe.new(float(datos["dano_choque"]) * Juego.factor(&"dano"), Golpe.CHOQUE, self, global_position)
			golpe.bando = Capas.BANDO_ENEMIGO
			j.salud.recibir(golpe)
			Sonido.efecto(&"choque_terreno", global_position)
			Efectos.agregar_trauma(0.5)
		# Una roca delante corta la carga (no la atraviesa).
		if evasion(direccion) != Vector3.ZERO and tiempo_estado > 0.2:
			cambiar_estado(&"recuperar")
	if aturdido <= 0.0:
		global_position += paso
	global_basis = Util3D.mirando(direccion)
	if _placa != null:
		_placa.material_override = material_placa(en_aviso() or estado == &"carga")
