extends RefCounted
## Pruebas de objetivos (principal y opcional con tiempo), programador de oleadas, secretos (zona y contenedor),
## blancos fijos (protección, fuego enemigo) y Núcleos de Datos.


func test_objetivos_principal_y_opcional(_arbol: SceneTree) -> String:
	var objetivos: Objetivos = Objetivos.new()
	objetivos.configurar([
		{"id": &"balizas", "texto": "M1_OBJ_BALIZAS", "blancos": [&"b1", &"b2"]},
		{"id": &"extra", "texto": "M1_OBJ_EXTRACTORES", "blancos": [&"e1"], "opcional": true, "limite": 10.0},
	])
	var cumplidos: Array[StringName] = []
	var fallados: Array[StringName] = []
	objetivos.cumplido.connect(func(id: StringName, _opcional: bool) -> void: cumplidos.append(id))
	objetivos.fallado.connect(func(id: StringName) -> void: fallados.append(id))
	objetivos.blanco_destruido(&"b1")
	if objetivos.principal_cumplido() or not cumplidos.is_empty():
		return "el principal se cumple con 1 de 2"
	if not "1/2" in objetivos.texto():
		return "el HUD no cuenta el progreso: %s" % objetivos.texto()
	objetivos.blanco_destruido(&"b1")
	objetivos.blanco_destruido(&"b2")
	if not objetivos.principal_cumplido() or cumplidos != ([&"balizas"] as Array[StringName]):
		return "el principal no se cumple: %s" % str(cumplidos)
	objetivos.avanzar(10.5)
	if fallados != ([&"extra"] as Array[StringName]):
		return "el opcional no falla al pasar su tiempo"
	objetivos.blanco_destruido(&"e1")
	if objetivos.cumplidos(true).size() != 0:
		return "un opcional fallado se puede cumplir después"
	return ""


func test_oleadas(_arbol: SceneTree) -> String:
	var oleadas: Oleadas = Oleadas.new()
	oleadas.configurar([
		{"cuando": &"inicio", "retraso": 1.0, "grupos": []},
		{"cuando": &"despejada", "grupos": []},
		{"cuando": &"tiempo", "t": 5.0, "grupos": []},
		{"cuando": &"evento", "evento": &"baliza_1", "grupos": []},
		{"d": 100.0, "grupos": []},
	])
	var salen: Array[Dictionary] = oleadas.avanzar(0.5, 0.0, 0.5, 0)
	if not salen.is_empty():
		return "sale antes de su retraso"
	salen = oleadas.avanzar(0.6, 0.0, 1.1, 0)
	if salen.size() != 1 or oleadas.lanzadas() != 1:
		return "la de inicio no sale tras el retraso"
	# "despejada" no sale en el mismo paso en que salió la anterior ni mientras queden vivos.
	if not oleadas.avanzar(0.1, 0.0, 1.2, 3).is_empty():
		return "despejada sale con enemigos vivos"
	if oleadas.avanzar(0.1, 0.0, 1.3, 0).size() != 1:
		return "despejada no sale al limpiar"
	if oleadas.avanzar(0.1, 0.0, 5.1, 2).size() != 1:
		return "la de tiempo no sale a los 5 s"
	if not oleadas.avanzar(0.1, 50.0, 5.2, 2).is_empty():
		return "sale una oleada antes de su evento o distancia"
	oleadas.evento(&"baliza_1")
	if oleadas.avanzar(0.1, 120.0, 5.3, 2).size() != 2 or not oleadas.todas_lanzadas():
		return "evento y distancia no disparan sus oleadas"
	return ""


