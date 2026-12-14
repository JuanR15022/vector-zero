extends RefCounted
## v1.5 · Continuidad de las escenas (B-055): ninguna nave atraviesa a otra y la cámara no se mete dentro de una nave.
## Lo mide tests/revision_cine.gd con la Cinematica real, plano a plano. Los hologramas (aros y esferas huecos de la mesa
## del puente) y las cunas de la escena poscréditos no son cascos: se dejan fuera.

const Revision: GDScript = preload("res://tests/revision_cine.gd")
const HUECOS: Array[String] = ["holo_", "cuna_"]
## Por debajo de esto es un roce de cajas (alas que se cruzan sin tocarse), no una nave dentro de otra.
const MINIMO: float = 0.03


static func _hueco(id_actor: String) -> bool:
	for prefijo: String in HUECOS:
		if id_actor.begins_with(prefijo):
			return true
	return false


func test_ninguna_nave_atraviesa_a_otra(arbol: SceneTree) -> String:
	var lista: Array = [] as Array
	for id: StringName in DatosCinematicas.ORDEN_TODAS:
		lista.append([id, false])
	lista.append([&"poscreditos", true])
	var error: String = ""
	# Con cada nave del jugador: el Albatros de las escenas sale con la silueta de la nave elegida (unas son más grandes).
	var elegida: StringName = Juego.nave_elegida
	for nave_id: StringName in DatosNaves.FICHAS:
		Juego.nave_elegida = nave_id
		for par: Array in lista:
			var hallazgos: Array = Revision.call(&"revisar", arbol, par[0], par[1])
			for h: Dictionary in hallazgos:
				if _hueco(String(h["a"])) or _hueco(String(h["b"])) or float(h["fraccion"]) < MINIMO:
					continue
				error = "%s plano %d (nave %s): %s y %s se atraviesan de %.1f a %.1f s (hasta %d %%)" % [h["cine"], h["plano"], nave_id,
					h["a"], h["b"], h["desde"], h["hasta"], int(roundf(float(h["fraccion"]) * 100.0))]
				break
			if not error.is_empty():
				break
		if not error.is_empty():
			break
	Juego.nave_elegida = elegida
	Sonido.parar_musica(0.0)
	return error


## La revisión detecta lo que tiene que detectar: dos cajas una dentro de otra dan solape; separadas, no.
func test_la_revision_detecta_solapes(_arbol: SceneTree) -> String:
	var caja: AABB = AABB(Vector3(-2.0, -1.0, -4.0), Vector3(4.0, 2.0, 8.0))
	var junto: float = Revision.call(&"_penetracion", Transform3D.IDENTITY, caja, Transform3D(Basis.IDENTITY, Vector3(0.5, 0.0, 1.0)), caja)
	var lejos: float = Revision.call(&"_penetracion", Transform3D.IDENTITY, caja, Transform3D(Basis.IDENTITY, Vector3(9.0, 0.0, 0.0)), caja)
	if junto < 0.3:
		return "dos cajas casi superpuestas deben dar un solape grande (dio %.2f)" % junto
	if lejos > 0.0:
		return "dos cajas separadas no deben dar solape (dio %.2f)" % lejos
	return ""
