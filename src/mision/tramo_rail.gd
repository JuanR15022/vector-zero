class_name TramoRail
extends Tramo
## Tramo guiado: un Path3D (Curve3D) construido desde los puntos de datos, que el carril recorre a la velocidad del tramo
## (turbo/freno la escalan). Oleadas por distancia. BIFURCACIÓN opcional: antes del punto de separación hay dos portales
## (izquierdo/derecho); según el lado del corredor por el que pase la nave se sigue una rama u otra, y ambas se reúnen
## después en un tramo común. Las dos alternativas comparten exactamente el tramo previo a la separación y el posterior a
## la reunión (tangentes forzadas en esas juntas), así que cambiar de curva no da saltos.

## Distancia antes del punto de separación a la que se decide la rama (donde están los portales).
const MARGEN_DECISION: float = 40.0
## Separación lateral de los portales respecto al eje (m).
const PORTAL_LADO: float = 10.0
const PORTAL_RADIO: float = 7.0
## Distancia antes de la decisión a la que el HUD avisa de la bifurcación.
const AVISO_BIFURCACION: float = 450.0
## Corredor libre alrededor del camino (medio ancho 22 m + nave) al colocar rocas de fuera.
const CORREDOR: float = 32.0
const MUESTRA: float = 15.0
const LOOKAHEAD: float = 20.0

var alternativas: Array[Curve3D] = []
var ramas: Array = []
var curva: Curve3D
var largo: float = 0.0
var distancia: float = 0.0
var eleccion: int = 0
var elegida: bool = true
var d_separacion: float = INF
var d_decision: float = INF
var d_union: PackedFloat32Array = PackedFloat32Array()
var _muestras: Array[PackedVector3Array] = []
## Caja que envuelve todas las alternativas + el corredor.
var _caja: AABB = AABB()
var _oleadas_rama: Oleadas = Oleadas.new()
## Generador del mundo de la misión (fase 4A; null en la escena de prueba): sus piezas las dibuja CampoAsteroides.
var generador: GeneradorMundo = null
## Punto de control intermedio alcanzado (m desde el inicio; 0 = inicio del tramo). Datos: "checkpoints" [d, ...] en el
## tronco (antes de la bifurcación): en los raíles largos de la fase 7 reaparecer al inicio costaba hasta 2,5 min.
var punto_control: float = 0.0

## v1.4 · CORREDOR: los tramos &"rail" se vuelan en LIBRE dentro de un tubo amplio alrededor del eje (la curva). La curva
## sigue mandando en todo: oleadas por distancia, checkpoints, bifurcación, biomas y aparición de enemigos. `guiado`:
## true deja el comportamiento de raíl antiguo para ese tramo.
var limites: Limites = null
## Bioma activo ("" si el tramo no declara "biomas") y entornos para la transición suave de niebla.
var bioma: StringName = &""
## Centros (marco sobre el eje) de las cuevas del corredor (para el bot y las pruebas).
var cuevas: Array[Transform3D] = []
var _ambiente: Environment = null
var _niebla_base_color: Color = Color.WHITE
var _niebla_base_densidad: float = 0.0
var _bioma_destino: StringName = &""
var _aviso_borde_t: float = 0.0
## Segundos pasados desde d_decision sin decidir la bifurcación (tope: DatosCorredor.DECISION_TOPE).
var _indecision_t: float = 0.0


func preparar(duenia: Mision, definicion: Dictionary, numero: int, entrada: Transform3D) -> void:
	super.preparar(duenia, definicion, numero, entrada)
	var tronco: Array = datos["puntos"]
	alternativas.clear()
	if datos.has("bifurcacion"):
		var bif: Dictionary = datos["bifurcacion"]
		ramas = bif["ramas"]
		var despues: Array = bif["despues"]
		for rama: Dictionary in ramas:
			var propios: Array = rama["puntos"]
			var puntos: Array = tronco + propios + despues
			alternativas.append(_curva(puntos, tronco.size() - 1, tronco.size() + propios.size()))
		var separacion: Vector3 = ancla * (tronco[tronco.size() - 1] as Vector3)
		var union: Vector3 = ancla * (despues[0] as Vector3)
		d_separacion = alternativas[0].get_closest_offset(separacion)
		d_decision = d_separacion - MARGEN_DECISION
		for alternativa: Curve3D in alternativas:
			d_union.append(alternativa.get_closest_offset(union))
	else:
		alternativas.append(_curva(tronco, -1, -1))
	_caja = AABB(ancla.origin, Vector3.ZERO)
	for alternativa: Curve3D in alternativas:
		var muestras: PackedVector3Array = PackedVector3Array()
		var d: float = 0.0
		var total: float = alternativa.get_baked_length()
		while d <= total:
			var punto: Vector3 = alternativa.sample_baked(d, true)
			muestras.append(punto)
			_caja = _caja.expand(punto)
			d += MUESTRA
		_muestras.append(muestras)
	_caja = _caja.grow(CORREDOR)
	_usar(0)
	if es_corredor():
		limites = Limites.de_corredor(curva, DatosCorredor.radio_de(GeneradorMundo.mundo_de(mision, datos), datos), 1.0,
			DatosCorredor.FRACCION_SEGURIDAD)
		_tubo()


## ¿Este tramo se vuela en el corredor libre (v1.4) o conserva el raíl guiado antiguo ("guiado": true)?
## Los conductos cerrados ("estilo": &"cerrado": foso del reactor de M3, escape de M6) siguen guiados: son túneles de
## ~44×24 m a velocidad alta y en vuelo libre se chocaba sin parar (el bot no salía del foso de M3 en 4 min).
func es_corredor() -> bool:
	return not bool(datos.get("guiado", false)) and StringName(datos.get("estilo", &"")) != &"cerrado"


func _usar(k: int) -> void:
	eleccion = k
	curva = alternativas[k]
	largo = curva.get_baked_length()
	_tubo()


