class_name DatosTienda
extends RefCounted
## Tienda del comerciante en vuelo y ofertas rotatorias (fase 9C).
## Nunca usa dinero real ni enlaces externos: solo créditos del juego.

const RADIO_INTERACCION: float = 85.0
const REAPERTURA_COOLDOWN: float = 12.0
## v1.5 (revisión Codex): segundos mínimos entre dos compras en la interfaz. Un mando o un driver que duplica la pulsación
## de A (dos ciclos pulsar/soltar seguidos) no cobra una segunda oferta.
const PAUSA_ENTRE_COMPRAS: float = 0.25

## Comerciante de campaña: aparece en la Zona Abierta de estas misiones (una vez por zona), a un lado de la entrada:
## `fraccion` del camino entrada→centro, `lado` m a la derecha (o izquierda si allí hay roca) y `alto` m arriba. Se abre
## a menos de `radio` m (hay que ir a buscarlo: no salta al pasar por la entrada).
const COMERCIANTE: Dictionary = {
	"misiones": [&"m1", &"m2", &"m3", &"m4", &"m5", &"m6"],
	"fraccion": 0.4,
	"lado": 75.0,
	"alto": 22.0,
	"radio": 40.0,
	"hueco": 26.0,
}
## Modo extra: el comerciante aparece `distancia` m delante de la nave al cerrar la ronda y espera `espera` s (el bot
## y el jugador pueden irse antes); se abre a RADIO_INTERACCION.
const COMERCIANTE_EXTRA: Dictionary = {"distancia": 140.0, "alto": 10.0, "espera": 25.0}
## Cartera de prueba del bot en campaña (el bot nunca toca el guardado).
const CARTERA_BOT: int = 1500
## Cuántas ofertas compra como mucho el bot por visita.
const COMPRAS_BOT: int = 3

const SUMINISTROS_ORDEN: Array[StringName] = [
	&"recarga_casco",
	&"recarga_escudo",
	&"municion_total",
	&"mejora_dano_temp",
	&"mejora_motor_temp",
]

const SUMINISTROS: Dictionary = {
	&"recarga_casco": {
		"nombre": "TIENDA_SUM_CASCO",
		"desc": "TIENDA_DESC_CASCO",
		"precio": 160,
		"casco_fraccion": 0.45,
		"color": Color(0.18, 0.9, 0.55),
	},
	&"recarga_escudo": {
		"nombre": "TIENDA_SUM_ESCUDO",
		"desc": "TIENDA_DESC_ESCUDO",
		"precio": 120,
		"escudo_fraccion": 1.0,
		"color": Color(0.12, 0.55, 1.0),
	},
	&"municion_total": {
		"nombre": "TIENDA_SUM_MUNICION",
		"desc": "TIENDA_DESC_MUNICION",
		"precio": 180,
		"emp": 1,
		"bengalas": 2,
		"misiles": -1,
		"color": Color(1.0, 0.78, 0.2),
	},
	&"mejora_dano_temp": {
		"nombre": "TIENDA_SUM_DANO_TEMP",
		"desc": "TIENDA_DESC_DANO_TEMP",
		"precio": 260,
		"dano_temp": 1.18,
		"color": Color(1.0, 0.45, 0.15),
	},
	&"mejora_motor_temp": {
		"nombre": "TIENDA_SUM_MOTOR_TEMP",
		"desc": "TIENDA_DESC_MOTOR_TEMP",
		"precio": 240,
		"motor_temp": 1.12,
		"color": Color(0.0, 0.898, 1.0),
	},
}


static func suministro(id: StringName) -> Dictionary:
	return SUMINISTROS.get(id, {}) as Dictionary


