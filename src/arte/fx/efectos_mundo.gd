class_name EfectosMundo
extends Node3D
## Fábrica 3D con pools preasignados (cero instantiate/queue_free en combate): luces puntuales, ondas expansivas,
## escombros low-poly, chispas, humo/estela de misil, halos de aviso, destellos de salto, haces de rescate,
## portales pulsantes, parpadeo/retroceso de enemigos, muerte en 2 tiempos de nave y cadena de jefe.
## En headless es no-op completo.

const MAX_AVISOS: int = 12
const MAX_SALTOS: int = 8
const MAX_HACES: int = 3
const MAX_CADENA_JEFE: int = 16
const SHADER_FUEGO: Shader = preload("res://src/arte/shaders/fx_fuego.gdshader")
const SHADER_HUMO: Shader = preload("res://src/arte/shaders/fx_humo.gdshader")
const SHADER_HALO: Shader = preload("res://src/arte/shaders/fx_aviso.gdshader")

var mision: Mision = null
var _headless: bool = false
var _rng_fx: RandomNumberGenerator = RandomNumberGenerator.new()
var _tiempo: float = 0.0
var _reloj_vigilancia: float = 0.0

## Pool de luces puntuales (OmniLight3D).
var _luces: Array[OmniLight3D] = []
var _luces_t: PackedFloat32Array = PackedFloat32Array()
var _luces_dur: PackedFloat32Array = PackedFloat32Array()
var _luces_ene: PackedFloat32Array = PackedFloat32Array()
var _luz_idx: int = 0
var _luces_activas: int = 0

## Pool de ondas expansivas (TorusMesh compartido + material por ranura).
var _ondas: Array[MeshInstance3D] = []
var _ondas_mat: Array[StandardMaterial3D] = []
var _ondas_t: PackedFloat32Array = PackedFloat32Array()
var _ondas_dur: PackedFloat32Array = PackedFloat32Array()
var _ondas_r0: PackedFloat32Array = PackedFloat32Array()
var _ondas_r1: PackedFloat32Array = PackedFloat32Array()
var _ondas_col: PackedColorArray = PackedColorArray()
var _ondas_int: PackedFloat32Array = PackedFloat32Array()
var _onda_idx: int = 0

## Pool de escombros low-poly (MultiMeshInstance3D).
var _esc_mm_nodo: MultiMeshInstance3D = null
var _esc_mm: MultiMesh = null
var _esc_max: int = 0
var _esc_idx: int = 0
var _esc_pos: PackedVector3Array = PackedVector3Array()
var _esc_vel: PackedVector3Array = PackedVector3Array()
var _esc_rot: PackedVector3Array = PackedVector3Array()
var _esc_vrot: PackedVector3Array = PackedVector3Array()
var _esc_tam: PackedVector3Array = PackedVector3Array()
var _esc_t: PackedFloat32Array = PackedFloat32Array()
var _esc_dur: PackedFloat32Array = PackedFloat32Array()
var _esc_col: PackedColorArray = PackedColorArray()
var _esc_humo: PackedByteArray = PackedByteArray()

## Pool de chispas aditivas (MultiMeshInstance3D).
var _chi_mm_nodo: MultiMeshInstance3D = null
var _chi_mm: MultiMesh = null
var _chi_max: int = 0
var _chi_idx: int = 0
var _chi_pos: PackedVector3Array = PackedVector3Array()
var _chi_vel: PackedVector3Array = PackedVector3Array()
var _chi_t: PackedFloat32Array = PackedFloat32Array()
var _chi_dur: PackedFloat32Array = PackedFloat32Array()
var _chi_col: PackedColorArray = PackedColorArray()
var _chi_tam: PackedFloat32Array = PackedFloat32Array()

## Pool de humo / fuego / estelas de misil (MultiMeshInstance3D).
var _hum_mm_nodo: MultiMeshInstance3D = null
var _hum_mm: MultiMesh = null
var _hum_max: int = 0
var _hum_idx: int = 0
var _hum_fin_explosion: int = 0
var _hum_idx_motor: int = 0
var _hum_pos: PackedVector3Array = PackedVector3Array()
var _hum_vel: PackedVector3Array = PackedVector3Array()
var _hum_t: PackedFloat32Array = PackedFloat32Array()
var _hum_dur: PackedFloat32Array = PackedFloat32Array()
var _hum_col: PackedColorArray = PackedColorArray()
var _hum_tam: PackedFloat32Array = PackedFloat32Array()
var _hum_semilla: PackedFloat32Array = PackedFloat32Array()

## Llamas de explosión: billboards de un solo MultiMesh (fx_fuego). Cada explosión lanza un destello de núcleo y un
## puñado de llamas que se expanden rápido, frenan, se enfrían (blanco → amarillo → naranja → rojo) y acaban en humo.
const LLAMAS_POR_EXPLOSION: int = 12
var _lla_mm_nodo: MultiMeshInstance3D = null
var _lla_mm: MultiMesh = null
var _lla_max: int = 0
var _lla_idx: int = 0
var _lla_pos: PackedVector3Array = PackedVector3Array()
var _lla_vel: PackedVector3Array = PackedVector3Array()
var _lla_t: PackedFloat32Array = PackedFloat32Array()
var _lla_dur: PackedFloat32Array = PackedFloat32Array()
var _lla_tam: PackedFloat32Array = PackedFloat32Array()
var _lla_crece: PackedFloat32Array = PackedFloat32Array()
var _lla_calor: PackedFloat32Array = PackedFloat32Array()
var _lla_semilla: PackedFloat32Array = PackedFloat32Array()
var _lla_tipo: PackedFloat32Array = PackedFloat32Array()
var _lla_sube: PackedFloat32Array = PackedFloat32Array()
var _lla_activas: int = 0
## Fracción de vida en la que cada humo aparece (los de explosión salen tarde, cuando el fuego ya se apaga).
var _hum_entrada: PackedFloat32Array = PackedFloat32Array()
## Rayos enemigos ya decorados con el halo (para no reasignar cada frame).
var _rayos_con_brillo: Array[Node] = []

## Avisos de ataque, destellos de aparición y haces de rescate.
var _avisos: Array[Dictionary] = []
var _aviso_idx: int = 0
var _saltos: Array[Dictionary] = []
var _salto_idx: int = 0
var _haces: Array[Dictionary] = []
var _haz_idx: int = 0
var _portales: Array[MeshInstance3D] = []

## Golpes visuales en enemigos y vigilancia de humo al 30 %.
var _mat_blanco: StandardMaterial3D = null
var _golpes_enemigos: Array[Dictionary] = []
var _enemigos_vigilados: Array[Enemigo] = []

## Muerte en dos tiempos de la nave del jugador.
var _caida_nodo: MeshInstance3D = null
var _caida_activa: bool = false
var _caida_t: float = 0.0
var _caida_dur: float = 0.68
var _caida_vel: Vector3 = Vector3.ZERO
var _caida_humo: float = 0.0

## Cadena de explosiones al derrotar un jefe.
var _cadenas: Array[Dictionary] = []

var _limites: Dictionary = {}


func configurar(limites: Dictionary) -> void:
	_limites = limites


