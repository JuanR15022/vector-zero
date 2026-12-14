class_name Materiales
extends RefCounted
## Materiales compartidos: casco, acentos emisivos, aviso, láseres, explosión y los de cada mundo (fase 4A). Se cachean.

static var _cache: Dictionary = {}


static func obtener(id: StringName) -> StandardMaterial3D:
	if _cache.has(id):
		return _cache[id]
	var material: StandardMaterial3D = StandardMaterial3D.new()
	match id:
		&"casco":
			material.albedo_color = Color(0.62, 0.64, 0.68)
			material.roughness = 0.55
			material.metallic = 0.25
		&"roca":
			material.albedo_color = Color(0.36, 0.36, 0.38)
			material.roughness = 0.95
		&"enemigo":
			# Fase 4A: más oscuro para que la silueta destaque sobre los mundos claros (M3, M6).
			material.albedo_color = Color(0.2, 0.2, 0.23)
			material.roughness = 0.6
			material.metallic = 0.3
		&"acento_jugador":
			_emisivo(material, Color(0.3, 0.9, 1.0), 2.5)
		&"acento_enemigo":
			_emisivo(material, Color(1.0, 0.35, 0.15), 3.4)
		&"aviso":
			_emisivo(material, Color(1.0, 0.55, 0.1), 6.0)
		&"laser_jugador":
			_emisivo(material, Color(0.35, 0.95, 1.0), 6.0)
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		&"laser_enemigo":
			_emisivo(material, Color(1.0, 0.3, 0.15), 6.0)
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		&"misil_enemigo":
			_emisivo(material, Paleta.ROJO_AMENAZA, 6.5)
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		&"explosion":
			_emisivo(material, Color(1.0, 0.6, 0.2), 5.0)
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		&"escudo_enemigo":
			_emisivo(material, Color(1.0, 0.42, 0.12, 0.35), 2.2)
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
		&"polvo":
			material.albedo_color = Color(0.8, 0.85, 0.95, 0.55)
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_:
			if not _mundo(material, id):
				material.albedo_color = Color(0.5, 0.5, 0.5)
	_cache[id] = material
	return material


