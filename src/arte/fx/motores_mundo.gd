class_name MotoresMundo
extends Node3D
## Dos capas de propulsión con un único MultiMesh. Lee los registros de combate existentes.

const ALCANCE_NAVES_CUADRADO: float = 450.0 * 450.0
const ALCANCE_JEFE_CUADRADO: float = 850.0 * 850.0
const ALCANCE_HUMO_CUADRADO: float = 220.0 * 220.0
const MAX_NAVES: int = 40

var mision: Mision = null
var emitir_humo: Callable
var _lote: MultiMesh = null
var _usados: int = 0
var _reloj_humo: float = 0.0
var _turno_humo: int = 0
var _jefe: Jefe = null
var _casco_jefe: Node3D = null


func _ready() -> void:
	if Efectos.es_headless():
		return
	_lote = MultiMesh.new()
	_lote.transform_format = MultiMesh.TRANSFORM_3D
	_lote.use_colors = true
	_lote.mesh = EstelaMotor.malla_chorro()
	_lote.instance_count = MAX_NAVES + 1 + mision.misiles_jugador.misiles.size() + mision.misiles_enemigos.misiles.size()
	_lote.visible_instance_count = 0
	for es_halo: bool in [false, true]:
		var nodo: MultiMeshInstance3D = MultiMeshInstance3D.new()
		nodo.multimesh = _lote
		nodo.material_override = EstelaMotor.material_chorro(es_halo)
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.custom_aabb = AABB(Vector3(-20000, -20000, -20000), Vector3(40000, 40000, 40000))
		nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(nodo)


func _process(delta: float) -> void:
	if _lote == null or mision.nave == null:
		return
	_reloj_humo -= delta
	var sale_humo: bool = _reloj_humo <= 0.0
	if sale_humo:
		_reloj_humo = 0.055 if Ajustes.preset() != &"bajo" else 0.09
		_turno_humo = (_turno_humo + 1) % 6
	var origen: Vector3 = mision.nave.global_position
	_usados = 0
	_actualizar_misiles(mision.misiles_jugador, origen, sale_humo)
	_actualizar_misiles(mision.misiles_enemigos, origen, sale_humo)
	_actualizar_jefe(origen, sale_humo and _turno_humo == 0)
	var hasta: int = _usados + MAX_NAVES
	for enemigo: Enemigo in mision.enemigos:
		if _usados >= hasta:
			break
		if not is_instance_valid(enemigo) or not enemigo.vivo() or enemigo.modelo == null:
			continue
		if enemigo is ParteJefe and not (enemigo as ParteJefe).suelta:
			continue
		var distancia: float = enemigo.global_position.distance_squared_to(origen)
		if distancia > ALCANCE_NAVES_CUADRADO:
			continue
		var ficha: Dictionary = Modelos.VISUALES.get(enemigo.id_visual(), {})
		var radio: float = float(ficha.get("motor", 0.30 if enemigo.tipo == &"misil_fragata" else 0.0))
		if radio > 0.0:
			var max_vel: float = maxf(1.0, float(enemigo.datos.get("velocidad", 45.0)))
			var empuje: float = clampf(enemigo.velocidad_mundo.length() / max_vel, 0.0, 1.5)
			var dejar_humo: bool = sale_humo and distancia < ALCANCE_HUMO_CUADRADO and _usados % 6 == _turno_humo
			_motor_de_modelo(enemigo.modelo, radio, empuje, ficha, dejar_humo)
	_lote.visible_instance_count = _usados


func _actualizar_misiles(pool: PoolMisiles, origen: Vector3, sale_humo: bool) -> void:
	var aliado: bool = pool.bando == Capas.BANDO_JUGADOR
	var tono: Color = Paleta.LUZ_FRIA if aliado else Paleta.ROJO_AMENAZA
	var nube: Color = Color(0.35, 0.40, 0.46, 0.58) if aliado else Color(0.58, 0.16, 0.16, 0.65)
	for misil: Misil in pool.misiles:
		if not misil.activo or misil.global_position.distance_squared_to(origen) > ALCANCE_NAVES_CUADRADO:
			continue
		var base: Transform3D = misil.global_transform
		var largo: float = clampf(misil.rapidez * 0.016, 1.2, 4.8)
		_colocar(base * Vector3(0.0, 0.0, 0.92), base.basis, largo, 0.14, tono, 1.0)
		if sale_humo:
			var cola: Vector3 = base * Vector3(0.0, 0.0, 0.92 + largo * 0.68)
			emitir_humo.call(cola, base.basis.z * 3.0, 0.75, 0.42, nube, true)


func _actualizar_jefe(origen: Vector3, sale_humo: bool) -> void:
	if not is_instance_valid(mision.jefe) or mision.jefe.vencido:
		_jefe = null
		_casco_jefe = null
		return
	if mision.jefe != _jefe:
		_jefe = mision.jefe
		_casco_jefe = _jefe.get_node_or_null(^"Casco") as Node3D
	if _casco_jefe == null or _jefe.global_position.distance_squared_to(origen) > ALCANCE_JEFE_CUADRADO:
		return
	var ficha: Dictionary = Modelos.VISUALES.get(StringName(_jefe.datos.get("visual", &"")), {})
	var radio: float = float(ficha.get("motor", 1.3))
	_motor_de_modelo(_casco_jefe, radio, 0.65 + 0.22 * float(_jefe.fase), ficha, sale_humo)


func _motor_de_modelo(modelo: Node3D, radio: float, empuje: float, ficha: Dictionary, sale_humo: bool) -> void:
	var base: Transform3D = modelo.global_transform
	var cola: Vector3 = modelo.get_meta(&"cola", Vector3.ZERO) as Vector3
	var paleta: Dictionary = Modelos.PALETAS.get(ficha.get("paleta", &"enemigo"), {})
	var tono: Color = paleta.get("acento", Paleta.ROJO_AMENAZA) as Color
	var largo: float = radio * (3.6 + 4.2 * empuje)
	var punto: Vector3 = base * (cola + Vector3(0.0, 0.0, radio * 0.12))
	var giro: Basis = base.basis.orthonormalized()
	_colocar(punto, giro, largo, radio * (0.52 + 0.27 * empuje), tono, 0.5 + 0.3 * empuje)
	if sale_humo:
		var nube: Color = Color(0.29, 0.25, 0.24, 0.30).lerp(tono, 0.14)
		emitir_humo.call(punto + giro.z * largo * 0.72, giro.z * 3.0, radio * 1.25, 0.46, nube, true)


func _colocar(punto: Vector3, base: Basis, largo: float, radio: float, tono: Color, brillo: float) -> void:
	var escala_local: Basis = base.scaled_local(Vector3(radio, radio, largo))
	_lote.set_instance_transform(_usados, Transform3D(escala_local, punto))
	tono.a = brillo
	_lote.set_instance_color(_usados, tono)
	_usados += 1
