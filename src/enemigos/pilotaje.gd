class_name Pilotaje
extends RefCounted
## v1.1 · Pilotaje de un perseguidor según su nivel (DatosPilotaje): puntería con error humano, reacción al paso
## estrecho del jugador (dudar / rodear / seguir su estela), sondas de evitación con margen y tiempo de reacción, y qué
## pasa al tocar geometría (estrellarse o rozar). Un objeto por enemigo; sin nodos.

var nivel: StringName = &"medio"
## Copia propia de la ficha del nivel (las pruebas la retocan sin tocar los datos).
var ficha: Dictionary = {}
## Rodeando un paso estrecho (nivel medio): frena, va por fuera y no fija.
var rodeando: bool = false
## Segundos que le quedan sin poder fijar al jugador (tras dudar o rodear).
var pausa_fijar: float = 0.0
## Segundos desde que dejó de perseguir (un choque dentro de la gracia aún cuenta como maniobra del jugador).
var sin_perseguir: float = INF
var _evento_visto: int = -1
var _obstaculo_t: float = 0.0
var _fase: float = 0.0
var _reloj: float = 0.0
var _roce_fx: float = 0.0
## Segundos desde el último contacto con geometría: la suerte de estrellarse se echa una vez por contacto, no por tick.
var _sin_contacto: float = INF


func _init(tipo: StringName = &"") -> void:
	nivel = DatosPilotaje.nivel_de(tipo)
	ficha = DatosPilotaje.ficha(nivel).duplicate()


## `semilla`: cualquier número estable del enemigo (no consume Juego.rng: las oleadas salen igual que antes).
func iniciar(semilla: int) -> void:
	_fase = fposmod(float(semilla % 10007) * 0.618, TAU)


func avanzar(delta: float, persiguiendo: bool) -> void:
	pausa_fijar = maxf(0.0, pausa_fijar - delta)
	_roce_fx = maxf(0.0, _roce_fx - delta)
	if _sin_contacto < INF:
		_sin_contacto += delta
	if persiguiendo:
		sin_perseguir = 0.0
	elif sin_perseguir < INF:
		sin_perseguir += delta


func puede_fijar() -> bool:
	return not rodeando and pausa_fijar <= 0.0


func factor_velocidad() -> float:
	return float(ficha["rodeo_freno"]) if rodeando else 1.0


## ¿Un choque ahora se debe a la maniobra del jugador? (persigue o acaba de dejar de hacerlo).
func en_caza() -> bool:
	return sin_perseguir <= DatosPilotaje.GRACIA_CHOQUE


func terminar() -> void:
	rodeando = false


## Decisión de persecución (a IA_HZ): devuelve el punto al que apuntar partiendo de `objetivo` (la cola del jugador).
## Puede terminar la persecución (el novato que duda).
func objetivo_persecucion(caza: EnemigoCaza, j: Nave, objetivo: Vector3) -> Vector3:
	_reloj += 1.0 / DatosEnemigos.IA_HZ
	var mision: Mision = caza.mision
	var paso: Estrechez = mision.estrechez if mision != null else null
	var conf: Dictionary = DatosPilotaje.ESTRECHO
	if paso != null and paso.estrecho and paso.evento != _evento_visto \
			and caza.global_position.distance_to(j.global_position) <= float(conf["alcance_reaccion"]):
		_evento_visto = paso.evento
		mision.anotar_pilotaje(nivel, &"estrechos")
		if Juego.rng.randf() < float(ficha["prob_dudar"]):
			mision.anotar_pilotaje(nivel, &"dudas")
			pausa_fijar = float(ficha["pausa_fijar"])
			caza.dudar(j)
			return objetivo
		if bool(ficha["rodea"]):
			rodeando = true
			mision.anotar_pilotaje(nivel, &"rodeos")
		else:
			mision.anotar_pilotaje(nivel, &"seguidos")
	if rodeando:
		if paso == null or not paso.reciente(float(ficha["rodeo_cola"])):
			rodeando = false
			pausa_fijar = float(ficha["pausa_fijar"])
		else:
			caza.fijando_jugador = 0.0
			return j.global_position + paso.libre * float(ficha["rodeo_desvio"]) - j.frente() * 20.0
	var reciente: bool = paso != null and paso.reciente()
	if bool(ficha["rastro"]) and reciente:
		var punto: Vector3 = paso.punto_rastro(caza.global_position, int(ficha["rastro_adelanto"]))
		if punto != Vector3.INF:
			objetivo = punto
	var amplitud: float = float(ficha["error"]) * (1.0 if reciente else float(ficha["error_abierto"]))
	if amplitud > 0.0:
		var base: Basis = Util3D.mirando(caza.direccion)
		var w: float = float(ficha["error_frecuencia"])
		objetivo += base.x * sin(_reloj * w + _fase) * amplitud + base.y * cos(_reloj * w * 0.8 + _fase * 1.7) * amplitud * 0.6
	return objetivo


## Evitación de obstáculos persiguiendo (a IA_HZ): sonda frontal (y diagonales si el nivel las tiene) con tiempo de
## reacción. Devuelve el rumbo deseado corregido.
func evitar(caza: EnemigoCaza, deseada: Vector3) -> Vector3:
	var alcance: float = maxf(float(ficha["sonda_min"]), float(caza.datos["velocidad"]) * float(ficha["sonda_tiempo"]))
	var normal: Vector3 = caza.sondear(caza.direccion, alcance)
	if bool(ficha["palpadores"]):
		var base: Basis = Util3D.mirando(caza.direccion)
		var corto: float = alcance * DatosPilotaje.PALPADOR_ALCANCE + float(ficha["margen"])
		for eje: Vector3 in [base.y, base.x]:
			for signo: float in [-1.0, 1.0]:
				normal += caza.sondear(caza.direccion.rotated(eje.normalized(), signo * DatosPilotaje.PALPADOR_ANGULO), corto) * 0.6
	if normal.length_squared() < 0.0001:
		_obstaculo_t = 0.0
		return deseada
	_obstaculo_t += 1.0 / DatosEnemigos.IA_HZ
	var paso: Estrechez = caza.mision.estrechez if caza.mision != null else null
	var reaccion: float = float(ficha["reaccion"]) if paso != null and paso.reciente() else float(ficha["reaccion_abierto"])
	if _obstaculo_t < reaccion:
		return deseada
	return deseada.normalized() + normal.normalized() * float(ficha["peso_evasion"])


## Tocó geometría: ¿se estrella? (solo si persigue o acaba de hacerlo; probabilidad según el nivel y el sitio).
func se_estrella(caza: EnemigoCaza) -> bool:
	var contacto_nuevo: bool = _sin_contacto > float(DatosPilotaje.ROCE["intervalo_fx"]) * 2.0
	_sin_contacto = 0.0
	if not contacto_nuevo or not en_caza():
		return false
	var paso: Estrechez = caza.mision.estrechez if caza.mision != null else null
	var prob: float = float(ficha["prob_choque"]) if paso != null and paso.reciente() else float(ficha["prob_choque_abierto"])
	return Juego.rng.randf() < prob


## Roce: chispas y sonido (con intervalo) y cuenta para el registro del bot.
func rozar(caza: EnemigoCaza, punto: Vector3, normal: Vector3) -> void:
	if _roce_fx > 0.0:
		return
	_roce_fx = float(DatosPilotaje.ROCE["intervalo_fx"])
	Efectos.roce_terreno(punto, normal, caza.velocidad_mundo)
	if caza.mision != null and en_caza():
		caza.mision.anotar_pilotaje(nivel, &"roces")
