class_name FxNave
extends Node
## Respuesta visual local del caza: retroceso de cañones, pliegue de alas en turbo/freno, domo de escudo,
## espiral en puntas de ala durante barrel roll, humo/chispas con casco bajo y sonidos de maniobra (GDD §2.4).

var nave: Nave = null
var _escudo: EscudoNave = null
var _retroceso: float = 0.0
var _prev_turbo: bool = false
var _prev_freno: bool = false
var _prev_vuelta: bool = false
var _prev_escudo: float = 0.0
var _reloj_humo: float = 0.0
var _reloj_roll: float = 0.0
var _ancho_alas: float = 1.0
## v1.3: relojes de humo/fuego por zona dañada y de la estela de vapor en giros cerrados.
var _reloj_zona: Dictionary = {}
var _reloj_vapor: float = 0.0


func _ready() -> void:
	if nave == null:
		return
	if nave.salud != null:
		_prev_escudo = nave.salud.escudo
	nave.danos.estado_cambiado.connect(_al_estado_zona)
	if DisplayServer.get_name() == "headless":
		return
	_escudo = EscudoNave.new()
	_escudo.name = "EscudoDomo"
	nave.add_child(_escudo)


func notificar_disparo() -> void:
	_retroceso = 1.0


func notificar_golpe_escudo(pos_mundo: Vector3, roto: bool) -> void:
	if _escudo == null or nave == null or not is_instance_valid(nave):
		return
	var dir_local: Vector3 = nave.global_basis.inverse() * (pos_mundo - nave.global_position)
	_escudo.golpear(dir_local, 1.0 if roto else 0.78)


func _process(delta: float) -> void:
	if nave == null or not is_instance_valid(nave):
		return
	if not nave.activa:
		if _escudo != null:
			_escudo.visible = false
		return
	var vuelo: Vuelo = nave.vuelo
	if vuelo != null:
		if vuelo.turbo_activo and not _prev_turbo:
			Sonido.efecto(&"turbo_inicio", nave.global_position)
			Efectos.agregar_trauma(0.08)
			Efectos.turbo_inicio(nave)
		if vuelo.freno_activo and not _prev_freno:
			# v1.2: chasquido de los paneles + aire (sintetizado: tools/audio/gen_sfx.py aerofreno).
			Sonido.efecto(&"aerofreno", nave.global_position)
		if vuelo.en_vuelta() and not _prev_vuelta:
			Sonido.efecto(&"vuelta_u", nave.global_position)
			if Efectos.mundo != null:
				Efectos.mundo.onda(nave.global_position, nave.frente(), 2.2, 8.5, 0.34, Paleta.CIAN_PULSO)
		_prev_turbo = vuelo.turbo_activo
		_prev_freno = vuelo.freno_activo
		_prev_vuelta = vuelo.en_vuelta()

		_retroceso = move_toward(_retroceso, 0.0, delta * 15.0)
		if nave.modelo != null and is_instance_valid(nave.modelo):
			nave.modelo.position = Vector3(0.0, 0.0, _retroceso * 0.28)
			var obj_alas: float = 0.92 if vuelo.turbo_activo else (1.07 if vuelo.freno_activo else 1.0)
			_ancho_alas = lerpf(_ancho_alas, obj_alas, 1.0 - exp(-10.0 * delta))
			nave.modelo.scale = Vector3(_ancho_alas, 1.0, 1.0 + (1.0 - _ancho_alas) * 0.45)

		if vuelo.esquivando() and Efectos.mundo != null:
			_reloj_roll -= delta
			if _reloj_roll <= 0.0:
				_reloj_roll = 0.032
				var tr_ala: Transform3D = Transform3D(nave.global_basis * nave.modelo.basis, nave.global_position)
				var col_espiral: Color = Paleta.AMARILLO_BALIZA if vuelo.desvio_restante() > 0.0 else Paleta.CIAN_PULSO
				for lado: float in [-2.8, 2.8]:
					var punta: Vector3 = tr_ala * Vector3(lado, 0.0, 0.6)
					Efectos.mundo.chispas_dir(punta, -nave.frente() * 8.0, 1, col_espiral, 0.28, 0.25)
		else:
			_reloj_roll = 0.0

	if nave.salud != null:
		var recargando: bool = nave.salud.escudo > _prev_escudo + 0.01 and nave.salud.escudo < nave.salud.escudo_max
		_prev_escudo = nave.salud.escudo
		if _escudo != null:
			_escudo.marcar_recarga(recargando)
		if nave.salud.vida > 0.0 and nave.salud.vida <= nave.salud.vida_max * 0.30 and Efectos.mundo != null:
			_reloj_humo -= delta
			if _reloj_humo <= 0.0:
				_reloj_humo = 0.09
				var punto_humo: Vector3 = nave.global_position + nave.global_basis * Vector3(0.0, 0.2, 1.4)
				Efectos.mundo.emitir_humo(punto_humo, -nave.frente() * 6.0, 1.2, 0.55, Color(0.2, 0.2, 0.22, 0.6))
				Efectos.mundo.chispas_dir(punto_humo, -nave.frente() * 14.0, 1, Paleta.NARANJA_AVISO, 0.25, 0.35)

	_actualizar_zonas(delta)
	_actualizar_vapor(delta)
	if nave.estela != null and nave.mision != null:
		nave.estela.poner_sobrecarga(nave.mision.marcador.combo >= 22)


