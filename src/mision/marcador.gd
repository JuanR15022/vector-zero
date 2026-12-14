class_name Marcador
extends RefCounted
## Puntaje y cadena de combo (GDD §3.3): cada derribo suma 1 a la cadena y reinicia el temporizador (4,5 s en raíl,
## 6 s en arena); el multiplicador sube por escalones (x1 .. x5). Desvío perfecto: +2 a la cadena y 100 pts base.
## Daño al casco divide la cadena a la mitad; daño solo al escudo acorta 1,5 s el temporizador. Morir la rompe.

var puntos: int = 0
var combo: int = 0
var combo_max: int = 0
var derribos: int = 0
var desvios: int = 0
var ventana: float = 0.0
## Duración de la ventana del tramo actual.
var ventana_base: float = DatosPuntaje.VENTANA_RAIL


func multiplicador() -> float:
	var valor: float = 1.0
	for escalon: Vector2 in DatosPuntaje.ESCALONES:
		if combo >= int(escalon.x):
			valor = escalon.y
	return valor


func _sumar(base: int) -> int:
	var sumado: int = roundi(float(base) * multiplicador())
	puntos += sumado
	return sumado


## Registra un derribo de `base` puntos y devuelve lo sumado (con el multiplicador tras sumar a la cadena).
func derribo(base: int) -> int:
	combo += 1
	combo_max = maxi(combo_max, combo)
	derribos += 1
	ventana = ventana_base
	var sumado: int = _sumar(base)
	Eventos.combo_cambio.emit(combo, multiplicador())
	return sumado


func desvio() -> int:
	combo += DatosPuntaje.DESVIO_CADENA
	combo_max = maxi(combo_max, combo)
	desvios += 1
	ventana = ventana_base
	var sumado: int = _sumar(DatosPuntaje.DESVIO_PUNTOS)
	Eventos.combo_cambio.emit(combo, multiplicador())
	return sumado


func bono(cantidad: int) -> void:
	puntos += maxi(0, cantidad)


func golpe_escudo() -> void:
	if combo > 0:
		ventana = maxf(0.01, ventana - DatosPuntaje.RECORTE_ESCUDO)


func golpe_casco() -> void:
	if combo <= 0:
		return
	combo = combo >> 1
	if combo == 0:
		ventana = 0.0
	Eventos.combo_cambio.emit(combo, multiplicador())


func romper_combo() -> void:
	if combo == 0:
		return
	combo = 0
	ventana = 0.0
	Eventos.combo_cambio.emit(0, 1.0)


func avanzar(delta: float) -> void:
	if combo <= 0:
		return
	ventana -= delta
	if ventana <= 0.0:
		romper_combo()