## v1.4 · El tubo del corredor sigue la curva en uso; mientras la bifurcación no está decidida cubre también las otras
## ramas (Limites.curvas_extra): la tormenta del borde nunca empuja hacia una rama que el jugador no eligió.
func _tubo() -> void:
	if limites == null:
		return
	limites.curva = curva
	limites.curvas_extra.clear()
	if not elegida:
		for alternativa: Curve3D in alternativas:
			if alternativa != curva:
				limites.curvas_extra.append(alternativa)


## Curve3D global con tangentes Catmull-Rom; en la separación (`junta_a`) y la reunión (`junta_b`) la tangente depende
## solo del lado común, para que todas las alternativas compartan el tramo previo y el posterior.
func _curva(puntos: Array, junta_a: int, junta_b: int) -> Curve3D:
	var c: Curve3D = Curve3D.new()
	c.bake_interval = 2.0
	var n: int = puntos.size()
	for i: int in range(n):
		var p: Vector3 = ancla * (puntos[i] as Vector3)
		var previo: Vector3 = ancla * (puntos[maxi(i - 1, 0)] as Vector3)
		var siguiente: Vector3 = ancla * (puntos[mini(i + 1, n - 1)] as Vector3)
		var tangente: Vector3 = (siguiente - previo) / 6.0
		if i == junta_a:
			tangente = (p - previo) / 3.0
		elif i == junta_b:
			tangente = (siguiente - p) / 3.0
		c.add_point(p, -tangente, tangente)
	return c


func modo() -> int:
	return Mision.RAIL


func salida() -> Transform3D:
	return _marco_en(alternativas[0], alternativas[0].get_baked_length(), alternativas[0].get_baked_length())


## Marco del carril a `d` m del inicio sobre la curva elegida (-Z = avance). Más allá del final se extrapola en recta.
func marco(d: float) -> Transform3D:
	return _marco_en(curva, largo, d)


## Marco a `d` m sobre una de las alternativas (lo usan los generadores de mundo).
func marco_en(c: Curve3D, total: float, d: float) -> Transform3D:
	return _marco_en(c, total, d)


func _marco_en(c: Curve3D, total: float, d: float) -> Transform3D:
	var base: float = clampf(d, 0.0, maxf(total - LOOKAHEAD, 0.0))
	var desde: Vector3 = c.sample_baked(base, true)
	var hasta: Vector3 = c.sample_baked(base + LOOKAHEAD, true)
	var direccion: Vector3 = (hasta - desde).normalized()
	var punto: Vector3 = c.sample_baked(clampf(d, 0.0, total), true)
	if d > total:
		punto += direccion * (d - total)
	elif d < 0.0:
		punto += direccion * d
	return Transform3D(Util3D.mirando(direccion), punto)


func distancia_al_camino(punto: Vector3) -> float:
	var minima: float = INF
	for muestras: PackedVector3Array in _muestras:
		for muestra: Vector3 in muestras:
			minima = minf(minima, muestra.distance_squared_to(punto))
	return sqrt(minima)


func ocupa(punto: Vector3, margen: float) -> bool:
	# Descarte rápido por la caja del camino antes de recorrer las muestras.
	if not _caja.grow(margen).has_point(punto):
		return false
	return distancia_al_camino(punto) < CORREDOR + margen


# --- Rocas ------------------------------------------------------------------------------------------------------

func generar_rocas(rocas: Array[Vector4], libre: Callable) -> void:
	generador = GeneradorMundo.crear(GeneradorMundo.mundo_de(mision, datos))
	if generador != null:
		generador.generar_rail(self, libre)
	var rng: RandomNumberGenerator = Juego.rng
	var radio_fuera: Vector2 = datos["radio_fuera"]
	var dist_fuera: Vector2 = datos["distancia_fuera"]
	for i: int in range(int(datos["asteroides_fuera"])):
		var k: int = rng.randi_range(0, alternativas.size() - 1)
		var c: Curve3D = alternativas[k]
		var total: float = c.get_baked_length()
		for intento: int in range(8):
			var m: Transform3D = _marco_en(c, total, rng.randf_range(-150.0, total + 150.0))
			var r: float = rng.randf_range(radio_fuera.x, radio_fuera.y)
			var angulo: float = rng.randf() * TAU
			var lejos: float = r + rng.randf_range(dist_fuera.x, dist_fuera.y)
			var punto: Vector3 = m * Vector3(cos(angulo) * lejos, sin(angulo) * lejos * 0.7, 0.0)
			if distancia_al_camino(punto) > r + CORREDOR and libre.call(punto, r) \
					and (generador == null or not generador.piezas.choca(punto, r)):
				rocas.append(Vector4(punto.x, punto.y, punto.z, r))
				break
	_obstaculos(rocas)
	# Con mundo, las grietas y paredes de las ramas las pone el generador.
	for k: int in range(ramas.size() if generador == null else 0):
		if bool((ramas[k] as Dictionary).get("paredes", false)):
			_paredes(rocas, k)
	if es_corredor():
		# v1.4: terreno variado del bioma (rocas, columnas, vigas), cuevas para esconderse y coberturas a los lados.
		_bioma_rocas(rocas, libre)
		_estructuras_bioma()
		_cuevas_y_coberturas(rocas, libre)


## Obstáculos dentro del corredor, espaciados para que siempre haya hueco; nunca cerca de la bifurcación, la reunión
## ni de los coleccionables.
func _obstaculos(rocas: Array[Vector4]) -> void:
	var rng: RandomNumberGenerator = Juego.rng
	var cantidad: int = int(datos["asteroides_dentro"])
	if cantidad <= 0:
		return
	var inicio: float = float(datos["inicio_obstaculos"])
	var radio_dentro: Vector2 = datos["radio_dentro"]
	var total: float = alternativas[0].get_baked_length()
	var paso: float = (total - 200.0 - inicio) / float(cantidad)
	for i: int in range(cantidad):
		var d: float = inicio + paso * float(i) + rng.randf_range(-10.0, 10.0)
		var r: float = rng.randf_range(radio_dentro.x, radio_dentro.y)
		var local: Vector3 = Vector3(rng.randf_range(-14.0, 14.0), rng.randf_range(-8.0, 8.0), 0.0)
		# En la rama, cada alternativa tiene su propio obstáculo a la misma distancia.
		for k: int in range(alternativas.size()):
			if k > 0 and not _en_rama(d, k):
				continue
			if _zona_sin_obstaculos(d, k):
				continue
			var c: Curve3D = alternativas[k]
			var punto: Vector3 = _marco_en(c, c.get_baked_length(), d) * local
			if _cerca_de_coleccionable(punto, r + 12.0) or _en_otra_alternativa(punto, k, r + 25.0):
				continue
			rocas.append(Vector4(punto.x, punto.y, punto.z, r))


