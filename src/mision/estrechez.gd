class_name Estrechez
extends RefCounted
## v1.1 · ¿El jugador está pasando por un sitio estrecho? Cuatro sondas perpendiculares a su rumbo (DatosPilotaje.ESTRECHO)
## y la estela de sus últimas posiciones. Lo consultan los perseguidores (Pilotaje) para decidir si dudan, rodean o lo
## siguen por el mismo hueco. Una sola instancia por misión: 4 rayos a 10 Hz, sin coste por enemigo.

## Hay pared a los dos lados (o arriba y abajo) con poco hueco.
var estrecho: bool = false
## Sube 1 cada vez que el jugador ENTRA en un sitio estrecho: cada perseguidor reacciona una vez por paso.
var evento: int = 0
## Segundos desde que salió del último sitio estrecho (0 mientras está dentro; INF si nunca entró).
var tiempo_fuera: float = INF
## Hueco medido (m) del último sitio estrecho.
var holgura: float = INF
## Dirección (mundo) por la que se puede rodear el paso: arriba si está libre; si no, un lado libre.
var libre: Vector3 = Vector3.UP
## Estela: posiciones recientes del jugador, de la más vieja a la más nueva.
var rastro: PackedVector3Array = PackedVector3Array()
var _reloj: float = 0.0
var _reloj_rastro: float = 0.0
var _consulta: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()


func _init() -> void:
	_consulta.collision_mask = Capas.MUNDO


func reiniciar() -> void:
	estrecho = false
	tiempo_fuera = INF
	holgura = INF
	rastro.clear()
	_reloj = 0.0
	_reloj_rastro = 0.0


## ¿Está en un sitio estrecho o acaba de salir de uno?
func reciente(memoria: float = -1.0) -> bool:
	var limite: float = memoria if memoria >= 0.0 else float(DatosPilotaje.ESTRECHO["memoria"])
	return estrecho or tiempo_fuera < limite


func avanzar(delta: float, nave: Nave) -> void:
	if nave == null or not nave.is_inside_tree():
		return
	if not estrecho and tiempo_fuera < INF:
		tiempo_fuera += delta
	var conf: Dictionary = DatosPilotaje.ESTRECHO
	_reloj_rastro -= delta
	if _reloj_rastro <= 0.0:
		_reloj_rastro = float(conf["rastro_paso"])
		rastro.append(nave.global_position)
		if rastro.size() > int(conf["rastro_puntos"]):
			rastro.remove_at(0)
	_reloj -= delta
	if _reloj > 0.0:
		return
	_reloj = 1.0 / float(conf["hz"])
	var base: Basis = nave.basis_vuelo()
	var lados: Array[Vector3] = [base.x, -base.x, base.y, -base.y]
	var distancias: PackedFloat32Array = PackedFloat32Array([INF, INF, INF, INF])
	var espacio: PhysicsDirectSpaceState3D = nave.get_world_3d().direct_space_state
	var origen: Vector3 = nave.global_position
	for i: int in range(4):
		_consulta.from = origen
		_consulta.to = origen + lados[i].normalized() * float(conf["sonda"])
		var choque: Dictionary = espacio.intersect_ray(_consulta)
		if not choque.is_empty():
			distancias[i] = origen.distance_to(choque["position"])
	aplicar(evaluar(distancias, float(conf["hueco_max"])), lados)


## Aplica una lectura de `evaluar` (separado de las sondas para poder probarlo sin física).
func aplicar(lectura: Dictionary, lados: Array[Vector3]) -> void:
	var ahora: bool = bool(lectura["estrecho"])
	if ahora:
		if not estrecho:
			evento += 1
		holgura = float(lectura["holgura"])
		libre = lados[int(lectura["libre"])].normalized() if int(lectura["libre"]) >= 0 else Vector3.UP
		tiempo_fuera = 0.0
	elif estrecho:
		tiempo_fuera = 0.0
	estrecho = ahora


## Lectura de las 4 sondas (derecha, izquierda, arriba, abajo; INF = sin pared): {"estrecho", "holgura" (hueco en m),
## "libre": índice del lado por el que rodear (arriba primero; -1 si está cerrado por los cuatro lados: un túnel)}.
static func evaluar(distancias: PackedFloat32Array, hueco_max: float) -> Dictionary:
	var ancho: float = distancias[0] + distancias[1]
	var alto: float = distancias[2] + distancias[3]
	var es_estrecho: bool = ancho < hueco_max or alto < hueco_max
	var lado_libre: int = -1
	for indice: int in [2, 0, 1, 3]:
		if is_inf(distancias[indice]):
			lado_libre = indice
			break
	return {"estrecho": es_estrecho, "holgura": minf(ancho, alto), "libre": lado_libre}


## Punto de la estela para seguir al jugador por donde pasó: el más cercano a `desde` y `adelanto` puntos más nuevo.
## Vector3.INF si aún no hay estela.
func punto_rastro(desde: Vector3, adelanto: int) -> Vector3:
	if rastro.is_empty():
		return Vector3.INF
	var mejor: int = 0
	var minima: float = INF
	for i: int in range(rastro.size()):
		var d: float = desde.distance_squared_to(rastro[i])
		if d < minima:
			minima = d
			mejor = i
	return rastro[mini(mejor + adelanto, rastro.size() - 1)]