func test_secretos_y_contenedor(arbol: SceneTree) -> String:
	var secretos: Secretos = Secretos.new()
	arbol.root.add_child(secretos)
	var encontrados: Array[StringName] = []
	secretos.encontrado.connect(func(id: StringName, _r: Dictionary) -> void: encontrados.append(id))
	var aglobal: Callable = func(local: Vector3) -> Vector3: return local + Vector3(1000, 0, 0)
	secretos.construir([
		{"id": &"cueva", "tipo": &"cueva", "en": Vector3(0, 0, 0), "ancho": 40.0, "alto": 30.0, "largo": 80.0},
		{"id": &"caja", "tipo": &"contenedor", "en": Vector3(0, 200, 0), "golpes": 3, "tamano": 6.0},
	], Basis.IDENTITY, aglobal)
	var error: String = ""
	secretos.vigilar(Vector3(1000, 0, 60))
	if not encontrados.is_empty():
		error = "la cueva se encuentra desde fuera"
	secretos.vigilar(Vector3(1002, 1, 5))
	secretos.vigilar(Vector3(1000, 0, 0))
	if error.is_empty() and encontrados != ([&"cueva"] as Array[StringName]):
		error = "la cueva no se encuentra (o cuenta dos veces): %s" % str(encontrados)
	var caja: BlancoFijo = secretos.blancos[&"caja"]
	for i: int in range(2):
		caja.salud.recibir(Golpe.new(1.0, Golpe.LASER))
	if error.is_empty() and encontrados.size() != 1:
		error = "el contenedor se abre antes de 3 impactos"
	var enemigo: Golpe = Golpe.new(10.0, Golpe.LASER)
	enemigo.bando = Capas.BANDO_ENEMIGO
	caja.salud.recibir(enemigo)
	if error.is_empty() and encontrados.size() != 1:
		error = "el fuego enemigo abre el contenedor"
	caja.salud.recibir(Golpe.new(1.0, Golpe.LASER))
	if error.is_empty() and encontrados != ([&"cueva", &"caja"] as Array[StringName]):
		error = "el contenedor no se abre al tercer impacto: %s" % str(encontrados)
	secretos.queue_free()
	return error


func test_blanco_protegido(arbol: SceneTree) -> String:
	var jaula: BlancoFijo = BlancoFijo.new()
	jaula.configurar({"id": &"jaula", "tipo": &"jaula", "vida": 50.0}, null)
	jaula.proteger(true)
	arbol.root.add_child(jaula)
	var destruidos: Array[int] = [0]
	jaula.destruido.connect(func(_b: BlancoFijo) -> void: destruidos[0] += 1)
	var error: String = ""
	jaula.salud.recibir(Golpe.new(100.0, Golpe.LASER))
	if destruidos[0] != 0 or jaula.atacable():
		error = "la jaula protegida se rompe"
	jaula.proteger(false)
	jaula.salud.recibir(Golpe.new(100.0, Golpe.LASER))
	if error.is_empty() and destruidos[0] != 1:
		error = "la jaula sin escolta no se rompe"
	if error.is_empty() and (jaula.activo() or jaula.collision_layer != 0):
		error = "la jaula destruida sigue activa o sólida"
	return error


func test_nucleo(arbol: SceneTree) -> String:
	var nucleo: Coleccionable = Coleccionable.new()
	nucleo.indice = 3
	arbol.root.add_child(nucleo)
	nucleo.global_position = Vector3(0, 0, -100)
	var error: String = ""
	if nucleo.intentar(Vector3(0, 0, -100 + Coleccionable.RADIO + 1.0)):
		error = "se recoge desde lejos"
	if error.is_empty() and not nucleo.intentar(Vector3(0, 2, -98)):
		error = "no se recoge al pasar encima"
	if error.is_empty() and nucleo.intentar(Vector3(0, 0, -100)):
		error = "se recoge dos veces"
	nucleo.queue_free()
	return error


