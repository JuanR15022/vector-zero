class_name Aerofrenos
extends Node3D
## v1.2 · AEROFRENOS: cuatro paneles partidos tipo "cocodrilo" (uno sube y otro baja en cada ala) que se abren al frenar
## con un resorte suave (con un leve rebote mecánico), bordes de neón que se encienden al abrirse, cara interior
## iluminada, volutas de aire turbulento en los bordes de salida y vibración leve de cámara (vía Nave.estres(), que
## respeta la sacudida de Accesibilidad). Se coloca sobre la silueta de CADA nave con su meta "mitad" (semitamaño del
## visual), así funciona con todas las siluetas. Hijo del modelo (se inclina con él). Barato: 4 bisagras, 12 mallas
## pequeñas con materiales compartidos, ocultas del todo con el freno cerrado; sin luces ni partículas propias.
## v1.3 M (pasada con ventana): se veían como cajas amarillas planas. Ahora cada panel es una placa afilada (trapecio con
## bisel) del color del casco, con la cara interior oscura, UN filo de neón fino en el borde de salida y un pistón que la
## empuja desde el casco; la estela de aire son hilos finos de viento en vez de bocanadas blancas.
## En headless solo existen las bisagras (el estado y la animación se pueden probar) y no se crean mallas ni efectos.

var apertura: float = 0.0
var objetivo: float = 0.0
## true = la ventana de overshoot está abierta: el neón pasa a cian (pista de que es el momento).
var ventana: bool = false
var bisagras: Array[Node3D] = []
var mitad: Vector3 = DatosAerofrenos.MITAD_DEFECTO
var _signos: Array[float] = []
var _mallas: Array[MeshInstance3D] = []
## Pistones (uno por panel) y su punto de apoyo en el casco (local a los aerofrenos); solo con pantalla.
var _pistones: Array[MeshInstance3D] = []
var _apoyos: Array[Vector3] = []
var _anclas: Array[Vector3] = []
var _mat_piston: StandardMaterial3D = null
var _mat_casco: BaseMaterial3D = null
var _bordes: Array[Vector3] = []
var _vel: float = 0.0
var _mat_neon: StandardMaterial3D = null
var _mat_interior: StandardMaterial3D = null
var _con_mallas: bool = false
var _reloj_turbulencia: float = 0.0
var _turno: int = 0
var _visible_prev: bool = false


## Crea los aerofrenos como hijo de `modelo` (lee su meta "mitad").
static func crear(modelo: Node3D) -> Aerofrenos:
	var frenos: Aerofrenos = Aerofrenos.new()
	frenos.name = "Aerofrenos"
	if modelo != null:
		frenos.mitad = modelo.get_meta(&"mitad", DatosAerofrenos.MITAD_DEFECTO) as Vector3
		modelo.add_child(frenos)
	return frenos


## Un paso del resorte (amortiguado, estable con cualquier dt): devuelve (posición, velocidad). Pública para las pruebas.
static func paso_resorte(pos: float, vel: float, destino: float, rigidez: float, amortiguacion: float, dt: float) -> Vector2:
	var pasos: int = maxi(1, ceili(dt / 0.008))
	var h: float = dt / float(pasos)
	for _i: int in range(pasos):
		var acel: float = -2.0 * amortiguacion * rigidez * vel - rigidez * rigidez * (pos - destino)
		vel += acel * h
		pos += vel * h
	return Vector2(pos, vel)


func _ready() -> void:
	_con_mallas = not Efectos.es_headless()
	if _con_mallas:
		_crear_materiales()
	var ancho: float = mitad.x * DatosAerofrenos.PANEL_ANCHO
	var largo: float = mitad.z * DatosAerofrenos.PANEL_LARGO
	for lado: float in [-1.0, 1.0]:
		for signo: float in [1.0, -1.0]:
			var bisagra: Node3D = Node3D.new()
			bisagra.name = "Bisagra%s%s" % ["D" if lado > 0.0 else "I", "S" if signo > 0.0 else "B"]
			bisagra.position = Vector3(lado * mitad.x * DatosAerofrenos.BISAGRA_X, signo * mitad.y * DatosAerofrenos.BISAGRA_Y,
				mitad.z * DatosAerofrenos.BISAGRA_Z)
			add_child(bisagra)
			bisagras.append(bisagra)
			_signos.append(signo)
			_bordes.append(Vector3(lado * ancho * 0.5, 0.0, largo))
			if _con_mallas:
				_crear_panel(bisagra, ancho, largo, signo)
	_aplicar()


