class_name Modelos
extends RefCounted
## Registro de visuales con modelos glTF CC0 (docs/MODELOS.md): tipo -> escena + tamaño + rotación + paleta.
## nave.gd y los enemigos solo piden `Modelos.visual(&"caza")`. Devuelve un Node3D "contenedor" con el morro hacia -Z,
## centrado en el origen y a escala de juego; el hijo "Modelo" lleva la escala/rotación (el contenedor es libre para
## el alabeo visual). Si el glTF no carga, cae a la malla por código de Mallas. Las colisiones no dependen de esto.
## Recolor: shader que cambia la pintura naranja del atlas por la paleta del GDD §12.1 (jugador blanco/cian, enemigos
## metal oscuro con acentos rojo/naranja emisivos); lo gris del atlas se remapea a grises de la paleta.

const BASE_NAVES: String = "res://assets/modelos/quaternius-ultimate-spaceships/"
const BASE_KIT: String = "res://assets/modelos/quaternius-ultimate-space-kit/"

## ruta, tamano (m, dimensión mayor ya rotada), rot (grados XYZ aplicados antes de escalar), paleta.
const VISUALES: Dictionary = {
	&"nave": {"ruta": BASE_NAVES + "Dispatcher.gltf", "tamano": 6.4, "rot": Vector3(0, 180, 0), "paleta": &"jugador", "motor": 0.28},
	&"caza": {"ruta": BASE_NAVES + "Striker.gltf", "tamano": 7.0, "rot": Vector3(0, 180, 0), "paleta": &"enemigo", "motor": 0.3},
	&"torreta": {"ruta": BASE_KIT + "Roof_Radar.gltf", "tamano": 7.0, "rot": Vector3(-90, 0, 0), "paleta": &"enemigo"},
	&"kamikaze": {"ruta": BASE_KIT + "Spaceship_BarbaraTheBee.gltf", "tamano": 5.6, "rot": Vector3(0, 180, 0), "paleta": &"enemigo_naranja", "motor": 0.4},
	# Fase 3A: los otros 7 tipos del GDD §6 y sus piezas.
	&"enjambre": {"ruta": BASE_NAVES + "Bob.gltf", "tamano": 3.6, "rot": Vector3(0, 180, 0), "paleta": &"enemigo_naranja", "motor": 0.18},
	&"interceptor": {"ruta": BASE_NAVES + "Insurgent.gltf", "tamano": 8.0, "rot": Vector3(0, 180, 0), "paleta": &"enemigo", "motor": 0.32},
	&"minador": {"ruta": BASE_NAVES + "Zenith.gltf", "tamano": 10.0, "rot": Vector3(0, 180, 0), "paleta": &"enemigo_naranja", "motor": 0.45},
	&"mina": {"ruta": BASE_KIT + "Pickup_Sphere.gltf", "tamano": 3.0, "rot": Vector3.ZERO, "paleta": &"enemigo"},
	&"portador": {"ruta": BASE_KIT + "Spaceship_RaeTheRedPanda.gltf", "tamano": 9.0, "rot": Vector3(0, 180, 0), "paleta": &"enemigo", "motor": 0.4},
	&"orbe": {"ruta": BASE_KIT + "Pickup_Sphere.gltf", "tamano": 3.2, "rot": Vector3.ZERO, "paleta": &"enemigo_naranja"},
	&"canonera": {"ruta": BASE_NAVES + "Executioner.gltf", "tamano": 12.0, "rot": Vector3(0, 180, 0), "paleta": &"enemigo", "motor": 0.5},
	&"fragata": {"ruta": BASE_NAVES + "Imperial.gltf", "tamano": 30.0, "rot": Vector3(0, 180, 0), "paleta": &"enemigo", "motor": 1.0},
	&"torreta_fragata": {"ruta": BASE_KIT + "Roof_Radar.gltf", "tamano": 4.5, "rot": Vector3(-90, 0, 0), "paleta": &"enemigo"},
	&"misil_fragata": {"ruta": BASE_KIT + "Pickup_Thunder.gltf", "tamano": 2.6, "rot": Vector3.ZERO, "paleta": &"enemigo_naranja"},
	&"espectro": {"ruta": BASE_KIT + "Spaceship_FernandoTheFlamingo.gltf", "tamano": 8.5, "rot": Vector3(0, 180, 0), "paleta": &"enemigo_carmesi", "motor": 0.35},
	&"esfera": {"ruta": BASE_KIT + "Pickup_Sphere.gltf", "tamano": 4.4, "rot": Vector3.ZERO, "paleta": &"enemigo_carmesi"},
	&"roca_jefe": {"ruta": BASE_KIT + "Rock_1.gltf", "tamano": 7.0, "rot": Vector3.ZERO, "paleta": &"enemigo_naranja"},
	# v1.2 · Enemigos nuevos (paquete P): modelos CC0 ya presentes con paleta y acento propios (y piezas por código en su
	# clase: placa del Ariete, halo del Bloqueador, silueta estirada del Francotirador). VESPER usa el casco de la nave
	# del jugador en obsidiana y violeta: un espejo oscuro de la Albatros.
	&"ariete": {"ruta": BASE_NAVES + "Omen.gltf", "tamano": 9.5, "rot": Vector3(0, 180, 0), "paleta": &"enemigo_ambar", "motor": 0.55},
	&"divisor": {"ruta": BASE_KIT + "Spaceship_FinnTheFrog.gltf", "tamano": 5.6, "rot": Vector3(0, 180, 0), "paleta": &"enemigo_verde", "motor": 0.3},
	&"divisor_cria": {"ruta": BASE_KIT + "Spaceship_FinnTheFrog.gltf", "tamano": 2.8, "rot": Vector3(0, 180, 0), "paleta": &"enemigo_verde", "motor": 0.15},
	&"bloqueador": {"ruta": BASE_KIT + "Roof_Antenna.gltf", "tamano": 8.0, "rot": Vector3.ZERO, "paleta": &"enemigo_magenta"},
	&"francotirador": {"ruta": BASE_NAVES + "Executioner.gltf", "tamano": 9.0, "rot": Vector3(0, 180, 0), "paleta": &"enemigo_hielo", "motor": 0.3},
	&"vesper": {"ruta": BASE_NAVES + "Dispatcher.gltf", "tamano": 6.8, "rot": Vector3(0, 180, 0), "paleta": &"vesper", "motor": 0.32},
	# Jefes (casco solo visual) y sus partes (tamaño 1,25: la parte lo escala a su radio).
	&"jefe_j1": {"ruta": BASE_NAVES + "Imperial.gltf", "tamano": 70.0, "rot": Vector3(0, 180, 0), "paleta": &"enemigo_naranja", "motor": 2.5},
	&"jefe_j2": {"ruta": BASE_KIT + "Rover_Round.gltf", "tamano": 50.0, "rot": Vector3(0, 180, 0), "paleta": &"enemigo"},
	&"jefe_j3": {"ruta": BASE_KIT + "GeodesicDome.gltf", "tamano": 48.0, "rot": Vector3.ZERO, "paleta": &"enemigo"},
	&"jefe_j4": {"ruta": BASE_NAVES + "Executioner.gltf", "tamano": 80.0, "rot": Vector3(0, 180, 0), "paleta": &"enemigo_carmesi", "motor": 3.0},
	&"jefe_j5": {"ruta": BASE_NAVES + "Omen.gltf", "tamano": 18.0, "rot": Vector3(0, 180, 0), "paleta": &"enemigo_carmesi", "motor": 0.8},
	&"jefe_j6": {"ruta": BASE_KIT + "Planet_10.gltf", "tamano": 70.0, "rot": Vector3.ZERO, "paleta": &"jefe_dorado"},
	&"parte_canon": {"ruta": BASE_KIT + "Roof_Radar.gltf", "tamano": 1.25, "rot": Vector3(-90, 0, 0), "paleta": &"enemigo"},
	&"parte_bateria": {"ruta": BASE_KIT + "Roof_Antenna.gltf", "tamano": 1.25, "rot": Vector3.ZERO, "paleta": &"enemigo_naranja"},
	&"parte_nucleo": {"ruta": BASE_KIT + "Pickup_Sphere.gltf", "tamano": 1.25, "rot": Vector3.ZERO, "paleta": &"enemigo_naranja"},
	&"parte_brazo": {"ruta": BASE_KIT + "MetalSupport.gltf", "tamano": 1.6, "rot": Vector3(90, 0, 0), "paleta": &"enemigo"},
	&"parte_generador": {"ruta": BASE_KIT + "House_Cylinder.gltf", "tamano": 1.25, "rot": Vector3.ZERO, "paleta": &"enemigo"},
	&"parte_ala": {"ruta": BASE_KIT + "Spaceship_FinnTheFrog.gltf", "tamano": 1.6, "rot": Vector3(0, 180, 0), "paleta": &"enemigo_carmesi", "motor": 0.06},
	&"parte_petalo": {"ruta": BASE_KIT + "SolarPanel_Roof.gltf", "tamano": 1.5, "rot": Vector3.ZERO, "paleta": &"jefe_dorado"},
}

