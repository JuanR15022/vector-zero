class_name Cielo
extends RefCounted
## Cielo por shader (src/arte/shaders/cielo.gdshader) a partir del entorno de la misión: gradiente (cielo_arriba,
## cielo_horizonte, suelo) y, si los datos traen "cielo": {...}, estrellas, nebulosa y el cuerpo grande de la misión
## (planeta, luna o sol) con giro lento. Sin pantalla (headless) el shader no se compila: el material es inofensivo.
##
## "cielo": {"estrellas": float, "nebulosa_a"/"nebulosa_b": Color, "nebulosa": float, "cuerpo_dir": Vector3,
##  "cuerpo_grados": float (radio angular), "cuerpo_color"/"cuerpo_color_b"/"cuerpo_atmosfera": Color,
##  "cuerpo_bandas": float, "cuerpo_emision": float (>0 = sol), "cuerpo_anillo": float, "giro": rad/s,
##  "sol_grados": float, "sol_fuerza": float, "brillo": float}

const SHADER: Shader = preload("res://src/arte/shaders/cielo.gdshader")


static func material(datos: Dictionary) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter(&"color_cenit", datos.get("cielo_arriba", Color(0.04, 0.07, 0.14)))
	mat.set_shader_parameter(&"color_horizonte", datos.get("cielo_horizonte", Color(0.2, 0.18, 0.2)))
	mat.set_shader_parameter(&"color_suelo", datos.get("suelo", Color(0.02, 0.025, 0.04)))
	var cielo: Dictionary = datos.get("cielo", {})
	mat.set_shader_parameter(&"estrellas", float(cielo.get("estrellas", 1.0)))
	mat.set_shader_parameter(&"nebulosa_a", cielo.get("nebulosa_a", Color(0.25, 0.1, 0.35)))
	mat.set_shader_parameter(&"nebulosa_b", cielo.get("nebulosa_b", Color(0.08, 0.25, 0.45)))
	mat.set_shader_parameter(&"nebulosa_fuerza", float(cielo.get("nebulosa", 0.3)))
	mat.set_shader_parameter(&"cuerpo_dir", cielo.get("cuerpo_dir", Vector3(0.4, 0.25, -1.0)))
	mat.set_shader_parameter(&"cuerpo_radio", deg_to_rad(float(cielo.get("cuerpo_grados", 0.0))))
	mat.set_shader_parameter(&"cuerpo_color", cielo.get("cuerpo_color", Color(0.6, 0.55, 0.5)))
	mat.set_shader_parameter(&"cuerpo_color_b", cielo.get("cuerpo_color_b", Color(0.3, 0.28, 0.26)))
	mat.set_shader_parameter(&"cuerpo_atmosfera", cielo.get("cuerpo_atmosfera", Color(0.4, 0.6, 1.0)))
	mat.set_shader_parameter(&"cuerpo_bandas", float(cielo.get("cuerpo_bandas", 0.0)))
	mat.set_shader_parameter(&"cuerpo_emision", float(cielo.get("cuerpo_emision", 0.0)))
	mat.set_shader_parameter(&"cuerpo_anillo", float(cielo.get("cuerpo_anillo", 0.0)))
	mat.set_shader_parameter(&"giro", float(cielo.get("giro", 0.003)))
	mat.set_shader_parameter(&"sol_tamano", deg_to_rad(float(cielo.get("sol_grados", 2.0))))
	mat.set_shader_parameter(&"sol_fuerza", float(cielo.get("sol_fuerza", 1.0)))
	mat.set_shader_parameter(&"brillo", float(cielo.get("brillo", 1.0)))
	# Fase 12: capas de nubes / velos de polvo del mundo (DatosDecoracion.CIELO).
	var calidad: int = calidad_por_preset(Ajustes.preset())
	mat.set_shader_parameter(&"calidad_cielo", calidad)
	var capas: Dictionary = DatosDecoracion.cielo(StringName(datos.get("mundo", &"")))
	mat.set_shader_parameter(&"nubes_capas", int(capas.get("capas", 0)))
	if int(capas.get("capas", 0)) > 0:
		mat.set_shader_parameter(&"nubes_luz", capas["luz"])
		mat.set_shader_parameter(&"nubes_sombra", capas["sombra"])
		mat.set_shader_parameter(&"nubes_cobertura", float(capas["cobertura"]))
		mat.set_shader_parameter(&"nubes_escala", float(capas["escala"]))
		mat.set_shader_parameter(&"nubes_velocidad", float(capas["velocidad"]))
		mat.set_shader_parameter(&"nubes_abajo", 1.0 if bool(capas["abajo"]) else 0.0)
		mat.set_shader_parameter(&"nubes_polvo", 1.0 if bool(capas["polvo"]) else 0.0)
		mat.set_shader_parameter(&"nubes_fuerza", float(capas["fuerza"]))
	return mat


static func calidad_por_preset(preset: StringName) -> int:
	if preset == &"bajo":
		return 0
	if preset == &"medio":
		return 1
	return 2


static func crear(datos: Dictionary) -> Sky:
	var cielo: Sky = Sky.new()
	cielo.sky_material = material(datos)
	# El shader usa TIME (giro y titileo): actualización repartida y radiancia ajustada por preset.
	cielo.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	cielo.radiance_size = Sky.RADIANCE_SIZE_128 if Ajustes.preset() == &"alto" else Sky.RADIANCE_SIZE_64
	return cielo
