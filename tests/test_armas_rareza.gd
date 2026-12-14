extends RefCounted
## Balance de las armas equipables en la nave base, a igual mejora y escalón temporal.

const MARGEN: float = 0.05
const EPSILON: float = 0.00001
const VENTANAS: Array[String] = ["rafaga", "sostenido"]
const Base: GDScript = preload("res://tests/test_enemigos.gd")


func test_orden_por_familia_y_nivel(_arbol: SceneTree) -> String:
	var hz: int = Engine.physics_ticks_per_second
	if "--tabla-armas" in OS.get_cmdline_user_args():
		_imprimir_tabla(hz)
	var comparaciones: int = 0
	var comun_legendaria: int = 0
	var fallos: PackedStringArray = []
	for mejora: int in range(DatosMejoras.NIVEL_MAX + 1):
		for nivel_laser: int in range(DatosArmas.LASER_NIVELES.size()):
			var mediciones: Dictionary = {}
			for id: StringName in DatosRareza.ORDEN:
				var def: Dictionary = DatosRareza.arma(id)
				if not def.has("papel"):
					return "%s no tiene papel de combate" % id
				if nivel_laser == 0 or def["ranura"] == &"primaria":
					mediciones[id] = DatosRareza.medir_arma(id, mejora, nivel_laser, 0, hz)
			for menor: StringName in mediciones:
				for mayor: StringName in mediciones:
					var orden_menor: int = DatosRareza.orden_rareza(menor)
					var orden_mayor: int = DatosRareza.orden_rareza(mayor)
					if orden_menor >= orden_mayor or not _comparables(menor, mayor):
						continue
					comparaciones += 1
					var extremos: bool = DatosRareza.arma(menor)["rareza"] == &"comun" and DatosRareza.arma(mayor)["rareza"] == &"legendaria"
					if extremos:
						comun_legendaria += 1
					# No hay excepciones. Una común no supera a la legendaria comparable en ninguna ventana.
					var margen: float = 0.0 if extremos else MARGEN
					for ventana: String in VENTANAS:
						var dps_menor: float = mediciones[menor][ventana]
						var dps_mayor: float = mediciones[mayor][ventana]
						if dps_menor > dps_mayor * (1.0 + margen) + EPSILON:
							fallos.append("%s > %s en %s (%.2f > %.2f; hangar %d, láser %d)" % [
								menor, mayor, ventana, dps_menor, dps_mayor, mejora, nivel_laser])
	if comparaciones == 0 or comun_legendaria == 0:
		return "la prueba no comparó rarezas de una misma familia"
	if fallos.size() > 0:
		return "%d inversiones; primera: %s" % [fallos.size(), fallos[0]]
	return ""


func _comparables(primera: StringName, segunda: StringName) -> bool:
	var a: Dictionary = DatosRareza.arma(primera)
	var b: Dictionary = DatosRareza.arma(segunda)
	return a["ranura"] == b["ranura"] and a["papel"] == b["papel"]