## Una zona cambió de estado: aviso flotante al arder o destruirse y pieza que se desprende al destruirse.
func _al_estado_zona(zona: StringName, estado: int) -> void:
	Efectos.aviso_zona(nave, zona, estado)
	if estado >= 3:
		Efectos.pieza_nave(nave, zona)


## Humo gris (estado 1) o llama con chispas (2 y 3) en cada zona dañada, desde su punto de la nave.
func _actualizar_zonas(delta: float) -> void:
	if not nave.danos.hay_dano() or Efectos.mundo == null:
		return
	for zona: StringName in DatosDanoZonas.ZONAS:
		var estado: int = nave.danos.estado(zona)
		if estado <= 0:
			continue
		var reloj: float = float(_reloj_zona.get(zona, 0.0)) - delta
		if reloj <= 0.0:
			reloj = 0.16 if estado == 1 else (0.07 if estado == 2 else 0.05)
			var punto: Vector3 = nave.global_transform * (DatosDanoZonas.PUNTOS[zona] as Vector3)
			Efectos.humo_dano(punto, -nave.frente() * 6.0, 1.0 + 0.3 * float(estado), estado >= 2)
		_reloj_zona[zona] = reloj


## Estela de vapor en las puntas de ala al girar cerrado (velocidad x velocidad angular sobre un umbral).
func _actualizar_vapor(delta: float) -> void:
	var vuelo: Vuelo = nave.vuelo
	if vuelo == null or vuelo.modo != Vuelo.LIBRE or Efectos.mundo == null:
		return
	var r: Dictionary = DatosColisiones.REALISMO
	if vuelo.velocidad * vuelo.vel_angular.length() < float(r["vapor_carga_min"]):
		_reloj_vapor = 0.0
		return
	_reloj_vapor -= delta
	if _reloj_vapor > 0.0:
		return
	_reloj_vapor = float(r["vapor_cada"])
	var base: Transform3D = Transform3D(nave.global_basis * nave.modelo.basis, nave.global_position)
	for lado: float in [-2.8, 2.8]:
		var punta: Vector3 = base * Vector3(lado, 0.0, 0.6)
		Efectos.mundo.emitir_humo(punta, -nave.frente() * 3.0, float(r["vapor_tam"]), float(r["vapor_vida"]), Color(0.9, 0.96, 1.0, 0.28), true, 0.1)
