extends RefCounted
## Pruebas de la fase 9B: presets gráficos (bajo / medio / alto / Ultra (NVIDIA)) aplicados al Environment y al viewport,
## Ultra se comporta como alto para efectos, texto de la GPU en Opciones, rutas del precalentado, y que la geometría de
## los mundos no tape ni se meta en enemigos, jefes o la nave: puntos de aparición de las oleadas (raíl y zonas), entrada
## de la nave a cada zona y recorrido de cada jefe libres de colisión del mundo.

const Mundos: GDScript = preload("res://tests/test_mundos.gd")
const MISIONES: Array[StringName] = [&"m1", &"m2", &"m3", &"m4", &"m5", &"m6"]
const CLAVES: Array[String] = ["escala", "msaa", "taa", "aniso", "sombras", "cascadas", "sombra_suave", "vol", "vol_tam",
	"vol_factor", "ssao", "ssil", "sdfgi", "ssr", "glow_bicubico", "lod"]
## Muestras por grupo con dispersión: como _aparecer prueba 12 veces, basta con que al menos la mitad esté libre.
const MUESTRAS: int = 48
const LIBRES_MIN: float = 0.5
## Margen extra de la nave al entrar a una zona y del cuerpo de un jefe.
const MARGEN_NAVE: float = 8.0

var _cache: Dictionary = {}


func _mision(id: StringName) -> Mision:
	if not _cache.has(id):
		var mision: Mision = Mundos.construir(id)
		mision.set_meta(&"piezas", Mundos.piezas_de(mision))
		_cache[id] = mision
	return _cache[id]


static func _ocupado(mision: Mision, p: Vector3, margen: float) -> bool:
	for roca: Vector4 in mision.get_meta(&"rocas") as Array[Vector4]:
		if p.distance_to(Vector3(roca.x, roca.y, roca.z)) < roca.w + margen:
			return true
	return (mision.get_meta(&"piezas") as Piezas).choca(p, margen)


func test_presets_graficos(_arbol: SceneTree) -> String:
	if Ajustes.PRESETS_GRAFICOS.size() != 4 or not Ajustes.PRESETS_GRAFICOS.has(&"ultra"):
		return "faltan presets: %s" % [Ajustes.PRESETS_GRAFICOS]
	for nivel: StringName in Ajustes.PRESETS_GRAFICOS:
		var ficha: Dictionary = Ajustes.GRAFICOS[nivel]
		for clave: String in CLAVES:
			if not ficha.has(clave):
				return "%s sin la clave %s" % [nivel, clave]
	var previo: StringName = Ajustes._preset_forzado
	var vista: SubViewport = SubViewport.new()
	var error: String = ""
	for nivel: StringName in Ajustes.PRESETS_GRAFICOS:
		Ajustes._preset_forzado = nivel
		var ficha: Dictionary = Ajustes.GRAFICOS[nivel]
		var entorno: Environment = Environment.new()
		Ajustes.aplicar_preset(entorno, vista)
		if Ajustes.preset_grafico() != nivel:
			error = "preset_grafico() = %s con %s" % [Ajustes.preset_grafico(), nivel]
		elif Ajustes.preset() != (&"alto" if nivel == &"ultra" else nivel):
			error = "preset() = %s con %s (ultra debe valer alto para efectos)" % [Ajustes.preset(), nivel]
		elif vista.msaa_3d != Ajustes._msaa(int(ficha["msaa"])):
			error = "%s: MSAA %d" % [nivel, vista.msaa_3d]
		elif (vista.screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA) != bool(ficha["fxaa"]):
			error = "%s: FXAA mal aplicado" % nivel
		elif entorno.volumetric_fog_enabled != bool(ficha["vol"]) or entorno.ssao_enabled != bool(ficha["ssao"]):
			error = "%s: niebla volumétrica / SSAO mal aplicados" % nivel
		elif entorno.ssil_enabled != bool(ficha["ssil"]) or entorno.sdfgi_enabled != bool(ficha["sdfgi"]):
			error = "%s: SSIL / SDFGI mal aplicados" % nivel
		elif not is_equal_approx(vista.scaling_3d_scale, float(ficha["escala"])):
			error = "%s: escala 3D %.2f" % [nivel, vista.scaling_3d_scale]
		if not error.is_empty():
			break
	Ajustes._preset_forzado = previo
	vista.free()
	return error


