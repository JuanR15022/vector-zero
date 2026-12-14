class_name Entorno
extends RefCounted
## Entorno de una misión (GDD §12.2, §13.2): WorldEnvironment con cielo por shader (Cielo), tonemap ACES, glow/bloom,
## niebla exponencial con perspectiva aérea (+ volumétrica en medio/alto/ultra, densidad por misión), luz direccional fuerte
## con sombras (2 cascadas en medio, 4 en alto/ultra; Ajustes.GRAFICOS) y una luz de relleno suave sin sombras. En ultra,
## además SSIL (y SDFGI si el preset lo activa). En el renderizador de Compatibilidad (OpenGL) la ficha de Ajustes ya trae
## apagados la niebla volumétrica, SSAO, SSIL, SDFGI y SSR. v1.2: brillo y contraste de Opciones (Ajustes.registrar_entorno).
## Tiñe el material de roca con el color del mundo y, si los datos lo piden ("relampagos": true), añade los relámpagos de la tormenta.
##
## Claves (además de las de color de siempre): "exposicion", "ambiente_energia", "bloom", "niebla_volumetrica",
## "niebla_altura" (niebla más densa por debajo de esa altura), "relleno_color", "relleno_energia", "roca_color",
## "contraste", "saturacion", "cielo" (ver Cielo), "relampagos", "mundo", "semilla_mundo".

## Gris original del material &"roca" (escena de prueba y arenas de jefe sueltas).
const ROCA_GRIS: Color = Color(0.36, 0.36, 0.38)


## Fase 12: datos del entorno con el acabado del mundo (DatosDecoracion): niebla con profundidad por defecto (solo si la
## misión no la define) y ajustes de color que reemplazan a los de la misión; "cielo" se mezcla.
static func datos_mundo(datos: Dictionary) -> Dictionary:
	var mundo: StringName = StringName(datos.get("mundo", &""))
	if mundo == &"":
		return datos
	var efectivos: Dictionary = datos.duplicate()
	var niebla: Dictionary = DatosDecoracion.niebla(mundo)
	for clave: String in niebla:
		if not efectivos.has(clave):
			efectivos[clave] = niebla[clave]
	var ajustes: Dictionary = DatosDecoracion.entorno(mundo)
	for clave: String in ajustes:
		if clave == "cielo":
			efectivos["cielo"] = (datos.get("cielo", {}) as Dictionary).merged(ajustes["cielo"], true)
		else:
			efectivos[clave] = ajustes[clave]
	return efectivos


