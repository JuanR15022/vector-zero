extends RefCounted
## Pruebas de Salud y Golpe: escudo primero, recarga tras espera, muerte, i-frames, esquiva solo de proyectiles.


func test_escudo_absorbe_y_recarga(_arbol: SceneTree) -> String:
	var salud: Salud = Salud.new()
	salud.configurar(100.0, 50.0, 3.0, 20.0)
	var recibido: float = salud.recibir(Golpe.new(30.0, Golpe.LASER))
	var error: String = ""
	if recibido != 30.0 or salud.escudo != 20.0 or salud.vida != 100.0:
		error = "el escudo no absorbe primero: escudo %f vida %f" % [salud.escudo, salud.vida]
	salud.recibir(Golpe.new(30.0, Golpe.LASER))
	if error.is_empty() and (salud.escudo != 0.0 or salud.vida != 90.0):
		error = "el sobrante no pasa a la vida: escudo %f vida %f" % [salud.escudo, salud.vida]
	salud.avanzar(2.0)
	if error.is_empty() and salud.escudo != 0.0:
		error = "el escudo recarga antes de la espera"
	salud.avanzar(1.5)
	if error.is_empty() and not is_equal_approx(salud.escudo, 10.0):
		error = "recarga incorrecta: %f" % salud.escudo
	salud.avanzar(10.0)
	if error.is_empty() and salud.escudo != 50.0:
		error = "el escudo pasa del máximo: %f" % salud.escudo
	salud.free()
	return error


func test_muerte_e_inmortal(_arbol: SceneTree) -> String:
	var salud: Salud = Salud.new()
	salud.configurar(20.0)
	var muertes: Array[int] = [0]
	salud.muerte.connect(func(_g: Golpe) -> void: muertes[0] += 1)
	salud.recibir(Golpe.new(50.0, Golpe.EXPLOSION))
	salud.recibir(Golpe.new(50.0, Golpe.EXPLOSION))
	var error: String = ""
	if salud.viva() or muertes[0] != 1:
		error = "muerte mal contada: %d" % muertes[0]
	var inmortal: Salud = Salud.new()
	inmortal.configurar(20.0)
	inmortal.inmortal = true
	inmortal.recibir(Golpe.new(500.0, Golpe.CHOQUE))
	if error.is_empty() and inmortal.vida != 1.0:
		error = "el inmortal baja de 1: %f" % inmortal.vida
	salud.free()
	inmortal.free()
	return error


func test_iframes_y_esquiva(_arbol: SceneTree) -> String:
	var salud: Salud = Salud.new()
	salud.configurar(100.0)
	salud.iframes = 0.5
	var error: String = ""
	if salud.recibir(Golpe.new(10.0, Golpe.CHOQUE)) != 0.0:
		error = "los i-frames no protegen"
	salud.avanzar(0.6)
	salud.esquiva = 0.3
	if error.is_empty() and salud.recibir(Golpe.new(10.0, Golpe.MISIL)) != 0.0:
		error = "la esquiva no evita misiles"
	if error.is_empty() and salud.recibir(Golpe.new(10.0, Golpe.EXPLOSION)) != 10.0:
		error = "la esquiva no debe evitar explosiones"
	var critico: Golpe = Golpe.new(5.0, Golpe.LASER)
	critico.critico = true
	salud.avanzar(0.5)
	if error.is_empty() and salud.recibir(critico) != 10.0:
		error = "el crítico no duplica"
	if error.is_empty() and salud.dano_total != 20.0:
		error = "daño total mal sumado: %f" % salud.dano_total
	salud.free()
	return error


func test_casco_golpeado_solo_si_llega_al_casco(_arbol: SceneTree) -> String:
	var salud: Salud = Salud.new()
	salud.configurar(100.0, 50.0, 3.0, 20.0)
	var avisos: Array[float] = []
	salud.casco_golpeado.connect(func(_g: Golpe, c: float) -> void: avisos.append(c))
	salud.recibir(Golpe.new(30.0, Golpe.EXPLOSION))
	var error: String = ""
	if not avisos.is_empty():
		error = "el escudo se comió el golpe: no hay daño de casco"
	salud.recibir(Golpe.new(40.0, Golpe.EXPLOSION))
	if error.is_empty() and (avisos.size() != 1 or not is_equal_approx(avisos[0], 20.0)):
		error = "debe avisar con los 20 puntos que llegaron al casco: %s" % str(avisos)
	salud.free()
	return error
