class_name DatosMisionPersecucion
extends RefCounted
## v1.1 · Pista de persecución (`-- --bot --mision=persecucion --ruta=pasajes`): una zona del cinturón de asteroides con
## sus pasajes estrechos y perseguidores de los tres niveles de pilotaje (Aguijón = novato, Lanza = medio, Espectro = as).
## El bot hace de señuelo: no dispara, cruza los pasajes una y otra vez, y el informe registra por nivel cuántos pasos
## estrechos vivieron, cuántos dudaron, rodearon, siguieron, rozaron o se estrellaron (docs/QA.md). No da progreso.

const ID: StringName = &"persecucion"
const BOT_TIEMPO_MAX: float = 330.0
## Perseguidores a la vez (en campaña lo fija la dificultad: 1 en Normal).
const PERSEGUIDORES_MAX: int = 3
const SEMILLA_MUNDO: int = 23

const ARENA: Dictionary = {
	"tipo": &"arena",
	"nombre": "HUD_TRAMO_ARENA",
	"distancia_entrada": 300.0,
	"forma": &"caja",
	"tamano": Vector3(1000.0, 360.0, 1000.0),
	"aviso_limite": 0.85,
	"limite_duro": 1.35,
	"asteroides": 46,
	"radio_asteroide": Vector2(8.0, 20.0),
	"hueco_centro": 80.0,
	"gigantes": [Vector4(330, 40, -330, 70), Vector4(-340, -30, 320, 64)],
	# Termina por tiempo: el señuelo no derriba a nadie.
	"fin": &"tiempo",
	"duracion": 210.0,
	"oleadas": [
		{"cuando": &"inicio", "retraso": 1.5, "grupos": [{"tipo": &"caza", "cantidad": 3}, {"tipo": &"interceptor", "cantidad": 2},
			{"tipo": &"espectro", "cantidad": 2}]},
		{"cuando": &"tiempo", "t": 40.0, "grupos": [{"tipo": &"caza", "cantidad": 2}, {"tipo": &"interceptor", "cantidad": 1}]},
		{"cuando": &"tiempo", "t": 80.0, "grupos": [{"tipo": &"caza", "cantidad": 2}, {"tipo": &"espectro", "cantidad": 1}]},
		{"cuando": &"tiempo", "t": 120.0, "grupos": [{"tipo": &"caza", "cantidad": 2}, {"tipo": &"interceptor", "cantidad": 1}]},
		{"cuando": &"tiempo", "t": 160.0, "grupos": [{"tipo": &"caza", "cantidad": 2}, {"tipo": &"espectro", "cantidad": 1}]},
	],
}


static func definicion() -> Dictionary:
	var entorno: Dictionary = DatosMisionM1.ENTORNO.duplicate(true)
	entorno["semilla_mundo"] = SEMILLA_MUNDO
	return {
		"id": ID,
		"nombre": "MISION_PERSECUCION",
		"entorno": entorno,
		"tiempo_max_bot": BOT_TIEMPO_MAX,
		"perseguidores_max": PERSEGUIDORES_MAX,
		"tramos": [ARENA],
	}
