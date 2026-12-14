class_name EnemigoEnjambre
extends EnemigoCaza
## Enjambre Chispa (GDD §6): microdron rápido que vuela en grupo compacto zigzagueando (los que salen juntos comparten
## la fase del zigzag). Ataca como el caza: zumbido + pulso 0,40 s → 1 disparo rápido.

var _fase: float = 0.0
var _reloj: float = 0.0


func al_iniciar() -> void:
	super.al_iniciar()
	# Misma fase para los que aparecen en el mismo instante: zigzaguean sincronizados.
	_fase = fposmod((mision.tiempo if mision != null else 0.0) * 3.1, TAU)


func decidir() -> void:
	super.decidir()
	if estado != &"entrar" and estado != &"atacar":
		return
	var lado: Vector3 = direccion.cross(Vector3.UP)
	if lado.length_squared() < 0.01:
		lado = Vector3.RIGHT
	var vaiven: float = sin(_reloj * float(datos["zigzag_frecuencia"]) + _fase) * float(datos["zigzag_amplitud"])
	_deseada = _deseada.normalized() + lado.normalized() * vaiven


func mover(delta: float) -> void:
	_reloj += delta
	super.mover(delta)