func _en_rama(d: float, k: int) -> bool:
	return d > d_separacion and d < d_union[k]


func _zona_sin_obstaculos(d: float, k: int) -> bool:
	if ramas.is_empty():
		return false
	if d > d_decision - 200.0 and d < d_separacion + 60.0:
		return true
	return absf(d - d_union[k]) < 60.0


func _en_otra_alternativa(punto: Vector3, propia: int, margen: float) -> bool:
	for k: int in range(_muestras.size()):
		if k == propia:
			continue
		for muestra: Vector3 in _muestras[k]:
			if muestra.distance_to(punto) < margen and not _cerca_del_comun(muestra):
				return true
	return false


## ¿Esta muestra está en la parte común (tronco o reunión)?
func _cerca_del_comun(muestra: Vector3) -> bool:
	var d: float = alternativas[0].get_closest_offset(muestra)
	return d <= d_separacion or (d_union.size() > 0 and d >= d_union[0])


## Grieta: rocas a ambos lados del corredor a lo largo de la rama `k`.
func _paredes(rocas: Array[Vector4], k: int) -> void:
	var rng: RandomNumberGenerator = Juego.rng
	var c: Curve3D = alternativas[k]
	var total: float = c.get_baked_length()
	var d: float = d_separacion + 80.0
	while d < d_union[k] - 80.0:
		var m: Transform3D = _marco_en(c, total, d)
		for lado: float in [-1.0, 1.0]:
			var r: float = rng.randf_range(5.0, 8.0)
			var punto: Vector3 = m * Vector3(lado * (30.0 + r), rng.randf_range(-9.0, 9.0), 0.0)
			if not _en_otra_alternativa(punto, k, r + 25.0):
				rocas.append(Vector4(punto.x, punto.y, punto.z, r))
		d += 24.0


## v1.4 · CORREDOR: rocas del bioma a los lados del tubo (nunca en el núcleo libre ni sobre la ruta del bot). Usa su
## propio azar (sembrado por tramo): la geometría de siempre y las oleadas no cambian.
func _bioma_rocas(rocas: Array[Vector4], libre: Callable) -> void:
	var lista: Array = datos.get("biomas", [])
	if lista.is_empty():
		return
	var azar: RandomNumberGenerator = RandomNumberGenerator.new()
	azar.seed = hash([GeneradorMundo.semilla_de(mision, indice), "corredor_bioma"])
	var total: float = alternativas[0].get_baked_length()
	var d: float = DatosCorredor.PASO_BIOMA * 0.5
	while d < total:
		if not _en_zona_rama(d):
			var ficha: Dictionary = DatosCorredor.ficha(DatosCorredor.bioma_defecto(lista, d))
			var cuantas: int = int(round(float(ficha.get("obstaculos", 0)) * float(ficha.get("densidad", 1.0))))
			var lado_rango: Vector2 = ficha.get("lado", Vector2(DatosCorredor.LADO_MIN, 100.0))
			var alto: float = float(ficha.get("alto", 50.0))
			var m_bioma: Transform3D = _marco_en(alternativas[0], total, d)
			for _j: int in range(cuantas):
				var lado: float = 1.0 if azar.randf() < 0.5 else -1.0
				var r: float = azar.randf_range(8.0, 22.0)
				var lejos: float = maxf(lado_rango.x, r + DatosCorredor.LADO_MIN)
				var punto: Vector3 = m_bioma * Vector3(lado * azar.randf_range(lejos, lado_rango.y), azar.randf_range(-alto, alto),
					azar.randf_range(-20.0, 20.0))
				if _cerca_de_coleccionable(punto, r + 12.0) or _cerca_de_roca(rocas, punto, r + 6.0):
					continue
				if libre.is_valid() and not libre.call(punto, r):
					continue
				rocas.append(Vector4(punto.x, punto.y, punto.z, r))
		d += DatosCorredor.PASO_BIOMA


## v1.4 · Vigas y módulos del bioma (estructuras de la estación, del astillero, del cañón) a los lados del tubo: se pasa
## por fuera; nunca dentro del núcleo libre ni de la banda de torretas. Se piden al generador del mundo (con colisión).
func _estructuras_bioma() -> void:
	if generador == null:
		return
	var lista: Array = datos.get("biomas", [])
	if lista.is_empty():
		return
	var material: StringName = DatosCorredor.material_estructura(GeneradorMundo.mundo_de(mision, datos))
	if material == &"":
		return
	var azar: RandomNumberGenerator = RandomNumberGenerator.new()
	azar.seed = hash([GeneradorMundo.semilla_de(mision, indice), "corredor_estructuras"])
	var total: float = alternativas[0].get_baked_length()
	var d: float = DatosCorredor.PASO_ESTRUCTURA * 0.5
	while d < total:
		if not _en_zona_rama(d):
			var ficha: Dictionary = DatosCorredor.ficha(DatosCorredor.bioma_defecto(lista, d))
			var cuantas: int = int(ficha.get("estructuras", 0))
			var m_est: Transform3D = _marco_en(alternativas[0], total, d)
			for _k: int in range(cuantas):
				var lado: float = 1.0 if azar.randf() < 0.5 else -1.0
				var local: Vector3 = Vector3(lado * azar.randf_range(72.0, 100.0), azar.randf_range(-28.0, 28.0),
					azar.randf_range(-40.0, 40.0))
				generador.poner_local(m_est, local, Vector3(6.0, 6.0, azar.randf_range(40.0, 90.0)), &"caja", material)
		d += DatosCorredor.PASO_ESTRUCTURA


