class_name Arcade
extends RefCounted
## Corrida arcade (GDD §10.1): misiones seguidas con la nave base sin mejoras, 3 vidas totales y vidas extra por puntaje
## acumulado (150.000 y 350.000). Al perder todas las vidas o terminar la última misión se registra el récord.

var vidas: int = 3
var puntaje: int = 0
var dificultad: StringName = &"normal"
var nave: StringName = &"vector"
var mision: StringName = &""
## Misión más avanzada alcanzada (para la tabla de récords).
var mision_max: StringName = &""
var terminada: bool = false
## Se llegó al final de la última misión (desbloquea la pintura Cromo Solar, GDD §10.3).
var completa: bool = false
## Se jugó (en parte) con el MODO PRUEBA (código de la pausa): la corrida no registra récord ni créditos.
var prueba: bool = false
var _extras: int = 0


func _init(dificultad_corrida: StringName = &"normal", nave_corrida: StringName = &"vector") -> void:
	dificultad = dificultad_corrida
	nave = nave_corrida
	vidas = int(DatosCampana.ARCADE["vidas"])
	mision = primera()
	mision_max = mision


## Primera misión jugable de la campaña.
static func primera() -> StringName:
	for id: StringName in DatosCampana.ORDEN:
		if DatosCampana.tiene_nivel(id):
			return id
	return &"prueba"


## Suma el puntaje de una misión y devuelve cuántas vidas extra se ganaron.
func sumar(puntos: int) -> int:
	puntaje += maxi(0, puntos)
	var ganadas: int = 0
	var umbrales: Array = DatosCampana.ARCADE["vidas_extra"]
	while _extras < umbrales.size() and puntaje >= int(umbrales[_extras]):
		_extras += 1
		vidas += 1
		ganadas += 1
	return ganadas


## Cierra una misión: suma su puntaje y sus vidas restantes y avanza. Devuelve la siguiente misión o &"" si se acabó.
func cerrar_mision(resultado: Dictionary) -> StringName:
	if ModoPrueba.activo() or ModoPrueba.partida_marcada():
		prueba = true
	vidas = int(resultado.get("vidas", vidas))
	sumar(int(resultado.get("puntaje", 0)))
	if not bool(resultado.get("completada", false)) or vidas == 0:
		terminada = true
		return &""
	var siguiente: StringName = DatosCampana.siguiente(mision)
	if siguiente == &"":
		terminada = true
		completa = true
		return &""
	mision = siguiente
	mision_max = siguiente
	return siguiente


## Entrada para la tabla de récords. Las iniciales se limpian (3 letras o cifras en mayúsculas); si no valen se usan
## las por defecto y la pantalla de récord puede cambiarlas después con Progreso.poner_iniciales.
func entrada_record(iniciales: String = "") -> Dictionary:
	var limpias: String = Progreso.limpiar_iniciales(iniciales)
	return {
		"iniciales": limpias if not limpias.is_empty() else String(DatosCampana.ARCADE["iniciales"]),
		"completa": completa,
		"puntaje": puntaje,
		"nave_id": String(nave),
		"dificultad": String(dificultad),
		"mision_max": String(mision_max),
		"fecha_iso": Time.get_datetime_string_from_system(),
		"prueba": prueba,
		"paga": true,
	}
