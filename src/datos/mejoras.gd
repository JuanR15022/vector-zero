class_name DatosMejoras
extends RefCounted
## Mejoras del hangar (GDD §5.1): 3 ramas × 5 niveles, mismo coste por nivel en todas las ramas. Se aplican a las 3 naves;
## en Arcade no cuentan. EFECTOS[rama][nivel] es el TOTAL acumulado de ese nivel (la tabla del GDD da totales: +12 % .. +60 %);
## los extras de cada fila (+1 blanco, +15 % misil, ...) se mantienen en los niveles siguientes.

const RAMAS: Array[String] = ["armas", "escudo", "motor"]
const NIVEL_MAX: int = 5
## Coste para pasar del nivel i al i+1 (créditos). Rama completa 6.300; todo 18.900.
const COSTES: Array[int] = [350, 650, 1100, 1700, 2500]

## Claves: laser (+% daño láser), blancos (+blancos fijables), misil (+% daño misil), capacidad (+misiles),
## recarga_misil (% de la recarga de misiles), escudo (+% escudo máx.), espera (s de demora de recarga), casco (+% casco),
## salvaguarda (1 golpe letal deja 1 HP por misión), velocidad (+% crucero/turbo), barra (+% capacidad de turbo),
## barrel (s de enfriamiento del barrel roll), giro (+% agilidad), recarga_barra (+% recarga de turbo).
const EFECTOS: Dictionary = {
	"armas": [
		{},
		{"laser": 0.12, "blancos": 1},
		{"laser": 0.24, "blancos": 1, "misil": 0.15},
		{"laser": 0.36, "blancos": 1, "misil": 0.15, "capacidad": 2},
		{"laser": 0.48, "blancos": 2, "misil": 0.15, "capacidad": 2},
		{"laser": 0.60, "blancos": 2, "misil": 0.30, "capacidad": 2, "recarga_misil": -0.25},
	],
	"escudo": [
		{},
		{"escudo": 0.18},
		{"escudo": 0.36, "espera": -0.4},
		{"escudo": 0.55, "espera": -0.4, "casco": 0.15},
		{"escudo": 0.75, "espera": -0.8, "casco": 0.15},
		{"escudo": 1.0, "espera": -0.8, "casco": 0.30, "salvaguarda": true},
	],
	"motor": [
		{},
		{"velocidad": 0.08, "barra": 0.15},
		{"velocidad": 0.15, "barra": 0.15, "barrel": -0.10},
		{"velocidad": 0.22, "barra": 0.35, "barrel": -0.10},
		{"velocidad": 0.30, "barra": 0.35, "barrel": -0.10, "giro": 0.20},
		{"velocidad": 0.38, "barra": 0.55, "barrel": -0.10, "giro": 0.20, "recarga_barra": 0.35},
	],
}

## Demora mínima de recarga de escudo tras restar las mejoras (s).
const ESPERA_MINIMA: float = 0.5


## Coste del siguiente nivel desde `nivel_actual` (-1 si ya está al tope).
static func coste(nivel_actual: int) -> int:
	if nivel_actual < 0 or nivel_actual >= NIVEL_MAX:
		return -1
	return COSTES[nivel_actual]


static func efecto(rama: String, nivel: int) -> Dictionary:
	var tabla: Array = EFECTOS.get(rama, [{}])
	return tabla[clampi(nivel, 0, tabla.size() - 1)]


## Copia de los datos de la nave con las mejoras aplicadas. `niveles`: {"armas": 0..5, "escudo": .., "motor": ..}.
static func aplicar(base: Dictionary, niveles: Dictionary) -> Dictionary:
	var datos: Dictionary = base.duplicate()
	var armas: Dictionary = efecto("armas", int(niveles.get("armas", 0)))
	var escudo: Dictionary = efecto("escudo", int(niveles.get("escudo", 0)))
	var motor: Dictionary = efecto("motor", int(niveles.get("motor", 0)))
	datos["laser_dano"] = float(base["laser_dano"]) * (1.0 + float(armas.get("laser", 0.0)))
	datos["blancos_max"] = int(base["blancos_max"]) + int(armas.get("blancos", 0))
	datos["misil_factor"] = float(base.get("misil_factor", 1.0)) * (1.0 + float(armas.get("misil", 0.0)))
	datos["misiles_cargador"] = int(base["misiles_cargador"]) + int(armas.get("capacidad", 0))
	datos["misil_recarga_factor"] = float(base.get("misil_recarga_factor", 1.0)) * (1.0 + float(armas.get("recarga_misil", 0.0)))
	datos["escudo"] = float(base["escudo"]) * (1.0 + float(escudo.get("escudo", 0.0)))
	datos["escudo_espera"] = maxf(ESPERA_MINIMA, float(base["escudo_espera"]) + float(escudo.get("espera", 0.0)))
	datos["vida"] = float(base["vida"]) * (1.0 + float(escudo.get("casco", 0.0)))
	datos["salvaguarda"] = bool(escudo.get("salvaguarda", false))
	var velocidad: float = 1.0 + float(motor.get("velocidad", 0.0))
	datos["velocidad_base"] = float(base["velocidad_base"]) * velocidad
	datos["velocidad_turbo"] = float(base["velocidad_turbo"]) * velocidad
	var barra: float = 1.0 + float(motor.get("barra", 0.0))
	datos["turbo_gasto"] = float(base["turbo_gasto"]) / barra
	datos["freno_gasto"] = float(base["freno_gasto"]) / barra
	datos["turbo_recarga"] = float(base["turbo_recarga"]) * (1.0 + float(motor.get("recarga_barra", 0.0)))
	datos["barrel_enfriamiento"] = maxf(0.0, float(base["barrel_enfriamiento"]) + float(motor.get("barrel", 0.0)))
	var giro: float = 1.0 + float(motor.get("giro", 0.0))
	datos["giro_guinada"] = float(base["giro_guinada"]) * giro
	datos["giro_cabeceo"] = float(base["giro_cabeceo"]) * giro
	return datos