## v1.4 · Cuevas (hueco entre dos rocas grandes y un techo, abierto a lo largo del eje) y coberturas sueltas a los lados.
## La línea de vista de un enemigo a la nave queda tapada por las rocas (Capas.MUNDO): dentro, el sigilo funciona.
func _cuevas_y_coberturas(rocas: Array[Vector4], libre: Callable) -> void:
	var azar: RandomNumberGenerator = RandomNumberGenerator.new()
	azar.seed = hash([GeneradorMundo.semilla_de(mision, indice), "corredor_cuevas"])
	var total: float = alternativas[0].get_baked_length()
	var n: int = clampi(int(datos.get("cuevas", DatosCorredor.CUEVAS)), 0, DatosCorredor.CUEVAS_MAX)
	for i: int in range(n):
		# Varios intentos alrededor del punto nominal: si una roca del mundo ocupa el sitio, la cueva se corre.
		for intento: int in range(4):
			var d: float = clampf(total * (float(i) + 0.5) / float(maxi(n, 1)) + (float(intento) - 1.5) * 110.0, 80.0, total - 80.0)
			if _en_zona_rama(d):
				continue
			var m_cueva: Transform3D = _marco_en(alternativas[0], total, d)
			var medio_ancho: float = DatosCorredor.CUEVA_ANCHO * 0.5
			var medio_alto: float = DatosCorredor.CUEVA_ALTO * 0.5
			var hueco: bool = true
			var piezas: Array[Vector4] = []
			for lado: float in [-1.0, 1.0]:
				var r: float = azar.randf_range(DatosCorredor.CUEVA_LADO - 2.0, DatosCorredor.CUEVA_LADO + 4.0)
				var p: Vector3 = m_cueva * Vector3(lado * (medio_ancho + r * 0.6), azar.randf_range(-6.0, 6.0), 0.0)
				piezas.append(Vector4(p.x, p.y, p.z, r))
			var rt: float = azar.randf_range(DatosCorredor.CUEVA_LADO, DatosCorredor.CUEVA_LADO + 6.0)
			var pt: Vector3 = m_cueva * Vector3(0.0, medio_alto + rt * 0.5, 0.0)
			piezas.append(Vector4(pt.x, pt.y, pt.z, rt))
			for pieza: Vector4 in piezas:
				var p: Vector3 = Vector3(pieza.x, pieza.y, pieza.z)
				if (_cerca_de_coleccionable(p, pieza.w + 12.0) or _cerca_de_roca(rocas, p, pieza.w + 3.0)
						or (libre.is_valid() and not libre.call(p, pieza.w))):
					hueco = false
					break
			if hueco:
				rocas.append_array(piezas)
				cuevas.append(m_cueva)
				break
	# Coberturas: pares de rocas a los lados, lejos de la línea recta del eje.
	var paso: float = 1000.0 / maxf(DatosCorredor.COBERTURAS_POR_KM, 1.0)
	var d2: float = paso * 0.6
	while d2 < total:
		if not _en_zona_rama(d2):
			var marco2: Transform3D = _marco_en(alternativas[0], total, d2)
			var lado2: float = 1.0 if azar.randf() < 0.5 else -1.0
			var r2: float = azar.randf_range(11.0, 18.0)
			var p2: Vector3 = marco2 * Vector3(lado2 * azar.randf_range(72.0, 105.0), azar.randf_range(-30.0, 30.0), 0.0)
			if (not _cerca_de_coleccionable(p2, r2 + 12.0) and not _cerca_de_roca(rocas, p2, r2 + 4.0)
					and (not libre.is_valid() or libre.call(p2, r2))):
				rocas.append(Vector4(p2.x, p2.y, p2.z, r2))
		d2 += paso


## v1.4 · ¿Ya se decidió la bifurcación en este recorrido? (el progreso se mide desde entonces en la rama elegida)
func ruta_decidida() -> bool:
	return not ramas.is_empty() and elegida and distancia >= d_separacion - MARGEN_DECISION


## v1.4 · ¿La nave va por una rama-túnel ("paredes": true) de la bifurcación? El bot ahí no persigue: sigue el eje y solo
## dispara a lo que tiene delante (como en un pasaje estrecho).
func en_tunel() -> bool:
	if ramas.is_empty() or distancia < d_separacion - 40.0:
		return false
	var k: int = eleccion if elegida else -1
	if k < 0:
		for i: int in range(ramas.size()):
			if bool((ramas[i] as Dictionary).get("paredes", false)):
				k = i
	if k < 0 or not bool((ramas[k] as Dictionary).get("paredes", false)):
		return false
	return distancia < (d_union[k] if d_union.size() > k else largo)


func _en_zona_rama(d: float) -> bool:
	if ramas.is_empty():
		return false
	var fin: float = d_union[0] if d_union.size() > 0 else d_separacion
	return d > d_separacion - 120.0 and d < fin + 120.0


static func _cerca_de_roca(rocas: Array[Vector4], punto: Vector3, margen: float) -> bool:
	for roca: Vector4 in rocas:
		if punto.distance_to(Vector3(roca.x, roca.y, roca.z)) < roca.w + margen:
			return true
	return false


func _cerca_de_coleccionable(punto: Vector3, margen: float) -> bool:
	for k: int in range(ramas.size()):
		for col: Dictionary in (ramas[k] as Dictionary).get("coleccionables", []):
			if _posicion_coleccionable(k, col).distance_to(punto) < margen:
				return true
	return false


func _posicion_coleccionable(k: int, col: Dictionary) -> Vector3:
	var c: Curve3D = alternativas[k]
	var m: Transform3D = _marco_en(c, c.get_baked_length(), d_separacion + float(col["d"]))
	return m * Vector3(float(col.get("x", 0.0)), float(col.get("y", 0.0)), 0.0)


