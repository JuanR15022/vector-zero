class_name ModoExtra
extends Node
## Director de los modos extra sin historia (fase 9C, GDD §10): vive dentro de la Misión (arena única, fin externo).
##   Infinito: rondas de oleadas (DatosModoExtra.oleada_infinito) con jefe cada `cada_jefe` rondas, vida y daño enemigos
##   que crecen por ronda, comerciante entre rondas y una sola vida: la partida termina al caer (récord por ronda/puntos).
##   Asalto: 5 etapas fijas (la 5.ª, jefe final), 2 vidas (al caer se repite la etapa), comerciante tras las etapas 2 y 4;
##   ganar es terminar la etapa 5 (~15 min). Sin cinemáticas ni radio de historia (Radio se calla en estos modos).
## Créditos de la partida: cartera propia (lo comprado vale solo para esa corrida). Al terminar, Progreso.registrar da
## créditos permanentes según el puntaje.

signal ronda_iniciada(numero: int)
signal ronda_superada(numero: int)

const COMBATE: StringName = &"combate"
const TIENDA: StringName = &"tienda"
const RESPIRO: StringName = &"respiro"

var mision: Mision = null
var modo: StringName = &"infinito"
## Infinito: ronda en curso; Asalto: etapa en curso (1..5).
var ronda: int = 0
var rondas_superadas: int = 0
## Bot / pruebas: el Infinito termina (ganado) al superar esta ronda (0 = sin tope).
var ronda_max: int = 0
var estado: StringName = RESPIRO
var bono: int = 0
var compras: int = 0
var victoria: bool = false
var factor_vida: float = 1.0
var factor_dano: float = 1.0
var comerciante: Comerciante = null
var jefe_actual: Jefe = null
var _jefe_vivo: bool = false
var _reloj: float = 0.0


## Cartera de la partida: créditos iniciales de la corrida y las armas que el piloto ya tiene (para no ofrecerlas).
static func nueva_cartera(guardado: Dictionary) -> Dictionary:
	var c: Dictionary = Progreso.nuevo()
	c["creditos"] = int(DatosModoExtra.ECONOMIA["cartera_inicial"])
	c["armas"] = (guardado.get("armas", c["armas"]) as Array).duplicate()
	c["pinturas"] = (guardado.get("pinturas", c["pinturas"]) as Array).duplicate()
	return c


## Entrada de la tabla de récords del modo (top 10 con iniciales, Progreso.registrar_record_modo).
static func entrada_record(r: Dictionary, iniciales: String) -> Dictionary:
	var limpias: String = Progreso.limpiar_iniciales(iniciales)
	return {
		"iniciales": limpias if not limpias.is_empty() else String(DatosCampana.ARCADE["iniciales"]),
		"puntaje": int(r.get("puntaje", 0)),
		"ronda": int(r.get("rondas_superadas", 0)),
		"completa": bool(r.get("victoria", false)),
		"nave_id": String(r.get("nave", "vector")),
		"piloto": String(r.get("piloto", "mateo")),
		"dificultad": String(r.get("dificultad", "normal")),
		"tiempo": float(r.get("tiempo", 0.0)),
		"fecha_iso": Time.get_datetime_string_from_system(),
	}


func configurar(duenia: Mision, modo_id: StringName) -> void:
	mision = duenia
	modo = modo_id


func datos() -> Dictionary:
	return DatosModoExtra.datos(modo)


func _ready() -> void:
	mision.nave.salud.filtro = _filtro_dano
	mision.tienda_cerrada.connect(_al_cerrar_tienda)
	estado = RESPIRO
	_reloj = float(datos()["respiro"])


func _physics_process(delta: float) -> void:
	if mision == null or mision.finalizada:
		return
	match estado:
		RESPIRO:
			_reloj -= delta
			if _reloj <= 0.0:
				empezar_ronda(ronda + 1)
		COMBATE:
			if mision.nave.activa and despejada():
				_ronda_superada()
		TIENDA:
			if mision.tienda_actual == null:
				_reloj -= delta
				if _reloj <= 0.0:
					_seguir()


