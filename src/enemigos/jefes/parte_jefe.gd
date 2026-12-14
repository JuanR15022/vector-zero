class_name ParteJefe
extends Enemigo
## Parte destruible de un jefe (brazo, batería, pata, pétalo, núcleo...): es un Enemigo (con su Salud, fijable, apuntable
## y en la lista de enemigos de la misión) pegado al cuerpo del jefe (o a su rotor, o suelta y volando sola), que es quien
## la mueve y decide sus ataques. `grupo` agrupa las partes que disparan un mismo ataque. Capa partes_jefe.

var jefe: Jefe = null
var id_parte: StringName = &""
var grupo: StringName = &""
var es_nucleo: bool = false
## Posición local de diseño (el jefe la puede abrir/cerrar, p. ej. los pétalos de ÁBACO-0).
var en: Vector3 = Vector3.ZERO
## Fase en la que se suelta del cuerpo y vuela por su cuenta (0 = nunca).
var suelta_en_fase: int = 0
var suelta: bool = false
var _visual: StringName = &"parte_nucleo"
var _ultima: Vector3 = Vector3.INF


func preparar(dueno: Jefe, def: Dictionary, numero: int) -> void:
	jefe = dueno
	id_parte = def["id"]
	grupo = StringName(def.get("grupo", def["id"]))
	es_nucleo = bool(def.get("nucleo", false))
	suelta_en_fase = int(def.get("suelta_en_fase", 0))
	_visual = StringName(def.get("visual", &"parte_nucleo" if es_nucleo else &"parte_canon"))
	tipo = &"parte_jefe"
	mision = dueno.mision
	# Campos comunes de Enemigo; su puntaje de combate es 0 (el jefe suma 400 por parte en P_jefe).
	datos = {"vida": float(def["vida"]), "radio": float(def["radio"]), "puntaje": 0}
	_reloj_ia = fposmod(float(numero) * 0.37, 1.0) / DatosEnemigos.IA_HZ
	en = def["en"]
	position = en
	name = "Parte_%s" % id_parte


## v1.4 · SIGILO: el jefe nunca pierde a la nave (no rompe sus fases); la cobertura sí para sus disparos y sus misiles.
func rastro_firme() -> bool:
	return true


func id_visual() -> StringName:
	return _visual


## La mueve el jefe (no su propio `mover`): la velocidad sale de la posición entre ticks (para la puntería).
func _physics_process(delta: float) -> void:
	var antes: Vector3 = _ultima if _ultima.is_finite() else global_position
	super._physics_process(delta)
	velocidad_mundo = (global_position - antes) / maxf(delta, 0.0001)
	_ultima = global_position


func al_iniciar() -> void:
	collision_layer = Capas.PARTES_JEFE
	modelo.scale = Vector3.ONE * float(datos["radio"]) * 1.6


## Invulnerable (el núcleo hasta que el jefe lo expone). Solo toca la Salud si cambia.
func proteger(si: bool) -> void:
	if si != protegida():
		salud.iframes = 1000000.0 if si else 0.0


func protegida() -> bool:
	return salud.iframes > 1000.0


func atacable() -> bool:
	return vivo() and not protegida() and (suelta or not jefe.enterrado)


func filtrar_golpe(golpe: Golpe, dano: float) -> float:
	return 0.0 if not suelta and jefe.enterrado else super.filtrar_golpe(golpe, dano)


## El bot va antes a por el jefe que a por su escolta, y rompe primero las partes que el núcleo.
func prioridad_bot() -> float:
	return 0.55 if es_nucleo else 0.45


func avisar() -> void:
	if vivo():
		cambiar_estado(&"aviso")


func calmar() -> void:
	if vivo():
		cambiar_estado(&"atacar")


## Sale del cuerpo del jefe y vuela sola (coordenadas del mundo).
func soltar() -> void:
	if suelta or not vivo():
		return
	suelta = true
	top_level = true