static func crear(padre: Node, datos_mision: Dictionary) -> WorldEnvironment:
	var datos: Dictionary = datos_mundo(datos_mision)
	var ambiente: Environment = Environment.new()
	ambiente.background_mode = Environment.BG_SKY
	ambiente.sky = Cielo.crear(datos)
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	ambiente.ambient_light_energy = float(datos.get("ambiente_energia", 1.2))
	if datos.has("ambiente_cielo"):
		ambiente.ambient_light_sky_contribution = float(datos["ambiente_cielo"])
		ambiente.ambient_light_color = datos.get("ambiente_color", Color(0.5, 0.5, 0.5))
	ambiente.tonemap_mode = Environment.TONE_MAPPER_ACES
	ambiente.tonemap_exposure = float(datos.get("exposicion", 1.0))
	ambiente.glow_enabled = true
	ambiente.glow_intensity = float(datos["glow_intensidad"])
	ambiente.glow_bloom = float(datos.get("bloom", 0.08))
	ambiente.glow_hdr_threshold = 1.05
	ambiente.fog_enabled = true
	ambiente.fog_light_color = datos["niebla_color"]
	ambiente.fog_density = float(datos["niebla_densidad"])
	ambiente.fog_sky_affect = 0.3
	# Dispersión hacia el sol contenida: con 0,25 (+ volumétrica anisotrópica) mirar al sol lavaba media pantalla de
	# blanco (velo en logs/capturas/medio_estres/captura_004.png, fase 9B).
	ambiente.fog_sun_scatter = 0.06
	ambiente.fog_aerial_perspective = float(datos.get("perspectiva_aerea", 0.0))
	if datos.has("niebla_altura"):
		ambiente.fog_height = float(datos["niebla_altura"])
		ambiente.fog_height_density = float(datos.get("niebla_altura_densidad", 0.004))
	ambiente.volumetric_fog_albedo = datos["niebla_color"]
	ambiente.volumetric_fog_anisotropy = 0.3
	ambiente.volumetric_fog_length = 260.0
	if datos.has("contraste") or datos.has("saturacion"):
		ambiente.adjustment_enabled = true
		ambiente.adjustment_contrast = float(datos.get("contraste", 1.0))
		ambiente.adjustment_saturation = float(datos.get("saturacion", 1.0))
	Ajustes.aplicar_preset(ambiente, padre.get_viewport())
	Materiales.aplicar_calidad(Ajustes.preset())
	# v1.2: brillo y contraste de Opciones sobre el contraste propio de la misión (y en vivo desde Opciones).
	Ajustes.registrar_entorno(ambiente, float(datos.get("contraste", 1.0)), datos.has("contraste") or datos.has("saturacion"))
	var preset: StringName = Ajustes.preset()
	if datos.has("niebla_volumetrica"):
		ambiente.volumetric_fog_density = float(datos["niebla_volumetrica"]) * float(Ajustes.grafico("vol_factor"))
	if ambiente.sdfgi_enabled:
		# SDFGI (solo si el preset lo pide): mundos grandes y abiertos → celdas grandes, pocas cascadas.
		ambiente.sdfgi_cascades = 4
		ambiente.sdfgi_min_cell_size = 1.0
		ambiente.sdfgi_use_occlusion = true
		ambiente.sdfgi_energy = 0.8
	if ambiente.ssil_enabled:
		ambiente.ssil_intensity = 0.8
		ambiente.ssil_radius = 6.0
	if preset == &"bajo":
		# Glow simple: menos niveles.
		for nivel: int in range(4, 7):
			ambiente.set_glow_level(nivel, 0.0)
	var mundo: WorldEnvironment = WorldEnvironment.new()
	mundo.environment = ambiente
	padre.add_child(mundo)
	var luz: DirectionalLight3D = DirectionalLight3D.new()
	luz.name = "LuzPrincipal"
	luz.light_color = datos["luz_color"]
	luz.light_energy = float(datos["luz_energia"])
	luz.rotation_degrees = datos["luz_rotacion"]
	luz.light_angular_distance = 0.6
	luz.light_volumetric_fog_energy = 1.4
	var cascadas: int = int(Ajustes.grafico("cascadas"))
	luz.shadow_enabled = cascadas > 0 and bool(datos.get("luz_sombras", true))
	luz.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if cascadas <= 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	luz.directional_shadow_max_distance = 320.0 if preset == &"medio" else 600.0
	luz.directional_shadow_fade_start = 0.8
	luz.directional_shadow_blend_splits = preset == &"alto"
	padre.add_child(luz)
	# Las nubes de los mundos se iluminan desde el sol de la misión (la luz apunta a su -Z: el sol está hacia +Z).
	Materiales.sol_mundo(luz.basis.z)
	if datos.has("relleno_energia"):
		var relleno: DirectionalLight3D = DirectionalLight3D.new()
		relleno.name = "LuzRelleno"
		relleno.light_color = datos.get("relleno_color", Color(0.5, 0.6, 0.8))
		relleno.light_energy = float(datos["relleno_energia"])
		relleno.rotation_degrees = (datos["luz_rotacion"] as Vector3) * Vector3(-0.6, 1.0, 1.0) + Vector3(0.0, 180.0, 0.0)
		relleno.shadow_enabled = false
		relleno.light_specular = 0.2
		padre.add_child(relleno)
	Materiales.tenir_roca(datos.get("roca_color", ROCA_GRIS))
	if bool(datos.get("relampagos", false)):
		var relampagos: Relampagos = Relampagos.new()
		relampagos.name = "Relampagos"
		relampagos.configurar(luz, ambiente, int(datos.get("semilla_mundo", 1)))
		padre.add_child(relampagos)
	# Fase 12: partículas ambientales del mundo alrededor de la cámara (no-op en headless).
	ParticulasAmbiente.crear(padre, StringName(datos.get("mundo", &"")))
	return mundo
