extends RefCounted
## Pruebas de las armas por rareza (fase 9C): catálogo (12 armas, 4 rarezas, 4 legendarias, mecánicas distintas, textos),
## elección por rareza sembrada, que cada mecánica haga algo DISTINTO de verdad (ráfaga, perdigonada, rebote, perforación,
## cadena, explosión de área, crítico que recarga escudo, enjambre, torpedo iónico y mina de gravedad), botín de jefes y
## secretos, desbloqueos por condición y guardado (migración a v4).

const DT: float = 1.0 / 60.0
const Base: GDScript = preload("res://tests/test_enemigos.gd")
const Blanco: GDScript = preload("res://tests/blanco_prueba.gd")


func test_catalogo(_arbol: SceneTree) -> String:
	if DatosRareza.ORDEN.size() < 12:
		return "hay menos de 12 armas"
	var por_rareza: Dictionary = {}
	var mecanicas: Dictionary = {}
	for id: StringName in DatosRareza.ORDEN:
		var def: Dictionary = DatosRareza.arma(id)
		for clave: String in ["nombre", "desc", "rareza", "ranura", "precio", "mecanica", "sonido", "desbloqueo"]:
			if not def.has(clave):
				return "%s sin %s" % [id, clave]
		for clave_tr: String in [String(def["nombre"]), String(def["desc"])]:
			if TranslationServer.translate(clave_tr) == clave_tr:
				return "falta el texto %s" % clave_tr
		if not DatosAudio.EFECTOS.has(StringName(def["sonido"])):
			return "%s usa un sonido que no existe: %s" % [id, def["sonido"]]
		por_rareza[def["rareza"]] = int(por_rareza.get(def["rareza"], 0)) + 1
		mecanicas[def["mecanica"]] = true
	for r: StringName in DatosRareza.RAREZAS_ORDEN:
		if not por_rareza.has(r):
			return "no hay armas %s" % r
	if int(por_rareza.get(&"legendaria", 0)) < 4:
		return "menos de 4 legendarias"
	if mecanicas.size() < 11:
		return "solo %d mecánicas distintas" % mecanicas.size()
	# El color de la rareza sube: cada rareza tiene su color propio.
	var colores: Dictionary = {}
	for r: StringName in DatosRareza.RAREZAS_ORDEN:
		colores[DatosRareza.color_rareza(r).to_html()] = true
	if colores.size() != 4:
		return "las rarezas no tienen 4 colores distintos"
	return ""


func test_elegir_por_rareza_sembrado(_arbol: SceneTree) -> String:
	var a: RandomNumberGenerator = RandomNumberGenerator.new()
	var b: RandomNumberGenerator = RandomNumberGenerator.new()
	a.seed = 42
	b.seed = 42
	for i: int in range(20):
		if DatosRareza.elegir_por_rareza(a) != DatosRareza.elegir_por_rareza(b):
			return "con la misma semilla no sale lo mismo"
	var excluir: Array = []
	for id: StringName in DatosRareza.ORDEN:
		if id != &"canon_nova":
			excluir.append(String(id))
	if DatosRareza.elegir_por_rareza(a, excluir) != &"canon_nova":
		return "no respeta la lista de excluidas"
	if DatosRareza.elegir_por_rareza(a, [], &"legendaria") in [&"canon_rafaga", &"escopeta_plasma"]:
		return "no respeta la rareza mínima"
	# Las armas de serie (precio 0) nunca salen de oferta.
	for i: int in range(40):
		if DatosRareza.elegir_por_rareza(a) in [&"laser_estandar", &"misil_estandar"]:
			return "ofrece un arma de serie"
	return ""


