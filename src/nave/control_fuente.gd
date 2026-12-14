class_name ControlFuente
extends Node
## Lo único que lee la nave. El jugador (ControlJugador) y el bot (ControlBot) rellenan estos campos en `actualizar`.

## x = guiñada / lateral (positivo derecha), y = cabeceo / vertical (positivo arriba). -1..1.
var ejes: Vector2 = Vector2.ZERO
## Alabeo manual mantenido (-1 izquierda .. 1 derecha).
var alabeo: float = 0.0
var turbo: bool = false
var freno: bool = false
## v1.4: presión del freno 0..1 (gatillo analógico; 1 = a fondo). Sostenido a fondo en vuelo libre = sobrevuelo (DatosFreno).
var freno_presion: float = 1.0
## v1.4: desplazamiento lento pedido en sobrevuelo (x lateral, y vertical; -1..1). Fuera del sobrevuelo no hace nada.
var deriva: Vector2 = Vector2.ZERO
var disparo: bool = false
## Mantener = fijar blancos; soltar = lanzar.
var misil: bool = false
## Pulsos de un tick: barrel roll (-1/1, doble toque de roll) y vuelta en U.
var barrel: int = 0
var vuelta: bool = false
var especial: bool = false
var bengalas: bool = false
## Pulso: activar la habilidad del piloto (botón propio del jugador).
var habilidad: bool = false
## true = la nave dispara la habilidad sola en el momento justo (DatosPilotos.AUTO): bot y demás fuentes.
## ControlJugador lo pone en false: el jugador la usa con su botón.
var habilidad_auto: bool = true
## Mantenido: girar cámara para mirar atrás (fase 10).
var vista_trasera: bool = false
## Punto del mundo al que apunta el piloto (retícula virtual del ratón). Vector3.INF si no aplica.
var mira: Vector3 = Vector3.INF


## Se llama una vez por tick de física antes de que la nave lea los campos.
func actualizar(_delta: float, _nave: Nave) -> void:
	pass


## La nave llama esto tras leer los pulsos.
func consumir() -> void:
	barrel = 0
	vuelta = false
	especial = false
	bengalas = false
	habilidad = false
