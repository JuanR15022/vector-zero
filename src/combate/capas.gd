class_name Capas
extends RefCounted
## Capas físicas 3D (ARQUITECTURA §4) como máscaras de bits.

const MUNDO: int = 1
const JUGADOR: int = 2
const ENEMIGOS: int = 4
const PARTES_JEFE: int = 8
const RECOGIBLES: int = 16
const DISPARADORES: int = 32
## v1.5: casco de los jefes (su modelo grande). Sólido para las naves; los disparos no lo ven (solo cuentan las partes).
const CASCO_JEFE: int = 64

## Lo que para a la nave del jugador: el mundo y los jefes (casco y partes).
const SOLIDO_NAVE: int = MUNDO | PARTES_JEFE | CASCO_JEFE
## Lo que esquivan al volar los enemigos y el bot.
const OBSTACULOS: int = MUNDO | CASCO_JEFE

## Lo que pueden tocar los disparos de cada bando.
const BALAS_JUGADOR: int = MUNDO | ENEMIGOS | PARTES_JEFE
const BALAS_ENEMIGAS: int = MUNDO | JUGADOR

const BANDO_JUGADOR: int = 0
const BANDO_ENEMIGO: int = 1


## Busca la Salud de lo que tocó un rayo (nave, enemigo o parte de jefe exponen `salud`).
static func salud_de(objeto: Object) -> Salud:
	if objeto == null:
		return null
	var valor: Variant = objeto.get("salud")
	return valor as Salud if valor is Salud else null