## Ráfaga (3 pulsos por disparo) y perdigonada (5 perdigones de vida corta) contra el láser de serie.
func test_rafaga_y_perdigonada(arbol: SceneTree) -> String:
	var raiz: Node3D = Node3D.new()
	arbol.root.add_child(raiz)
	var pool: PoolProyectiles = PoolProyectiles.new()
	raiz.add_child(pool)
	pool.configurar(64, Capas.BALAS_JUGADOR, Capas.BANDO_JUGADOR, &"laser_jugador", 1.0)
	pool.set_physics_process(false)
	var armas: ArmasNave = ArmasNave.new()
	armas.configurar(DatosNaves.nave(&"vector"))
	var origen: Transform3D = Transform3D(Basis.IDENTITY, Vector3(0, 500, 0))
	var vacio: Array[Enemigo] = []
	var error: String = ""
	armas.equipar(&"laser_estandar")
	var serie: int = armas.actualizar(DT, true, origen, Vector3.ZERO, vacio, pool, null)
	pool.limpiar()
	armas = ArmasNave.new()
	armas.configurar(DatosNaves.nave(&"vector"))
	armas.equipar(&"canon_rafaga")
	var total: int = armas.actualizar(DT, true, origen, Vector3.ZERO, vacio, pool, null)
	for i: int in range(10):
		total += armas.actualizar(DT, false, origen, Vector3.ZERO, vacio, pool, null)
	if total != serie * 3:
		error = "la ráfaga no suelta 3 salvas (%d vs %d)" % [total, serie]
	pool.limpiar()
	armas = ArmasNave.new()
	armas.configurar(DatosNaves.nave(&"vector"))
	armas.equipar(&"escopeta_plasma")
	var perdigones: int = armas.actualizar(DT, true, origen, Vector3.ZERO, vacio, pool, null)
	if error.is_empty() and perdigones < 5:
		error = "la escopeta no abre en abanico: %d" % perdigones
	var alcance: float = float(DatosRareza.arma(&"escopeta_plasma")["alcance"])
	var rapidez: float = pool.velocidades[pool.activos[0]].length()
	if error.is_empty() and absf(pool.vidas[pool.activos[0]] * rapidez - alcance) > alcance * 0.2:
		error = "la perdigonada no es de corto alcance"
	raiz.queue_free()
	return error


func _blanco(raiz: Node3D, donde: Vector3, vida: float = 100.0) -> Salud:
	var blanco: StaticBody3D = Blanco.new()
	blanco.collision_layer = Capas.ENEMIGOS
	var forma: CollisionShape3D = CollisionShape3D.new()
	var esfera: SphereShape3D = SphereShape3D.new()
	esfera.radius = 2.0
	forma.shape = esfera
	blanco.add_child(forma)
	var salud: Salud = Salud.new()
	salud.configurar(vida)
	blanco.add_child(salud)
	blanco.set("salud", salud)
	raiz.add_child(blanco)
	blanco.global_position = donde
	return salud


## Perforante: atraviesa a 3 en fila. Rebote: tras tocar salta al siguiente que le da el buscador.
func test_perforante_y_rebote(arbol: SceneTree) -> String:
	var raiz: Node3D = Node3D.new()
	arbol.root.add_child(raiz)
	var a: Salud = _blanco(raiz, Vector3(0, 0, -40))
	var b: Salud = _blanco(raiz, Vector3(0, 0, -80))
	var c: Salud = _blanco(raiz, Vector3(0, 0, -120))
	var lado: Salud = _blanco(raiz, Vector3(60, 0, -40))
	var pool: PoolProyectiles = PoolProyectiles.new()
	raiz.add_child(pool)
	pool.configurar(8, Capas.BALAS_JUGADOR, Capas.BANDO_JUGADOR, &"laser_jugador", 2.0)
	pool.set_physics_process(false)
	await arbol.physics_frame
	await arbol.physics_frame
	var espacio: PhysicsDirectSpaceState3D = raiz.get_world_3d().direct_space_state
	var error: String = ""
	pool.disparar_avanzado(Vector3.ZERO, Vector3(0, 0, -400), 10.0, null, {"perforante": true, "rebotes": 2})
	for i: int in range(40):
		pool.avanzar(DT, espacio)
	if a.vida >= 100.0 or b.vida >= 100.0 or c.vida >= 100.0:
		error = "la lanza no atraviesa a los 3 en fila: %.0f %.0f %.0f" % [a.vida, b.vida, c.vida]
	for s: Salud in [a, b, c]:
		s.configurar(100.0)
	pool.buscador_rebote = func(_p: Vector3, _g: Object) -> Vector3: return Vector3(60, 0, -40)
	pool.disparar_avanzado(Vector3.ZERO, Vector3(0, 0, -400), 10.0, null, {"especial": &"rebote", "rebotes": 1})
	for i: int in range(40):
		pool.avanzar(DT, espacio)
	if error.is_empty() and (a.vida >= 100.0 or lado.vida >= 100.0 or b.vida < 100.0):
		error = "el pulso no rebota al siguiente enemigo: a %.0f lado %.0f b %.0f" % [a.vida, lado.vida, b.vida]
	raiz.queue_free()
	return error