func test_calidad_shaders_y_precalentado(_arbol: SceneTree) -> String:
	if Cielo.calidad_por_preset(&"bajo") != 0 or Cielo.calidad_por_preset(&"medio") != 1 or Cielo.calidad_por_preset(&"alto") != 2:
		return "calidad_cielo por preset incorrecta"
	if Materiales.calidad_por_preset(&"bajo") != 0 or Materiales.calidad_por_preset(&"medio") != 1 or Materiales.calidad_por_preset(&"alto") != 2:
		return "calidad_sup por preset incorrecta"
	var previo: StringName = Ajustes._preset_forzado
	Ajustes._preset_forzado = &"medio"
	var mat_cielo: ShaderMaterial = Cielo.material(DatosCampana.definicion(&"m1")["entorno"])
	var mat_roca: Material = Materiales.mundo(&"roca_ceniza")
	Materiales.aplicar_calidad(&"bajo")
	var error: String = ""
	if int(mat_cielo.get_shader_parameter(&"calidad_cielo")) != 1:
		error = "Cielo.material no aplicó calidad_cielo=1 para medio"
	elif not (mat_roca is ShaderMaterial) or int((mat_roca as ShaderMaterial).get_shader_parameter(&"calidad_sup")) != 0:
		error = "Materiales.aplicar_calidad(&'bajo') no actualizó calidad_sup=0"
	Materiales.aplicar_calidad(&"medio")
	Ajustes._preset_forzado = previo
	Efectos.precalentar(Vector3.ZERO)
	Efectos.limpiar_precalentado()
	return error


func test_entorno_por_preset(arbol: SceneTree) -> String:
	var previo: StringName = Ajustes._preset_forzado
	var error: String = ""
	var datos: Dictionary = DatosCampana.definicion(&"m1")["entorno"]
	for nivel: StringName in [&"bajo", &"medio", &"ultra"]:
		Ajustes._preset_forzado = nivel
		var padre: Node3D = Node3D.new()
		arbol.root.add_child(padre)
		var mundo: WorldEnvironment = Entorno.crear(padre, datos)
		var luz: DirectionalLight3D = padre.get_node(^"LuzPrincipal") as DirectionalLight3D
		var cascadas: int = int(Ajustes.GRAFICOS[nivel]["cascadas"])
		if luz.shadow_enabled != (cascadas > 0 and bool(datos.get("luz_sombras", true))):
			error = "%s: sombras %s" % [nivel, luz.shadow_enabled]
		elif nivel == &"ultra" and not mundo.environment.ssil_enabled:
			error = "ultra sin SSIL"
		padre.free()
		if not error.is_empty():
			break
	Ajustes._preset_forzado = previo
	Ajustes.aplicar_preset(Environment.new(), arbol.root)
	return error


func test_texto_gpu(_arbol: SceneTree) -> String:
	if not Opciones.es_gpu_integrada("Intel", "Intel(R) Iris(R) Xe Graphics"):
		return "Iris Xe no se reconoce como integrada"
	if Opciones.es_gpu_integrada("NVIDIA", "NVIDIA GeForce RTX 4060 Laptop GPU"):
		return "la RTX 4060 se marca como integrada"
	if Opciones.texto_gpu().is_empty():
		return "texto de GPU vacío"
	return ""


func test_precalentado_rutas(_arbol: SceneTree) -> String:
	var rutas: PackedStringArray = Precalentado.rutas_a_cargar()
	if rutas.size() < 10:
		return "muy pocas rutas a precargar: %d" % rutas.size()
	for ficha: Variant in Modelos.VISUALES.values():
		var ruta: String = String((ficha as Dictionary).get("ruta", ""))
		if ResourceLoader.exists(ruta) and not ruta in rutas:
			return "el modelo %s no se precarga" % ruta
	for ruta: String in rutas:
		if not ResourceLoader.exists(ruta):
			return "ruta inexistente: %s" % ruta
	# En headless (bot y pruebas) no hace nada: no cambia partidas ni tiempos del bot.
	if Precalentado.activo or Precalentado.ocupado():
		return "el precalentado no debe activarse en headless"
	return ""


## Oleadas de raíl: como TramoRail._aparecer (6 intentos subiendo 12 m) cada enemigo acaba fuera de la geometría.
func test_apariciones_rail_libres(_arbol: SceneTree) -> String:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var enemigos: int = 0
	for id: StringName in MISIONES:
		var mision: Mision = _mision(id)
		for t: Tramo in mision.tramos:
			var rail: TramoRail = t as TramoRail
			if rail == null:
				continue
			# Oleadas del tronco con distancia fija (las de rama / tras la unión van sobre otra curva).
			for oleada: Dictionary in rail.datos.get("oleadas", []):
				if not oleada.has("d"):
					continue
				var m: Transform3D = rail.marco(float(oleada["d"]) + float(rail.datos["adelanto"]))
				for grupo: Dictionary in oleada["grupos"]:
					var tipo: StringName = grupo["tipo"]
					var radio: float = float(DatosEnemigos.tipo(tipo)["radio"])
					rng.seed = hash(String(id) + String(tipo)) + int(oleada["d"])
					for k: int in range(int(grupo["cantidad"])):
						var local: Vector3
						if tipo == &"torreta":
							var lado: float = 1.0 if k % 2 == 0 else -1.0
							local = Vector3(lado * rng.randf_range(32.0, 44.0), rng.randf_range(-12.0, 12.0), -float(k) * 45.0)
						else:
							local = Vector3(rng.randf_range(-16.0, 16.0), rng.randf_range(-9.0, 9.0), -float(k) * 14.0)
						var punto: Vector3 = m * local
						enemigos += 1
						for intento: int in range(6):
							if not _ocupado(mision, punto, radio + 4.0):
								break
							punto += m.basis.y * 12.0
						if _ocupado(mision, punto, radio):
							return "%s tramo %d: %s de la oleada d=%.0f aparece dentro de la geometría en %s" % [id, rail.indice, tipo,
								float(oleada["d"]), punto.round()]
	return "" if enemigos >= 100 else "solo se revisaron %d apariciones de raíl" % enemigos


