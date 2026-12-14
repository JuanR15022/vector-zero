class_name Salud
extends Node
## Vida + escudo con recarga tras N s sin daño, i-frames generales y esquiva (solo proyectiles, barrel roll).

signal cambio(vida: float, escudo: float)
signal muerte(golpe: Golpe)
signal golpeado(golpe: Golpe, dano: float)
signal esquivado(golpe: Golpe)
## Daño que llegó: cuánto se comió el escudo y cuánto el casco (para el combo).
signal reparto(al_escudo: float, al_casco: float)
## Daño que llegó al CASCO (con el golpe que lo causó): de aquí sale el daño localizado por zonas de la nave (v1.3).
signal casco_golpeado(golpe: Golpe, al_casco: float)

var vida_max: float = 100.0
var escudo_max: float = 0.0
var vida: float = 100.0
var escudo: float = 0.0
var escudo_espera: float = 3.0
var escudo_recarga: float = 20.0
## Invulnerable a todo mientras > 0.
var iframes: float = 0.0
## Invulnerable a proyectiles mientras > 0 (barrel roll, vuelta en U).
var esquiva: float = 0.0
## Ventana de desvío perfecto (> 0): el proyectil esquivado rebota hacia su origen con `desvio_factor` del daño.
var desvio: float = 0.0
var desvio_factor: float = 0.6
## Nunca baja de 1 de vida (bot --inmortal y pruebas).
var inmortal: bool = false
## Salvaguarda (mejora Escudo Nv. 5): el primer golpe letal deja 1 de vida; se gasta (1 por misión).
var salvaguarda: bool = false
## Bando cuyos golpes no hacen nada (-1 = ninguno): los blancos fijos ignoran el fuego enemigo.
var ignora_bando: int = -1
## Filtro opcional `func(golpe: Golpe, dano: float) -> float`: devuelve el daño que pasa (0 = bloqueado). Lo usan los
## escudos frontales del Portador Égida (propio y de los aliados que protege).
var filtro: Callable = Callable()
## Multiplicador del daño recibido (1 = normal). El modo asistido de Accesibilidad lo baja en la nave del jugador.
var factor_recibido: float = 1.0
var dano_total: float = 0.0
var _sin_dano: float = 0.0


func configurar(vida_maxima: float, escudo_maximo: float = 0.0, espera: float = 3.0, recarga: float = 20.0) -> void:
	vida_max = vida_maxima
	escudo_max = escudo_maximo
	vida = vida_maxima
	escudo = escudo_maximo
	escudo_espera = espera
	escudo_recarga = recarga
	cambio.emit(vida, escudo)


func viva() -> bool:
	return vida > 0.0


## Aplica el golpe y devuelve el daño que llegó a la vida + escudo.
func recibir(golpe: Golpe) -> float:
	if golpe == null or vida <= 0.0 or golpe.dano <= 0.0 or iframes > 0.0 or golpe.bando == ignora_bando:
		return 0.0
	if esquiva > 0.0 and golpe.es_proyectil():
		esquivado.emit(golpe)
		return 0.0
	var restante: float = golpe.dano * (2.0 if golpe.critico else 1.0) * factor_recibido
	if filtro.is_valid():
		restante = float(filtro.call(golpe, restante))
		if restante <= 0.0:
			return 0.0
	var total: float = restante
	var al_escudo: float = minf(escudo, restante)
	escudo -= al_escudo
	restante -= al_escudo
	if salvaguarda and vida - restante <= 0.0:
		salvaguarda = false
		restante = maxf(0.0, vida - 1.0)
	vida = maxf(1.0 if inmortal else 0.0, vida - restante)
	_sin_dano = 0.0
	reparto.emit(al_escudo, restante)
	if restante > 0.0:
		casco_golpeado.emit(golpe, restante)
	dano_total += total
	golpeado.emit(golpe, total)
	cambio.emit(vida, escudo)
	if vida <= 0.0:
		muerte.emit(golpe)
	return total


func curar(cantidad: float) -> void:
	if vida <= 0.0:
		return
	vida = minf(vida_max, vida + maxf(0.0, cantidad))
	cambio.emit(vida, escudo)


func avanzar(delta: float) -> void:
	iframes = maxf(0.0, iframes - delta)
	esquiva = maxf(0.0, esquiva - delta)
	desvio = maxf(0.0, desvio - delta)
	_sin_dano += delta
	if escudo < escudo_max and _sin_dano > escudo_espera and vida > 0.0:
		# Solo cuenta el tiempo pasado desde que terminó la espera.
		var tiempo_carga: float = minf(delta, _sin_dano - escudo_espera)
		escudo = minf(escudo_max, escudo + escudo_recarga * tiempo_carga)
		cambio.emit(vida, escudo)


func _physics_process(delta: float) -> void:
	avanzar(delta)