func _ready() -> void:
	_rng_fx.seed = 202604
	_headless = DisplayServer.get_name() == "headless"
	if _headless:
		return
	if _limites.is_empty():
		_limites = Efectos.limites_preset()
	_crear_luces(int(_limites.get("luces_max", 10)) - (1 if mision != null else 0))
	Ajustes.cambiado.connect(_al_cambiar_ajuste)
	_crear_ondas(int(_limites.get("ondas_max", 20)))
	_crear_escombros(int(_limites.get("escombros_max", 96)))
	_crear_chispas(int(_limites.get("chispas_max", 240)))
	_crear_humo(int(_limites.get("humo_max", 180)))
	_crear_fuego(int(_limites.get("explosiones_max", 12)))
	_crear_auxiliares()
	_crear_material_blanco()
	if mision != null:
		BrilloLaser.aplicar(mision.pool_enemigos, &"bala")
		var motores: MotoresMundo = MotoresMundo.new()
		motores.mision = mision
		motores.emitir_humo = emitir_humo
		add_child(motores)


func _crear_luces(cantidad: int) -> void:
	_luces_activas = cantidad
	_luces_t.resize(cantidad)
	_luces_dur.resize(cantidad)
	_luces_ene.resize(cantidad)
	for i: int in range(cantidad):
		var foco: OmniLight3D = OmniLight3D.new()
		foco.shadow_enabled = false
		foco.omni_attenuation = 1.4
		foco.visible = false
		# Ranuras de pool que se colocan de golpe y se animan en _process: sin interpolación física (si no, al
		# reutilizarse se veían un frame viajando desde su sitio anterior), como los MultiMesh de abajo.
		foco.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(foco)
		_luces.append(foco)
		_luces_t[i] = 0.0
		_luces_dur[i] = 0.25
		_luces_ene[i] = 1.0


func _al_cambiar_ajuste(clave: String) -> void:
	if clave != "preset":
		return
	var maximo: int = int(Efectos.limites_preset()["luces_max"]) - (1 if mision != null else 0)
	_luces_activas = mini(maximo, _luces.size())
	_luz_idx = 0
	for i: int in range(_luces_activas, _luces.size()):
		_luces_t[i] = 0.0
		_luces[i].visible = false


func _crear_ondas(cantidad: int) -> void:
	var malla_onda: Mesh = Mallas.obtener(&"onda")
	_ondas_t.resize(cantidad)
	_ondas_dur.resize(cantidad)
	_ondas_r0.resize(cantidad)
	_ondas_r1.resize(cantidad)
	_ondas_col.resize(cantidad)
	_ondas_int.resize(cantidad)
	_ondas_int.fill(1.0)
	for i: int in range(cantidad):
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.emission_enabled = true
		var nodo: MeshInstance3D = MeshInstance3D.new()
		nodo.mesh = malla_onda
		nodo.material_override = mat
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.visible = false
		nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(nodo)
		_ondas.append(nodo)
		_ondas_mat.append(mat)
		_ondas_t[i] = 0.0
		_ondas_dur[i] = 0.4
		_ondas_r0[i] = 1.0
		_ondas_r1[i] = 8.0
		_ondas_col[i] = Paleta.CIAN_PULSO


func _crear_escombros(cantidad: int) -> void:
	_esc_max = cantidad
	_esc_pos.resize(cantidad)
	_esc_vel.resize(cantidad)
	_esc_rot.resize(cantidad)
	_esc_vrot.resize(cantidad)
	_esc_tam.resize(cantidad)
	_esc_t.resize(cantidad)
	_esc_dur.resize(cantidad)
	_esc_col.resize(cantidad)
	_esc_humo.resize(cantidad)
	for i: int in range(cantidad):
		_esc_t[i] = 0.0
		_esc_dur[i] = 1.0
		_esc_humo[i] = 0

	var caja: BoxMesh = BoxMesh.new()
	caja.size = Vector3(1.0, 0.55, 1.35)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.65
	mat.metallic = 0.35

	_esc_mm = MultiMesh.new()
	_esc_mm.transform_format = MultiMesh.TRANSFORM_3D
	_esc_mm.use_colors = true
	_esc_mm.mesh = caja
	_esc_mm.instance_count = cantidad
	_esc_mm.visible_instance_count = 0

	_esc_mm_nodo = MultiMeshInstance3D.new()
	_esc_mm_nodo.name = "PoolEscombros"
	_esc_mm_nodo.multimesh = _esc_mm
	_esc_mm_nodo.material_override = mat
	_esc_mm_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_esc_mm_nodo.custom_aabb = AABB(Vector3(-20000, -20000, -20000), Vector3(40000, 40000, 40000))
	# Se actualiza en _process: sin interpolación física (evita el aviso de MultiMesh fuera de físicas).
	_esc_mm_nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_esc_mm_nodo)


func _crear_chispas(cantidad: int) -> void:
	_chi_max = cantidad
	_chi_pos.resize(cantidad)
	_chi_vel.resize(cantidad)
	_chi_t.resize(cantidad)
	_chi_dur.resize(cantidad)
	_chi_col.resize(cantidad)
	_chi_tam.resize(cantidad)
	for i: int in range(cantidad):
		_chi_t[i] = 0.0
		_chi_dur[i] = 0.3

	var prisma: BoxMesh = BoxMesh.new()
	prisma.size = Vector3(0.1, 0.1, 1.0)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(2.4, 2.4, 2.4, 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

	_chi_mm = MultiMesh.new()
	_chi_mm.transform_format = MultiMesh.TRANSFORM_3D
	_chi_mm.use_colors = true
	_chi_mm.mesh = prisma
	_chi_mm.instance_count = cantidad
	_chi_mm.visible_instance_count = 0

	_chi_mm_nodo = MultiMeshInstance3D.new()
	_chi_mm_nodo.name = "PoolChispas"
	_chi_mm_nodo.multimesh = _chi_mm
	_chi_mm_nodo.material_override = mat
	_chi_mm_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_chi_mm_nodo.custom_aabb = AABB(Vector3(-20000, -20000, -20000), Vector3(40000, 40000, 40000))
	# Se actualiza en _process: sin interpolación física (evita el aviso de MultiMesh fuera de físicas).
	_chi_mm_nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_chi_mm_nodo)


func _crear_humo(cantidad: int) -> void:
	_hum_max = cantidad
	_hum_fin_explosion = int(float(cantidad) * 0.67)
	_hum_idx_motor = _hum_fin_explosion
	_hum_pos.resize(cantidad)
	_hum_vel.resize(cantidad)
	_hum_t.resize(cantidad)
	_hum_dur.resize(cantidad)
	_hum_col.resize(cantidad)
	_hum_tam.resize(cantidad)
	_hum_semilla.resize(cantidad)
	_hum_entrada.resize(cantidad)
	for i: int in range(cantidad):
		_hum_t[i] = 0.0
		_hum_dur[i] = 0.6
		_hum_entrada[i] = 0.14

	var plano: QuadMesh = QuadMesh.new()
	plano.size = Vector2(2.0, 2.0)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER_HUMO
	mat.render_priority = -1

	_hum_mm = MultiMesh.new()
	_hum_mm.transform_format = MultiMesh.TRANSFORM_3D
	_hum_mm.use_colors = true
	_hum_mm.use_custom_data = true
	_hum_mm.mesh = plano
	_hum_mm.instance_count = cantidad
	_hum_mm.visible_instance_count = 0

	_hum_mm_nodo = MultiMeshInstance3D.new()
	_hum_mm_nodo.name = "PoolHumo"
	_hum_mm_nodo.multimesh = _hum_mm
	_hum_mm_nodo.material_override = mat
	_hum_mm_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hum_mm_nodo.custom_aabb = AABB(Vector3(-20000, -20000, -20000), Vector3(40000, 40000, 40000))
	# Se actualiza en _process: sin interpolación física (evita el aviso de MultiMesh fuera de físicas).
	_hum_mm_nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_hum_mm_nodo)


