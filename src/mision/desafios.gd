class_name Desafios
extends Node3D
## Desafíos de Zona de Vuelo Libre (GDD §10.2; datos en DatosDesafios), solo en vuelo libre:
##  - Circuito de Anillos: cruzar el anillo 1 arranca el reloj; hay que cruzar los demás en orden antes de que se acabe
##    (si se acaba, vuelve al anillo 1). Se cruza un anillo cuando el recorrido de la nave en el tick pasa a menos de
##    `radio_anillo` m de su centro. Solo se ven el siguiente y unos pocos más.
##  - Cacería de Balizas: 6 balizas destructibles (BlancoFijo); la más cercana emite un pulso sonoro si la nave anda cerca.
##  - Cacería de Presas (v1.2): a los DatosPresas.DESAFIO["inicio"] s sale la primera de 3 presas que HUYEN (novato, medio, as;
##    Caceria); hay que derribarlas antes de que escapen. Si una escapa se empieza de nuevo (3 intentos). Récord: tiempo total.
##    No se lanza con el bot de QA.
## La misión llama `avanzar(delta, posicion)` cada tick. Al superar uno emite `completado(id)` (una vez por partida).

signal completado(id: StringName)

var mision: Mision = null
var id_mision: StringName = &""
## Anillos en coordenadas globales y el siguiente que hay que cruzar (0 = el reloj aún no corre).
var anillos: Array[Vector3] = []
var siguiente: int = 0
var reloj: float = 0.0
var tiempo_limite: float = 0.0
var balizas: Dictionary = {}
var hechos: Array[StringName] = []
var _dibujos: Array[MeshInstance3D] = []
var _previa: Vector3 = Vector3.INF
var _pulso: float = 0.0
## Cacería de Presas: la presa en curso, cuántas van derribadas, segundos totales de la cacería (récord), intentos usados y
## los segundos que faltan para la siguiente salida (o para el primer intento).
var caceria: Caceria = null
var caceria_etapa: int = 0
var caceria_tiempo: float = 0.0
var caceria_intentos: int = 0
var caceria_espera: float = 0.0
var caceria_record_nuevo: bool = false
var _caceria_activa: bool = false


## `aglobal`: Callable(Vector3 local de la zona) -> Vector3 global; `base`: orientación de la zona.
func construir(mision_id: StringName, duenia: Mision, _base: Basis, aglobal: Callable) -> void:
	id_mision = mision_id
	mision = duenia
	var datos: Dictionary = DatosDesafios.de(mision_id)
	if datos.has("anillos"):
		var def: Dictionary = datos["anillos"]
		tiempo_limite = float(def["tiempo"])
		for local: Vector3 in def["puntos"]:
			anillos.append(aglobal.call(local))
		_crear_anillos()
	if datos.has("balizas"):
		var k: int = 0
		for local: Vector3 in (datos["balizas"] as Dictionary)["puntos"]:
			k += 1
			var baliza: BlancoFijo = BlancoFijo.new()
			var id: StringName = StringName("baliza_desafio_%d" % k)
			baliza.configurar({"id": id, "tipo": &"baliza", "vida": float(DatosDesafios.GENERAL["baliza_vida"]),
				"tamano": float(DatosDesafios.GENERAL["baliza_tamano"])}, mision)
			baliza.name = "BalizaDesafio_%d" % k
			add_child(baliza)
			baliza.global_position = aglobal.call(local)
			baliza.destruido.connect(_baliza_destruida)
			balizas[id] = baliza
	_actualizar_dibujos()
	# Cacería de Presas: solo en vuelo libre y con jugador (el bot de QA no la lanza).
	if mision != null and mision.modo_juego == &"vuelo_libre" and not (mision.control is ControlBot):
		_caceria_activa = true
		caceria_espera = float(DatosPresas.DESAFIO["inicio"])


## Zonas que las rocas al azar no pueden tapar (x, y, z, radio), en coordenadas globales.
static func reservas(mision_id: StringName, aglobal: Callable) -> Array[Vector4]:
	var lista: Array[Vector4] = []
	var datos: Dictionary = DatosDesafios.de(mision_id)
	var radio_res: float = float(DatosDesafios.GENERAL["reserva_radio"])
	for clave: String in ["anillos", "balizas"]:
		if not datos.has(clave):
			continue
		for local: Vector3 in (datos[clave] as Dictionary)["puntos"]:
			var p: Vector3 = aglobal.call(local)
			lista.append(Vector4(p.x, p.y, p.z, radio_res))
	return lista