const ROCAS: Array[String] = [BASE_KIT + "Rock_Large_1.gltf", BASE_KIT + "Rock_Large_2.gltf", BASE_KIT + "Rock_Large_3.gltf"]

const PALETAS: Dictionary = {
	&"jugador": {"pintura": Color(0.922, 0.949, 0.969), "gris_claro": Color(0.5, 0.55, 0.6), "gris_oscuro": Color(0.1, 0.13, 0.17),
		"acento": Color(0.000, 0.898, 1.000), "energia": 3.0, "metalico": 0.2, "rugosidad": 0.5},
	&"enemigo": {"pintura": Color(0.36, 0.38, 0.45), "gris_claro": Color(0.5, 0.52, 0.58), "gris_oscuro": Color(0.14, 0.15, 0.19),
		"acento": Color(1.000, 0.180, 0.231), "energia": 3.5, "metalico": 0.15, "rugosidad": 0.6},
	&"enemigo_naranja": {"pintura": Color(0.36, 0.38, 0.45), "gris_claro": Color(0.5, 0.52, 0.58), "gris_oscuro": Color(0.14, 0.15, 0.19),
		"acento": Color(1.000, 0.541, 0.118), "energia": 4.0, "metalico": 0.15, "rugosidad": 0.6},
	# Élite (Espectro, Krane) y ÁBACO-0 (obsidiana con filigrana dorada, GDD §7 M6).
	&"enemigo_carmesi": {"pintura": Color(0.2, 0.21, 0.26), "gris_claro": Color(0.42, 0.44, 0.5), "gris_oscuro": Color(0.1, 0.1, 0.13),
		"acento": Color(0.86, 0.08, 0.24), "energia": 4.0, "metalico": 0.3, "rugosidad": 0.45},
	# v1.2 · Enemigos nuevos: un acento por tipo, legible contra los seis mundos (ámbar, verde ácido, magenta, blanco
	# hielo) y VESPER en obsidiana con violeta (ningún otro enemigo usa esos colores).
	&"enemigo_ambar": {"pintura": Color(0.34, 0.31, 0.26), "gris_claro": Color(0.52, 0.5, 0.45), "gris_oscuro": Color(0.15, 0.14, 0.12),
		"acento": Color(1.0, 0.78, 0.1), "energia": 4.0, "metalico": 0.35, "rugosidad": 0.5},
	&"enemigo_verde": {"pintura": Color(0.26, 0.3, 0.27), "gris_claro": Color(0.45, 0.5, 0.46), "gris_oscuro": Color(0.11, 0.13, 0.12),
		"acento": Color(0.45, 1.0, 0.2), "energia": 4.0, "metalico": 0.2, "rugosidad": 0.55},
	&"enemigo_magenta": {"pintura": Color(0.28, 0.24, 0.3), "gris_claro": Color(0.48, 0.44, 0.5), "gris_oscuro": Color(0.12, 0.1, 0.13),
		"acento": Color(1.0, 0.18, 0.85), "energia": 4.2, "metalico": 0.3, "rugosidad": 0.5},
	&"enemigo_hielo": {"pintura": Color(0.55, 0.6, 0.66), "gris_claro": Color(0.7, 0.74, 0.8), "gris_oscuro": Color(0.18, 0.2, 0.24),
		"acento": Color(0.72, 0.92, 1.0), "energia": 4.0, "metalico": 0.4, "rugosidad": 0.4},
	&"vesper": {"pintura": Color(0.09, 0.08, 0.12), "gris_claro": Color(0.36, 0.31, 0.44), "gris_oscuro": Color(0.05, 0.05, 0.07),
		"acento": Color(0.68, 0.35, 1.0), "energia": 4.5, "metalico": 0.45, "rugosidad": 0.35},
	&"jefe_dorado": {"pintura": Color(0.1, 0.09, 0.1), "gris_claro": Color(0.3, 0.28, 0.26), "gris_oscuro": Color(0.06, 0.06, 0.07),
		"acento": Color(1.0, 0.78, 0.25), "energia": 4.5, "metalico": 0.5, "rugosidad": 0.35},
}

