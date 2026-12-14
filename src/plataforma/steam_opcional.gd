class_name SteamOpcional
extends Plataforma
## Adaptador de Steam OPCIONAL (v1.2). Solo actúa si existe el singleton "Steam" (la extensión GodotSteam, que NO viene
## incluida: ver docs/STEAM.md). Todo se llama por nombre y con comprobaciones: si el singleton falta, no tiene el
## método o falla, el juego sigue igual. Inicializar Steam (steamInitEx con el App ID) es cosa de la integración de
## GodotSteam, no de esta clase. Quién la crea (si existe el singleton) es Logros.detectar_plataforma().

const SINGLETON: String = "Steam"

var _steam: Object = null


func _init(steam: Object = null) -> void:
	# Un objeto pasado a mano (pruebas) sustituye al singleton real.
	if steam != null:
		_steam = steam
	elif Engine.has_singleton(SINGLETON):
		_steam = Engine.get_singleton(SINGLETON)


func nombre() -> String:
	return "steam"


func disponible() -> bool:
	return _steam != null and is_instance_valid(_steam)


func desbloquear_logro(id: StringName) -> bool:
	if not _tiene(&"setAchievement"):
		return false
	var respuesta: Variant = _steam.call(&"setAchievement", String(id))
	# GodotSteam devuelve un bool (o un Dictionary con "ok" según la versión): ambos valen.
	var ok: bool = true
	if respuesta is bool:
		ok = respuesta
	elif respuesta is Dictionary:
		ok = bool((respuesta as Dictionary).get("ok", true))
	guardar_estadisticas()
	return ok


func guardar_estadisticas() -> void:
	if _tiene(&"storeStats"):
		_steam.call(&"storeStats")


func presencia(clave: StringName, texto: String) -> void:
	if not _tiene(&"setRichPresence"):
		return
	# "status" es el texto libre básico; "pantalla" deja la clave por si se quiere un panel de presencia localizado.
	_steam.call(&"setRichPresence", "status", texto)
	_steam.call(&"setRichPresence", "pantalla", String(clave))


func _tiene(metodo: StringName) -> bool:
	return disponible() and _steam.has_method(metodo)