func reiniciar_traza() -> void:
	_previa = Vector3.INF


func _crear_anillos() -> void:
	var radio: float = float(DatosDesafios.GENERAL["radio_anillo"])
	var malla: TorusMesh = TorusMesh.new()
	malla.inner_radius = radio - 1.2
	malla.outer_radius = radio
	for i: int in range(anillos.size()):
		var dibujo: MeshInstance3D = MeshInstance3D.new()
		dibujo.mesh = malla
		dibujo.material_override = Materiales.obtener(&"aviso")
		dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dibujo)
		# El anillo mira hacia el siguiente (el toro de Godot está en el plano XZ: se gira para que su eje sea -Z).
		var hacia: Vector3 = anillos[(i + 1) % anillos.size()] - anillos[i]
		dibujo.global_transform = Transform3D(Util3D.mirando(hacia) * Basis(Vector3.RIGHT, PI * 0.5), anillos[i])
		_dibujos.append(dibujo)


func _actualizar_dibujos() -> void:
	var visibles: int = int(DatosDesafios.GENERAL["anillos_visibles"])
	for i: int in range(_dibujos.size()):
		var hecho: bool = &"anillos" in hechos
		_dibujos[i].visible = not hecho and i >= siguiente and i < siguiente + visibles


func _anillos_corriendo() -> bool:
	return siguiente > 0 and not &"anillos" in hechos


## ¿Hay un desafío en curso con texto en el HUD? (circuito de anillos con el reloj corriendo o cacería con una presa fuera).
func corriendo() -> bool:
	return _anillos_corriendo() or caceria_en_curso()


func caceria_en_curso() -> bool:
	return caceria != null and caceria.activa() and not &"caceria" in hechos


func avanzar(delta: float, posicion: Vector3) -> void:
	var previa: Vector3 = _previa if _previa != Vector3.INF else posicion
	_previa = posicion
	if not anillos.is_empty() and not &"anillos" in hechos:
		if _anillos_corriendo():
			reloj -= delta
			if reloj <= 0.0:
				siguiente = 0
				mision.cartel(tr("HUD_DESAFIO_TIEMPO"))
				_actualizar_dibujos()
		var radio: float = float(DatosDesafios.GENERAL["radio_anillo"])
		if Mision.segmento_distancia(anillos[siguiente], previa, posicion) <= radio:
			cruzar()
	_avanzar_caceria(delta)
	_pulso -= delta
	if _pulso <= 0.0 and not balizas.is_empty():
		_pulso = float(DatosDesafios.GENERAL["pulso"])
		var cercana: BlancoFijo = baliza_cercana(posicion)
		if cercana != null and cercana.global_position.distance_to(posicion) <= float(DatosDesafios.GENERAL["pulso_alcance"]):
			Sonido.efecto(&"secreto", cercana.global_position)


## Cacería de Presas (público para las pruebas): espera, lanza la presa de la etapa en curso y cuenta el tiempo.
func _avanzar_caceria(delta: float) -> void:
	if not _caceria_activa or &"caceria" in hechos:
		return
	var conf: Dictionary = DatosPresas.DESAFIO
	if caceria == null or caceria.estado == Caceria.ESPERA:
		if caceria_intentos >= int(conf["intentos"]):
			return
		caceria_espera -= delta
		if caceria_espera <= 0.0:
			_lanzar_presa()
		return
	if caceria.estado == Caceria.ACTIVA:
		caceria.avanzar(delta)
		caceria_tiempo += delta