func test_reintento_no_repite_oleadas_derrotadas(arbol: SceneTree) -> String:
	var mision: Mision = preload("res://tests/test_enemigos.gd").crear_mision(arbol)
	var oleadas: Oleadas = Oleadas.new()
	oleadas.configurar([{"cuando": &"inicio", "grupos": []}, {"cuando": &"tiempo", "t": 5.0, "grupos": []},
		{"cuando": &"evento", "evento": &"b1", "grupos": []}])
	var salen: Array[Dictionary] = oleadas.avanzar(0.1, 0.0, 6.0, 0)
	var error: String = ""
	if salen.size() != 2 or int(salen[0]["_indice"]) != 0 or int(salen[1]["_indice"]) != 1:
		error = "las oleadas entregadas no llevan su índice"
	var lejos: Transform3D = Transform3D(Basis.IDENTITY, mision.nave.global_position + Vector3(0, 400, -300))
	oleadas.actual = 0
	var muerto: Enemigo = mision.crear_enemigo(&"caza", lejos, 0)
	oleadas.anotar(muerto)
	oleadas.actual = 1
	var vivo: Enemigo = mision.crear_enemigo(&"caza", lejos.translated(Vector3(30, 0, 0)), 0)
	oleadas.anotar(vivo)
	oleadas.evento(&"b1")
	muerto.salud.recibir(preload("res://tests/test_enemigos.gd").golpe(1000.0))
	oleadas.marcar_superadas()
	oleadas.reintentar()
	if error.is_empty() and oleadas.superadas() != 1:
		error = "no cuenta como superada la oleada derrotada (o cuenta la que tiene enemigos vivos)"
	salen = oleadas.avanzar(0.1, 0.0, 6.0, 0)
	var indices: Array[int] = []
	for oleada: Dictionary in salen:
		indices.append(int(oleada["_indice"]))
	if error.is_empty() and indices != ([1, 2] as Array[int]):
		error = "al reintentar deberían volver la de tiempo y la del evento ya ocurrido, no la derrotada: %s" % str(indices)
	# Otra caída: la de evento ya salió y no vuelve (su blanco sigue destruido); la de tiempo sí.
	oleadas.marcar_superadas()
	oleadas.reintentar()
	salen = oleadas.avanzar(0.1, 0.0, 6.0, 0)
	if error.is_empty() and (salen.size() != 1 or int(salen[0]["_indice"]) != 1):
		error = "una oleada de evento ya lanzada vuelve a salir al reintentar"
	preload("res://tests/test_enemigos.gd").cerrar(arbol, mision)
	return error


func test_oleada_evento_no_derrotada_vuelve_al_reintentar(arbol: SceneTree) -> String:
	var mision: Mision = preload("res://tests/test_enemigos.gd").crear_mision(arbol)
	var oleadas: Oleadas = Oleadas.new()
	oleadas.configurar([{"cuando": &"evento", "evento": &"b1", "grupos": [{"tipo": &"caza", "cantidad": 2}]}])
	oleadas.evento(&"b1")
	var salen: Array[Dictionary] = oleadas.avanzar(0.1, 0.0, 1.0, 0)
	var error: String = ""
	if salen.size() != 1:
		error = "no salió la oleada por evento"
	var lejos: Transform3D = Transform3D(Basis.IDENTITY, mision.nave.global_position + Vector3(0, 400, -300))
	oleadas.actual = 0
	var vivo: Enemigo = mision.crear_enemigo(&"caza", lejos, 0)
	oleadas.anotar(vivo)
	var muerto: Enemigo = mision.crear_enemigo(&"caza", lejos.translated(Vector3(30, 0, 0)), 0)
	oleadas.anotar(muerto)
	muerto.salud.recibir(preload("res://tests/test_enemigos.gd").golpe(1000.0))
	# Dos caídas seguidas con la misma oleada a medias: vuelve siempre con 1 caza (el derribado no se descuenta dos veces).
	for intento: int in range(2):
		oleadas.marcar_superadas()
		oleadas.reintentar()
		var tras_reintento: Array[Dictionary] = oleadas.avanzar(0.1, 0.0, 1.0, 0)
		if error.is_empty() and tras_reintento.size() != 1:
			error = "la oleada por evento con enemigos vivos no volvió al reintentar (intento %d)" % intento
		elif error.is_empty():
			var grupos: Array = tras_reintento[0]["grupos"]
			if grupos.size() != 1 or int((grupos[0] as Dictionary)["cantidad"]) != 1:
				error = "la oleada a medias debería volver solo con el caza vivo (intento %d): %s" % [intento, str(grupos)]
		oleadas.actual = 0
		oleadas.anotar(mision.crear_enemigo(&"caza", lejos.translated(Vector3(0, 0, 40.0 * float(intento + 1))), 0))
	preload("res://tests/test_enemigos.gd").cerrar(arbol, mision)
	return error