## Materiales de los mundos (fase 4A, GDD §12): sólidos low-poly (roughness 0,35-0,8, metallic selectivo), acentos
## emisivos HDR y nubes/cristal translúcidos. Devuelve false si `id` no es de mundo.
static func _mundo(material: StandardMaterial3D, id: StringName) -> bool:
	match id:
		&"roca_ceniza":
			_solido(material, Paleta.CENIZA_ROCA, 0.85, 0.0)
		&"roca_ceniza_oscura":
			_solido(material, Paleta.CENIZA_ROCA_OSCURA, 0.9, 0.0)
		&"mina_metal":
			_solido(material, Paleta.MINA_METAL, 0.5, 0.55)
		&"arenisca":
			_solido(material, Paleta.ARENISCA, 0.8, 0.0)
		&"arenisca_clara":
			_solido(material, Paleta.ARENISCA_CLARA, 0.75, 0.0)
		&"arenisca_oscura":
			_solido(material, Paleta.ARENISCA_OSCURA, 0.85, 0.0)
		&"estacion_blanco":
			_solido(material, Paleta.ESTACION_BLANCO, 0.4, 0.35)
		&"estacion_acero":
			_solido(material, Paleta.ESTACION_ACERO, 0.45, 0.7)
		&"panel_solar":
			_solido(material, Paleta.PANEL_SOLAR, 0.35, 0.8)
		&"isla_roca":
			_solido(material, Paleta.ISLA_ROCA, 0.85, 0.0)
		&"isla_musgo":
			_solido(material, Paleta.ISLA_MUSGO, 0.8, 0.0)
		&"torre_metal":
			_solido(material, Paleta.TORRE_METAL, 0.5, 0.6)
		&"obsidiana":
			_solido(material, Paleta.OBSIDIANA, 0.45, 0.5)
		&"grafito_claro":
			_solido(material, Paleta.GRAFITO_CLARO, 0.55, 0.6)
		&"poliedro_negro":
			_solido(material, Paleta.POLIEDRO_NEGRO, 0.5, 0.15)
		&"lava":
			_emisivo(material, Paleta.LAVA, 2.6)
		&"luz_fria":
			_emisivo(material, Paleta.LUZ_FRIA, 2.6)
		&"linea_carmesi":
			_emisivo(material, Paleta.CARMESI, 3.0)
		&"horno":
			_emisivo(material, Paleta.HORNO, 3.6)
		&"filigrana_oro":
			_emisivo(material, Paleta.FILIGRANA_ORO, 2.8)
		&"plasma":
			_emisivo(material, Paleta.PLASMA, 4.0)
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		&"baliza_secreto":
			_emisivo(material, Paleta.AMARILLO_BALIZA, 3.5)
		&"rayo_violeta":
			_emisivo(material, Paleta.RAYO_VIOLETA, 4.0)
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		&"cristal_rosa", &"cristal_hielo", &"cristal_oro", &"cristal_violeta":
			# Fase 12: cristales de los mundos: brillo interior suave y superficie pulida.
			var tono: Color = Color(1.0, 0.45, 0.55)
			match id:
				&"cristal_hielo":
					tono = Color(0.55, 0.85, 1.0)
				&"cristal_oro":
					tono = Paleta.FILIGRANA_ORO
				&"cristal_violeta":
					tono = Paleta.RAYO_VIOLETA
			material.albedo_color = tono * 0.6
			material.roughness = 0.12
			material.metallic = 0.2
			material.emission_enabled = true
			material.emission = tono
			material.emission_energy_multiplier = 1.4
			material.rim_enabled = true
			material.rim = 0.6
			material.rim_tint = 0.8
		&"nube_ambar", &"nube_turquesa", &"cristal_energia", &"polvo_dorado":
			var color: Color = Paleta.NUBE_AMBAR
			if id == &"nube_turquesa":
				color = Paleta.NUBE_TURQUESA
			elif id == &"cristal_energia":
				color = Paleta.CRISTAL_ENERGIA
			elif id == &"polvo_dorado":
				color = Color(1.0, 0.8, 0.45, 0.6)
			material.albedo_color = color
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.cull_mode = BaseMaterial3D.CULL_DISABLED
			material.roughness = 1.0
			if id != &"nube_ambar" and id != &"nube_turquesa":
				material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				material.emission_enabled = true
				material.emission = Color(color.r, color.g, color.b)
				material.emission_energy_multiplier = 1.6
		_:
			return false
	return true


## Tiñe el material compartido &"roca" (rocas genéricas y paredes de cuevas/túneles de Secretos) con el color del mundo
## de la misión; Color(0.36, 0.36, 0.38) es el gris original.
static func tenir_roca(color: Color) -> void:
	obtener(&"roca").albedo_color = color
	if _cache_mundo.has(&"roca"):
		var sombreado: ShaderMaterial = _cache_mundo[&"roca"]
		sombreado.set_shader_parameter(&"color_base", color)
		sombreado.set_shader_parameter(&"color_b", color.darkened(0.35))


# --- Fase 12: acabado de los mundos ---------------------------------------------------------------------------------
# Materiales de la geometría de los mundos con detalle procedural (shaders mundo_superficie / mundo_nube / mundo_baliza).
# Los dibuja CampoAsteroides con Materiales.mundo(id); el resto del juego sigue con obtener(id) (StandardMaterial3D).