const SHADER: String = """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 pintura : source_color;
uniform vec3 gris_claro : source_color;
uniform vec3 gris_oscuro : source_color;
uniform vec3 acento : source_color;
uniform float energia = 3.0;
uniform float metalico = 0.4;
uniform float rugosidad = 0.5;
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = (mx - mn) / max(mx, 0.001);
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	float es_pintura = smoothstep(0.3, 0.55, sat);
	vec3 gris = mix(gris_oscuro, gris_claro, smoothstep(0.08, 0.7, lum));
	vec3 pint = pintura * (0.55 + 0.9 * lum);
	vec3 base = mix(gris, pint, es_pintura);
	float linea = (1.0 - es_pintura) * smoothstep(0.78, 0.9, lum);
	ALBEDO = mix(base, acento * 0.3, linea);
	EMISSION = acento * energia * linea + base * 0.3;
	METALLIC = metalico;
	ROUGHNESS = rugosidad;
}
"""

## Shader de las piezas añadidas a las naves del jugador (v1.2): el color del vértice marca pintura (0), panel oscuro (0,5) o acento
## emisivo (1). Usa los mismos parámetros que el del modelo base, así TemaUI.aplicar_pintura_visual las pinta igual.
const SHADER_PIEZAS: String = """
shader_type spatial;
uniform vec3 pintura : source_color;
uniform vec3 gris_claro : source_color;
uniform vec3 gris_oscuro : source_color;
uniform vec3 acento : source_color;
uniform float energia = 3.0;
uniform float metalico = 0.2;
uniform float rugosidad = 0.5;
void fragment() {
	float k = COLOR.r;
	float es_acento = smoothstep(0.75, 0.9, k);
	float es_oscuro = smoothstep(0.25, 0.4, k) * (1.0 - es_acento);
	vec3 base = mix(pintura * 0.9, gris_oscuro * 1.5 + gris_claro * 0.08, es_oscuro);
	base = mix(base, acento * 0.3, es_acento);
	ALBEDO = base;
	EMISSION = acento * energia * es_acento + base * 0.25;
	METALLIC = metalico;
	ROUGHNESS = rugosidad;
}
"""