## B-026: una zona con fin "oleadas" no se da por terminada al reaparecer (las oleadas vuelven a empezar, no quedan
## "todas lanzadas" con la zona vacía).
func test_fin_oleadas_no_se_completa_al_reaparecer(arbol: SceneTree) -> String:
	var Base: GDScript = preload("res://tests/test_enemigos.gd")
	var mision: Mision = Base.crear_mision(arbol, &"prueba")
	var arena: TramoArena = null
	for t: Tramo in mision.tramos:
		if t is TramoArena:
			arena = t as TramoArena
	var error: String = ""
	if arena == null or StringName(arena.datos.get("fin", &"")) != &"oleadas":
		error = "la escena de prueba no tiene zona con fin por oleadas"
	else:
		mision._iniciar_tramo(mision.tramos.find(arena), false)
		for i: int in range(arena.oleadas.lista.size()):
			arena.oleadas._estado[i] = Oleadas.LANZADA
		arena.de_oleada.clear()
		mision.nave.salud.recibir(Base.golpe(99999.0))
		mision._revivir = 0.0
		mision._physics_process(0.1)
		if arena.hecho or arena.oleadas.todas_lanzadas():
			error = "al reaparecer la zona con fin por oleadas se completa sola"
	Base.cerrar(arbol, mision)
	return error


## B-031: el cartel de arma encontrada no da "String formatting error" si la traducción no trae la plantilla (tr()
## devuelve la clave, p. ej. con el .translation sin reimportar), y la clave real sí lleva sus dos "%s".
func test_cartel_arma_hallada_sin_traduccion(_arbol: SceneTree) -> String:
	var sin_plantilla: String = Mision.texto_arma_hallada("HUD_ARMA_HALLADA", "Sable", "Épica")
	if not "Sable" in sin_plantilla or not "Épica" in sin_plantilla:
		return "sin plantilla el cartel pierde el nombre o la rareza: %s" % sin_plantilla
	if Mision.texto_arma_hallada("ARMA: %s (%s)", "Sable", "Épica") != "ARMA: Sable (Épica)":
		return "con plantilla no formatea bien"
	if TranslationServer.translate("HUD_ARMA_HALLADA").count("%s") != 2:
		return "la traducción de HUD_ARMA_HALLADA no trae sus dos %s"
	return ""


## B-029: el bot (QA) no compra un arma que no llega a su distancia de tiro a los blancos del objetivo (la escopeta):
## con ella no cumplía el objetivo de la zona de m6 y encadenaba muertes.
func test_bot_no_compra_arma_sin_alcance_para_objetivos(arbol: SceneTree) -> String:
	var Base: GDScript = preload("res://tests/test_enemigos.gd")
	var mision: Mision = Base.crear_mision(arbol)
	var ofertas: Array[Dictionary] = [
		{"tipo": &"arma", "id": &"escopeta_plasma", "precio": 850, "comprada": false},
		{"tipo": &"arma", "id": &"canon_rafaga", "precio": 420, "comprada": false},
	]
	var elegidas: Array[int] = ControlBot.elegir_compras(ofertas, 2000, mision.nave)
	Base.cerrar(arbol, mision)
	if float(DatosRareza.arma(&"escopeta_plasma").get("alcance", INF)) >= ControlBot.TIRO_FIJO:
		return ""
	if 0 in elegidas or not 1 in elegidas:
		return "el bot compra la escopeta (alcance corto) en vez del cañón de ráfaga: %s" % str(elegidas)
	return ""