const SHADER_SUPERFICIE: Shader = preload("res://src/arte/shaders/mundo_superficie.gdshader")
const SHADER_NUBE: Shader = preload("res://src/arte/shaders/mundo_nube.gdshader")
const SHADER_BALIZA: Shader = preload("res://src/arte/shaders/mundo_baliza.gdshader")
const SHADER_DESTRUCTIBLE: Shader = preload("res://src/arte/shaders/mundo_destructible.gdshader")
## Estilos de mundo_superficie.gdshader.
const ROCA: int = 0
const ESTRATOS: int = 1
const PANELES: int = 2
const VETAS: int = 3
const CUBIERTA: int = 4
const PULIDO: int = 5

## id -> [estilo, color base, color b, color c, aspereza, metal, escala (1/m), relieve (m), grietas, panel/estrato (m),
## color de emisión, energía de emisión].
const SUPERFICIES: Dictionary = {
	&"roca": [ROCA, Color(0.36, 0.36, 0.38), Color(0.22, 0.22, 0.24), Color(0.3, 0.3, 0.3), 0.92, 0.0, 0.07, 2.2, 0.4, 0.0, Color.BLACK, 0.0],
	&"roca_ceniza": [ROCA, Color(0.44, 0.39, 0.35), Color(0.24, 0.21, 0.2), Color(0.3, 0.3, 0.3), 0.88, 0.0, 0.09, 2.4, 0.45, 0.0, Color.BLACK, 0.0],
	&"roca_ceniza_oscura": [ROCA, Color(0.26, 0.235, 0.22), Color(0.13, 0.12, 0.115), Color(0.3, 0.3, 0.3), 0.9, 0.0, 0.08, 2.4, 0.5, 0.0, Color.BLACK, 0.0],
	&"roca_vetas": [VETAS, Color(0.4, 0.35, 0.31), Color(0.17, 0.14, 0.13), Color(0.3, 0.3, 0.3), 0.86, 0.0, 0.1, 2.4, 0.45, 0.0, Color(1.0, 0.42, 0.1), 3.6],
	&"mina_metal": [PANELES, Color(0.46, 0.44, 0.4), Color(0.3, 0.29, 0.27), Color(0.3, 0.3, 0.3), 0.5, 0.55, 0.12, 0.25, 0.0, 8.0, Color(1.0, 0.66, 0.2), 3.0],
	&"arenisca": [ESTRATOS, Color(0.62, 0.32, 0.19), Color(0.46, 0.22, 0.14), Color(0.78, 0.52, 0.34), 0.85, 0.0, 0.05, 2.6, 0.0, 15.0, Color.BLACK, 0.0],
	&"arenisca_clara": [ESTRATOS, Color(0.78, 0.52, 0.33), Color(0.62, 0.38, 0.24), Color(0.9, 0.7, 0.5), 0.8, 0.0, 0.05, 2.6, 0.0, 18.0, Color.BLACK, 0.0],
	&"arenisca_oscura": [ESTRATOS, Color(0.38, 0.19, 0.12), Color(0.25, 0.12, 0.08), Color(0.5, 0.3, 0.2), 0.88, 0.0, 0.05, 2.6, 0.0, 12.0, Color.BLACK, 0.0],
	&"estacion_blanco": [PANELES, Color(0.84, 0.86, 0.88), Color(0.66, 0.68, 0.71), Color(0.3, 0.3, 0.3), 0.38, 0.3, 0.1, 0.3, 0.0, 14.0, Color(0.55, 0.85, 1.0), 3.0],
	&"estacion_acero": [PANELES, Color(0.38, 0.4, 0.44), Color(0.26, 0.28, 0.31), Color(0.3, 0.3, 0.3), 0.42, 0.7, 0.1, 0.3, 0.0, 10.0, Color(0.7, 0.9, 1.0), 2.0],
	&"panel_solar": [PANELES, Color(0.1, 0.16, 0.32), Color(0.06, 0.09, 0.2), Color(0.3, 0.3, 0.3), 0.22, 0.85, 0.1, 0.15, 0.0, 2.5, Color.BLACK, 0.0],
	&"isla_roca": [CUBIERTA, Color(0.23, 0.26, 0.28), Color(0.12, 0.14, 0.16), Color(0.32, 0.36, 0.2), 0.88, 0.0, 0.08, 2.4, 0.4, 0.0, Color.BLACK, 0.0],
	&"isla_musgo": [CUBIERTA, Color(0.32, 0.3, 0.24), Color(0.18, 0.17, 0.14), Color(0.36, 0.44, 0.2), 0.85, 0.0, 0.08, 2.0, 0.3, 0.0, Color.BLACK, 0.0],
	&"torre_metal": [PANELES, Color(0.32, 0.33, 0.36), Color(0.22, 0.23, 0.26), Color(0.3, 0.3, 0.3), 0.48, 0.6, 0.1, 0.3, 0.0, 10.0, Color(0.55, 0.85, 1.0), 2.5],
	&"obsidiana": [PANELES, Color(0.12, 0.125, 0.15), Color(0.07, 0.075, 0.09), Color(0.3, 0.3, 0.3), 0.42, 0.55, 0.1, 0.35, 0.0, 16.0, Color(1.0, 0.55, 0.2), 3.0],
	&"grafito_claro": [PANELES, Color(0.24, 0.25, 0.29), Color(0.15, 0.16, 0.19), Color(0.3, 0.3, 0.3), 0.5, 0.6, 0.1, 0.3, 0.0, 10.0, Color(1.0, 0.55, 0.2), 2.0],
	&"poliedro_negro": [PULIDO, Color(0.085, 0.08, 0.085), Color(0.03, 0.028, 0.03), Color(0.3, 0.3, 0.3), 0.3, 0.4, 0.04, 0.6, 1.0, 0.0, Color(1.0, 0.74, 0.28), 3.5],
	# Decoración (fase 12).
	&"hielo": [ROCA, Color(0.66, 0.76, 0.84), Color(0.36, 0.46, 0.56), Color(0.3, 0.3, 0.3), 0.3, 0.1, 0.12, 1.2, 0.5, 0.0, Color.BLACK, 0.0],
	&"casco_roto": [PANELES, Color(0.42, 0.43, 0.46), Color(0.16, 0.15, 0.15), Color(0.3, 0.3, 0.3), 0.55, 0.6, 0.15, 0.3, 0.0, 3.5, Color(1.0, 0.45, 0.15), 2.5],
	&"tuberia": [PANELES, Color(0.34, 0.33, 0.33), Color(0.22, 0.2, 0.2), Color(0.3, 0.3, 0.3), 0.45, 0.75, 0.1, 0.2, 0.0, 3.0, Color.BLACK, 0.0],
	&"tuberia_cobre": [PANELES, Color(0.55, 0.32, 0.2), Color(0.32, 0.18, 0.12), Color(0.3, 0.3, 0.3), 0.4, 0.8, 0.1, 0.2, 0.0, 3.0, Color.BLACK, 0.0],
	&"matorral": [CUBIERTA, Color(0.3, 0.24, 0.16), Color(0.16, 0.12, 0.08), Color(0.36, 0.34, 0.18), 0.9, 0.0, 0.3, 0.6, 0.2, 0.0, Color.BLACK, 0.0],
	&"raiz": [ROCA, Color(0.2, 0.24, 0.14), Color(0.1, 0.12, 0.08), Color(0.3, 0.3, 0.3), 0.9, 0.0, 0.2, 0.6, 0.2, 0.0, Color.BLACK, 0.0],
}
## id -> [color iluminado, color en sombra, opacidad, emisión, escala del ruido (1/m)].
const NUBES: Dictionary = {
	&"nube_ambar": [Color(0.95, 0.74, 0.44), Color(0.36, 0.3, 0.26), 0.55, 0.0, 0.010],
	&"nube_turquesa": [Color(0.5, 0.78, 0.78), Color(0.12, 0.24, 0.28), 0.5, 0.0, 0.010],
	&"polvo_dorado": [Color(1.0, 0.78, 0.5), Color(0.3, 0.22, 0.18), 0.2, 0.25, 0.012],
	&"vapor": [Color(0.85, 0.8, 0.78), Color(0.3, 0.27, 0.27), 0.35, 0.0, 0.05],
	&"gas_violeta": [Color(0.75, 0.6, 1.0), Color(0.2, 0.16, 0.3), 0.35, 0.6, 0.012],
	&"plasma_niebla": [Color(1.0, 0.62, 0.25), Color(0.5, 0.2, 0.06), 0.3, 0.8, 0.012],
}
## id -> [color, energía, periodo (s), modo (0 destello · 1 latido)].
const BALIZAS: Dictionary = {
	&"baliza_roja": [Color(1.0, 0.18, 0.14), 9.0, 1.4, 0],
	&"baliza_verde": [Color(0.3, 1.0, 0.45), 8.0, 1.4, 0],
	&"baliza_blanca": [Color(0.9, 0.95, 1.0), 10.0, 2.2, 0],
	&"alerta_ambar": [Color(1.0, 0.55, 0.12), 6.0, 1.1, 1],
	&"alerta_roja": [Color(1.0, 0.12, 0.1), 6.0, 0.9, 1],
	&"latido_frio": [Color(0.55, 0.85, 1.0), 4.0, 2.6, 1],
	&"latido_oro": [Color(1.0, 0.74, 0.28), 5.0, 2.0, 1],
}