## Zonas abiertas y arenas: la nave entra en un sitio libre, el ancla de cada grupo ("en") está libre y, con dispersión o
## sin ancla, al menos la mitad de los puntos posibles están libres (TramoArena._aparecer prueba 12 veces).
func test_apariciones_zona_libres(_arbol: SceneTree) -> String:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 9
	var grupos: int = 0
	for id: StringName in MISIONES:
		var mision: Mision = _mision(id)
		for t: Tramo in mision.tramos:
			var arena: TramoArena = t as TramoArena
			if arena == null:
				continue
			if _ocupado(mision, arena.ancla.origin, MARGEN_NAVE):
				return "%s tramo %d: la nave entra dentro de la geometría en %s" % [id, arena.indice, arena.ancla.origin.round()]
			var lista: Array = (arena.datos.get("oleadas", []) as Array).duplicate()
			lista.append_array(arena.datos.get("patrullas", []))
			for oleada: Dictionary in lista:
				for grupo: Dictionary in oleada["grupos"]:
					var tipo: StringName = grupo["tipo"]
					var radio: float = float(DatosEnemigos.tipo(tipo)["radio"]) + 6.0
					if grupo.has("en") and float(grupo.get("dispersion", 60.0)) < 1.0 and _ocupado(mision, arena.aglobal(grupo["en"]), radio):
						return "%s tramo %d: %s aparece dentro de la geometría en %s" % [id, arena.indice, tipo, grupo["en"]]
					var libres: int = 0
					grupos += 1
					for i: int in range(MUESTRAS):
						var punto: Vector3
						if grupo.has("en"):
							var dispersion: float = float(grupo.get("dispersion", 60.0))
							punto = arena.aglobal(grupo["en"]) + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.5), rng.randf_range(-1, 1)) * dispersion
						else:
							var dir: Vector3 = Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.5), rng.randf_range(-1, 1)).normalized()
							var alcance: float = minf(arena.limites.radio, 450.0)
							punto = arena.centro + dir * alcance * (rng.randf_range(0.2, 0.55) if tipo == &"torreta" else rng.randf_range(0.5, 0.8))
						if not _ocupado(mision, punto, radio):
							libres += 1
					if float(libres) < float(MUESTRAS) * LIBRES_MIN:
						return "%s tramo %d: %s con ancla %s solo tiene %d/%d puntos de aparición libres" % [id, arena.indice, tipo,
							grupo.get("en", "aleatoria"), libres, MUESTRAS]
	return "" if grupos >= 30 else "solo se revisaron %d grupos de zona" % grupos


## Jefes: el cuerpo (y sus partes) no se mete en la geometría en ningún punto de su recorrido (anclado u órbita).
## Es la última prueba del archivo: libera las misiones construidas.
func test_jefes_libres_de_geometria(_arbol: SceneTree) -> String:
	var error: String = _jefes_libres()
	for id: StringName in _cache:
		(_cache[id] as Mision).free()
	_cache.clear()
	return error


func _jefes_libres() -> String:
	var revisados: int = 0
	for id: StringName in MISIONES:
		var mision: Mision = _mision(id)
		for t: Tramo in mision.tramos:
			var arena: TramoArena = t as TramoArena
			if arena == null or StringName(arena.datos.get("fin", &"")) != &"jefe":
				continue
			var jefe: Dictionary = DatosJefes.jefe(StringName(arena.datos["jefe"]))
			var cuerpo: float = 0.0
			for parte: Dictionary in jefe.get("partes", []):
				cuerpo = maxf(cuerpo, (parte["en"] as Vector3).length() + float(parte["radio"]))
			cuerpo = maxf(cuerpo, 12.0)
			revisados += 1
			for mov: Dictionary in jefe.get("movimiento", []):
				var puntos: Array[Vector3] = []
				match StringName(mov["modo"]):
					&"anclado":
						puntos.append(arena.centro + arena.base * (mov["en"] as Vector3))
					&"orbitar":
						for k: int in range(24):
							var angulo: float = TAU * float(k) / 24.0
							var local: Vector3 = Vector3(cos(angulo) * float(mov["radio"]), sin(angulo * 2.0) * float(mov.get("altura", 0.0)),
								sin(angulo) * float(mov["radio"])) + (mov.get("en", Vector3.ZERO) as Vector3)
							puntos.append(arena.centro + arena.base * local)
					_:
						# Duelo: sigue al jugador alrededor del centro; se comprueba el centro.
						puntos.append(arena.centro)
				for p: Vector3 in puntos:
					if _ocupado(mision, p, cuerpo):
						return "%s tramo %d: el jefe %s (%s, cuerpo %.0f m) se mete en la geometría en %s" % [id, arena.indice,
							arena.datos["jefe"], mov["modo"], cuerpo, p.round()]
	return "" if revisados >= MISIONES.size() else "solo se revisaron %d jefes" % revisados