## B-029: en una zona con fin "oleadas", al reaparecer no vuelve la oleada ya derrotada (antes se reconfiguraban todas);
## la que quedó a medias sí vuelve, solo con lo que seguía vivo, y la zona no se completa sola.
func test_fin_oleadas_reintento_no_repite_derrotada(arbol: SceneTree) -> String:
	var Base: GDScript = preload("res://tests/test_enemigos.gd")
	var mision: Mision = Base.crear_mision(arbol, &"prueba")
	var arena: TramoArena = null
	for t: Tramo in mision.tramos:
		if t is TramoArena:
			arena = t as TramoArena
	var error: String = ""
	if arena != null:
		mision._iniciar_tramo(mision.tramos.find(arena), false)
	if arena == null or StringName(arena.datos.get("fin", &"")) != &"oleadas" or arena.oleadas.lista.size() < 2:
		error = "la escena de prueba no tiene zona con fin por oleadas (y 2 oleadas)"
	else:
		# Oleada 0 (4 cazas) derrotada por completo; oleada 1 (3 torretas + 4 kamikazes) con una sola torreta viva.
		for i: int in range(2):
			arena.oleadas._estado[i] = Oleadas.LANZADA
			var oleada_i: Dictionary = (arena.oleadas.lista[i] as Dictionary).duplicate()
			oleada_i["_indice"] = i
			arena._aparecer(oleada_i)
			var perdonada: bool = i == 0
			for enemigo: Enemigo in arena.de_oleada.duplicate():
				if not is_instance_valid(enemigo) or not enemigo.vivo():
					continue
				if not perdonada and enemigo.tipo == &"torreta":
					perdonada = true
					# Queda viva a media vida: debe volver así, no entera.
					enemigo.salud.vida = enemigo.salud.vida_max * 0.5
					continue
				enemigo.salud.recibir(Base.golpe(99999.0))
		if arena.vivos_de_oleada() != 1:
			error = "preparación: debería quedar 1 enemigo vivo (hay %d)" % arena.vivos_de_oleada()
		mision.nave.salud.recibir(Base.golpe(99999.0))
		mision._revivir = 0.0
		mision._physics_process(0.1)
		if not error.is_empty():
			pass
		elif arena.hecho:
			error = "al reaparecer la zona con fin por oleadas se completa sola"
		elif arena.oleadas._estado[0] != Oleadas.LANZADA or arena.oleadas.superadas() != 1:
			error = "al reaparecer vuelve a salir la oleada ya derrotada"
		elif arena.oleadas._estado[1] == Oleadas.LANZADA:
			error = "la oleada que quedó a medias no vuelve a salir"
		else:
			var indices: Array[int] = []
			var grupos: Array = []
			var vuelve: Dictionary = {}
			for oleada: Dictionary in arena.oleadas.avanzar(5.0, 0.0, arena.tiempo, 0):
				indices.append(int(oleada["_indice"]))
				grupos = oleada["grupos"]
				vuelve = oleada
			if not 1 in indices or 0 in indices:
				error = "tras reaparecer debería salir solo la oleada a medias: %s" % str(indices)
			elif grupos.size() != 1 or StringName((grupos[0] as Dictionary)["tipo"]) != &"torreta" \
					or int((grupos[0] as Dictionary)["cantidad"]) != 1:
				error = "la oleada a medias debería volver solo con la torreta viva (sin los derribados): %s" % str(grupos)
			else:
				var antes: int = arena.de_oleada.size()
				arena._aparecer(vuelve)
				var torreta: Enemigo = arena.de_oleada[antes] if arena.de_oleada.size() > antes else null
				if torreta == null or not is_equal_approx(torreta.salud.vida, torreta.salud.vida_max * 0.5):
					error = "la torreta superviviente no vuelve con la vida que tenía (media)"
	Base.cerrar(arbol, mision)
	return error


