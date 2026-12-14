extends RefCounted
## v1.5 · Revisión geométrica de las escenas (naves que se atraviesan, cámara dentro de un actor). La usan
## tests/test_cine_continuidad.gd y tools/analizar_cine.gd. Recorre cada plano con la Cinematica real (modo manual) y
## mide, muestra a muestra, cuánto se mete la caja de un actor en la de otro.
## Las cajas son las de las mallas (sin la estela) encogidas a ENCOGER: una nave "atraviesa" a otra cuando el interior de
## su casco entra en el interior del otro, no cuando se rozan las alas.

const MUESTRAS_POR_S: float = 15.0
const ENCOGER: float = 0.7
const REJILLA: int = 5


## Hallazgos de una escena: [{cine, plano, a, b, desde, hasta, fraccion}] (a/b = ids de actor; b = "CAMARA" si es la cámara
## la que entra en `a`). `fraccion` = máximo de puntos de la caja menor dentro de la otra (0..1).
static func revisar(arbol: SceneTree, id: StringName, completa: bool = false) -> Array[Dictionary]:
	var hallazgos: Array[Dictionary] = []
	var cine: Cinematica = Cinematica.new()
	cine.forzar_reproduccion = true
	cine.modo_manual = true
	cine.completa = completa
	if not cine.configurar(id, false):
		cine.free()
		return hallazgos
	arbol.root.add_child(cine)
	var inicio: float = 0.0
	for i: int in range(cine._planos.size()):
		var plano: Dictionary = cine._planos[i]
		var dur: float = maxf(float(plano.get("duracion", 1.0)), 0.1)
		var defs: Array = plano.get("actores", []) as Array
		var pasos: int = maxi(8, int(dur * MUESTRAS_POR_S))
		var abiertos: Dictionary = {}
		var cajas: Array[AABB] = []
		for k: int in range(pasos + 1):
			var t_local: float = clampf(dur * float(k) / float(pasos), 0.001, dur - 0.001)
			cine.ir_a_tiempo(inicio + t_local)
			if cajas.is_empty():
				for entrada: Dictionary in cine._actores:
					cajas.append(_caja(entrada["nodo"] as Node3D))
			var n: int = mini(cine._actores.size(), defs.size())
			for a: int in range(n):
				var nodo_a: Node3D = cine._actores[a]["nodo"]
				if cajas[a].size == Vector3.ZERO:
					continue
				var id_a: String = String((defs[a] as Dictionary).get("id", "actor_%d" % a))
				if cine._camara != null and _dentro(nodo_a.global_transform, cajas[a], cine._camara.global_position, 1.0):
					_anotar(abiertos, hallazgos, String(id), i, id_a, "CAMARA", t_local, 1.0)
				for b: int in range(a + 1, n):
					if cajas[b].size == Vector3.ZERO:
						continue
					var nodo_b: Node3D = cine._actores[b]["nodo"]
					var fraccion: float = maxf(_penetracion(nodo_a.global_transform, cajas[a], nodo_b.global_transform, cajas[b]),
						_penetracion(nodo_b.global_transform, cajas[b], nodo_a.global_transform, cajas[a]))
					if fraccion > 0.0:
						_anotar(abiertos, hallazgos, String(id), i, id_a, String((defs[b] as Dictionary).get("id", "actor_%d" % b)), t_local, fraccion)
		inicio += dur
	arbol.root.remove_child(cine)
	cine.free()
	return hallazgos


static func _anotar(abiertos: Dictionary, hallazgos: Array[Dictionary], cine_id: String, plano: int, a: String, b: String, t: float,
		fraccion: float) -> void:
	var clave: String = "%d|%s|%s" % [plano, a, b]
	if abiertos.has(clave):
		var h: Dictionary = abiertos[clave]
		h["hasta"] = t
		h["fraccion"] = maxf(float(h["fraccion"]), fraccion)
		return
	var nuevo: Dictionary = {"cine": cine_id, "plano": plano + 1, "a": a, "b": b, "desde": t, "hasta": t, "fraccion": fraccion}
	abiertos[clave] = nuevo
	hallazgos.append(nuevo)


## Caja local (en el espacio del nodo) de sus mallas, sin la estela del motor (cono añadido por la Cinematica).
static func _caja(raiz: Node3D) -> AABB:
	var caja: AABB = AABB()
	var primera: bool = true
	for nodo: Node in raiz.find_children("*", "MeshInstance3D", true, false):
		var malla: MeshInstance3D = nodo as MeshInstance3D
		if malla.mesh == null or not malla.visible:
			continue
		var cono: CylinderMesh = malla.mesh as CylinderMesh
		if cono != null and cono.top_radius < 0.1 and cono.height > 5.0:
			continue
		var local: AABB = (raiz.global_transform.affine_inverse() * malla.global_transform) * malla.get_aabb()
		caja = local if primera else caja.merge(local)
		primera = false
	return caja


static func _encogida(caja: AABB, factor: float) -> AABB:
	var centro: Vector3 = caja.get_center()
	var medio: Vector3 = caja.size * 0.5 * factor
	return AABB(centro - medio, medio * 2.0)


static func _dentro(xf: Transform3D, caja: AABB, punto_mundo: Vector3, factor: float) -> bool:
	return _encogida(caja, factor).has_point(xf.affine_inverse() * punto_mundo)


## Fracción de una rejilla de puntos del interior de A que cae en el interior de B.
static func _penetracion(xf_a: Transform3D, caja_a: AABB, xf_b: Transform3D, caja_b: AABB) -> float:
	var a: AABB = _encogida(caja_a, ENCOGER)
	var b: AABB = _encogida(caja_b, ENCOGER)
	var a_en_b: Transform3D = xf_b.affine_inverse() * xf_a
	var dentro: int = 0
	for ix: int in range(REJILLA):
		for iy: int in range(REJILLA):
			for iz: int in range(REJILLA):
				var u: Vector3 = Vector3(float(ix), float(iy), float(iz)) / float(REJILLA - 1)
				if b.has_point(a_en_b * (a.position + a.size * u)):
					dentro += 1
	return float(dentro) / float(REJILLA * REJILLA * REJILLA)