# --- Objetos ---------------------------------------------------------------------------------------------------

func poblar() -> void:
	for k: int in range(ramas.size()):
		var rama: Dictionary = ramas[k]
		for col: Dictionary in rama.get("coleccionables", []):
			mision.agregar_coleccionable(int(col["indice"]), _posicion_coleccionable(k, col))
		# Portal del lado de esta rama, un poco antes del punto de decisión.
		var m: Transform3D = _marco_en(alternativas[0], alternativas[0].get_baked_length(), d_decision)
		var anillo: TorusMesh = TorusMesh.new()
		anillo.inner_radius = PORTAL_RADIO - 0.6
		anillo.outer_radius = PORTAL_RADIO
		var portal: MeshInstance3D = MeshInstance3D.new()
		portal.name = "Portal_%s" % rama["id"]
		portal.mesh = anillo
		portal.material_override = Materiales.obtener(&"acento_jugador")
		portal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(portal)
		portal.global_transform = Transform3D(m.basis * Basis(Vector3.RIGHT, PI * 0.5),
			m * Vector3(float(rama["lado"]) * PORTAL_LADO, 0.0, 0.0))
		Efectos.registrar_portal(portal)


# --- Ciclo -----------------------------------------------------------------------------------------------------

func iniciar(desde_checkpoint: bool) -> void:
	super.iniciar(desde_checkpoint)
	if not desde_checkpoint:
		punto_control = 0.0
	distancia = punto_control
	_usar(0)
	elegida = ramas.is_empty()
	_indecision_t = 0.0
	_tubo()
	_configurar_oleadas()
	if es_corredor():
		_iniciar_corredor(desde_checkpoint)
		return
	mision.carril.global_transform = marco(distancia)
	var nave: Nave = mision.nave
	if desde_checkpoint or nave.carril != mision.carril or nave.vuelo.modo != Vuelo.RAIL:
		# Desde libre (o checkpoint): la nave se engancha al carril conservando su posición en el plano del corredor.
		var antes: Vector3 = nave.global_position
		nave.entrar_rail(mision.carril)
		if not desde_checkpoint:
			var local: Vector3 = mision.carril.global_transform.affine_inverse() * antes
			var limite: Vector2 = Vector2(float(nave.datos["rail_ancho"]), float(nave.datos["rail_alto"]))
			nave.vuelo.pos_rail = Vector2(local.x, local.y).clamp(-limite, limite)
			nave.global_position = antes
		nave.reset_physics_interpolation()
		mision.camara.ajustar_a_nave()


## Oleadas del tronco (sin las que ya salieron antes del punto de control) y de la rama ya elegida.
func _configurar_oleadas() -> void:
	var tronco: Array[Dictionary] = []
	for oleada: Dictionary in datos.get("oleadas", []):
		# Desde un punto de control intermedio no vuelven las oleadas que ya habían salido antes de él.
		if oleada.has("d") and float(oleada["d"]) >= punto_control:
			tronco.append(oleada)
	oleadas.configurar(tronco)
	_oleadas_rama.configurar([])
	if elegida:
		_oleadas_rama.configurar(_tras_union(0))


## v1.4 · Entrada al tramo en modo corredor: la nave vuela libre con el tubo como límite (Limites.de_corredor). Si viene
## de otro tramo conserva posición y rumbo; en un checkpoint aparece sobre el eje mirando a lo largo de la curva.
func _iniciar_corredor(desde_checkpoint: bool) -> void:
	var nave: Nave = mision.nave
	mision.limites = limites
	var inicio: Transform3D = _marco_en(alternativas[0], alternativas[0].get_baked_length(), punto_control)
	if desde_checkpoint or nave.vuelo.modo != Vuelo.LIBRE:
		nave.entrar_libre(inicio.basis, limites)
		nave.global_transform = inicio
	else:
		# Transición continua: suelta el carril (o la zona anterior) y sigue con su rumbo y velocidad.
		nave.entrar_libre(nave.basis_vuelo(), limites)
	nave.reset_physics_interpolation()
	if mision.camara != null:
		mision.camara.ajustar_a_nave()
	_iniciar_ambiente()
	_actualizar_bioma(0.0, true)


func _tras_union(k: int) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var union: float = d_union[k] if d_union.size() > k else 0.0
	for oleada: Dictionary in datos.get("oleadas", []):
		if oleada.has("tras_union"):
			lista.append({"d": union + float(oleada["tras_union"]), "grupos": oleada["grupos"]})
	if not ramas.is_empty():
		for oleada: Dictionary in (ramas[k] as Dictionary).get("oleadas", []):
			lista.append({"d": d_separacion + float(oleada["d"]), "grupos": oleada["grupos"]})
	return lista


func avanzar(delta: float) -> void:
	super.avanzar(delta)
	if es_corredor():
		_avanzar_corredor(delta)
		return
	var nave: Nave = mision.nave
	if nave.activa:
		var fraccion: float = nave.vuelo.fraccion_velocidad()
		var factor: float = 1.0
		if fraccion > 0.0:
			factor = lerpf(1.0, float(datos["factor_turbo"]), fraccion)
		else:
			factor = lerpf(1.0, float(datos["factor_freno"]), -fraccion)
		distancia += float(datos["velocidad"]) * factor * delta
	# v1.4: en campaña los puntos de control son los declarados por la misión (momentos clave), no los intermedios.
	if nave.activa and not mision.control_declarado():
		for valor: Variant in datos.get("checkpoints", []):
			var d: float = float(valor)
			if distancia >= d and d > punto_control and d < minf(d_decision, largo):
				punto_control = d
				mision.cartel(tr("HUD_PUNTO_CONTROL"))
				Sonido.efecto(&"checkpoint", nave.global_position)
	if not elegida and distancia >= d_decision:
		_elegir(nave.vuelo.pos_rail.x)
	mision.carril.global_transform = marco(distancia)
	var vivos: int = vivos_de_oleada()
	for oleada: Dictionary in oleadas.avanzar(delta, distancia, tiempo, vivos):
		_aparecer(oleada)
	for oleada: Dictionary in _oleadas_rama.avanzar(delta, distancia, tiempo, vivos):
		_aparecer(oleada)
	var frente: Vector3 = -mision.carril.global_basis.z
	var atras: float = float(datos["retirar_atras"])
	for enemigo: Enemigo in mision.enemigos.duplicate():
		if (enemigo.global_position - mision.carril.global_position).dot(frente) < -atras:
			enemigo.retirar()
	if distancia >= largo and nave.activa:
		terminar()