## B-038: una oleada herida en un intento conserva ese daño aunque en el intento siguiente el jugador caiga antes de que
## vuelva a salir (antes el reintento la dejaba otra vez con la vida llena).
func test_oleada_herida_conserva_dano_sin_relanzarse(arbol: SceneTree) -> String:
	var Base: GDScript = preload("res://tests/test_enemigos.gd")
	var mision: Mision = Base.crear_mision(arbol)
	var oleadas: Oleadas = Oleadas.new()
	oleadas.configurar([{"cuando": &"tiempo", "t": 5.0, "grupos": [{"tipo": &"caza", "cantidad": 1}]}])
	var error: String = ""
	if oleadas.avanzar(0.1, 0.0, 6.0, 0).size() != 1:
		error = "no salió la oleada por tiempo"
	oleadas.actual = 0
	var lejos: Transform3D = Transform3D(Basis.IDENTITY, mision.nave.global_position + Vector3(0, 400, -300))
	var caza: Enemigo = mision.crear_enemigo(&"caza", lejos, 0)
	oleadas.anotar(caza)
	caza.salud.recibir(Base.golpe(caza.salud.vida_max * 0.5))
	# Intento 1: cae con el caza a media vida. Intento 2: cae antes de que la oleada vuelva a salir.
	oleadas.marcar_superadas()
	oleadas.reintentar()
	oleadas.marcar_superadas()
	oleadas.reintentar()
	var salen: Array[Dictionary] = oleadas.avanzar(0.1, 0.0, 6.0, 0)
	if error.is_empty() and salen.size() != 1:
		error = "la oleada no vuelve en el intento 3"
	elif error.is_empty():
		var salud: Dictionary = salen[0].get("_salud", {}) as Dictionary
		var vidas: Array = salud.get(&"caza", []) as Array
		if vidas.size() != 1 or not is_equal_approx(float(vidas[0]), 0.5):
			error = "el caza herido vuelve con la vida llena: %s" % str(salud)
	Base.cerrar(arbol, mision)
	return error


## v1.2: un objetivo opcional de cacería ("presa") se guarda con sus datos, no se anuncia en el HUD mientras no esté enlazado
## a una misión con jugador (bot, arcade) y no cuenta para el objetivo principal ni falla por tiempo si no tiene límite.
func test_objetivo_de_caceria_sin_enlazar(_arbol: SceneTree) -> String:
	var objetivos: Objetivos = Objetivos.new()
	objetivos.configurar([
		{"id": &"balizas", "texto": "M1_OBJ_BALIZAS", "blancos": [&"b1"]},
		{"id": &"caceria", "texto": "OBJ_CACERIA_NOVATO", "blancos": [&"presa"], "opcional": true,
			"presa": {"nivel": &"novato", "aparece": 55.0}},
	])
	if (objetivos.lista[1]["presa"] as Dictionary).get("nivel") != &"novato" or objetivos.lista[1]["caceria"] != null:
		return "el objetivo de cacería no guarda sus datos"
	if "CACER" in objetivos.texto().to_upper() or "FUGITIVO" in objetivos.texto().to_upper() or "COURIER" in objetivos.texto().to_upper():
		return "una cacería sin enlazar se anuncia en el HUD: %s" % objetivos.texto()
	objetivos.avanzar(500.0)
	if objetivos.lista[1]["estado"] != Objetivos.ACTIVO:
		return "una cacería sin límite falla por tiempo"
	objetivos.blanco_destruido(&"b1")
	if not objetivos.principal_cumplido():
		return "el objetivo principal depende de la cacería"
	return ""