func test_medicion_primaria_coincide_con_disparos(arbol: SceneTree) -> String:
	var pool: PoolProyectiles = PoolProyectiles.new()
	arbol.root.add_child(pool)
	pool.configurar(int(DatosArmas.POOL["capacidad_jugador"]), Capas.BALAS_JUGADOR, Capas.BANDO_JUGADOR,
		&"laser_jugador", float(DatosArmas.LASER["alcance"]) / float(DatosArmas.LASER["velocidad"]))
	pool.set_physics_process(false)
	var estado_rng: int = Juego.rng.state
	var error: String = ""
	for id: StringName in [&"canon_rafaga", &"escopeta_plasma"]:
		var armas: ArmasNave = ArmasNave.new()
		var mejora: int = DatosMejoras.NIVEL_MAX
		var nivel: int = DatosArmas.LASER_NIVELES.size() - 1
		armas.configurar(DatosMejoras.aplicar(DatosNaves.nave(&"vector"), {"armas": mejora}))
		armas.equipar(id)
		armas.nivel = DatosArmas.LASER_NIVELES[nivel]
		var candidatos: Array[Enemigo] = []
		var dano: float = 0.0
		var dps_rafaga: float = 0.0
		var hz: int = Engine.physics_ticks_per_second
		for tick: int in range(30 * hz):
			armas.actualizar(1.0 / float(hz), true, Transform3D.IDENTITY, Vector3.ZERO, candidatos, pool, null)
			for indice: int in pool.activos:
				dano += pool.danos[indice]
			pool.limpiar()
			if tick == 3 * hz - 1:
				dps_rafaga = dano / 3.0
		var medicion: Dictionary = DatosRareza.medir_arma(id, mejora, nivel, 0, hz)
		if not is_equal_approx(dps_rafaga, float(medicion["rafaga"])) or not is_equal_approx(dano / 30.0, float(medicion["sostenido"])):
			error = "%s: la medición difiere del daño de los proyectiles del juego" % id
			break
	Juego.rng.state = estado_rng
	pool.free()
	return error


func test_medicion_secundaria_coincide_con_salvas(arbol: SceneTree) -> String:
	var hz: int = Engine.physics_ticks_per_second
	for id: StringName in [&"misil_enjambre", &"mina_gravedad"]:
		for mejora: int in [0, DatosMejoras.NIVEL_MAX]:
			var mision: Mision = Base.crear_mision(arbol)
			var nave: Nave = mision.nave
			nave.datos = DatosMejoras.aplicar(DatosNaves.nave(&"vector"), {"armas": mejora})
			nave.misiles = int(nave.datos["misiles_cargador"])
			nave.equipar_arma(id)
			var punto: Vector3 = nave.global_position + nave.frente() * 50.0
			var blanco: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, punto), 0)
			blanco.salud.configurar(100000.0)
			var dps_rafaga: float = 0.0
			for tick: int in range(30 * hz):
				nave.control.misil = tick % 2 == 0
				nave._combate(1.0 / float(hz))
				for misil: Misil in mision.misiles_jugador.misiles:
					if misil.activo:
						mision._misil_jugador_detonado(misil, punto)
						misil.apagar()
				if tick == 3 * hz - 1:
					dps_rafaga = (blanco.salud.vida_max - blanco.salud.vida) / 3.0
			var dps_sostenido: float = (blanco.salud.vida_max - blanco.salud.vida) / 30.0
			Base.cerrar(arbol, mision)
			var medicion: Dictionary = DatosRareza.medir_arma(id, mejora, 0, 0, hz)
			if not is_equal_approx(dps_rafaga, float(medicion["rafaga"])) or not is_equal_approx(dps_sostenido, float(medicion["sostenido"])):
				return "%s, hangar %d: el juego da %.2f / %.2f y la medición %.2f / %.2f" % [
					id, mejora, dps_rafaga, dps_sostenido, medicion["rafaga"], medicion["sostenido"]]
	return ""


