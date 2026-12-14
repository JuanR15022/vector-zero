class_name EnemigoFragata
extends Enemigo
## Fragata Yunque (GDD §6): nave menor lenta con casco central (este nodo) y 2 TORRETAS destruibles (enemigos propios,
## `torreta_fragata`, +200 c/u) que viajan pegadas al casco. Mantiene distancia rodeando al jugador; bocina + brillo
## 0,90 s → 4 misiles interceptables. Si cae el casco, las torretas que queden estallan sin puntaje.

var torretas: Array[Enemigo] = []
var _creadas: bool = false
var _deseada: Vector3 = Vector3.FORWARD
var _enfriamiento: float = 2.0
var _giro_rodeo: float = 1.0


func al_iniciar() -> void:
	direccion = -global_basis.z
	_deseada = direccion
	_enfriamiento = 2.0 + Juego.rng.randf() * 2.0
	_giro_rodeo = 1.0 if Juego.rng.randf() < 0.5 else -1.0


## Crea las torretas (una vez; necesita la misión y el tramo ya asignados, por eso no va en al_iniciar).
func crear_torretas() -> void:
	if _creadas or mision == null or not vivo():
		return
	_creadas = true
	for desplazamiento: Vector3 in datos["torretas"]:
		var torreta: Enemigo = mision.crear_enemigo(&"torreta_fragata", Transform3D(global_basis, global_transform * desplazamiento), tramo)
		torretas.append(torreta)


func torretas_vivas() -> int:
	var n: int = 0
	for torreta: Enemigo in torretas:
		if is_instance_valid(torreta) and torreta.vivo():
			n += 1
	return n


func decidir() -> void:
	crear_torretas()
	var j: Nave = jugador()
	if j == null:
		return
	var hacia: Vector3 = j.global_position - global_position
	var distancia: float = hacia.length()
	# Rodea al jugador a su distancia preferida.
	var tangente: Vector3 = hacia.cross(Vector3.UP) * _giro_rodeo
	if tangente.length_squared() < 0.01:
		tangente = Vector3.RIGHT
	var radial: float = clampf((distancia - float(datos["distancia"])) / float(datos["distancia"]), -1.0, 1.0)
	_deseada = tangente.normalized() + hacia.normalized() * radial * 1.5
	var normal: Vector3 = evasion(direccion)
	if normal != Vector3.ZERO:
		_deseada = _deseada.normalized() + normal * 2.0
	match estado:
		&"entrar", &"atacar":
			if _enfriamiento <= 0.0 and distancia < float(datos["alcance"]):
				avisar_ataque(&"aviso_bocina")
		&"aviso":
			if tiempo_estado >= float(datos["aviso"]):
				salva()
				_enfriamiento = float(datos["enfriamiento"]) / Juego.factor(&"cadencia")
				cambiar_estado(&"atacar")


## Misiles interceptables que salen hacia arriba y abiertos, y luego buscan al jugador.
func salva() -> Array[Enemigo]:
	var lanzados: Array[Enemigo] = []
	if mision == null:
		return lanzados
	var cantidad: int = int(datos["misiles"])
	for k: int in range(cantidad):
		var abierto: float = float(k) - float(cantidad - 1) * 0.5
		var punto: Vector3 = global_transform * Vector3(abierto * 2.5, float(datos["radio"]) * 0.5, 0.0)
		var salida: Vector3 = global_basis * Vector3(abierto * 0.4, 1.0, -0.3)
		lanzados.append(mision.crear_enemigo(StringName(datos["misil_tipo"]), Transform3D(Util3D.mirando(salida), punto), tramo))
	Sonido.efecto(&"misil_enemigo", global_position)
	return lanzados


func mover(delta: float) -> void:
	_enfriamiento -= delta
	direccion = Util3D.girar_hacia(direccion, _deseada, float(datos["giro"]) * delta)
	global_position += direccion * float(datos["velocidad"]) * delta
	global_basis = Util3D.mirando(direccion)
	var desplazamientos: Array = datos["torretas"]
	for i: int in range(torretas.size()):
		var torreta: Enemigo = torretas[i]
		if is_instance_valid(torreta) and torreta.vivo():
			torreta.global_position = global_transform * (desplazamientos[i] as Vector3)


func _apagar_torretas(con_explosion: bool) -> void:
	for torreta: Enemigo in torretas:
		if is_instance_valid(torreta) and torreta.vivo():
			if con_explosion:
				torreta.explotar_sin_puntaje()
			else:
				torreta.retirar()


func al_morir() -> void:
	_apagar_torretas(true)


func retirar() -> void:
	_apagar_torretas(false)
	super.retirar()


func explotar_sin_puntaje() -> void:
	_apagar_torretas(true)
	super.explotar_sin_puntaje()
