class_name EnemigoDivisor
extends EnemigoCaza
## Dron Hidra (v1.2, paquete P): dron verde ácido que ataca como un caza ligero (zumbido 0,5 s -> ráfaga de 2). Al
## DERRIBARLO el jugador se parte en 3 Hidras menores (tipo "cria" de sus datos) que salen despedidas en abanico, quedan
## aturdidas un instante (despliegue, con chispazo verde) y atacan rápido. Solo hay UNA generación: las crías tienen
## "crias": 0 y no se dividen. Cada pieza cuenta como un derribo con su puntaje.
## Contraataque: rematar las crías mientras están aturdidas, o la Bomba EMP / el disparo en abanico contra el grupo.
## Si se retira sin puntaje (se quedó atrás, fin de tramo) no se divide.

## Crías que soltó al caer (las pruebas las cuentan).
var crias: Array[Enemigo] = []


func al_iniciar() -> void:
	super.al_iniciar()
	destruido.connect(_al_destruirse)


func puede_dividirse() -> bool:
	return int(datos.get("crias", 0)) > 0 and datos.has("cria")


func _al_destruirse(_enemigo: Enemigo, por_jugador: bool) -> void:
	if por_jugador and not estrellado and puede_dividirse():
		dividirse()


## Suelta las crías en abanico alrededor de su posición. Devuelve las creadas (vacío si este tipo no se divide).
func dividirse() -> Array[Enemigo]:
	var nuevas: Array[Enemigo] = []
	if mision == null or not puede_dividirse() or not is_inside_tree():
		return nuevas
	var n: int = int(datos["crias"])
	var lado: Vector3 = direccion.cross(Vector3.UP)
	if lado.length_squared() < 0.01:
		lado = Vector3.RIGHT
	lado = lado.normalized()
	var arriba: Vector3 = lado.cross(direccion).normalized()
	var separacion: float = float(datos.get("cria_separacion", 6.0))
	for k: int in range(n):
		var angulo: float = TAU * float(k) / float(n)
		var fuera: Vector3 = (lado * cos(angulo) + arriba * sin(angulo)).normalized()
		var punto: Vector3 = global_position + fuera * separacion
		var cria: Enemigo = mision.crear_enemigo(StringName(datos["cria"]), Transform3D(Util3D.mirando(direccion + fuera * 0.6), punto), tramo)
		cria.aturdir(float(datos.get("cria_aturdido", 0.5)))
		nuevas.append(cria)
	crias = nuevas
	Sonido.efecto(&"division", global_position)
	Efectos.explosion(global_position, float(datos["radio"]) * 1.4, Color(0.45, 1.0, 0.2))
	return nuevas