static var _shader: Shader = null
static var _shader_piezas: Shader = null
static var _materiales: Dictionary = {}
static var _rocas: Dictionary = {}
static var _destello: StandardMaterial3D = null


## Carga ahora los glTF y construye una vez cada visual (materiales y shaders en cache): evita tirones al aparecer el
## primer enemigo. Se llama al montar la misión.
static func precargar() -> void:
	for id: StringName in VISUALES:
		visual(id).free()
	for v: int in range(ROCAS.size()):
		malla_roca(v)


## Contenedor con el visual de `id` (morro hacia -Z). meta "cola" = punto trasero (para la estela del motor).
static func visual(id: StringName) -> Node3D:
	var contenedor: Node3D = Node3D.new()
	contenedor.name = "Visual"
	var ficha: Dictionary = VISUALES.get(id, {})
	var escena: PackedScene = load(String(ficha["ruta"])) as PackedScene if not ficha.is_empty() else null
	if escena == null:
		var malla: MeshInstance3D = MeshInstance3D.new()
		malla.mesh = Mallas.obtener(id)
		contenedor.add_child(malla)
		contenedor.set_meta(&"mallas", [malla])
		contenedor.set_meta(&"cola", Vector3(0, 0, 1.5))
		return contenedor
	var modelo: Node3D = escena.instantiate() as Node3D
	modelo.name = "Modelo"
	contenedor.add_child(modelo)
	var mallas: Array[MeshInstance3D] = []
	for nodo: Node in modelo.find_children("*", "MeshInstance3D", true, false):
		mallas.append(nodo as MeshInstance3D)
	var caja: AABB = _caja(modelo, mallas)
	var giro: Basis = Basis.from_euler(Vector3(deg_to_rad((ficha["rot"] as Vector3).x), deg_to_rad((ficha["rot"] as Vector3).y),
		deg_to_rad((ficha["rot"] as Vector3).z)))
	var girada: AABB = Transform3D(giro, Vector3.ZERO) * caja
	var escala: float = float(ficha["tamano"]) / maxf(maxf(girada.size.x, girada.size.y), girada.size.z)
	modelo.transform = Transform3D(giro.scaled(Vector3.ONE * escala), -girada.get_center() * escala)
	var mitad: Vector3 = girada.size * 0.5 * escala
	contenedor.set_meta(&"cola", Vector3(0, 0, mitad.z))
	contenedor.set_meta(&"mitad", mitad)
	for malla: MeshInstance3D in mallas:
		malla.set_surface_override_material(0, _material(String(ficha["ruta"]), StringName(ficha["paleta"]), malla))
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	contenedor.set_meta(&"mallas", mallas)
	if ficha.has("motor"):
		var brillo: MeshInstance3D = MeshInstance3D.new()
		var esfera: SphereMesh = SphereMesh.new()
		esfera.radius = float(ficha["motor"])
		esfera.height = esfera.radius * 2.0
		esfera.radial_segments = 10
		esfera.rings = 5
		brillo.mesh = esfera
		brillo.material_override = _material_motor(StringName(ficha["paleta"]))
		brillo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		brillo.position = Vector3(0, 0, mitad.z * 0.95)
		contenedor.add_child(brillo)
	return contenedor


