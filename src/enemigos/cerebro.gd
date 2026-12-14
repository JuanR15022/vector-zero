class_name Cerebro
extends RefCounted
## Máquina de estados mínima de la IA (ARQUITECTURA §5): estado actual, tiempo en él y estado anterior.
## Los tipos de enemigo (y el jefe) deciden las transiciones; el aviso de ataque es siempre un estado propio (&"aviso").

var estado: StringName = &"entrar"
var anterior: StringName = &""
var tiempo: float = 0.0


func _init(inicial: StringName = &"entrar") -> void:
	estado = inicial


func cambiar(nuevo: StringName) -> void:
	anterior = estado
	estado = nuevo
	tiempo = 0.0


func avanzar(delta: float) -> void:
	tiempo += delta


func es(consulta: StringName) -> bool:
	return estado == consulta


## ¿Lleva al menos `segundos` en el estado actual?
func cumplido(segundos: float) -> bool:
	return tiempo >= segundos