## Energía de emisión de los acentos de mundo al dibujarlos en la geometría (más baja que la de obtener()).
const EMISION_MUNDO: Dictionary = {&"linea_carmesi": 1.6, &"filigrana_oro": 1.7, &"luz_fria": 2.0, &"horno": 2.6, &"lava": 2.0,
	&"plasma": 2.6}

static var _cache_mundo: Dictionary = {}
## Dirección hacia el sol de la misión (la fija Entorno); la usan las nubes.
static var _sol: Vector3 = Vector3(0.3, 0.6, 0.4)


## Material para dibujar la geometría del mundo `id`: con detalle procedural si es de mundo, si no el de obtener(id).
static func mundo(id: StringName) -> Material:
	if _cache_mundo.has(id):
		return _cache_mundo[id]
	var material: Material = null
	if SUPERFICIES.has(id):
		var f: Array = SUPERFICIES[id]
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = SHADER_SUPERFICIE
		for par: Array in [[&"estilo", f[0]], [&"color_base", f[1]], [&"color_b", f[2]], [&"color_c", f[3]], [&"aspereza", f[4]],
				[&"metal", f[5]], [&"escala", f[6]], [&"relieve", f[7]], [&"grietas", f[8]], [&"panel", f[9]], [&"estrato", f[9]],
				[&"emision_color", f[10]], [&"emision_fuerza", f[11]]]:
			m.set_shader_parameter(par[0], par[1])
		m.set_shader_parameter(&"calidad_sup", calidad_por_preset(Ajustes.preset()))
		if id == &"roca":
			var tinte: Color = obtener(&"roca").albedo_color
			m.set_shader_parameter(&"color_base", tinte)
			m.set_shader_parameter(&"color_b", tinte.darkened(0.35))
		material = m
	elif NUBES.has(id):
		var f2: Array = NUBES[id]
		var nube: ShaderMaterial = ShaderMaterial.new()
		nube.shader = SHADER_NUBE
		nube.set_shader_parameter(&"color_luz", f2[0])
		nube.set_shader_parameter(&"color_sombra", f2[1])
		nube.set_shader_parameter(&"opacidad", f2[2])
		nube.set_shader_parameter(&"emision", f2[3])
		nube.set_shader_parameter(&"escala_ruido", f2[4])
		nube.set_shader_parameter(&"sol_dir", _sol)
		nube.render_priority = -1
		material = nube
	elif BALIZAS.has(id):
		var f3: Array = BALIZAS[id]
		var baliza: ShaderMaterial = ShaderMaterial.new()
		baliza.shader = SHADER_BALIZA
		baliza.set_shader_parameter(&"color", f3[0])
		baliza.set_shader_parameter(&"energia", f3[1])
		baliza.set_shader_parameter(&"periodo", f3[2])
		baliza.set_shader_parameter(&"modo", f3[3])
		material = baliza
	elif EMISION_MUNDO.has(id):
		# Mismo color que el material de siempre, con menos energía: en el mundo las franjas son largas y el glow las
		# convertía en barras saturadas.
		var tenue: StandardMaterial3D = obtener(id).duplicate() as StandardMaterial3D
		tenue.emission_energy_multiplier = float(EMISION_MUNDO[id])
		material = tenue
	else:
		material = obtener(id)
	_cache_mundo[id] = material
	return material