## Cadena, explosión de área y crítico con escudo se resuelven en la misión al tocar (impacto_especial).
func test_cadena_explosivo_y_critico(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var p0: Vector3 = Base.lejos(mision, 1)
	var e1: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, p0), 0)
	var e2: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, p0 + Vector3(20, 0, 0)), 0)
	var e3: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, p0 + Vector3(40, 0, 0)), 0)
	var lejano: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, p0 + Vector3(0, 0, 300)), 0)
	var error: String = ""
	mision.nave.equipar_arma(&"haz_arco")
	var golpe: Golpe = Golpe.new(20.0, Golpe.LASER, mision.nave, p0)
	mision._impacto_especial(&"cadena", p0, golpe, e1)
	if e2.salud.vida >= e2.salud.vida_max or e3.salud.vida >= e3.salud.vida_max:
		error = "la cadena no salta a los 2 cercanos"
	elif lejano.salud.vida < lejano.salud.vida_max:
		error = "la cadena llega más allá de su radio"
	e2.salud.configurar(e2.salud.vida_max)
	mision.nave.equipar_arma(&"canon_nova")
	mision._impacto_especial(&"explosivo", p0 + Vector3(10, 0, 0), golpe, null)
	if error.is_empty() and e2.salud.vida >= e2.salud.vida_max:
		error = "el cañón nova no daña en área"
	mision.nave.equipar_arma(&"sable_cuantico")
	mision.nave.salud.escudo = 0.0
	var critico: Golpe = Golpe.new(20.0, Golpe.LASER, mision.nave, p0)
	critico.critico = true
	mision._impacto_especial(&"critico_combo", p0, critico, e1)
	if error.is_empty() and mision.nave.salud.escudo <= 0.0:
		error = "el crítico del sable no recarga escudo"
	if error.is_empty() and mision._blanco_rebote(p0, e1) != e2.global_position:
		error = "el rebote no busca al enemigo más cercano"
	Base.cerrar(arbol, mision)
	return error


