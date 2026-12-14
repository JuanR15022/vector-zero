class_name DatosMisionArenaJefe
extends RefCounted
## Arena de prueba de un jefe (`-- --jefe=jN` o `--mision=jefe_jN`): un solo tramo de arena despejada con el jefe.
## La usan el bot (check.sh) y las pruebas; no da progreso ni créditos.

const PREFIJO: String = "jefe_"
const BOT_TIEMPO_MAX: float = 600.0

const ARENA: Dictionary = {
	"tipo": &"arena",
	"nombre": "HUD_TRAMO_ARENA",
	"distancia_entrada": 280.0,
	"forma": &"esfera",
	"radio": 420.0,
	"aviso_limite": 0.85,
	"limite_duro": 1.35,
	"asteroides": 24,
	"radio_asteroide": Vector2(8.0, 22.0),
	"hueco_centro": 330.0,
	"rocas_fuera": 1.25,
	"fin": &"jefe",
	"oleadas": [],
}


## ¿`id` es una arena de jefe válida (jefe_j1..jefe_j6)?
static func es_arena(id: StringName) -> bool:
	var texto: String = String(id)
	return texto.begins_with(PREFIJO) and DatosJefes.tiene(StringName(texto.trim_prefix(PREFIJO)))


static func jefe_de(id: StringName) -> StringName:
	return StringName(String(id).trim_prefix(PREFIJO))


static func definicion(id: StringName) -> Dictionary:
	var arena: Dictionary = ARENA.duplicate(true)
	arena["jefe"] = jefe_de(id)
	return {
		"id": id,
		"nombre": "MISION_PRUEBA",
		"entorno": DatosMisionPrueba.ENTORNO,
		"tiempo_max_bot": BOT_TIEMPO_MAX,
		"tramos": [arena],
	}