## ¿No queda nada vivo de la ronda (oleada y jefe)?
func despejada() -> bool:
	var tramo_a: Tramo = mision.tramo_actual
	if tramo_a != null and tramo_a.vivos_de_oleada() > 0:
		return false
	return not _jefe_vivo


func empezar_ronda(numero: int) -> void:
	ronda = numero
	estado = COMBATE
	var grupos: Array[Dictionary] = []
	var jefe_id: StringName = &""
	if modo == &"infinito":
		factor_vida = DatosModoExtra.factor_ronda(numero, "vida")
		factor_dano = DatosModoExtra.factor_ronda(numero, "dano")
		if DatosModoExtra.es_jefe_infinito(numero):
			jefe_id = DatosModoExtra.jefe_infinito(numero)
			grupos = DatosModoExtra.oleada_infinito(1, Juego.rng)
		else:
			grupos = DatosModoExtra.oleada_infinito(numero, Juego.rng)
		mision.cartel(tr("EXTRA_RONDA") % numero)
	else:
		var etapa: Dictionary = DatosModoExtra.etapa_asalto(numero)
		jefe_id = StringName(etapa.get("jefe", &""))
		for g: Variant in etapa.get("grupos", []):
			grupos.append(g as Dictionary)
		mision.cartel(tr("EXTRA_ETAPA") % [numero, int(datos()["total_etapas"]), tr(String(etapa["nombre"]))])
	var arena: TramoArena = mision.tramo_actual as TramoArena
	if jefe_id != &"" and arena != null:
		_crear_jefe(arena, jefe_id)
		Sonido.efecto(&"jefe_aviso", mision.nave.global_position)
	else:
		Sonido.efecto(&"checkpoint", mision.nave.global_position)
	if arena != null and not grupos.is_empty():
		for enemigo: Enemigo in arena.aparecer_grupos(grupos):
			_escalar(enemigo)
	ronda_iniciada.emit(numero)


func _crear_jefe(arena: TramoArena, jefe_id: StringName) -> void:
	jefe_actual = arena.crear_jefe_extra(jefe_id)
	_jefe_vivo = true
	jefe_actual.derrotado.connect(func(j: Jefe) -> void:
		_jefe_vivo = false
		mision.registrar_derrotado(j.id))


## Vida y escudo del enemigo según la ronda (el daño se escala al llegar a la nave, en `_filtro_dano`).
func _escalar(enemigo: Enemigo) -> void:
	if factor_vida <= 1.0 or not is_instance_valid(enemigo) or enemigo.salud == null:
		return
	var s: Salud = enemigo.salud
	s.vida_max *= factor_vida
	s.vida = s.vida_max
	s.escudo_max *= factor_vida
	s.escudo = s.escudo_max


func _filtro_dano(golpe: Golpe, dano: float) -> float:
	if golpe.bando == Capas.BANDO_ENEMIGO:
		return dano * factor_dano
	return dano


func _ronda_superada() -> void:
	rondas_superadas = maxi(rondas_superadas, ronda)
	var d: Dictionary = datos()
	var ganados: int = 0
	if modo == &"infinito":
		bono += int(d["bono_ronda"]) * ronda
		ganados = int(d["creditos_ronda"]) + (int(d["creditos_jefe"]) if DatosModoExtra.es_jefe_infinito(ronda) else 0)
		mision.nave.salud.curar(mision.nave.salud.vida_max * float(d["curacion_ronda"]))
	else:
		bono += int(d["bono_etapa"])
		ganados = int(d["creditos_etapa"])
		mision.nave.salud.curar(mision.nave.salud.vida_max * float(d["curacion_etapa"]))
	mision.cartera["creditos"] = int(mision.cartera.get("creditos", 0)) + ganados
	jefe_actual = null
	mision.cartel(tr("EXTRA_RONDA_OK") % [ronda, ganados])
	Sonido.efecto(&"medalla_bronce", mision.nave.global_position)
	Efectos.destello_pantalla(Paleta.AMARILLO_BALIZA, 0.12, 0.25)
	ronda_superada.emit(ronda)
	if modo == &"asalto" and ronda >= int(d["total_etapas"]):
		victoria = true
		mision._terminar(true)
		return
	if modo == &"infinito" and ronda_max > 0 and ronda >= ronda_max:
		mision._terminar(true)
		return
	var con_tienda: bool = modo == &"infinito" or ronda in (d["tiendas_tras_etapa"] as Array)
	if con_tienda:
		_llamar_comerciante()
	else:
		estado = RESPIRO
		_reloj = float(d["respiro"])