## v1.4 · Un tick del tramo en modo corredor: progreso por el offset más cercano del eje (monótono), bifurcación por
## cercanía a cada rama, oleadas por progreso, bioma y aviso del borde. La nave no se arrastra: si se queda atrás o da la
## vuelta, el progreso se queda quieto y las oleadas esperan.
func _avanzar_corredor(delta: float) -> void:
	var nave: Nave = mision.nave
	var activa: bool = nave.activa
	if activa:
		var offset: float = curva.get_closest_offset(nave.global_position)
		# Sin decidir la bifurcación, la curva en uso es la rama 0: pasada la separación su offset salta si la nave va
		# por otra rama. El progreso se queda en la separación hasta decidir.
		if not elegida and not ramas.is_empty():
			offset = minf(offset, d_separacion)
		distancia = maxf(distancia, clampf(offset, 0.0, largo))
		# v1.4: en campaña los puntos de control son los declarados por la misión, no los intermedios.
		if not mision.control_declarado():
			for valor: Variant in datos.get("checkpoints", []):
				var d: float = float(valor)
				if distancia >= d and d > punto_control and d < minf(d_decision, largo):
					punto_control = d
					mision.cartel(tr("HUD_PUNTO_CONTROL"))
					Sonido.efecto(&"checkpoint", nave.global_position)
	if not elegida and distancia >= d_decision:
		_quizas_elegir_corredor(nave.global_position, delta)
	var vivos: int = vivos_de_oleada()
	for oleada: Dictionary in oleadas.avanzar(delta, distancia, tiempo, vivos):
		_aparecer(oleada)
	for oleada: Dictionary in _oleadas_rama.avanzar(delta, distancia, tiempo, vivos):
		_aparecer(oleada)
	_retirar_atras()
	_actualizar_bioma(delta, false)
	_avisar_borde(delta)
	if activa and distancia >= largo - DatosCorredor.MARGEN_FIN:
		terminar()


## Retira los enemigos que se quedaron muy por detrás del eje (no cuentan como derribo).
func _retirar_atras() -> void:
	var atras: float = float(datos["retirar_atras"])
	var m: Transform3D = _marco_en(curva, largo, distancia)
	var frente: Vector3 = -m.basis.z
	# Con vuelo libre la nave puede dar la vuelta: nunca se retira a quien sigue cerca de ella (los perseguidores).
	var nave: Vector3 = mision.nave.global_position
	for enemigo: Enemigo in mision.enemigos.duplicate():
		if (enemigo.global_position - m.origin).dot(frente) < -atras and enemigo.global_position.distance_to(nave) > atras:
			enemigo.retirar()


## v1.4 · Bifurcación por cercanía: mientras las ramas van juntas no se decide nada (el tubo las cubre a todas). Se elige
## la rama cuyo eje queda claramente más cerca de la nave (DatosCorredor.DECISION_MARGEN); si pasa DECISION_TOPE s sin
## decantarse, manda la más cercana. Los portales siguen avisando por el HUD.
func _quizas_elegir_corredor(posicion: Vector3, delta: float = 0.0) -> void:
	_indecision_t += delta
	if ramas.is_empty():
		elegida = true
		_tubo()
		return
	var k: int = 0
	var mejor: float = INF
	var segunda: float = INF
	for i: int in range(alternativas.size()):
		var d: float = _distancia_rama(i, posicion)
		if d < mejor:
			segunda = mejor
			mejor = d
			k = i
		elif d < segunda:
			segunda = d
	if segunda - mejor >= DatosCorredor.DECISION_MARGEN or _indecision_t >= DatosCorredor.DECISION_TOPE:
		_elegir_corredor(k)


func _elegir_corredor(k: int) -> void:
	elegida = true
	_usar(k)
	_oleadas_rama.configurar(_tras_union(k))
	var rama: Dictionary = ramas[k]
	mision.rama_elegida(StringName(rama["id"]), tr(String(rama.get("nombre", ""))))


## Distancia mínima de `posicion` a la parte propia (posterior a la separación) de la alternativa `k`.
func _distancia_rama(k: int, posicion: Vector3) -> float:
	var c: Curve3D = alternativas[k]
	var total: float = c.get_baked_length()
	var desde: float = clampf(d_separacion + 20.0, 0.0, total)
	var hasta: float = minf(total, minf(d_union[k] if d_union.size() > k else total, desde + 700.0))
	var minima: float = INF
	var d: float = desde
	while d <= hasta:
		minima = minf(minima, c.sample_baked(d, true).distance_squared_to(posicion))
		d += 40.0
	return sqrt(minima)


## Elige la rama por el lado del corredor (x < 0 → portal izquierdo).
func _elegir(x: float) -> void:
	var lado: int = -1 if x <= 0.0 else 1
	var k: int = 0
	for i: int in range(ramas.size()):
		if int((ramas[i] as Dictionary)["lado"]) == lado:
			k = i
	_usar(k)
	elegida = true
	_oleadas_rama.configurar(_tras_union(k))
	var rama: Dictionary = ramas[k]
	mision.rama_elegida(StringName(rama["id"]), tr(String(rama.get("nombre", ""))))


## Distancia que falta hasta el punto de decisión (INF si no hay bifurcación pendiente).
func falta_decision() -> float:
	if elegida:
		return INF
	return d_decision - distancia


