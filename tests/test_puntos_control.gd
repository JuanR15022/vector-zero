extends RefCounted
## Pruebas de los puntos de control intermedios de los raíles largos (fase 7, datos "checkpoints" del tramo): al pasar
## uno, reaparecer devuelve la nave ahí (no al inicio del tramo), las oleadas anteriores no vuelven a salir y empezar el
## tramo de nuevo (no desde el checkpoint) lo olvida.


func test_reaparece_en_el_punto_de_control(arbol: SceneTree) -> String:
	var mision: Mision = Mision.new()
	mision.id_mision = &"prueba"
	mision.semilla = 1
	mision.con_hud = false
	mision.inmortal = true
	arbol.root.add_child(mision)
	var error: String = _comprobar(mision)
	mision.free()
	return error


## B-024: al reintentar contra un jefe, las partes que el jugador ya rompió siguen rotas (y conservan su puntaje); el
## núcleo vuelve entero. Volver a entrar al tramo (no desde el checkpoint) lo olvida.
func test_jefe_conserva_partes_rotas(arbol: SceneTree) -> String:
	var mision: Mision = Mision.new()
	mision.id_mision = &"jefe_j1"
	mision.semilla = 1
	mision.con_hud = false
	mision.inmortal = true
	arbol.root.add_child(mision)
	var error: String = _comprobar_jefe(mision)
	mision.free()
	return error


func _comprobar_jefe(mision: Mision) -> String:
	var arena: TramoArena = mision.tramo_actual as TramoArena
	if arena == null or arena.jefe == null:
		return "la arena de j1 no tiene jefe"
	var total: int = arena.jefe.partes_vivas().size()
	var rota: ParteJefe = null
	for parte: ParteJefe in arena.jefe.partes_vivas():
		if not parte.es_nucleo:
			rota = parte
			break
	var id: StringName = rota.id_parte
	var golpe: Golpe = Golpe.new(99999.0, Golpe.LASER, mision.nave, rota.global_position)
	golpe.bando = Capas.BANDO_JUGADOR
	rota.salud.recibir(golpe)
	var puntaje: int = mision.puntaje_jefe
	if puntaje < DatosPuntaje.PARTE_JEFE:
		return "romper una parte no suma puntaje de jefe"
	arena.revivir()
	var jefe: Jefe = arena.jefe
	if jefe.partes_vivas().size() != total - 1:
		return "al reintentar vuelven %d partes (esperado %d)" % [jefe.partes_vivas().size(), total - 1]
	for parte: ParteJefe in jefe.partes_vivas():
		if parte.id_parte == id:
			return "la parte rota (%s) vuelve entera" % id
	if jefe.nucleo() == null or not jefe.nucleo().vivo():
		return "el núcleo no vuelve"
	if mision.puntaje_jefe != puntaje:
		return "el reintento cambia el puntaje de jefe (%d -> %d)" % [puntaje, mision.puntaje_jefe]
	arena.iniciar(false)
	if arena.jefe.partes_vivas().size() != total:
		return "entrar de nuevo al tramo no olvida las partes rotas"
	return ""


func _comprobar(mision: Mision) -> String:
	var rail: TramoRail = mision.tramos[0] as TramoRail
	if rail == null:
		return "el primer tramo de la prueba no es de raíl"
	# Los datos son constantes: se usa una copia con un punto de control a 1000 m.
	rail.datos = rail.datos.duplicate(true)
	rail.datos["checkpoints"] = [1000.0]
	rail.iniciar(true)
	rail.distancia = 990.0
	rail.avanzar(0.0)
	if rail.punto_control != 0.0:
		return "se marca antes de llegar (%.0f)" % rail.punto_control
	rail.distancia = 1010.0
	rail.avanzar(0.0)
	if rail.punto_control != 1000.0:
		return "no se marca al pasarlo (%.0f)" % rail.punto_control
	rail.revivir()
	if absf(rail.distancia - 1000.0) > 0.01:
		return "reaparece a %.0f m, no en el punto de control" % rail.distancia
	var esperado: Vector3 = rail.marco(1000.0).origin
	if mision.nave.global_position.distance_to(esperado) > 30.0:
		return "la nave reaparece lejos del punto de control (%.0f m)" % mision.nave.global_position.distance_to(esperado)
	for oleada: Variant in rail.oleadas.lista:
		if float((oleada as Dictionary)["d"]) < 1000.0:
			return "vuelve a salir una oleada de antes del punto de control (d=%.0f)" % float((oleada as Dictionary)["d"])
	rail.iniciar(false)
	if rail.punto_control != 0.0 or rail.distancia != 0.0:
		return "empezar el tramo de nuevo no olvida el punto de control"
	return ""


func test_checkpoints_misiones_antes_de_decision(_arbol: SceneTree) -> String:
	for id: StringName in DatosCampana.ORDEN:
		var def: Dictionary = DatosCampana.definicion(id)
		var tramos: Array = def.get("tramos", [])
		for i: int in range(tramos.size()):
			var t_def: Dictionary = tramos[i] as Dictionary
			if StringName(t_def.get("tipo", &"")) != &"rail":
				continue
			var cps: Array = t_def.get("checkpoints", [])
			if cps.is_empty():
				continue
			var tramo: TramoRail = TramoRail.new()
			tramo.preparar(null, t_def, i, Transform3D.IDENTITY)
			for cp_var: Variant in cps:
				var cp: float = float(cp_var)
				if cp >= minf(tramo.d_decision, tramo.largo):
					tramo.free()
					return "%s tramo %d checkpoint %.1f >= limite %.1f" % [id, i, cp, minf(tramo.d_decision, tramo.largo)]
			tramo.free()
	return ""


## B-034: "Reiniciar punto de control" (pausa) durante los 1,5 s de derribo revive ya y apaga la cuenta pendiente: la nave
## no vuelve a reaparecer (reiniciando el tramo) segundos después.
func test_reiniciar_checkpoint_derribado_no_revive_dos_veces(arbol: SceneTree) -> String:
	var mision: Mision = Mision.new()
	mision.id_mision = &"jefe_j1"
	mision.semilla = 1
	mision.con_hud = false
	arbol.root.add_child(mision)
	var error: String = ""
	mision.nave.salud.recibir(preload("res://tests/test_enemigos.gd").golpe(99999.0))
	if mision._revivir < 0.0:
		error = "el derribo no programa la reaparición"
	mision._revivir_nave()
	if error.is_empty() and mision._revivir >= 0.0:
		error = "la cuenta de reaparición sigue corriendo tras reiniciar el punto de control"
	for _i: int in range(int(Mision.ESPERA_REVIVIR * 60.0) + 30):
		mision._physics_process(1.0 / 60.0)
	if error.is_empty() and mision.reinicios != 1:
		error = "la nave reapareció %d veces" % mision.reinicios
	mision.free()
	return error