## Genera hasta 5 ofertas rotatorias sembradas por `rng`:
## 2 armas ponderadas por rareza (no poseídas si quedan), 2 suministros/mejoras temporales y
## 1 pintura comprable (o 3.er suministro si todas están desbloqueadas).
static func generar_ofertas(rng: RandomNumberGenerator, progreso: Dictionary, ronda: int = 1, con_pinturas: bool = true) -> Array[Dictionary]:
	var ofertas: Array[Dictionary] = []
	var poseidas: Array = (progreso.get("armas", []) as Array).duplicate()
	var min_rareza: StringName = &"rara" if ronda >= 3 else &"comun"
	for _i: int in range(2):
		var arma_id: StringName = DatosRareza.elegir_por_rareza(rng, poseidas, min_rareza)
		if arma_id == &"":
			arma_id = DatosRareza.elegir_por_rareza(rng, poseidas, &"comun")
		if arma_id != &"":
			poseidas.append(String(arma_id))
			var def_a: Dictionary = DatosRareza.arma(arma_id)
			var rareza_id: StringName = StringName(def_a.get("rareza", &"comun"))
			ofertas.append({
				"tipo": &"arma",
				"id": arma_id,
				"nombre": String(def_a["nombre"]),
				"desc": String(def_a["desc"]),
				"precio": int(def_a["precio"]),
				"rareza": rareza_id,
				"color": DatosRareza.color_rareza(rareza_id),
				"comprada": false,
			})

	var sum_pool: Array[StringName] = SUMINISTROS_ORDEN.duplicate()
	for _k: int in range(2):
		if sum_pool.is_empty():
			break
		var idx: int = rng.randi_range(0, sum_pool.size() - 1)
		var sid: StringName = sum_pool[idx]
		sum_pool.remove_at(idx)
		ofertas.append(_oferta_suministro(sid))

	var pinturas_disp: Array[StringName] = []
	var desb_pint: Array = progreso.get("pinturas", []) as Array
	for pid: StringName in DatosNaves.PINTURAS_ORDEN if con_pinturas else ([] as Array[StringName]):
		if String(pid) in desb_pint:
			continue
		var pdef: Dictionary = DatosNaves.pintura(pid)
		if int(pdef.get("precio", 0)) > 0:
			pinturas_disp.append(pid)
	if not pinturas_disp.is_empty():
		var elegida_p: StringName = pinturas_disp[rng.randi_range(0, pinturas_disp.size() - 1)]
		var def_p: Dictionary = DatosNaves.pintura(elegida_p)
		ofertas.append({
			"tipo": &"pintura",
			"id": elegida_p,
			"nombre": String(def_p["nombre"]),
			"desc": "TIENDA_DESC_PINTURA",
			"precio": int(def_p["precio"]),
			"rareza": &"rara",
			"color": def_p.get("acento", Color.CYAN),
			"comprada": false,
		})
	elif not sum_pool.is_empty():
		var extra_s: StringName = sum_pool[rng.randi_range(0, sum_pool.size() - 1)]
		ofertas.append(_oferta_suministro(extra_s))
	return ofertas


static func _oferta_suministro(sid: StringName) -> Dictionary:
	var def_s: Dictionary = suministro(sid)
	return {
		"tipo": &"suministro",
		"id": sid,
		"nombre": String(def_s["nombre"]),
		"desc": String(def_s["desc"]),
		"precio": int(def_s["precio"]),
		"rareza": &"comun",
		"color": def_s.get("color", Color.WHITE),
		"comprada": false,
	}


static func comprar_oferta(progreso: Dictionary, oferta: Dictionary, nave: Nave = null) -> Dictionary:
	if bool(oferta.get("comprada", false)):
		return {"ok": false, "motivo": &"ya_comprada"}
	var precio: int = maxi(0, int(oferta.get("precio", 0)))
	var creditos: int = int(progreso.get("creditos", 0))
	if creditos < precio:
		return {"ok": false, "motivo": &"sin_creditos"}
	var tipo: StringName = StringName(oferta.get("tipo", &"suministro"))
	var id: StringName = StringName(oferta.get("id", &""))
	match tipo:
		&"arma":
			if not Progreso.comprar_arma(progreso, id, true):
				return {"ok": false, "motivo": &"no_disponible"}
			if nave != null and is_instance_valid(nave):
				nave.equipar_arma(id)
		&"pintura":
			if not Progreso.comprar_pintura(progreso, id, true):
				return {"ok": false, "motivo": &"no_disponible"}
			if nave != null and is_instance_valid(nave) and nave.modelo != null:
				TemaUI.aplicar_pintura_visual(nave.modelo, id)
		&"suministro":
			if not SUMINISTROS.has(id):
				return {"ok": false, "motivo": &"no_disponible"}
			progreso["creditos"] = creditos - precio
			if nave != null and is_instance_valid(nave):
				_aplicar_suministro_nave(nave, id)
		_:
			return {"ok": false, "motivo": &"no_disponible"}
	oferta["comprada"] = true
	return {"ok": true, "motivo": &"ok"}


static func _aplicar_suministro_nave(nave: Nave, sid: StringName) -> void:
	var def_s: Dictionary = suministro(sid)
	if def_s.has("casco_fraccion") and nave.salud != null:
		nave.salud.curar(nave.salud.vida_max * float(def_s["casco_fraccion"]))
	if def_s.has("escudo_fraccion") and nave.salud != null and nave.salud.viva():
		nave.salud.escudo = minf(nave.salud.escudo_max, nave.salud.escudo + nave.salud.escudo_max * float(def_s["escudo_fraccion"]))
		nave.salud.cambio.emit(nave.salud.vida, nave.salud.escudo)
	if int(def_s.get("emp", 0)) > 0 and nave.equipo != null:
		nave.equipo.emp = mini(nave.equipo.emp_max, nave.equipo.emp + int(def_s["emp"]))
	if int(def_s.get("bengalas", 0)) > 0 and nave.equipo != null:
		nave.equipo.bengalas = mini(nave.equipo.bengalas_max, nave.equipo.bengalas + int(def_s["bengalas"]))
	if int(def_s.get("misiles", 0)) < 0:
		nave.misiles = int(nave.datos["misiles_cargador"])
	if def_s.has("dano_temp") or def_s.has("motor_temp"):
		nave.aplicar_mejora_temporal(sid)