## Lado (-1/1) de la rama que tiene coleccionables (0 si ninguna).
func lado_con_coleccionables() -> int:
	for rama: Dictionary in ramas:
		if not (rama.get("coleccionables", []) as Array).is_empty():
			return int(rama["lado"])
	return 0


func _aparecer(oleada: Dictionary) -> void:
	var adelanto: float = float(datos["adelanto"])
	var m: Transform3D = marco(distancia + adelanto)
	var forma: StringName = &""
	if es_corredor():
		forma = DatosCorredor.forma(bioma)
		if forma == &"niebla":
			# En las nubes salen de lejos, fuera de la niebla.
			m = marco(minf(distancia + adelanto * 1.8, maxf(largo - 40.0, 0.0)))
	var rng: RandomNumberGenerator = Juego.rng
	for grupo: Dictionary in oleada["grupos"]:
		var tipo: StringName = grupo["tipo"]
		if es_corredor():
			tipo = DatosCorredor.tipo_enemigo(bioma, tipo, rng)
		for k: int in range(int(grupo["cantidad"])):
			var local: Vector3 = _local_aparicion(forma, tipo, k, rng)
			# v1.2 · OVERSHOOT: en los grupos de perseguidores uno puede colarse por detrás y pegarse a la cola del jugador.
			var por_detras: bool = k == 0 and _emboscada(tipo, int(grupo["cantidad"])) \
				and (not es_corredor() or forma == &"emboscada" or forma == &"torreta")
			if es_corredor() and forma == &"emboscada" and k == 0 and not por_detras:
				por_detras = rng.randf() < DatosCorredor.EMBOSCADA_PROB
			if por_detras:
				var atras: Transform3D = marco(maxf(distancia - DatosCorredor.EMBOSCADA_ATRAS, 0.0))
				var punto_atras: Vector3 = atras * Vector3(rng.randf_range(-12.0, 12.0), rng.randf_range(-6.0, 6.0), 0.0)
				registrar_oleada(mision.crear_enemigo(tipo, Transform3D(Util3D.mirando(-atras.basis.z), punto_atras), indice))
				continue
			var punto: Vector3 = m * local
			var radio: float = float(DatosEnemigos.tipo(tipo)["radio"])
			for intento: int in range(10):
				if not mision.campo.ocupado(punto, radio + 4.0):
					break
				punto += m.basis.y * 12.0
				if intento == 4:
					punto += m.basis.x * (20.0 if k % 2 == 0 else -20.0) - m.basis.y * 36.0
			registrar_oleada(mision.crear_enemigo(tipo, Transform3D(Util3D.mirando(m.basis.z), punto), indice))


## Posición local de aparición dentro del corredor según la forma del bioma (en raíl guiado, la de siempre).
func _local_aparicion(forma: StringName, tipo: StringName, k: int, rng: RandomNumberGenerator) -> Vector3:
	if not es_corredor():
		if tipo == &"torreta":
			var lado: float = 1.0 if k % 2 == 0 else -1.0
			return Vector3(lado * rng.randf_range(32.0, 44.0), rng.randf_range(-12.0, 12.0), -float(k) * 45.0)
		return Vector3(rng.randf_range(-16.0, 16.0), rng.randf_range(-9.0, 9.0), -float(k) * 14.0)
	match forma:
		&"torreta":
			var lado2: float = 1.0 if k % 2 == 0 else -1.0
			return Vector3(lado2 * rng.randf_range(58.0, 82.0), rng.randf_range(-20.0, 20.0), -float(k) * 50.0)
		&"enjambre":
			return Vector3(rng.randf_range(-9.0, 9.0), rng.randf_range(-6.0, 6.0), -float(k) * 9.0)
		&"emboscada":
			var lado3: float = 1.0 if k % 2 == 0 else -1.0
			return Vector3(lado3 * rng.randf_range(24.0, 40.0), rng.randf_range(-10.0, 10.0), -float(k) * 12.0)
		&"niebla":
			return Vector3(rng.randf_range(-22.0, 22.0), rng.randf_range(-10.0, 10.0), -float(k) * 12.0)
	return Vector3(rng.randf_range(-16.0, 16.0), rng.randf_range(-9.0, 9.0), -float(k) * 14.0)


## v1.2: ¿este grupo trae un perseguidor por la cola? Solo tipos que pueden perseguir, grupos de 2 o más y con la
## probabilidad de DatosOvershoot.COLA_RAIL["emboscada_prob"].
func _emboscada(tipo: StringName, cantidad: int) -> bool:
	if cantidad < 2 or not bool(DatosEnemigos.tipo(tipo).get("puede_perseguir", false)):
		return false
	return Juego.rng.randf() < float(DatosOvershoot.COLA_RAIL["emboscada_prob"])


func revivir() -> void:
	mision.nave.revivir(_marco_en(alternativas[0], alternativas[0].get_baked_length(), punto_control))
	iniciar(true)


# --- Bioma y borde (v1.4) ---------------------------------------------------------------------------------------

## Guarda la niebla base de la misión: la transición de biomas la mezcla y al cerrar el tramo se restaura.
func _iniciar_ambiente() -> void:
	# Solo la primera vez del tramo: al revivir no se toma la niebla del bioma como nueva base.
	if _ambiente != null and is_instance_valid(_ambiente):
		return
	_ambiente = get_world_3d().environment if is_inside_tree() else null
	if _ambiente == null:
		return
	_niebla_base_color = _ambiente.fog_light_color
	_niebla_base_densidad = _ambiente.fog_density


