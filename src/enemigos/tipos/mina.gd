class_name EnemigoMina
extends Enemigo
## Mina de proximidad del Minador Panal (GDD §6: 20 HP). Deriva despacio; si el jugador entra en su radio de
## activación parpadea en rojo rápido 0,80 s y estalla (r = 12 m, 28). Se desactiva sola al cabo de `vida_max` s.

var _vida_restante: float = 0.0
var _deriva: Vector3 = Vector3.ZERO


## v1.4 · SIGILO: no detecta a distancia.
func cuenta_sigilo() -> bool:
	return false


func al_iniciar() -> void:
	direccion = -global_basis.z
	_vida_restante = float(datos["vida_max"])
	var rng: RandomNumberGenerator = Juego.rng
	_deriva = Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).limit_length(1.0) * float(datos["deriva"])
	cambiar_estado(&"armada")


func prioridad_bot() -> float:
	return 1.4


func decidir() -> void:
	var j: Nave = jugador()
	match estado:
		&"armada":
			if j != null and global_position.distance_to(j.global_position) < float(datos["activacion"]):
				avisar_ataque(&"aviso_mina")
		&"aviso":
			if tiempo_estado >= float(datos["aviso"]):
				_estallar()


func mover(delta: float) -> void:
	_vida_restante -= delta
	if _vida_restante <= 0.0 and estado != &"aviso":
		explotar_sin_puntaje()
		return
	global_position += _deriva * delta


func _estallar() -> void:
	var j: Nave = jugador()
	if j != null and global_position.distance_to(j.global_position) <= float(datos["radio_explosion"]):
		var golpe: Golpe = Golpe.new(float(datos["dano"]) * Juego.factor(&"dano"), Golpe.EXPLOSION, self, global_position)
		golpe.bando = Capas.BANDO_ENEMIGO
		j.salud.recibir(golpe)
	if mision != null:
		mision.explosiones.crear(global_position, float(datos["radio_explosion"]) * 0.6)
	explotar_sin_puntaje()
