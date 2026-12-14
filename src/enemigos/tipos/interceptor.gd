class_name EnemigoInterceptor
extends EnemigoCaza
## Interceptor Lanza (GDD §6): caza pesado que flanquea (ataca desde un costado del jugador) y esquiva de lado cuando el
## jugador lo apunta SIN tenerlo fijado (fijarlo con misiles lo deja expuesto). Retícula láser 0,70 s → 3 haces.

var _flanco: float = 1.0
var _esquiva_t: float = 0.0
var _esquiva_enfriamiento: float = 0.0
var _esquiva_dir: Vector3 = Vector3.ZERO


func al_iniciar() -> void:
	super.al_iniciar()
	_flanco = 1.0 if Juego.rng.randf() < 0.5 else -1.0


func objetivo_ataque(j: Nave) -> Vector3:
	var derecha: Vector3 = Util3D.mirando(j.frente()).x
	return super.objetivo_ataque(j) + derecha * float(datos["flanco"]) * _flanco


func decidir() -> void:
	super.decidir()
	var j: Nave = jugador()
	if j == null or _esquiva_enfriamiento > 0.0 or estado == &"rafaga":
		return
	var hacia: Vector3 = global_position - j.global_position
	if hacia.length() < float(datos["esquiva_alcance"]) and j.frente().angle_to(hacia) < float(datos["esquiva_cono"]) \
			and not j.fijacion.fijado(self):
		_esquivar(j)


func _esquivar(j: Nave) -> void:
	var lado: Vector3 = j.frente().cross(Vector3.UP)
	if lado.length_squared() < 0.01:
		lado = Vector3.RIGHT
	_esquiva_dir = lado.normalized() * (1.0 if Juego.rng.randf() < 0.5 else -1.0)
	_esquiva_t = float(datos["esquiva_duracion"])
	_esquiva_enfriamiento = float(datos["esquiva_enfriamiento"])
	Sonido.efecto(&"esquiva_enemigo", global_position)


func esquivando() -> bool:
	return _esquiva_t > 0.0


func mover(delta: float) -> void:
	_esquiva_enfriamiento -= delta
	if _esquiva_t > 0.0:
		_esquiva_t -= delta
		if presa != null:
			_avanzar(_esquiva_dir * float(datos["velocidad"]) * float(datos["esquiva_impulso"]) * delta)
		else:
			global_position += _esquiva_dir * float(datos["velocidad"]) * float(datos["esquiva_impulso"]) * delta
	super.mover(delta)