## El comerciante salta delante de la nave (dentro de la arena y lejos de las rocas) y espera unos segundos.
func _llamar_comerciante() -> void:
	var nave: Nave = mision.nave
	var conf: Dictionary = DatosTienda.COMERCIANTE_EXTRA
	var donde: Vector3 = nave.global_position + nave.frente() * float(conf["distancia"]) + Vector3.UP * float(conf["alto"])
	if mision.limites != null and mision.limites.fraccion(donde) > 0.6:
		donde = mision.limites.centro + (donde - mision.limites.centro).limit_length(mision.limites.radio * 0.5)
	for intento: int in range(8):
		if not mision.campo.ocupado(donde, 20.0):
			break
		donde += Vector3.UP * 25.0
	comerciante = mision.agregar_comerciante(donde, DatosTienda.RADIO_INTERACCION, ronda, false)
	estado = TIENDA
	_reloj = float(conf["espera"])


func _al_cerrar_tienda(c: Comerciante) -> void:
	if c == comerciante and estado == TIENDA:
		_seguir()


func _seguir() -> void:
	if comerciante != null:
		mision.quitar_comerciante(comerciante)
		comerciante = null
	estado = RESPIRO
	_reloj = float(datos()["respiro"])


## Al reaparecer (Asalto con vidas): la misión limpió el combate; la etapa en curso vuelve a empezar.
func al_revivir() -> void:
	_jefe_vivo = false
	jefe_actual = null
	if estado == COMBATE:
		empezar_ronda(ronda)


func resumen() -> Dictionary:
	return {
		"modo_extra": String(modo),
		"ronda": ronda,
		"rondas_superadas": rondas_superadas,
		"bono_extra": bono,
		"victoria": victoria,
		"compras": compras,
		"creditos_partida": int(mision.cartera.get("creditos", 0)),
	}


## Puntaje del modo (mismo formato que Medallas.calcular, sin medalla ni insignias): combate + jefe + bono de rondas o
## etapas (en "exploracion") + bono de victoria y de tiempo del Asalto (en "tiempo"), por el multiplicador de dificultad.
func calcular_puntaje(r: Dictionary) -> Dictionary:
	var d: Dictionary = datos()
	var p_tiempo: int = 0
	if modo == &"asalto" and victoria:
		var sobra: float = maxf(0.0, float(r.get("tiempo", 0.0)) - float(d["tiempo_objetivo"]))
		p_tiempo = int(d["bono_victoria"]) + maxi(0, int(d["bono_tiempo"]) - int(d["bono_tiempo_decae"]) * ceili(sobra))
	var combate: int = int(r.get("puntaje_combate", 0))
	var jefe: int = int(r.get("puntaje_jefe", 0))
	var multiplicador: float = float(DatosDificultad.nivel(Juego.dificultad)["puntaje"])
	var total: int = roundi(float(combate + jefe + p_tiempo + bono) * multiplicador)
	return {"combate": combate, "jefe": jefe, "tiempo": p_tiempo, "salud": 0, "exploracion": bono,
		"multiplicador": multiplicador, "total": total, "medalla": &"", "insignias": []}
