extends RefCounted
## Pruebas de Limites (zona libre): esfera y caja orientada, aviso, límite duro, peso del giro asistido y ejes de regreso.


func test_esfera(_arbol: SceneTree) -> String:
	var limites: Limites = Limites.new(Vector3(100, 0, 0), 300.0, 0.85, 1.35)
	if not is_equal_approx(limites.fraccion(Vector3(100, 0, -150)), 0.5):
		return "fracción mal: %f" % limites.fraccion(Vector3(100, 0, -150))
	if limites.en_aviso(Vector3(100, 0, -250)) or not limites.en_aviso(Vector3(100, 0, -256)):
		return "el aviso no empieza al 85 %"
	if limites.fuera_duro(Vector3(100, 0, -400)) or not limites.fuera_duro(Vector3(100, 0, -406)):
		return "el límite duro no está al 135 %"
	if limites.peso_asistencia(Vector3(100, 0, -299)) != 0.0:
		return "asiste dentro del radio"
	if not is_equal_approx(limites.peso_asistencia(Vector3(100, 0, -352.5)), 1.0):
		return "a medio camino del límite duro la asistencia no es total: %f" % limites.peso_asistencia(Vector3(100, 0, -352.5))
	return ""


func test_caja_orientada(_arbol: SceneTree) -> String:
	# Caja 1000 x 350 x 1000 girada 90° en Y: su eje x local queda en -z global.
	var base: Basis = Basis(Vector3.UP, PI * 0.5)
	var limites: Limites = Limites.de_caja(Vector3.ZERO, base, Vector3(1000, 350, 1000), 0.85, 1.3)
	if not is_equal_approx(limites.fraccion(Vector3(0, 175, 0)), 1.0):
		return "la altura de la caja no manda: %f" % limites.fraccion(Vector3(0, 175, 0))
	if not is_equal_approx(limites.fraccion(Vector3(0, 0, 250)), 0.5):
		return "fracción en la caja: %f" % limites.fraccion(Vector3(0, 0, 250))
	if limites.en_aviso(Vector3(400, 100, 400)) or not limites.en_aviso(Vector3(0, 160, 0)):
		return "aviso de la caja mal"
	if not limites.fuera_duro(Vector3(0, 230, 0)) or limites.fuera_duro(Vector3(640, 0, 0)):
		return "límite duro de la caja mal"
	return ""


func test_ejes_de_regreso(_arbol: SceneTree) -> String:
	var limites: Limites = Limites.new(Vector3.ZERO, 300.0)
	# Nave al norte mirando al norte (-Z): el centro queda detrás → giro a tope hacia un lado.
	var ejes: Vector2 = limites.ejes_regreso(Vector3(0, 0, -320), Basis.IDENTITY)
	if absf(ejes.x) < 0.99:
		return "de espaldas al centro no gira a tope: %s" % str(ejes)
	# Centro a la derecha (+X) y abajo: guiñada positiva y cabeceo negativo.
	ejes = limites.ejes_regreso(Vector3(-300, 100, 0), Basis(Vector3.UP, PI * 0.5))
	if ejes.y >= 0.0:
		return "con el centro abajo no baja el morro: %s" % str(ejes)
	ejes = limites.ejes_regreso(Vector3(-320, 0, 0), Basis.IDENTITY)
	if ejes.x <= 0.0:
		return "con el centro a la derecha no gira a la derecha: %s" % str(ejes)
	return ""