## Filas reproducibles para docs/BALANCE.md. Activar con --tabla-armas como argumento de usuario.
func _imprimir_tabla(hz: int) -> void:
	for id: StringName in DatosRareza.ORDEN:
		var def: Dictionary = DatosRareza.arma(id)
		for mejora: int in [0, DatosMejoras.NIVEL_MAX]:
			var m: Dictionary = DatosRareza.medir_arma(id, mejora, 0, 0, hz)
			var tiempos: String = "%.3f s" % m["intervalo"]
			var velocidad: String = "%.1f" % m["velocidad"]
			if def["ranura"] == &"secundaria":
				tiempos += " entre salvas; %.2f s por carga (%d al inicio)" % [m["recarga"], m["capacidad"]]
				velocidad += "–%.1f" % m["velocidad_max"]
			elif def["mecanica"] == &"rafaga":
				tiempos += " entre ráfagas; %.3f s entre pulsos" % def["intervalo_rafaga"]
			print("| %s | %s | %d | %.2f | %.2f | %.2f | %s | %.1f | %s | %s |" % [
				tr(def["nombre"]), tr(DatosRareza.rareza(def["rareza"])["nombre"]), mejora, m["rafaga"], m["sostenido"], m["cadencia"], tiempos,
				m["alcance"], velocidad, _utilidad(def, m)])
	print("ESCALONES TEMPORALES")
	for id: StringName in DatosRareza.armas_de_ranura(&"primaria"):
		for nivel: int in range(1, DatosArmas.LASER_NIVELES.size()):
			var base: Dictionary = DatosRareza.medir_arma(id, 0, nivel, 0, hz)
			var maximo: Dictionary = DatosRareza.medir_arma(id, DatosMejoras.NIVEL_MAX, nivel, 0, hz)
			print("| %s | %d | %.2f | %.2f | %.2f | %.2f | %.1f | %.1f | %d |" % [
				tr(DatosRareza.arma(id)["nombre"]), nivel, base["rafaga"], base["sostenido"], maximo["rafaga"],
				maximo["sostenido"], base["alcance"], base["velocidad"], base["proyectiles"]])
	for mejora: int in [0, DatosMejoras.NIVEL_MAX]:
		var m: Dictionary = DatosRareza.medir_arma(&"misil_estandar", mejora, 0, 0, hz)
		print("CARGAS hangar %d: %d en 3 s, %d en 30 s" % [mejora, m["cargas_3"], m["cargas_30"]])


func _utilidad(def: Dictionary, m: Dictionary) -> String:
	var dano: float = m["dano_proyectil"]
	match StringName(def["mecanica"]):
		&"rafaga":
			return "%d pulsos de %d haces" % [m["pulsos"], m["proyectiles"]]
		&"perdigon":
			return "%d perdigones, apertura ±%.2f aprox. (rad)" % [m["proyectiles"], def["dispersion"]]
		&"rebote":
			return "%d rebotes, búsqueda a %.0f m; %.2f en tres impactos" % [def["rebotes"], def["radio_rebote"], dano * mini(3, int(def["rebotes"]) + 1)]
		&"perforante":
			return "Ignora escudo frontal; %.2f contra hasta %d en fila" % [dano * mini(3, int(def["perforaciones"]) + 1), int(def["perforaciones"]) + 1]
		&"cadena":
			return "%d saltos a %.0f m; %.2f contra tres" % [def["cadena_saltos"], def["cadena_radio"], dano * (1.0 + mini(2, int(def["cadena_saltos"])) * float(def["cadena_factor"]))]
		&"explosivo":
			return "Área de %.0f m; %.2f contra tres" % [def["radio_area"], dano * (1.0 + 2.0 * float(def["dano_area_factor"]))]
		&"critico_combo":
			return "Crítico %.0f–%.0f %%; %.1f de escudo por haz crítico" % [float(def["critico_base"]) * 100.0, float(def["critico_max"]) * 100.0, def["escudo_por_critico"]]
	var area: String = "%.2f de área a %.0f m" % [m["dano_area"], def.get("radio_explosion", 0.0)] if def["ranura"] == &"secundaria" else ""
	match StringName(def["mecanica"]):
		&"enjambre":
			return "%d por carga; %s por micromisil; giro ×%.2f" % [m["proyectiles"], area, def["giro_factor"]]
		&"ion":
			return "Perforante; %s; borra balas a %.1f m" % [area, float(def["radio_explosion"]) * float(def["borra_balas_factor"])]
		&"gravedad":
			return "%s; %.0f de implosión a %.0f m; arrastra %.0f %% a ligeros de radio ≤ %.0f m" % [area, m["implosion"], def["radio_gravedad"], float(def["arrastre"]) * 100.0, def["radio_ligero"]]
	return area if def["ranura"] == &"secundaria" else "%d haces con asistencia" % m["proyectiles"]
