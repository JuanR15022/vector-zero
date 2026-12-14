class_name Plataforma
extends RefCounted
## Capa de plataforma (v1.2): lo que el juego le pide a la tienda donde corre (Steam u otra). Esta clase es la
## implementación NULA: no hace nada y nunca falla, así el juego es idéntico sin tienda. Los adaptadores la extienden
## (SteamOpcional). Logros llama aquí al desbloquear un logro; las pruebas usan una plataforma falsa que la extiende.


## Nombre corto del adaptador (para el registro y los avisos).
func nombre() -> String:
	return "nula"


## ¿Hay una tienda conectada de verdad? (la nula: nunca.)
func disponible() -> bool:
	return false


## Marca un logro como conseguido en la tienda (id = el de DatosLogros, que es el nombre de API en Steamworks).
func desbloquear_logro(_id: StringName) -> bool:
	return false


## Envía a la tienda lo pendiente (estadísticas y logros).
func guardar_estadisticas() -> void:
	pass


## Presencia básica ("En el menú principal", "En vuelo"): `clave` es un identificador y `texto` ya viene traducido.
func presencia(_clave: StringName, _texto: String) -> void:
	pass