## v1.2 · Material de un obstáculo destructible: el tono del material `id` del mundo con grietas que brillan y laten (shader
## mundo_destructible) en `grieta`. Se comparte por (material, color de grieta); el daño se pone por instancia
## (set_instance_shader_parameter("dano")).
static func destructible(id: StringName, grieta: Color) -> ShaderMaterial:
	var clave: StringName = StringName("destructible|%s|%s" % [id, grieta.to_html(false)])
	if _cache_mundo.has(clave):
		return _cache_mundo[clave]
	var base: Color = Color(0.4, 0.4, 0.42)
	var oscuro: Color = base.darkened(0.4)
	var aspereza: float = 0.85
	var metal: float = 0.0
	if SUPERFICIES.has(id):
		var f: Array = SUPERFICIES[id]
		base = f[1]
		oscuro = f[2]
		aspereza = float(f[4])
		metal = float(f[5])
	else:
		var simple: StandardMaterial3D = obtener(id)
		base = simple.albedo_color
		oscuro = base.darkened(0.4)
		aspereza = simple.roughness
		metal = simple.metallic
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER_DESTRUCTIBLE
	material.set_shader_parameter(&"color_base", base)
	material.set_shader_parameter(&"color_b", oscuro)
	material.set_shader_parameter(&"grieta_color", grieta)
	material.set_shader_parameter(&"aspereza", aspereza)
	material.set_shader_parameter(&"metal", metal)
	material.set_shader_parameter(&"latido", DatosDestructibles.LATIDO)
	material.set_shader_parameter(&"brillo_dano", DatosDestructibles.BRILLO_DANO)
	_cache_mundo[clave] = material
	return material


## Dirección hacia el sol (para la luz de las nubes): la fija el entorno de cada misión.
static func sol_mundo(hacia_sol: Vector3) -> void:
	_sol = hacia_sol.normalized()
	for id: StringName in _cache_mundo:
		if NUBES.has(id):
			(_cache_mundo[id] as ShaderMaterial).set_shader_parameter(&"sol_dir", _sol)


static func calidad_por_preset(preset: StringName) -> int:
	if preset == &"bajo":
		return 0
	if preset == &"medio":
		return 1
	return 2


## v1.4 · Iris Xe: actualiza `calidad_sup` en todos los materiales de superficie cacheados al arrancar o cambiar preset.
static func aplicar_calidad(preset: StringName) -> void:
	var calidad: int = calidad_por_preset(preset)
	for id: StringName in _cache_mundo:
		if SUPERFICIES.has(id):
			(_cache_mundo[id] as ShaderMaterial).set_shader_parameter(&"calidad_sup", calidad)


static func _solido(material: StandardMaterial3D, color: Color, aspereza: float, metal: float) -> void:
	material.albedo_color = color
	material.roughness = aspereza
	material.metallic = metal


static func _emisivo(material: StandardMaterial3D, color: Color, energia: float) -> void:
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energia