## Visual de la nave del jugador `id` (v1.2): el modelo base con la silueta propia de DatosNaves.SILUETAS (deformación del
## casco y piezas por código de Mallas.piezas_nave). Solo visual: la colisión y los números no cambian. La Albatros es el
## modelo base sin tocar. El contenedor trae los mismos metadatos que `visual(&"nave")` ("mallas" incluye las piezas).
static func visual_nave(id: StringName) -> Node3D:
	var contenedor: Node3D = visual(&"nave")
	var silueta: Dictionary = DatosNaves.SILUETAS.get(id, {}) as Dictionary
	if silueta.is_empty() or contenedor.get_node_or_null("Modelo") == null:
		return contenedor
	var modelo: Node3D = contenedor.get_node("Modelo") as Node3D
	var esc: Vector3 = silueta.get("escala", Vector3.ONE) as Vector3
	modelo.transform = Transform3D(Basis.from_scale(esc) * modelo.transform.basis, esc * modelo.transform.origin)
	var mitad: Vector3 = (contenedor.get_meta(&"mitad", Vector3.ONE) as Vector3) * esc
	contenedor.set_meta(&"mitad", mitad)
	contenedor.set_meta(&"cola", Vector3(0, 0, mitad.z))
	var malla_piezas: ArrayMesh = Mallas.piezas_nave(id, mitad) if bool(silueta.get("piezas", false)) else null
	if malla_piezas != null:
		var piezas: MeshInstance3D = MeshInstance3D.new()
		piezas.name = "Piezas"
		piezas.mesh = malla_piezas
		piezas.set_surface_override_material(0, _material_piezas())
		piezas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		contenedor.add_child(piezas)
		var mallas: Array = contenedor.get_meta(&"mallas", []) as Array
		mallas.append(piezas)
		contenedor.set_meta(&"mallas", mallas)
	# El brillo del motor del modelo base sigue al nuevo largo.
	for hijo: Node in contenedor.get_children():
		if hijo is MeshInstance3D and hijo.name != &"Piezas":
			(hijo as MeshInstance3D).position = Vector3(0, 0, mitad.z * 0.95)
	return contenedor