## `explosiones` = explosiones simultáneas del preset; el pool de llamas reserva LLAMAS_POR_EXPLOSION por cada una.
func _crear_fuego(explosiones: int) -> void:
	var cantidad: int = maxi(1, explosiones) * LLAMAS_POR_EXPLOSION
	_lla_max = cantidad
	_lla_t.resize(cantidad)
	_lla_t.fill(0.0)
	_lla_dur.resize(cantidad)
	_lla_tam.resize(cantidad)
	_lla_crece.resize(cantidad)
	_lla_calor.resize(cantidad)
	_lla_semilla.resize(cantidad)
	_lla_tipo.resize(cantidad)
	_lla_sube.resize(cantidad)
	_lla_pos.resize(cantidad)
	_lla_vel.resize(cantidad)
	var plano: QuadMesh = QuadMesh.new()
	plano.size = Vector2(2.0, 2.0)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER_FUEGO
	_lla_mm = MultiMesh.new()
	_lla_mm.transform_format = MultiMesh.TRANSFORM_3D
	_lla_mm.use_custom_data = true
	_lla_mm.mesh = plano
	_lla_mm.instance_count = cantidad
	_lla_mm.visible_instance_count = 0
	_lla_mm_nodo = MultiMeshInstance3D.new()
	_lla_mm_nodo.name = "PoolLlamas"
	_lla_mm_nodo.multimesh = _lla_mm
	_lla_mm_nodo.material_override = mat
	_lla_mm_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lla_mm_nodo.custom_aabb = AABB(Vector3(-20000, -20000, -20000), Vector3(40000, 40000, 40000))
	# Se actualiza en _process: sin interpolación física (evita el aviso de MultiMesh fuera de físicas).
	_lla_mm_nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_lla_mm_nodo)


## Llamas reservadas en el pool (fijo; no crece con las explosiones).
func capacidad_fuego() -> int:
	return _lla_max


## Llamas vivas ahora mismo (destellos incluidos).
func llamas_activas() -> int:
	return _lla_activas


## Prepara los materiales y pipelines de combate bajo la pantalla de carga (llamas, núcleo, humo, chispas, escombros,
## onda, luz, halo de salto/aviso). Quien llama espera unos frames y luego llama a `limpiar_precalentado()`.
func precalentar(punto: Vector3) -> void:
	if _headless:
		return
	if _lla_max >= 2:
		_poner_llama(_lla_max - 1, punto, Vector3.ZERO, 0.5, 1.0, 1.0, 0.8, 0.0)
		_poner_llama(_lla_max - 2, punto, Vector3.ZERO, 0.5, 1.0, 1.0, 1.0, 1.0)
	if _hum_fin_explosion > 0:
		emitir_humo(punto, Vector3.ZERO, 1.5, 1.0, Color(0.24, 0.22, 0.22, 0.65), false, 0.02)
	chispas(punto, 2, Paleta.NARANJA_AVISO, 0.1, 1.0, 1.0)
	escombros(punto, 1, 0.6, Paleta.GRAFITO, 0.1, false)
	onda(punto, Vector3.UP, 1.0, 2.0, 1.0, Paleta.NARANJA_AVISO, 0.5)
	luz(punto, Paleta.NARANJA_AVISO, 1.0, 15.0, 1.0)
	aparicion(punto, 3.0)
	if not _avisos.is_empty():
		var nodo: MeshInstance3D = _avisos[0]["nodo"] as MeshInstance3D
		nodo.global_position = punto
		nodo.scale = Vector3.ONE * 3.0
		nodo.visible = true


## Apaga todo lo activado por `precalentar` al quitar la pantalla de carga.
func limpiar_precalentado() -> void:
	if _headless:
		return
	_lla_t.fill(0.0)
	_lla_activas = 0
	if _lla_mm != null:
		_lla_mm.visible_instance_count = 0
	_hum_t.fill(0.0)
	if _hum_mm != null:
		_hum_mm.visible_instance_count = 0
	_chi_t.fill(0.0)
	if _chi_mm != null:
		_chi_mm.visible_instance_count = 0
	_esc_t.fill(0.0)
	if _esc_mm != null:
		_esc_mm.visible_instance_count = 0
	_ondas_t.fill(0.0)
	for nodo: MeshInstance3D in _ondas:
		nodo.visible = false
	_luces_t.fill(0.0)
	for foco: OmniLight3D in _luces:
		foco.visible = false
	for slot: Dictionary in _saltos:
		slot["t"] = 0.0
		(slot["nodo"] as MeshInstance3D).visible = false
	for slot: Dictionary in _avisos:
		slot["enemigo"] = null
		(slot["nodo"] as MeshInstance3D).visible = false


func _crear_auxiliares() -> void:
	var esfera_malla: SphereMesh = SphereMesh.new()
	esfera_malla.radius = 1.0
	esfera_malla.height = 2.0
	esfera_malla.radial_segments = 12
	esfera_malla.rings = 6

	for _i: int in range(MAX_AVISOS):
		var mat: ShaderMaterial = _material_halo(Color(1.0, 0.55, 0.12, 0.55))
		var nodo: MeshInstance3D = MeshInstance3D.new()
		nodo.mesh = esfera_malla
		nodo.material_override = mat
		nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo.visible = false
		nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(nodo)
		_avisos.append({"nodo": nodo, "mat": mat, "enemigo": null, "t": 0.0, "radio": 3.0})

	for _i: int in range(MAX_SALTOS):
		var mat_s: ShaderMaterial = _material_halo(Color(1.0, 0.35, 0.25, 0.85))
		var nodo_s: MeshInstance3D = MeshInstance3D.new()
		nodo_s.mesh = esfera_malla
		nodo_s.material_override = mat_s
		nodo_s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo_s.visible = false
		nodo_s.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(nodo_s)
		_saltos.append({"nodo": nodo_s, "mat": mat_s, "t": 0.0, "dur": 0.32, "radio": 6.0})

	var cil: CylinderMesh = CylinderMesh.new()
	cil.top_radius = 4.0
	cil.bottom_radius = 6.5
	cil.height = 140.0
	cil.radial_segments = 12
	for _i: int in range(MAX_HACES):
		var mat_h: StandardMaterial3D = StandardMaterial3D.new()
		mat_h.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_h.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_h.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat_h.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat_h.albedo_color = Color(0.18, 0.92, 0.55, 0.55)
		var nodo_h: MeshInstance3D = MeshInstance3D.new()
		nodo_h.mesh = cil
		nodo_h.material_override = mat_h
		nodo_h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodo_h.visible = false
		nodo_h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(nodo_h)
		_haces.append({"nodo": nodo_h, "mat": mat_h, "t": 0.0, "dur": 1.6})

	_caida_nodo = MeshInstance3D.new()
	_caida_nodo.name = "NaveCaida"
	_caida_nodo.mesh = Mallas.obtener(&"nave")
	_caida_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_caida_nodo.visible = false
	_caida_nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_caida_nodo)

	for _i: int in range(MAX_CADENA_JEFE):
		_cadenas.append({"activo": false, "centro": Vector3.ZERO, "radio": 30.0, "espera": 0.0, "tam": 10.0, "final": false})


