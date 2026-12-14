class_name EnemigoBloqueador
extends Enemigo
## Bloqueador Velo (v1.2, paquete P): nave de guerra electrónica magenta, lenta y sin armas. Al entrar en combate
## CHISPORROTEA (aviso 1,2 s: antena que parpadea y estática) y abre un campo de interferencia de "radio_interferencia"
## m: mientras el jugador esté dentro, su radar se llena de estática y la fijación de misiles se cae (Fijacion.interferir).
## Se queda a media distancia, detrás de los suyos. Al derribarlo, radar y fijación vuelven en un instante.
## Contraataque: derribarlo primero (el HUD lo marca como INTERFERENCIA en magenta) o salir de su campo. El bot le da
## prioridad mientras interfiere.

var _mover_a: Vector3 = Vector3.ZERO
var _halo: MeshInstance3D = null
var _avisado_jugador: bool = false
## Ticks en que interfirió al jugador (pruebas).
var pulsos: int = 0

static var _mat_halo: StandardMaterial3D = null


func al_iniciar() -> void:
	direccion = -global_basis.z
	cambiar_estado(&"entrar")
	_halo = MeshInstance3D.new()
	_halo.name = "Halo"
	_halo.mesh = Mallas.obtener(&"onda")
	_halo.material_override = material_halo()
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.visible = false
	add_child(_halo)


static func material_halo() -> StandardMaterial3D:
	if _mat_halo == null:
		_mat_halo = StandardMaterial3D.new()
		_mat_halo.albedo_color = Color(1.0, 0.2, 0.85, 0.55)
		_mat_halo.emission_enabled = true
		_mat_halo.emission = Color(1.0, 0.15, 0.8)
		_mat_halo.emission_energy_multiplier = 3.0
		_mat_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat_halo.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mat_halo


## ¿Tiene el campo encendido?
func activo() -> bool:
	return vivo() and estado == &"interferir"


## ¿Está interfiriendo ahora al jugador (campo encendido y el jugador dentro)?
func interfiriendo() -> bool:
	var j: Nave = jugador()
	return activo() and j != null and j.global_position.distance_to(global_position) <= float(datos["radio_interferencia"])


func prioridad_bot() -> float:
	return float(datos.get("prioridad_bot", 0.3)) if activo() else 1.0


func decidir() -> void:
	var j: Nave = jugador()
	if j == null:
		_mover_a = Vector3.ZERO
		return
	var desde_jugador: Vector3 = global_position - j.global_position
	var distancia: float = desde_jugador.length()
	var punto: Vector3 = j.global_position + desde_jugador.normalized() * float(datos["distancia"])
	_mover_a = punto - global_position
	if _mover_a.length() < 15.0:
		_mover_a = Vector3.ZERO
	else:
		var normal: Vector3 = evasion(_mover_a)
		if normal != Vector3.ZERO:
			_mover_a = _mover_a.normalized() + normal * 1.5
	match estado:
		&"entrar":
			if distancia < float(datos["radio_interferencia"]) * 1.6:
				avisar_ataque(StringName(datos.get("sonido_aviso", &"aviso_carga")))
		&"aviso":
			if tiempo_estado >= float(datos["aviso"]):
				cambiar_estado(&"interferir")
				Sonido.efecto(&"interferencia", global_position)


func mover(delta: float) -> void:
	var j: Nave = jugador()
	if j != null:
		direccion = Util3D.girar_hacia(direccion, j.global_position - global_position, float(datos["giro"]) * delta)
	if _mover_a != Vector3.ZERO:
		global_position += _mover_a.normalized() * float(datos["velocidad"]) * delta
	global_basis = Util3D.mirando(direccion)
	var encendido: bool = activo()
	if _halo != null:
		_halo.visible = encendido or en_aviso()
		if _halo.visible:
			# Anillo que late alrededor de la antena (la estática del campo).
			var latido: float = fposmod(tiempo_estado * 1.6, 1.0)
			var r: float = float(datos["radio"]) * (1.6 + latido * 2.4)
			_halo.scale = Vector3(r, r, r)
			_halo.rotation = Vector3(tiempo_estado * 0.7, 0.0, tiempo_estado * 1.1)
	if encendido and interfiriendo():
		j.fijacion.interferir(float(datos["interferencia_pulso"]))
		pulsos += 1
		if not _avisado_jugador:
			_avisado_jugador = true
			if mision != null:
				mision.cartel(tr("HUD_INTERFERENCIA_CARTEL"))