static func _material_piezas() -> ShaderMaterial:
	var clave: String = "piezas_nave"
	if not _materiales.has(clave):
		if _shader_piezas == null:
			_shader_piezas = Shader.new()
			_shader_piezas.code = SHADER_PIEZAS
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _shader_piezas
		var datos: Dictionary = PALETAS[&"jugador"]
		for clave_param: Variant in datos:
			material.set_shader_parameter(StringName(clave_param), datos[clave_param])
		_materiales[clave] = material
	return _materiales[clave] as ShaderMaterial


## Destello de aviso/daño: material emisivo encima de todo el modelo (solo cambia al conmutar).
static func destello(contenedor: Node3D, activo: bool) -> void:
	if bool(contenedor.get_meta(&"destello", false)) == activo:
		return
	contenedor.set_meta(&"destello", activo)
	var material: Material = _material_destello() if activo else null
	for malla: Variant in contenedor.get_meta(&"mallas", []):
		(malla as GeometryInstance3D).material_override = material


## Roca normalizada (radio ~1, centrada) a partir de un glTF, o null si no hay (se usa la malla por código).
static func malla_roca(variante: int) -> Mesh:
	if _rocas.has(variante):
		return _rocas[variante]
	var resultado: Mesh = null
	var escena: PackedScene = load(ROCAS[variante % ROCAS.size()]) as PackedScene
	if escena != null:
		var raiz: Node = escena.instantiate()
		var nodos: Array[Node] = raiz.find_children("*", "MeshInstance3D", true, false)
		if not nodos.is_empty():
			var origen: MeshInstance3D = nodos[0] as MeshInstance3D
			var caja: AABB = origen.get_aabb()
			var radio: float = maxf(maxf(caja.size.x, caja.size.y), caja.size.z) * 0.5
			var st: SurfaceTool = SurfaceTool.new()
			st.append_from(origen.mesh, 0, Transform3D(Basis.from_scale(Vector3.ONE / radio), -caja.get_center() / radio))
			var material: StandardMaterial3D = StandardMaterial3D.new()
			var original: Material = origen.mesh.surface_get_material(0)
			if original is BaseMaterial3D:
				material.albedo_texture = (original as BaseMaterial3D).albedo_texture
			material.albedo_color = Color(0.62, 0.6, 0.62)
			material.roughness = 1.0
			st.set_material(material)
			resultado = st.commit()
		raiz.free()
	_rocas[variante] = resultado
	return resultado


static func _material_destello() -> StandardMaterial3D:
	if _destello == null:
		_destello = StandardMaterial3D.new()
		_destello.albedo_color = Color(1.0, 0.55, 0.15)
		_destello.emission_enabled = true
		_destello.emission = Color(1.0, 0.5, 0.1)
		_destello.emission_energy_multiplier = 1.6
	return _destello


static func _material_motor(paleta: StringName) -> StandardMaterial3D:
	var clave: String = "motor|" + String(paleta)
	if not _materiales.has(clave):
		var color: Color = PALETAS[paleta]["acento"]
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(color.r * 1.6, color.g * 1.6, color.b * 1.6)
		_materiales[clave] = material
	return _materiales[clave]


static func _caja(raiz: Node3D, mallas: Array[MeshInstance3D]) -> AABB:
	var caja: AABB = AABB()
	var primera: bool = true
	for malla: MeshInstance3D in mallas:
		var local: AABB = _relativa(raiz, malla) * malla.get_aabb()
		caja = local if primera else caja.merge(local)
		primera = false
	return caja


static func _relativa(raiz: Node3D, nodo: Node3D) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	var actual: Node = nodo
	while actual != null and actual != raiz:
		t = (actual as Node3D).transform * t
		actual = actual.get_parent()
	return t


static func _material(ruta: String, paleta: StringName, malla: MeshInstance3D) -> Material:
	var clave: String = ruta + "|" + String(paleta)
	if _materiales.has(clave):
		return _materiales[clave]
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _shader
	var original: Material = malla.mesh.surface_get_material(0)
	if original is BaseMaterial3D:
		material.set_shader_parameter(&"tex", (original as BaseMaterial3D).albedo_texture)
	var datos: Dictionary = PALETAS[paleta]
	for clave_param: Variant in datos:
		material.set_shader_parameter(StringName(clave_param), datos[clave_param])
	_materiales[clave] = material
	return material