## Material del halo fresnel (aviso de ataque, aparición): uno por ranura porque cada una late con su alfa.
func _material_halo(col: Color) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER_HALO
	mat.set_shader_parameter(&"color", col)
	return mat


func _crear_material_blanco() -> void:
	_mat_blanco = StandardMaterial3D.new()
	_mat_blanco.albedo_color = Color(1.0, 1.0, 1.0)
	_mat_blanco.emission_enabled = true
	_mat_blanco.emission = Color(1.0, 1.0, 1.0)
	_mat_blanco.emission_energy_multiplier = 2.8


# --- Emisores públicos (no-op en headless) ----------------------------------------------------------------------

func luz(pos: Vector3, col: Color, energia: float = 4.0, alcance: float = 28.0, duracion: float = 0.25) -> void:
	if _luces_activas <= 0:
		return
	var i: int = _luz_idx
	_luz_idx = (_luz_idx + 1) % _luces_activas
	var foco: OmniLight3D = _luces[i]
	foco.global_position = pos
	foco.light_color = col
	foco.light_energy = energia
	foco.omni_range = alcance
	foco.visible = true
	_luces_t[i] = duracion
	_luces_dur[i] = maxf(duracion, 0.02)
	_luces_ene[i] = energia


## `normal` = Vector3.ZERO orienta el anillo hacia la cámara (onda de explosión: círculo fino alrededor del fuego).
## `intensidad` escala el brillo y la opacidad (1 = como siempre).
func onda(pos: Vector3, normal: Vector3, radio_ini: float, radio_fin: float, duracion: float, col: Color,
		intensidad: float = 1.0) -> void:
	if _headless or _ondas.is_empty():
		return
	var i: int = _onda_idx
	_onda_idx = (_onda_idx + 1) % _ondas.size()
	var nodo: MeshInstance3D = _ondas[i]
	var eje: Vector3 = normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	if normal.length_squared() <= 0.0001:
		var camara: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
		if camara != null and camara.global_position.distance_squared_to(pos) > 0.01:
			eje = (camara.global_position - pos).normalized()
	_ondas_int[i] = intensidad
	# TorusMesh está en el plano XZ (normal = Y); rotamos Y hacia `eje`.
	var ref: Vector3 = Vector3.FORWARD if absf(eje.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var tang_x: Vector3 = ref.cross(eje).normalized()
	var tang_z: Vector3 = tang_x.cross(eje).normalized()
	nodo.global_basis = Basis(tang_x, eje, tang_z)
	nodo.global_position = pos
	nodo.scale = Vector3(radio_ini, 1.0, radio_ini)
	nodo.visible = true
	var mat: StandardMaterial3D = _ondas_mat[i]
	mat.albedo_color = col
	mat.emission = col
	mat.emission_energy_multiplier = 3.2
	_ondas_t[i] = duracion
	_ondas_dur[i] = maxf(duracion, 0.04)
	_ondas_r0[i] = radio_ini
	_ondas_r1[i] = radio_fin
	_ondas_col[i] = col


func chispas(pos: Vector3, cantidad: int, col: Color, rapidez: float = 28.0, duracion: float = 0.35, tam: float = 1.0) -> void:
	if _headless or _chi_max <= 0:
		return
	for _k: int in range(cantidad):
		var i: int = _chi_idx
		_chi_idx = (_chi_idx + 1) % _chi_max
		var dir: Vector3 = Vector3(_rng_fx.randf_range(-1.0, 1.0), _rng_fx.randf_range(-1.0, 1.0), _rng_fx.randf_range(-1.0, 1.0)).normalized()
		if dir.length_squared() < 0.01:
			dir = Vector3.UP
		_chi_pos[i] = pos
		_chi_vel[i] = dir * rapidez * _rng_fx.randf_range(0.55, 1.25)
		_chi_t[i] = duracion * _rng_fx.randf_range(0.75, 1.15)
		_chi_dur[i] = maxf(_chi_t[i], 0.05)
		_chi_col[i] = col
		_chi_tam[i] = tam * _rng_fx.randf_range(0.7, 1.3)


func chispas_dir(pos: Vector3, vel_base: Vector3, cantidad: int, col: Color, duracion: float = 0.3, tam: float = 0.8) -> void:
	if _headless or _chi_max <= 0:
		return
	for _k: int in range(cantidad):
		var i: int = _chi_idx
		_chi_idx = (_chi_idx + 1) % _chi_max
		var disp: Vector3 = Vector3(_rng_fx.randf_range(-1.0, 1.0), _rng_fx.randf_range(-1.0, 1.0), _rng_fx.randf_range(-1.0, 1.0)) * 5.5
		_chi_pos[i] = pos
		_chi_vel[i] = vel_base + disp
		_chi_t[i] = duracion
		_chi_dur[i] = maxf(duracion, 0.04)
		_chi_col[i] = col
		_chi_tam[i] = tam


func espiral(pos: Vector3, col: Color, cantidad: int = 16) -> void:
	if _headless or _chi_max <= 0:
		return
	for k: int in range(cantidad):
		var i: int = _chi_idx
		_chi_idx = (_chi_idx + 1) % _chi_max
		var ang: float = TAU * float(k) / float(maxi(1, cantidad))
		var radial: Vector3 = Vector3(cos(ang), 0.0, sin(ang))
		_chi_pos[i] = pos + radial * 1.4
		_chi_vel[i] = radial * 9.0 + Vector3(sin(ang) * 7.0, 12.0, -cos(ang) * 7.0)
		_chi_t[i] = 0.55
		_chi_dur[i] = 0.55
		_chi_col[i] = col
		_chi_tam[i] = 1.1


## `entrada`: fracción de la vida en la que el humo termina de aparecer (más alta = aparece más tarde).
func emitir_humo(pos: Vector3, vel: Vector3, tam: float = 1.6, duracion: float = 0.7, col: Color = Color(0.24, 0.22, 0.22, 0.65), de_motor: bool = false,
		entrada: float = 0.14) -> void:
	if _headless or _hum_fin_explosion <= 0:
		return
	var i: int = _hum_idx
	if de_motor:
		i = _hum_idx_motor
		_hum_idx_motor = _hum_fin_explosion + (i + 1 - _hum_fin_explosion) % (_hum_max - _hum_fin_explosion)
	else:
		_hum_idx = (_hum_idx + 1) % _hum_fin_explosion
	_hum_pos[i] = pos
	_hum_vel[i] = vel + Vector3(_rng_fx.randf_range(-1.5, 1.5), _rng_fx.randf_range(-1.0, 2.0), _rng_fx.randf_range(-1.5, 1.5))
	_hum_t[i] = duracion
	_hum_dur[i] = maxf(duracion, 0.05)
	_hum_col[i] = col
	_hum_tam[i] = tam
	_hum_semilla[i] = _rng_fx.randf()
	_hum_entrada[i] = clampf(entrada, 0.02, 0.8)


func escombros(pos: Vector3, cantidad: int, tam: float, col: Color, rapidez: float = 24.0, con_humo: bool = false) -> void:
	if _headless or _esc_max <= 0:
		return
	for _k: int in range(cantidad):
		var i: int = _esc_idx
		_esc_idx = (_esc_idx + 1) % _esc_max
		var dir: Vector3 = Vector3(_rng_fx.randf_range(-1.0, 1.0), _rng_fx.randf_range(-0.6, 1.0), _rng_fx.randf_range(-1.0, 1.0)).normalized()
		if dir.length_squared() < 0.01:
			dir = Vector3.UP
		_esc_pos[i] = pos + dir * (_rng_fx.randf() * 1.2)
		_esc_vel[i] = dir * rapidez * _rng_fx.randf_range(0.5, 1.35)
		_esc_rot[i] = Vector3(_rng_fx.randf() * TAU, _rng_fx.randf() * TAU, _rng_fx.randf() * TAU)
		_esc_vrot[i] = Vector3(_rng_fx.randf_range(-7.0, 7.0), _rng_fx.randf_range(-7.0, 7.0), _rng_fx.randf_range(-7.0, 7.0))
		_esc_tam[i] = Vector3(1.0, 0.7, 1.2) * tam * _rng_fx.randf_range(0.65, 1.35)
		_esc_t[i] = 1.1 if con_humo else 0.85
		_esc_dur[i] = _esc_t[i]
		_esc_col[i] = col
		_esc_humo[i] = 1 if con_humo else 0


## `tamano` ≈ diámetro de lo que estalla (radio del enemigo × 2): la bola de fuego, en su punto más grande, mide
## ~1,1 × tamano de ancho y el humo final ~1,6 ×.
func explosion(pos: Vector3, tamano: float, col_escombros: Color = Paleta.GRAFITO) -> void:
	if _lla_max <= 0:
		return
	var tam: float = maxf(1.0, tamano)
	var factor: float = float(_limites.get("particulas_factor", 1.0))
	var dur: float = clampf(0.95 + tam * 0.045, 1.0, 2.2)
	# Destello del núcleo: blanco que quema, muy corto.
	_poner_llama(_siguiente_llama(), pos, Vector3.ZERO, tam * 0.34, 1.35, clampf(0.1 + tam * 0.004, 0.1, 0.2), 1.0, 1.0)
	# Llamas: salen rápido desde el centro y frenan (arrastre fuerte); las del centro, más calientes.
	var llamas: int = clampi(roundi((4.0 + tam * 0.55) * clampf(factor, 0.6, 1.3)), 4, LLAMAS_POR_EXPLOSION - 1)
	for k: int in range(llamas):
		var dir: Vector3 = _dir_aleatoria()
		var lejos: float = _rng_fx.randf()
		var vel: Vector3 = dir * tam * lerpf(0.6, 1.9, lejos) + Vector3.UP * tam * 0.1
		var calor: float = lerpf(1.15, 0.8, lejos) * _rng_fx.randf_range(0.9, 1.05)
		var radio: float = tam * _rng_fx.randf_range(0.14, 0.21) * (1.2 if k == 0 else 1.0)
		_poner_llama(_siguiente_llama(), pos + dir * tam * 0.05, vel, radio, _rng_fx.randf_range(1.8, 2.4),
			dur * _rng_fx.randf_range(0.75, 1.15), calor, 0.0)
	onda(pos, Vector3.ZERO, maxf(0.6, tam * 0.2), tam * 1.2, 0.28 + tam * 0.008, Color(1.0, 0.62, 0.3), 0.2)
	luz(pos, Color(1.0, 0.62, 0.28), clampf(tam * 1.5, 5.0, 20.0), clampf(tam * 6.0, 20.0, 110.0), 0.18)
	chispas_calientes(pos, clampi(roundi(tam * 2.4 * factor), 6, 60), clampf(24.0 + tam * 2.2, 26.0, 70.0),
		clampf(0.35 + tam * 0.02, 0.4, 0.8), clampf(tam * 0.09, 0.5, 1.8))
	escombros(pos, clampi(roundi(tam * 0.8 * factor), 3, 16), clampf(tam * 0.07, 0.18, 1.2),
		col_escombros, clampf(15.0 + tam, 18.0, 45.0), tam >= 10.0)
	# Pocas bocanadas de humo de fondo, que aparecen cuando el fuego ya se apaga y suben.
	var nubes: int = clampi(roundi(tam * 0.35 * factor), 1, 8)
	for _k: int in range(nubes):
		var radial: Vector3 = _dir_aleatoria()
		emitir_humo(pos + radial * tam * 0.25, radial * tam * 0.5 + Vector3.UP * tam * 0.35, tam * _rng_fx.randf_range(0.35, 0.5),
			dur * _rng_fx.randf_range(1.6, 2.2), Color(0.2, 0.19, 0.19, 0.4), false, 0.4)


## v1.2 · Rotura de un obstáculo destructible de radio `radio`: nube de polvo del color de la roca, chispas del color de su
## grieta, escombros pequeños, un anillo bajo y un destello breve. Todo con los pools de siempre (no-op en headless).
func rotura_destructible(pos: Vector3, radio: float, col_roca: Color, col_grieta: Color) -> void:
	if _headless or _hum_fin_explosion <= 0:
		return
	var factor: float = float(_limites.get("particulas_factor", 1.0))
	var nubes: int = clampi(roundi(radio * 0.5 * factor), 2, 7)
	for _k: int in range(nubes):
		var radial: Vector3 = _dir_aleatoria()
		emitir_humo(pos + radial * radio * 0.4, radial * radio * 0.8 + Vector3.UP * radio * 0.15, radio * _rng_fx.randf_range(0.35, 0.6),
			_rng_fx.randf_range(1.0, 1.6), Color(col_roca.r * 1.1, col_roca.g * 1.1, col_roca.b * 1.1, 0.55), false, 0.2)
	chispas(pos, clampi(roundi(radio * 2.0 * factor), 8, 36), col_grieta, 30.0, 0.45, 1.0)
	escombros(pos, clampi(roundi(radio * 0.6 * factor), 3, 10), clampf(radio * 0.07, 0.2, 1.0), col_roca.darkened(0.25), 20.0)
	onda(pos, Vector3.ZERO, radio * 0.3, radio * 1.6, 0.3, col_grieta, 0.15)
	luz(pos, col_grieta, clampf(radio * 0.6, 3.0, 9.0), clampf(radio * 5.0, 25.0, 70.0), 0.22)


func _dir_aleatoria() -> Vector3:
	var dir: Vector3 = Vector3(_rng_fx.randf_range(-1.0, 1.0), _rng_fx.randf_range(-1.0, 1.0), _rng_fx.randf_range(-1.0, 1.0))
	return dir.normalized() if dir.length_squared() > 0.01 else Vector3.UP


func _siguiente_llama() -> int:
	var i: int = _lla_idx
	_lla_idx = (_lla_idx + 1) % _lla_max
	return i


## `radio` inicial del billboard, `crece` = radio final / inicial, `tipo` 0 llama / 1 destello.
func _poner_llama(i: int, pos: Vector3, vel: Vector3, radio: float, crece: float, duracion: float, calor: float, tipo: float) -> void:
	_lla_pos[i] = pos
	_lla_vel[i] = vel
	_lla_tam[i] = radio
	_lla_crece[i] = crece
	_lla_t[i] = maxf(duracion, 0.05)
	_lla_dur[i] = maxf(duracion, 0.05)
	_lla_calor[i] = calor
	_lla_semilla[i] = _rng_fx.randf()
	_lla_tipo[i] = tipo
	_lla_sube[i] = radio * _rng_fx.randf_range(1.2, 2.0)


## v1.3 M: llama pequeña y breve (pool de llamas, shader de fuego) para una zona dañada que arde: se ve como fuego y no
## como una nube naranja opaca.
func llama_dano(pos: Vector3, vel: Vector3, tam: float) -> void:
	if _headless or _lla_max <= 0:
		return
	_poner_llama(_siguiente_llama(), pos, vel, tam * _rng_fx.randf_range(0.32, 0.45), 1.7, _rng_fx.randf_range(0.18, 0.28),
		_rng_fx.randf_range(0.85, 1.05), 0.0)


## Chispas de explosión: rápidas, finas, con estela larga y color que pasa de blanco a naranja.
func chispas_calientes(pos: Vector3, cantidad: int, rapidez: float, duracion: float, tam: float) -> void:
	if _headless or _chi_max <= 0:
		return
	for _k: int in range(cantidad):
		var i: int = _chi_idx
		_chi_idx = (_chi_idx + 1) % _chi_max
		_chi_pos[i] = pos
		_chi_vel[i] = _dir_aleatoria() * rapidez * _rng_fx.randf_range(0.5, 1.3)
		_chi_t[i] = duracion * _rng_fx.randf_range(0.6, 1.2)
		_chi_dur[i] = maxf(_chi_t[i], 0.05)
		_chi_col[i] = Color(1.0, 0.82, 0.45) if _rng_fx.randf() < 0.6 else Color(1.0, 0.5, 0.16)
		_chi_tam[i] = tam * _rng_fx.randf_range(0.5, 1.0)


func tapa_salta(pos: Vector3) -> void:
	if _headless or _esc_max <= 0:
		return
	var i: int = _esc_idx
	_esc_idx = (_esc_idx + 1) % _esc_max
	_esc_pos[i] = pos + Vector3(0.0, 2.5, 0.0)
	_esc_vel[i] = Vector3(_rng_fx.randf_range(-6.0, 6.0), 22.0, _rng_fx.randf_range(-6.0, 6.0))
	_esc_rot[i] = Vector3.ZERO
	_esc_vrot[i] = Vector3(8.5, 4.0, 6.5)
	_esc_tam[i] = Vector3(4.5, 0.7, 4.5)
	_esc_t[i] = 1.2
	_esc_dur[i] = 1.2
	_esc_col[i] = Paleta.AMBAR_CONTENEDOR
	_esc_humo[i] = 0


func aparicion(pos: Vector3, radio: float) -> void:
	if _headless or _saltos.is_empty():
		return
	var i: int = _salto_idx
	_salto_idx = (_salto_idx + 1) % _saltos.size()
	var slot: Dictionary = _saltos[i]
	var nodo: MeshInstance3D = slot["nodo"] as MeshInstance3D
	nodo.global_position = pos
	nodo.visible = true
	slot["t"] = 0.32
	slot["dur"] = 0.32
	slot["radio"] = clampf(radio * 1.5, 3.0, 10.0)


func aviso_ataque(enemigo: Enemigo) -> void:
	if _headless or _avisos.is_empty() or enemigo == null or not is_instance_valid(enemigo):
		return
	for slot: Dictionary in _avisos:
		if slot["enemigo"] == enemigo:
			slot["t"] = 0.0
			return
	var i: int = _aviso_idx
	_aviso_idx = (_aviso_idx + 1) % _avisos.size()
	var elegido: Dictionary = _avisos[i]
	elegido["enemigo"] = enemigo
	elegido["t"] = 0.0
	elegido["radio"] = float(enemigo.datos.get("radio", 3.0))
	var nodo: MeshInstance3D = elegido["nodo"] as MeshInstance3D
	nodo.global_position = enemigo.global_position
	nodo.visible = true


func haz_rescate(pos: Vector3) -> void:
	if _headless or _haces.is_empty():
		return
	var i: int = _haz_idx
	_haz_idx = (_haz_idx + 1) % _haces.size()
	var slot: Dictionary = _haces[i]
	var nodo: MeshInstance3D = slot["nodo"] as MeshInstance3D
	nodo.global_position = pos + Vector3(0.0, 50.0, 0.0)
	nodo.scale = Vector3.ONE
	nodo.visible = true
	slot["t"] = 1.6
	for k: int in range(3):
		onda(pos + Vector3(0.0, float(k) * 5.0, 0.0), Vector3.UP, 4.0, 32.0 + float(k) * 10.0, 0.8 + float(k) * 0.25, Paleta.VERDE_VITAL)
	luz(pos, Paleta.VERDE_VITAL, 7.0, 65.0, 0.45)


func registrar_portal(portal: MeshInstance3D) -> void:
	if _headless or portal == null:
		return
	if not _portales.has(portal):
		_portales.append(portal)


func registrar_enemigo(enemigo: Enemigo) -> void:
	if _headless or enemigo == null:
		return
	if not _enemigos_vigilados.has(enemigo):
		_enemigos_vigilados.append(enemigo)


func golpe_enemigo(enemigo: Enemigo) -> void:
	if _headless or enemigo == null or not is_instance_valid(enemigo) or enemigo.modelo == null:
		return
	for entrada: Dictionary in _golpes_enemigos:
		if entrada["enemigo"] == enemigo:
			entrada["t_blanco"] = 0.075
			entrada["t_retro"] = 0.14
			_aplicar_blanco(enemigo, true)
			return
	_aplicar_blanco(enemigo, true)
	_golpes_enemigos.append({"enemigo": enemigo, "t_blanco": 0.075, "t_retro": 0.14})


func _aplicar_blanco(enemigo: Enemigo, activo: bool) -> void:
	if enemigo == null or not is_instance_valid(enemigo) or enemigo.modelo == null:
		return
	if not activo:
		enemigo.modelo.set_meta(&"destello", false)
	var mat: Material = _mat_blanco if activo else null
	for m: Variant in enemigo.modelo.get_meta(&"mallas", []):
		if is_instance_valid(m):
			(m as GeometryInstance3D).material_override = mat


func iniciar_muerte_nave(pos: Vector3, base_nave: Basis, vel: Vector3) -> void:
	if _headless or _caida_nodo == null:
		return
	_caida_nodo.global_transform = Transform3D(base_nave, pos)
	_caida_nodo.visible = true
	_caida_activa = true
	_caida_t = _caida_dur
	_caida_vel = vel * 0.6 + Vector3(0.0, -8.0, 0.0)
	_caida_humo = 0.0
	onda(pos, Vector3.UP, 2.0, 12.0, 0.35, Paleta.NARANJA_AVISO)
	chispas(pos, 18, Paleta.NARANJA_AVISO, 28.0, 0.45, 1.2)


func iniciar_cadena_jefe(centro: Vector3, radio: float) -> void:
	if _headless:
		return
	var puestos: int = 0
	for k: int in range(MAX_CADENA_JEFE):
		if not bool(_cadenas[k]["activo"]):
			var ultimo: bool = puestos == 9
			_cadenas[k] = {
				"activo": true,
				"centro": centro + Vector3(_rng_fx.randf_range(-1.0, 1.0), _rng_fx.randf_range(-0.6, 0.8), _rng_fx.randf_range(-1.0, 1.0)) * (0.0 if ultimo else radio * 0.65),
				"radio": radio,
				"espera": 2.3 if ultimo else float(puestos) * 0.23,
				"tam": 24.0 if ultimo else _rng_fx.randf_range(7.0, 14.0),
				"final": ultimo,
			}
			puestos += 1
			if puestos >= 10:
				break


# --- Ciclo ------------------------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _headless or delta <= 0.0:
		return
	_tiempo += delta
	_actualizar_luces(delta)
	_actualizar_ondas(delta)
	_actualizar_fuego(delta)
	_actualizar_escombros(delta)
	_actualizar_chispas(delta)
	_actualizar_humo(delta)
	_actualizar_avisos(delta)
	_actualizar_saltos(delta)
	_actualizar_haces(delta)
	_actualizar_portales(delta)
	_actualizar_golpes(delta)
	_actualizar_vigilancia_humo(delta)
	_actualizar_caida_nave(delta)
	_actualizar_cadena_jefe(delta)
	_decorar_rayos()


## Pone el halo a los rayos enemigos nuevos (se registran solos en `mision.rayos`).
func _decorar_rayos() -> void:
	if mision == null or not is_instance_valid(mision):
		return
	for i: int in range(_rayos_con_brillo.size() - 1, -1, -1):
		if not is_instance_valid(_rayos_con_brillo[i]):
			_rayos_con_brillo.remove_at(i)
	for rayo: Variant in mision.rayos:
		if is_instance_valid(rayo) and not _rayos_con_brillo.has(rayo):
			_rayos_con_brillo.append(rayo)
			BrilloLaser.aplicar(rayo as Node, &"rayo")


func _actualizar_luces(delta: float) -> void:
	for i: int in range(_luces.size()):
		if _luces_t[i] <= 0.0:
			continue
		_luces_t[i] -= delta
		if _luces_t[i] <= 0.0:
			_luces[i].visible = false
		else:
			var frac: float = _luces_t[i] / _luces_dur[i]
			_luces[i].light_energy = _luces_ene[i] * frac * frac


func _actualizar_ondas(delta: float) -> void:
	for i: int in range(_ondas.size()):
		if _ondas_t[i] <= 0.0:
			continue
		_ondas_t[i] -= delta
		if _ondas_t[i] <= 0.0:
			_ondas[i].visible = false
			continue
		var t: float = 1.0 - _ondas_t[i] / _ondas_dur[i]
		var r: float = lerpf(_ondas_r0[i], _ondas_r1[i], sqrt(t))
		_ondas[i].scale = Vector3(r, maxf(0.4, (1.0 - t) * 2.2), r)
		var col: Color = _ondas_col[i]
		col.a = (1.0 - t) * (1.0 - t) * 0.9 * minf(_ondas_int[i], 1.0)
		_ondas_mat[i].albedo_color = col
		_ondas_mat[i].emission_energy_multiplier = 3.2 * (1.0 - t) * _ondas_int[i]


func _actualizar_fuego(delta: float) -> void:
	if _lla_mm == null:
		return
	var activos_n: int = 0
	var arrastre: float = exp(-5.5 * delta)
	for i: int in range(_lla_max):
		if _lla_t[i] <= 0.0:
			continue
		_lla_t[i] -= delta
		if _lla_t[i] <= 0.0:
			continue
		var edad: float = 1.0 - _lla_t[i] / _lla_dur[i]
		# Expansión rápida y frenado; ya fría, la llama-humo sube despacio.
		_lla_vel[i] = _lla_vel[i] * arrastre + Vector3.UP * _lla_sube[i] * smoothstep(0.25, 0.7, edad) * delta
		_lla_pos[i] += _lla_vel[i] * delta
		var suave: float = 1.0 - (1.0 - edad) * (1.0 - edad) * (1.0 - edad)
		var radio: float = _lla_tam[i] * lerpf(0.45 if _lla_tipo[i] > 0.5 else 0.6, _lla_crece[i], suave)
		_lla_mm.set_instance_transform(activos_n, Transform3D(Basis.from_scale(Vector3.ONE * radio), _lla_pos[i]))
		_lla_mm.set_instance_custom_data(activos_n, Color(_lla_semilla[i], edad, _lla_calor[i], _lla_tipo[i]))
		activos_n += 1
	_lla_activas = activos_n
	_lla_mm.visible_instance_count = activos_n


func _actualizar_escombros(delta: float) -> void:
	if _esc_mm == null:
		return
	var activos_n: int = 0
	for i: int in range(_esc_max):
		if _esc_t[i] <= 0.0:
			continue
		_esc_t[i] -= delta
		if _esc_t[i] <= 0.0:
			continue
		_esc_pos[i] += _esc_vel[i] * delta
		_esc_vel[i] *= maxf(0.0, 1.0 - 0.5 * delta)
		_esc_rot[i] += _esc_vrot[i] * delta
		if _esc_humo[i] == 1 and _rng_fx.randf() < delta * 7.0:
			emitir_humo(_esc_pos[i], Vector3.ZERO, 1.3, 0.6, Color(0.22, 0.2, 0.2, 0.35))
		var frac: float = clampf(_esc_t[i] / _esc_dur[i], 0.0, 1.0)
		var b: Basis = Basis.from_euler(_esc_rot[i]).scaled(_esc_tam[i] * (0.4 + 0.6 * frac))
		_esc_mm.set_instance_transform(activos_n, Transform3D(b, _esc_pos[i]))
		_esc_mm.set_instance_color(activos_n, _esc_col[i])
		activos_n += 1
	_esc_mm.visible_instance_count = activos_n


func _actualizar_chispas(delta: float) -> void:
	if _chi_mm == null:
		return
	var activos_n: int = 0
	for i: int in range(_chi_max):
		if _chi_t[i] <= 0.0:
			continue
		_chi_t[i] -= delta
		if _chi_t[i] <= 0.0:
			continue
		_chi_pos[i] += _chi_vel[i] * delta
		_chi_vel[i] *= maxf(0.0, 1.0 - 3.0 * delta)
		var frac: float = clampf(_chi_t[i] / _chi_dur[i], 0.0, 1.0)
		var dir: Vector3 = _chi_vel[i] if _chi_vel[i].length_squared() > 0.01 else Vector3.FORWARD
		var largo: float = clampf(_chi_vel[i].length() * 0.09, 0.4, 3.2) * _chi_tam[i] * frac
		var b: Basis = Util3D.mirando(dir).scaled(Vector3(_chi_tam[i] * frac, _chi_tam[i] * frac, largo))
		_chi_mm.set_instance_transform(activos_n, Transform3D(b, _chi_pos[i]))
		var col: Color = _chi_col[i]
		var vivo: float = 0.55 + 0.9 * frac
		col = Color(col.r * vivo, col.g * vivo, col.b * vivo, frac)
		_chi_mm.set_instance_color(activos_n, col)
		activos_n += 1
	_chi_mm.visible_instance_count = activos_n


func _actualizar_humo(delta: float) -> void:
	if _hum_mm == null:
		return
	var activos_n: int = 0
	for i: int in range(_hum_max):
		if _hum_t[i] <= 0.0:
			continue
		_hum_t[i] -= delta
		if _hum_t[i] <= 0.0:
			continue
		_hum_pos[i] += _hum_vel[i] * delta
		_hum_vel[i] *= maxf(0.0, 1.0 - 1.8 * delta)
		var t: float = 1.0 - clampf(_hum_t[i] / _hum_dur[i], 0.0, 1.0)
		var tam: float = _hum_tam[i] * (0.5 + t * 1.45)
		_hum_mm.set_instance_transform(activos_n, Transform3D(Basis.from_scale(Vector3.ONE * tam), _hum_pos[i]))
		var col: Color = _hum_col[i]
		var entrada: float = _hum_entrada[i]
		col.a *= smoothstep(entrada * 0.4, entrada, t) * (1.0 - smoothstep(maxf(0.24, entrada + 0.1), 1.0, t))
		_hum_mm.set_instance_color(activos_n, col)
		_hum_mm.set_instance_custom_data(activos_n, Color(_hum_semilla[i], 0.0, 0.0, 0.0))
		activos_n += 1
	_hum_mm.visible_instance_count = activos_n


func _actualizar_avisos(delta: float) -> void:
	for slot: Dictionary in _avisos:
		var enemigo: Variant = slot["enemigo"]
		var nodo: MeshInstance3D = slot["nodo"] as MeshInstance3D
		if enemigo == null or not is_instance_valid(enemigo) or not (enemigo as Enemigo).vivo() or not (enemigo as Enemigo).en_aviso():
			slot["enemigo"] = null
			nodo.visible = false
			continue
		slot["t"] = float(slot["t"]) + delta
		var pulso: float = 0.8 + 0.65 * clampf(float(slot["t"]) / 0.45, 0.0, 1.5)
		var r: float = float(slot["radio"]) * (1.2 + pulso * 0.45)
		nodo.global_position = (enemigo as Enemigo).global_position
		nodo.scale = Vector3.ONE * r
		(slot["mat"] as ShaderMaterial).set_shader_parameter(&"color", Color(1.0, 0.55, 0.12, 0.28 + 0.25 * absf(sin(_tiempo * 18.0))))


func _actualizar_saltos(delta: float) -> void:
	for slot: Dictionary in _saltos:
		var t: float = float(slot["t"])
		if t <= 0.0:
			continue
		t -= delta
		slot["t"] = t
		var nodo: MeshInstance3D = slot["nodo"] as MeshInstance3D
		if t <= 0.0:
			nodo.visible = false
		else:
			var frac: float = t / float(slot["dur"])
			nodo.scale = Vector3.ONE * float(slot["radio"]) * (0.3 + (1.0 - frac) * 0.8)
			(slot["mat"] as ShaderMaterial).set_shader_parameter(&"color", Color(1.0, 0.35, 0.25, frac * frac * 0.4))


func _actualizar_haces(delta: float) -> void:
	for slot: Dictionary in _haces:
		var t: float = float(slot["t"])
		if t <= 0.0:
			continue
		t -= delta
		slot["t"] = t
		var nodo: MeshInstance3D = slot["nodo"] as MeshInstance3D
		if t <= 0.0:
			nodo.visible = false
		else:
			var frac: float = t / float(slot["dur"])
			nodo.scale = Vector3(0.6 + (1.0 - frac) * 0.8, 1.0, 0.6 + (1.0 - frac) * 0.8)
			(slot["mat"] as StandardMaterial3D).albedo_color.a = frac * 0.55


func _actualizar_portales(delta: float) -> void:
	for i: int in range(_portales.size() - 1, -1, -1):
		var portal: MeshInstance3D = _portales[i]
		if not is_instance_valid(portal):
			_portales.remove_at(i)
			continue
		if not portal.visible:
			continue
		var pulso: float = 1.0 + 0.055 * sin(_tiempo * 4.2 + float(i))
		portal.scale = Vector3(pulso, 1.0, pulso)
		portal.rotate_object_local(Vector3.UP, delta * 0.8)


func _actualizar_golpes(delta: float) -> void:
	for i: int in range(_golpes_enemigos.size() - 1, -1, -1):
		var item: Dictionary = _golpes_enemigos[i]
		var enemigo: Variant = item["enemigo"]
		if enemigo == null or not is_instance_valid(enemigo) or not (enemigo as Enemigo).vivo() or (enemigo as Enemigo).modelo == null:
			_golpes_enemigos.remove_at(i)
			continue
		var e: Enemigo = enemigo as Enemigo
		var tb: float = float(item["t_blanco"])
		if tb > 0.0:
			tb -= delta
			item["t_blanco"] = tb
			if tb <= 0.0:
				_aplicar_blanco(e, false)
		var t_re: float = float(item["t_retro"])
		if t_re > 0.0:
			t_re = maxf(0.0, t_re - delta)
			item["t_retro"] = t_re
			e.modelo.position = Vector3(0.0, 0.0, (t_re / 0.14) * 0.55)
		if tb <= 0.0 and t_re <= 0.0:
			e.modelo.position = Vector3.ZERO
			_golpes_enemigos.remove_at(i)


func _actualizar_vigilancia_humo(delta: float) -> void:
	_reloj_vigilancia -= delta
	if _reloj_vigilancia > 0.0:
		return
	_reloj_vigilancia = 0.12
	var emitidos: int = 0
	for i: int in range(_enemigos_vigilados.size() - 1, -1, -1):
		var e: Enemigo = _enemigos_vigilados[i]
		if not is_instance_valid(e) or not e.vivo():
			_enemigos_vigilados.remove_at(i)
			continue
		if e.salud.vida <= e.salud.vida_max * 0.30 and emitidos < 8:
			emitir_humo(e.global_position, Vector3(0.0, 2.0, 0.0), clampf(float(e.datos.get("radio", 3.0)) * 0.42, 1.0, 3.0),
				0.6, Color(0.22, 0.2, 0.22, 0.38))
			emitidos += 1


func _actualizar_caida_nave(delta: float) -> void:
	if not _caida_activa or _caida_nodo == null:
		return
	_caida_t -= delta
	_caida_nodo.global_position += _caida_vel * delta
	_caida_nodo.rotate_object_local(Vector3.FORWARD, delta * 9.5)
	_caida_nodo.rotate_object_local(Vector3.RIGHT, delta * 2.2)
	_caida_humo -= delta
	if _caida_humo <= 0.0:
		_caida_humo = 0.045
		emitir_humo(_caida_nodo.global_position, Vector3.ZERO, 1.8, 0.65, Color(0.25, 0.2, 0.18, 0.72))
		chispas(_caida_nodo.global_position, 2, Paleta.NARANJA_AVISO, 14.0, 0.25, 0.9)
	if _caida_t <= 0.0:
		_caida_activa = false
		_caida_nodo.visible = false
		var fin_pos: Vector3 = _caida_nodo.global_position
		explosion(fin_pos, 10.0, Paleta.TITANIO)
		Efectos.agregar_trauma(0.65)
		Sonido.efecto(&"explosion_grande", fin_pos)


func _actualizar_cadena_jefe(delta: float) -> void:
	for slot: Dictionary in _cadenas:
		if not bool(slot["activo"]):
			continue
		var espera: float = float(slot["espera"]) - delta
		slot["espera"] = espera
		if espera > 0.0:
			continue
		slot["activo"] = false
		var p: Vector3 = slot["centro"] as Vector3
		var tam: float = float(slot["tam"])
		var es_final: bool = bool(slot["final"])
		if Efectos.mision_actual != null and is_instance_valid(Efectos.mision_actual) and Efectos.mision_actual.explosiones != null:
			Efectos.mision_actual.explosiones.crear(p, tam)
		else:
			explosion(p, tam)
		if es_final:
			onda(p, Vector3.UP, 6.0, float(slot["radio"]) * 2.2, 0.9, Color.WHITE)
			escombros(p, 28, 2.2, Paleta.GRAFITO, 42.0, true)
			luz(p, Color.WHITE, 14.0, 140.0, 0.5)
			Efectos.destello_pantalla(Color.WHITE, 0.65, 0.45)
			Sonido.efecto(&"explosion_jefe", p)
		else:
			Sonido.efecto(&"explosion_grande", p)