## Secundarias: enjambre (2 misiles por blanco), iónico (borra balas), gravedad (arrastra y daña).
func test_secundarias(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var error: String = ""
	nave.equipar_arma(&"misil_enjambre")
	if int(DatosRareza.arma(nave.arma_secundaria).get("proyectiles_por_blanco", 1)) != 2:
		error = "el enjambre no lanza 2 por blanco"
	nave.equipar_arma(&"torpedo_ion")
	if error.is_empty() and not bool(nave._datos_misil["perforante"]):
		error = "el torpedo iónico no es perforante"
	var p0: Vector3 = Base.lejos(mision, 2)
	for i: int in range(5):
		mision.pool_enemigos.disparar(p0 + Vector3(i, 0, 0), Vector3(0, 0, -10), 5.0)
	var misil: Misil = mision.misiles_jugador.misiles[0]
	misil.tipo_secundaria = &"torpedo_ion"
	mision._secundaria_especial(misil, p0)
	if error.is_empty() and mision.pool_enemigos.cantidad_activos() != 0:
		error = "el torpedo iónico no borra las balas cercanas"
	var ligero: Enemigo = mision.crear_enemigo(&"enjambre", Transform3D(Basis.IDENTITY, p0 + Vector3(25, 0, 0)), 0)
	var antes: float = ligero.global_position.distance_to(p0)
	misil.tipo_secundaria = &"mina_gravedad"
	mision._secundaria_especial(misil, p0)
	if error.is_empty() and is_instance_valid(ligero) and ligero.global_position.distance_to(p0) >= antes:
		error = "la mina de gravedad no arrastra al enemigo ligero"
	misil.tipo_secundaria = &"misil_estandar"
	Base.cerrar(arbol, mision)
	return error


## Revisión final (P3): el daño de área del misil escala como el impacto directo (mejora de misiles, dano_factor de la
## secundaria y núcleo de daño temporal). Antes cada micromisil del enjambre hacía el área completa (25).
func test_area_de_misil_escala(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol)
	var nave: Nave = mision.nave
	var error: String = ""
	nave.equipar_arma(&"misil_enjambre")
	var factor: float = float(nave.datos.get("misil_factor", 1.0)) * float(DatosRareza.arma(&"misil_enjambre")["dano_factor"])
	var esperado: float = float(DatosArmas.MISIL["dano_area"]) * factor
	if not is_equal_approx(float(nave._datos_misil["dano_area"]), esperado):
		error = "el área del enjambre no escala con su dano_factor: %.2f" % float(nave._datos_misil["dano_area"])
	nave.aplicar_mejora_temporal(&"mejora_dano_temp")
	esperado *= float(DatosTienda.suministro(&"mejora_dano_temp")["dano_temp"])
	if error.is_empty() and not is_equal_approx(float(nave._datos_misil["dano_area"]), esperado):
		error = "el área no escala con el núcleo de daño temporal"
	# Detonación real: un enemigo dentro del radio (no el blanco directo) recibe el área escalada.
	var p0: Vector3 = Base.lejos(mision, 3)
	var vecino: Enemigo = mision.crear_enemigo(&"caza", Transform3D(Basis.IDENTITY, p0 + Vector3(3, 0, 0)), 0)
	var misil: Misil = mision.misiles_jugador.lanzar(p0, Vector3.FORWARD, null, nave._datos_misil, nave)
	var vida_antes: float = vecino.salud.vida + vecino.salud.escudo
	mision._misil_jugador_detonado(misil, p0)
	var recibido: float = vida_antes - (vecino.salud.vida + vecino.salud.escudo)
	if error.is_empty() and not is_equal_approx(recibido, esperado):
		error = "la explosión hace %.2f de área (esperado %.2f)" % [recibido, esperado]
	if error.is_empty() and not is_equal_approx(float(DatosRareza.arma(&"torpedo_ion").get("borra_balas_factor", 0.0)), 1.6):
		error = "el radio de borrado del torpedo iónico no está en DatosRareza"
	Base.cerrar(arbol, mision)
	return error


## Botín: un jefe derrotado suelta su arma; el primer secreto de m1 guarda el pulso de rebote; se guardan al registrar.
func test_botin_jefe_y_secreto(arbol: SceneTree) -> String:
	var mision: Mision = Base.crear_mision(arbol, &"m1")
	mision.cartera = Progreso.nuevo()
	var error: String = ""
	mision.registrar_derrotado(&"j1")
	if not "canon_rafaga" in mision.armas_halladas:
		error = "derrotar a j1 no suelta el cañón de ráfaga"
	mision.secreto_encontrado(&"secreto_prueba", {})
	if error.is_empty() and not "pulso_rebote" in mision.armas_halladas:
		error = "el primer secreto de m1 no guarda el pulso de rebote"
	var p: Dictionary = Progreso.nuevo()
	Progreso.registrar(p, {"mision": "m1", "modo": "campana", "completada": false, "armas_halladas": mision.armas_halladas,
		"derrotados": []})
	if error.is_empty() and not "pulso_rebote" in (p["armas"] as Array):
		error = "las armas halladas no se guardan aunque la misión falle"
	Base.cerrar(arbol, mision)
	return error


func test_desbloqueos_y_equipar(_arbol: SceneTree) -> String:
	var p: Dictionary = Progreso.nuevo()
	if Progreso.arma_equipada(p, &"primaria") != &"laser_estandar" or Progreso.arma_equipada(p, &"secundaria") != &"misil_estandar":
		return "no empieza con las armas de serie"
	if Progreso.equipar_arma(p, &"canon_nova"):
		return "equipa un arma que no tiene"
	Progreso.registrar_derrotados(p, ["j6"])
	Progreso.actualizar_naves(p)
	if not &"canon_nova" in Progreso.armas_desbloqueadas(p):
		return "derrotar a j6 no da el cañón nova"
	if not Progreso.equipar_arma(p, &"canon_nova") or Progreso.arma_equipada(p, &"primaria") != &"canon_nova":
		return "no equipa la primaria"
	# Una secundaria no ocupa la ranura primaria.
	p["creditos"] = 5000
	if not Progreso.comprar_arma(p, &"misil_enjambre", true):
		return "no compra con créditos"
	if Progreso.arma_equipada(p, &"primaria") != &"canon_nova" or Progreso.arma_equipada(p, &"secundaria") != &"misil_enjambre":
		return "comprar una secundaria cambia la primaria"
	if int(p["creditos"]) != 5000 - int(DatosRareza.arma(&"misil_enjambre")["precio"]):
		return "no cobra el precio"
	if Progreso.comprar_arma(p, &"misil_enjambre"):
		return "cobra dos veces la misma arma"
	return ""


func test_migracion_v4(_arbol: SceneTree) -> String:
	var ruta: String = "user://pruebas/v3_armas.save"
	DirAccess.make_dir_recursive_absolute(ruta.get_base_dir())
	var v3: Dictionary = {"version": 3, "ajustes": {}, "progreso": {"creditos": 10, "derrotados": ["j1"],
		"arma_primaria": "no_existe", "piloto": "fantasma"}}
	var archivo: FileAccess = FileAccess.open(ruta, FileAccess.WRITE)
	archivo.store_string(JSON.stringify(v3))
	archivo.close()
	var leidos: Dictionary = Guardado.leer(ruta)
	DirAccess.remove_absolute(ruta)
	var p: Dictionary = leidos["progreso"]
	if int(leidos["version"]) != Guardado.VERSION or Guardado.VERSION < 4:
		return "no sube a v4"
	if String(p["arma_primaria"]) != "laser_estandar" or String(p["piloto"]) != "mateo":
		return "no corrige arma o piloto inválidos"
	if not "canon_rafaga" in (p["armas"] as Array) or not "mateo" in (p["pilotos"] as Array):
		return "la migración no recalcula lo ya ganado: %s" % str(p["armas"])
	for clave: String in ["records_infinito", "records_asalto"]:
		if not p.get(clave) is Dictionary:
			return "falta %s" % clave
	return ""