## Sale la presa de la etapa en curso (la primera etapa abre un intento).
func _lanzar_presa() -> void:
	var etapas: Array = DatosPresas.DESAFIO["etapas"]
	if caceria_etapa == 0 and caceria == null:
		caceria_intentos += 1
		caceria_tiempo = 0.0
	var etapa: Dictionary = etapas[caceria_etapa]
	var arena: TramoArena = mision.tramo_actual as TramoArena
	var nueva: Caceria = Caceria.new()
	# El desafío paga su propio premio al completarse (150 cr): cada presa solo da el bono de puntaje.
	nueva.configurar(mision, arena, StringName(etapa["nivel"]), {"tiempo": float(etapa["tiempo"]), "creditos": 0})
	if not nueva.puede_lanzarse():
		caceria_espera = 2.0
		return
	nueva.derribada.connect(_presa_derribada)
	nueva.escapada.connect(_presa_escapada)
	nueva.perdida.connect(_presa_perdida)
	caceria = nueva
	if caceria_etapa == 0:
		mision.cartel(TranslationServer.translate("HUD_DESAFIO_CACERIA_INICIO") % [caceria_intentos, int(DatosPresas.DESAFIO["intentos"])])
	nueva.lanzar()


func _presa_derribada(_presa: EnemigoCaza) -> void:
	caceria_etapa += 1
	var etapas: Array = DatosPresas.DESAFIO["etapas"]
	if caceria_etapa >= etapas.size():
		caceria_record_nuevo = Caceria.registrar_record(id_mision, caceria_tiempo)
		var texto: String = TranslationServer.translate("HUD_DESAFIO_CACERIA_RECORD") if caceria_record_nuevo 			else TranslationServer.translate("HUD_DESAFIO_CACERIA_TIEMPO")
		mision.cartel(texto % Caceria.formato_tiempo(caceria_tiempo))
		_completar(&"caceria")
		return
	caceria.estado = Caceria.ESPERA
	caceria_espera = float(DatosPresas.DESAFIO["entre_presas"])


func _presa_escapada(_presa: EnemigoCaza) -> void:
	_reiniciar_caceria()


func _presa_perdida() -> void:
	_reiniciar_caceria()


## Una presa escapó (o la retiraron): se empieza de nuevo desde la primera tras una pausa, si quedan intentos.
func _reiniciar_caceria() -> void:
	caceria_etapa = 0
	caceria = null
	caceria_espera = float(DatosPresas.DESAFIO["espera_reintento"])
	if caceria_intentos >= int(DatosPresas.DESAFIO["intentos"]):
		mision.cartel(TranslationServer.translate("HUD_DESAFIO_CACERIA_FIN"))


## Cruza el anillo pendiente (lo llama avanzar; público para las pruebas).
func cruzar() -> void:
	if siguiente == 0:
		reloj = tiempo_limite
		mision.cartel(tr("HUD_DESAFIO_ANILLOS") % [1, anillos.size()])
	siguiente += 1
	Sonido.efecto(&"checkpoint", anillos[siguiente - 1])
	if siguiente >= anillos.size():
		_completar(&"anillos")
	_actualizar_dibujos()


func baliza_cercana(posicion: Vector3) -> BlancoFijo:
	var mejor: BlancoFijo = null
	var distancia: float = INF
	for valor: Variant in balizas.values():
		var baliza: BlancoFijo = valor as BlancoFijo
		if not is_instance_valid(baliza) or not baliza.activo():
			continue
		var d: float = baliza.global_position.distance_to(posicion)
		if d < distancia:
			distancia = d
			mejor = baliza
	return mejor


func balizas_restantes() -> int:
	var n: int = 0
	for valor: Variant in balizas.values():
		if is_instance_valid(valor) and (valor as BlancoFijo).activo():
			n += 1
	return n


func _baliza_destruida(baliza: BlancoFijo) -> void:
	balizas.erase(baliza.id)
	var total: int = (DatosDesafios.de(id_mision).get("balizas", {"puntos": []}) as Dictionary)["puntos"].size()
	mision.cartel(tr("HUD_DESAFIO_BALIZAS") % [total - balizas.size(), total])
	if balizas.is_empty():
		_completar(&"balizas")


func _completar(id: StringName) -> void:
	if id in hechos:
		return
	hechos.append(id)
	completado.emit(id)


## Texto del HUD del desafío en curso ("" si no hay).
func texto_hud() -> String:
	if _anillos_corriendo():
		return tr("HUD_DESAFIO_RELOJ") % [siguiente, anillos.size(), ceili(reloj)]
	if caceria_en_curso():
		return tr("HUD_DESAFIO_CACERIA_HUD") % [caceria_etapa + 1, (DatosPresas.DESAFIO["etapas"] as Array).size(),
			tr("PRESA_NIVEL_" + String(caceria.nivel).to_upper()), ceili(caceria.restante())]
	return ""