## Bioma activo por el progreso y niebla del entorno con transición suave (lerp por tick; sin coste por enemigo).
func _actualizar_bioma(delta: float, forzar: bool) -> void:
	var nuevo: StringName = DatosCorredor.bioma_defecto(datos.get("biomas", []), distancia)
	if nuevo != _bioma_destino:
		_bioma_destino = nuevo
		bioma = nuevo
	if _ambiente == null:
		bioma = nuevo
		return
	var ficha: Dictionary = DatosCorredor.ficha(_bioma_destino)
	var color: Color = _niebla_base_color
	var densidad: float = _niebla_base_densidad
	if not ficha.is_empty():
		color = ficha.get("niebla_color", color)
		densidad = float(ficha.get("niebla_densidad", densidad))
	var k: float = 1.0 if forzar else 1.0 - exp(-0.45 * delta)
	_ambiente.fog_light_color = _ambiente.fog_light_color.lerp(color, k)
	_ambiente.fog_density = lerpf(_ambiente.fog_density, densidad, k)


func _restaurar_ambiente() -> void:
	if _ambiente == null:
		return
	_ambiente.fog_light_color = _niebla_base_color
	_ambiente.fog_density = _niebla_base_densidad


## Fuera del radio útil: aviso del Copiloto (y el HUD, por su cuenta). No hay daño; el empuje lo hace la Nave.
func _avisar_borde(delta: float) -> void:
	_aviso_borde_t = maxf(0.0, _aviso_borde_t - delta)
	if limites == null or mision.nave == null or not mision.nave.activa:
		return
	if limites.fraccion(mision.nave.global_position) > 1.0 and _aviso_borde_t <= 0.0:
		_aviso_borde_t = DatosCorredor.AVISO_CADA
		Copiloto.avisar(&"linea", {"clave": DatosCopiloto.LIMITE, "categoria": &"estado"})


func terminar() -> void:
	_restaurar_ambiente()
	super.terminar()


## v1.4 · Ruta del bot en el corredor: puntos del eje cada ~80 m (lookahead 60-90 m) y, en "explorar", los Núcleos de la
## rama con coleccionables. El bot vuela libre, esquiva rocas como en una zona abierta y combate a las oleadas.
func ruta_bot(ruta: StringName) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	if not es_corredor():
		return lista
	var k: int = 0
	if ruta_decidida():
		# Ya decidida la bifurcación (por cercanía o por el tope de indecisión), la ruta sigue la rama elegida.
		k = eleccion
	elif not ramas.is_empty():
		var lado: int = lado_con_coleccionables() if ruta == &"explorar" else 0
		if lado == 0 and mision != null and mision.control is ControlBot:
			lado = (mision.control as ControlBot).lado_bifurcacion
		for i: int in range(ramas.size()):
			if int((ramas[i] as Dictionary)["lado"]) == lado:
				k = i
		# v1.4 · CORREDOR: en vuelo libre el bot no entra de forma fiable por la boca de una rama-túnel ("paredes"):
		# en la ruta normal toma la rama abierta (la de túnel la recorre la ruta "explorar" si lleva Núcleos).
		if ruta != &"explorar" and bool((ramas[k] as Dictionary).get("paredes", false)):
			for i: int in range(ramas.size()):
				if not bool((ramas[i] as Dictionary).get("paredes", false)):
					k = i
					break
	var c: Curve3D = alternativas[k]
	var total: float = c.get_baked_length()
	var coleccionables: Array[Dictionary] = []
	if ruta == &"explorar" and not ramas.is_empty():
		for col: Dictionary in (ramas[k] as Dictionary).get("coleccionables", []):
			coleccionables.append({"d": d_separacion + float(col["d"]), "p": _posicion_coleccionable(k, col),
				"coleccionable": int(col["indice"])})
		coleccionables.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) < float(b["d"]))
	var siguiente: int = 0
	var d: float = 70.0
	# Guía de bifurcación: el bot se aparta hacia el lado de la rama que va a seguir 120 m antes de la separación;
	# así la elección por cercanía del eje (TramoRail._elegir_corredor) le sale siempre la de su ruta.
	var guia_d: float = d_separacion - 120.0
	var guia_puesta: bool = ramas.is_empty()
	while d < total - 30.0:
		while siguiente < coleccionables.size() and float(coleccionables[siguiente]["d"]) <= d:
			lista.append(coleccionables[siguiente])
			siguiente += 1
		if not guia_puesta and d >= guia_d:
			# Centrado antes de la separación y ya dentro de su rama después: entra recto por la boca (algunas ramas
			# son túneles con paredes) y la elección por cercanía le da la rama de su ruta.
			lista.append({"p": c.sample_baked(maxf(d_separacion - 50.0, 0.0), true), "radio": 30.0, "d_eje": d_separacion - 50.0})
			# Sin decidir, el progreso no pasa de la separación: este punto solo se da por rebasado en la rama elegida.
			lista.append({"p": c.sample_baked(minf(d_separacion + 90.0, total), true), "radio": 30.0, "d_eje": d_separacion + 90.0})
			guia_puesta = true
			d = maxf(d, d_separacion + 160.0)
		# "d_eje": el bot da el punto por hecho cuando el progreso del tramo lo rebasa (ControlBot._actualizar_ruta).
		# Antes de la bifurcación el progreso se mide en la rama 0, después en la elegida: solo vale en el tronco.
		var paso_eje: Dictionary = {"p": c.sample_baked(d, true)}
		if ramas.is_empty() or d < d_separacion or ruta_decidida():
			paso_eje["d_eje"] = d
		lista.append(paso_eje)
		d += 80.0
	while siguiente < coleccionables.size():
		lista.append(coleccionables[siguiente])
		siguiente += 1
	# Un punto más allá del final (el eje se extrapola en recta) para que el progreso llegue a cerrar el tramo.
	lista.append({"p": _marco_en(c, total, total + 120.0).origin})
	return lista


func texto_hud() -> String:
	if not elegida and distancia > d_decision - AVISO_BIFURCACION:
		var izquierda: String = ""
		var derecha: String = ""
		for rama: Dictionary in ramas:
			if int(rama["lado"]) < 0:
				izquierda = tr(String(rama.get("nombre", "")))
			else:
				derecha = tr(String(rama.get("nombre", "")))
		return tr("HUD_BIFURCACION") % [izquierda, derecha]
	return ""