func _crear_materiales() -> void:
	_mat_neon = StandardMaterial3D.new()
	_mat_neon.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_neon.albedo_color = DatosAerofrenos.NEON_COLOR
	_mat_neon.emission_enabled = true
	_mat_neon.emission = DatosAerofrenos.NEON_COLOR
	_mat_neon.emission_energy_multiplier = DatosAerofrenos.NEON_ENERGIA_MIN
	_mat_interior = StandardMaterial3D.new()
	_mat_interior.albedo_color = Paleta.GRAFITO
	_mat_interior.metallic = 0.6
	_mat_interior.roughness = 0.35
	_mat_interior.emission_enabled = true
	_mat_interior.emission = DatosAerofrenos.NEON_COLOR.darkened(0.35)
	_mat_interior.emission_energy_multiplier = 0.0
	# Casco de la nave a dos caras (las placas se ven por arriba y por abajo).
	# Placa de titanio claro como el fuselaje de las naves (sus texturas no sirven: la placa no tiene UV).
	var casco: StandardMaterial3D = StandardMaterial3D.new()
	casco.albedo_color = DatosAerofrenos.PANEL_COLOR
	casco.metallic = 0.45
	casco.roughness = 0.38
	casco.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_casco = casco
	_mat_interior.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_piston = StandardMaterial3D.new()
	_mat_piston.albedo_color = Color(0.62, 0.66, 0.72)
	_mat_piston.metallic = 0.85
	_mat_piston.roughness = 0.25


## Panel (v1.3 M): placa afilada del color del casco (trapecio: ancho en la bisagra, más estrecha en el borde de salida),
## cara interior oscura que se ilumina tenue, un filo de neón fino en el borde de salida y un pistón desde el casco.
func _crear_panel(bisagra: Node3D, ancho: float, largo: float, signo: float) -> void:
	var grosor: float = DatosAerofrenos.PANEL_GROSOR
	var neon: float = DatosAerofrenos.NEON_GROSOR
	var punta: float = ancho * DatosAerofrenos.PANEL_PUNTA
	var lado: float = signf(bisagra.position.x)
	# El panel se estrecha hacia el lado de fuera (el de dentro queda recto, pegado al fuselaje).
	var desplazamiento: float = lado * (ancho - punta) * 0.5
	var piezas: Array = [
		[_placa(ancho, punta, largo, grosor, desplazamiento), Vector3.ZERO, _mat_casco],
		[_placa(ancho * 0.8, punta * 0.8, largo * 0.82, grosor * 0.5, desplazamiento * 0.8),
			Vector3(0.0, -signo * grosor * 0.55, largo * 0.06), _mat_interior],
		[_barra(Vector3(punta * 0.96, grosor * 1.2, neon)), Vector3(desplazamiento * 0.98, 0.0, largo), _mat_neon],
	]
	for pieza: Array in piezas:
		var malla: MeshInstance3D = MeshInstance3D.new()
		malla.mesh = pieza[0]
		malla.position = pieza[1]
		malla.material_override = pieza[2]
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		malla.visible = false
		bisagra.add_child(malla)
		_mallas.append(malla)
	# Pistón: del casco (bajo el panel cerrado, un poco más atrás de la bisagra) a la mitad del panel.
	var piston: MeshInstance3D = MeshInstance3D.new()
	piston.mesh = _barra(Vector3(DatosAerofrenos.PISTON_GROSOR, DatosAerofrenos.PISTON_GROSOR, 1.0))
	piston.material_override = _mat_piston
	piston.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piston.visible = false
	add_child(piston)
	_pistones.append(piston)
	_apoyos.append(bisagra.position + Vector3(desplazamiento * 0.3, -signo * grosor * 0.5, largo * DatosAerofrenos.PISTON_APOYO))
	_anclas.append(Vector3(desplazamiento * 0.3, -signo * grosor * 0.5, largo * DatosAerofrenos.PISTON_ANCLA))
	_mallas.append(piston)


## Placa trapecial con bisel: 'ancho' en la bisagra (z = 0), 'punta' en el borde de salida (z = largo), centrada en x
## (desplazada 'desplazamiento' en el borde de salida para que el lado de dentro quede recto).
static func _placa(ancho: float, punta: float, largo: float, grosor: float, desplazamiento: float) -> ArrayMesh:
	var a: float = ancho * 0.5
	var b: float = punta * 0.5
	var g: float = grosor * 0.5
	var bisel: float = grosor * 0.6
	var esquinas: Array[Vector3] = [Vector3(-a, 0.0, 0.0), Vector3(a, 0.0, 0.0), Vector3(desplazamiento + b, 0.0, largo),
		Vector3(desplazamiento - b, 0.0, largo)]
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var arriba: Array[Vector3] = []
	var abajo: Array[Vector3] = []
	for c: Vector3 in esquinas:
		arriba.append(c + Vector3(0.0, g, 0.0))
		abajo.append(c + Vector3(0.0, -g, 0.0))
	# Caras grandes (la de arriba un poco más pequeña: bisel en el borde).
	var centro: Vector3 = (esquinas[0] + esquinas[1] + esquinas[2] + esquinas[3]) * 0.25
	var arriba_b: Array[Vector3] = []
	for p: Vector3 in arriba:
		arriba_b.append(p + (centro + Vector3(0.0, g, 0.0) - p).normalized() * bisel)
	for i: int in range(4):
		var j: int = (i + 1) % 4
		_cuad(st, arriba[i], arriba[j], arriba_b[j], arriba_b[i])
		_cuad(st, abajo[j], abajo[i], arriba[i], arriba[j])
	_cuad(st, arriba_b[0], arriba_b[1], arriba_b[2], arriba_b[3])
	_cuad(st, abajo[3], abajo[2], abajo[1], abajo[0])
	st.generate_normals()
	return st.commit()


