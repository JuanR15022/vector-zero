extends Node
## Estado global de la partida: azar (semilla fija en bot y pruebas), dificultad, nave, modo y misión actual.

var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var dificultad: StringName = &"normal"
var nave_elegida: StringName = &"vector"
## Piloto de esta partida (&"" = el equipado en el guardado; fase 9C).
var piloto_elegido: StringName = &""
var arma_primaria: StringName = &"laser_estandar"
var arma_secundaria: StringName = &"misil_estandar"
## campana | arcade | vuelo_libre | infinito | asalto | relevo
var modo: StringName = &"campana"
var mision_actual: StringName = &"prueba"
## Mundo activo del turno en modo Relevo (m1..m6).
var relevo_mundo: StringName = &"m3"
## Vuelo libre: patrullas activas (GDD §10.2; por defecto sí, en densidad baja).
var patrullas: bool = true
## Cuenta las pausas aunque el menú se abra y cierre entre dos lecturas del control.
var secuencia_pausa: int = 0
var pausado: bool = false:
	set(valor):
		if valor and not pausado:
			secuencia_pausa += 1
		pausado = valor


func sembrar(semilla: int) -> void:
	rng.seed = semilla


## Quita las elecciones forzadas de una partida (piloto y armas por argumento del bot): al empezar o continuar una
## campaña manda lo equipado en el guardado (B-036).
func limpiar_eleccion() -> void:
	piloto_elegido = &""
	arma_primaria = &"laser_estandar"
	arma_secundaria = &"misil_estandar"


## Factor de dificultad (datos/dificultad.gd) para una clave: vida, dano, cadencia...
func factor(clave: StringName) -> float:
	return float(DatosDificultad.nivel(dificultad).get(clave, 1.0))


## Datos de la nave elegida listos para volar: con las mejoras del hangar y pasivos del piloto (salvo en arcade, GDD §10.1)
## y la demora de recarga de escudo de la dificultad (GDD §9).
func datos_nave() -> Dictionary:
	var datos: Dictionary = DatosNaves.nave(nave_elegida)
	if modo != &"arcade" and modo != &"relevo":
		var prog: Dictionary = Guardado.datos.get("progreso", {}) as Dictionary
		datos = DatosMejoras.aplicar(datos, Progreso.niveles(prog))
		var piloto_id: StringName = piloto_elegido if DatosPilotos.existe(piloto_elegido) else Progreso.piloto_equipado(prog)
		datos = DatosPilotos.aplicar_pasivo(datos, piloto_id)
	else:
		datos = DatosMejoras.aplicar(datos, {})
	datos["escudo_espera"] = float(datos["escudo_espera"]) * factor(&"espera_escudo")
	return datos
