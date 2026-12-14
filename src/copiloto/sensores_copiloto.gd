class_name SensoresCopiloto
extends RefCounted
## Cálculos puros de los sensores del copiloto (sin nodos): lado de una amenaza, escalón de distancia de un misil,
## salida libre ante el terreno y qué decir de un misil que se acerca. El autoload Copiloto les da los datos del mundo.


## Lado desde el que viene algo situado en `relativo` (posición respecto a la nave, en el mundo) según la orientación de
## la nave: &"frente", &"cola", &"izquierda" o &"derecha".
static func lado(base_nave: Basis, relativo: Vector3) -> StringName:
	if relativo.length_squared() < 0.0001:
		return &"frente"
	var local: Vector3 = (base_nave.orthonormalized().inverse() * relativo).normalized()
	if -local.z >= DatosCopiloto.LADO_COS_FRENTE:
		return &"frente"
	if local.z >= DatosCopiloto.LADO_COS_COLA:
		return &"cola"
	return &"izquierda" if local.x < 0.0 else &"derecha"


## Escalón de distancia en el que está el misil: el menor de DatosCopiloto.MISIL_ESCALONES que es >= distancia
## (a 250 m está "en el escalón 300"); 0 si aún está más lejos que el mayor.
static func escalon(distancia: float) -> int:
	var mejor: int = 0
	for valor: int in DatosCopiloto.MISIL_ESCALONES:
		if distancia <= float(valor) and (mejor == 0 or valor < mejor):
			mejor = valor
	return mejor


## Qué decir del misil más cercano. `estado` es el seguimiento del episodio de misiles y se actualiza aquí:
## {"anunciado": bool, "escalon": int, "rompe": bool, "mudo": bool}. Devuelve {"categoria", "clave"} o {} si no toca decir
## nada. "mudo" (lo pone quien llama si el aviso con el lado no llegó a sonar) calla los escalones: sin su aviso no se entienden.
## `cierre` = velocidad de acercamiento (m/s, positiva si se acerca).
static func aviso_misil(estado: Dictionary, distancia: float, cierre: float, lado_misil: StringName) -> Dictionary:
	var tiempo: float = distancia / cierre if cierre > 0.1 else INF
	if not bool(estado.get("rompe", false)) and (tiempo <= DatosCopiloto.ROMPE_TIEMPO or distancia <= DatosCopiloto.ROMPE_DISTANCIA):
		estado["rompe"] = true
		estado["anunciado"] = true
		return {"categoria": &"rompe", "clave": DatosCopiloto.ROMPE}
	if bool(estado.get("rompe", false)):
		return {}
	var actual: int = escalon(distancia)
	if not bool(estado.get("anunciado", false)):
		estado["anunciado"] = true
		estado["escalon"] = actual
		return {"categoria": &"misil_aviso", "clave": String(DatosCopiloto.MISIL_LADO.get(lado_misil, DatosCopiloto.MISIL_LADO[&"cola"]))}
	if bool(estado.get("mudo", false)):
		return {}
	var previo: int = int(estado.get("escalon", 0))
	if actual > 0 and (previo == 0 or actual < previo):
		estado["escalon"] = actual
		return {"categoria": &"misil", "clave": DatosCopiloto.escalon_distancia(actual)}
	return {}


## Qué gritar ante el terreno: la primera salida libre de DatosCopiloto.TERRENO_ORDEN, o "pared" si no hay ninguna.
## `libres`: {&"arriba": bool, &"abajo": bool, &"izquierda": bool, &"derecha": bool}.
static func aviso_terreno(libres: Dictionary) -> String:
	for salida: StringName in DatosCopiloto.TERRENO_ORDEN:
		if bool(libres.get(salida, false)):
			return String(DatosCopiloto.TERRENO[salida])
	return String(DatosCopiloto.TERRENO[&"pared"])


## Largo del rayo de terreno para esa velocidad (m).
static func alcance_terreno(rapidez: float) -> float:
	return clampf(rapidez * DatosCopiloto.TERRENO_TIEMPO, DatosCopiloto.TERRENO_MIN, DatosCopiloto.TERRENO_MAX)


## ¿Ese enemigo está a la cola y apuntando? `relativo` = posición del enemigo respecto a la nave; `frente_nave` y
## `direccion_enemigo` normalizados.
static func a_la_cola(frente_nave: Vector3, relativo: Vector3, direccion_enemigo: Vector3) -> bool:
	var distancia: float = relativo.length()
	if distancia <= 0.01 or distancia > DatosCopiloto.DETRAS_DISTANCIA:
		return false
	var hacia: Vector3 = relativo / distancia
	if hacia.dot(-frente_nave) < DatosCopiloto.DETRAS_COS:
		return false
	return direccion_enemigo.dot(-hacia) >= DatosCopiloto.DETRAS_APUNTA_COS