static func _tri(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3) -> void:
	st.add_vertex(p0)
	st.add_vertex(p1)
	st.add_vertex(p2)


static func _cuad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3) -> void:
	_tri(st, p0, p1, p2)
	_tri(st, p0, p2, p3)


static func _barra(tam: Vector3) -> BoxMesh:
	var caja: BoxMesh = BoxMesh.new()
	caja.size = tam
	return caja


## Ángulo actual de cada panel (rad).
func angulo() -> float:
	return clampf(apertura, 0.0, 1.12) * DatosAerofrenos.ANGULO_MAX


func abiertos() -> bool:
	return apertura > DatosAerofrenos.CERRADO


## Avanza la animación. `frenando`: el freno está activo; `nave`: para la turbulencia (puede ser null).
func actualizar(frenando: bool, delta: float, nave: Nave = null) -> void:
	objetivo = 1.0 if frenando else 0.0
	var rigidez: float = DatosAerofrenos.RIGIDEZ_ABRIR if frenando else DatosAerofrenos.RIGIDEZ_CERRAR
	var r: Vector2 = paso_resorte(apertura, _vel, objetivo, rigidez, DatosAerofrenos.AMORTIGUACION, delta)
	apertura = maxf(r.x, 0.0)
	_vel = r.y if r.x > 0.0 else 0.0
	if not frenando and apertura < DatosAerofrenos.CERRADO * 0.5 and absf(_vel) < 0.05:
		apertura = 0.0
		_vel = 0.0
	_aplicar()
	if _con_mallas and nave != null:
		_turbulencia(delta, nave)


func _aplicar() -> void:
	var a: float = angulo()
	for i: int in range(bisagras.size()):
		bisagras[i].rotation = Vector3(-_signos[i] * a, 0.0, 0.0)
	if not _con_mallas:
		return
	var se_ve: bool = abiertos()
	if se_ve != _visible_prev:
		_visible_prev = se_ve
		for malla: MeshInstance3D in _mallas:
			malla.visible = se_ve
	if not se_ve:
		return
	var f: float = clampf(apertura, 0.0, 1.0)
	var col: Color = DatosAerofrenos.NEON_COLOR_VENTANA if ventana else DatosAerofrenos.NEON_COLOR
	_mat_neon.emission = col
	_mat_neon.albedo_color = col
	_mat_neon.emission_energy_multiplier = lerpf(DatosAerofrenos.NEON_ENERGIA_MIN, DatosAerofrenos.NEON_ENERGIA_MAX, f * f)
	_mat_interior.emission = col.darkened(0.35)
	_mat_interior.emission_energy_multiplier = f * DatosAerofrenos.INTERIOR_ENERGIA
	for i: int in range(_pistones.size()):
		var apoyo: Vector3 = _apoyos[i]
		var ancla: Vector3 = bisagras[i].transform * _anclas[i]
		var dir: Vector3 = ancla - apoyo
		var largo: float = dir.length()
		if largo < 0.01:
			_pistones[i].scale = Vector3.ONE * 0.001
			continue
		var eje: Vector3 = dir / largo
		var base: Basis = Basis.looking_at(eje, Vector3.RIGHT if absf(eje.x) < 0.9 else Vector3.UP)
		_pistones[i].transform = Transform3D(base * Basis.from_scale(Vector3(1.0, 1.0, largo)), (apoyo + ancla) * 0.5)


## Volutas de aire en los bordes de salida (2 por cadencia, alternando panel de arriba y de abajo).
func _turbulencia(delta: float, nave: Nave) -> void:
	if apertura < DatosAerofrenos.TURBULENCIA_MIN or Efectos.mundo == null:
		_reloj_turbulencia = 0.0
		return
	_reloj_turbulencia -= delta
	if _reloj_turbulencia > 0.0:
		return
	_reloj_turbulencia = DatosAerofrenos.TURBULENCIA_CADA
	_turno = (_turno + 1) % 2
	var atras: Vector3 = -nave.frente() * DatosAerofrenos.TURBULENCIA_VEL
	var tam: float = DatosAerofrenos.TURBULENCIA_TAM * clampf(apertura, 0.0, 1.0)
	var f: float = clampf(apertura, 0.0, 1.0)
	for i: int in [_turno, _turno + 2]:
		var punto: Vector3 = bisagras[i].global_transform * _bordes[i]
		# Hilos de viento que salen del borde de salida (estelas finas) y, de vez en cuando, una voluta tenue.
		Efectos.mundo.chispas_dir(punto, nave.velocidad_mundo * 0.85 + atras, 1, DatosAerofrenos.HILOS_COLOR * f,
			DatosAerofrenos.HILOS_VIDA, DatosAerofrenos.HILOS_TAM)
		if _turno == 0:
			Efectos.mundo.emitir_humo(punto, atras, tam, DatosAerofrenos.TURBULENCIA_VIDA, DatosAerofrenos.TURBULENCIA_COLOR, true, 0.1)
