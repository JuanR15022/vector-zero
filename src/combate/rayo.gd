class_name Rayo
extends Node3D
## Haz continuo con AVISO (Cañonera Rayo, jefes): primero una línea guía fina durante `guia` s y después el rayo grueso
## durante `duracion` s que hace `dps` de daño por segundo al jugador si lo toca (golpe LASER: el barrel roll lo
## esquiva). Las rocas lo cortan (un rayo por tick contra el mundo). Es hijo de quien lo emite (muere con él) pero se
## coloca en coordenadas del mundo. Se registra en `mision.rayos` para que el bot lo esquive.
## Modos de puntería: SEGUIR (gira hacia el jugador a `giro` rad/s; más lento con el rayo encendido), GIRAR (rota
## alrededor de `eje` a `giro` rad/s, solo encendido: barridos y haces giratorios), FIJO (no se mueve).

const SEGUIR: StringName = &"seguir"
const GIRAR: StringName = &"girar"
const FIJO: StringName = &"fijo"
## El daño se aplica en paquetes cada TICK_DANO s (menos golpes y señales por segundo).
const TICK_DANO: float = 0.1
## Con el rayo encendido el seguimiento se frena a esta fracción (barrido legible).
const FRENO_ACTIVO: float = 0.45

var mision: Mision = null
var direccion: Vector3 = Vector3.FORWARD
var desplazamiento: Vector3 = Vector3.ZERO
var alcance: float = 400.0
var ancho: float = 2.0
var dps: float = 24.0
var guia: float = 1.0
var duracion: float = 1.2
var modo: StringName = SEGUIR
var giro: float = 0.4
var eje: Vector3 = Vector3.UP
var tiempo: float = 0.0
var largo: float = 400.0
## v1.2 (Francotirador): los últimos "fijar_antes" s de la guía la línea deja de seguir al jugador (ventana para
## apartarse); "carga_visible" engrosa la guía mientras carga. Sonidos y materiales opcionales (por defecto los de siempre).
var fijar_antes: float = 0.0
var carga_visible: bool = false
var sonido_aviso: StringName = &"aviso_rayo"
var sonido: StringName = &"rayo"
var material_guia: Material = null
var material_activo: Material = null
var _acumulado: float = 0.0
var _reloj_dano: float = 0.0
var _dibujo: MeshInstance3D = null
var _consulta: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()


## `def`: guia, duracion, dps, alcance, ancho, modo, giro. `dir` inicial en el mundo; `offset` local al emisor.
func configurar(duenia: Mision, def: Dictionary, dir: Vector3, offset: Vector3 = Vector3.ZERO, eje_giro: Vector3 = Vector3.UP) -> void:
	mision = duenia
	direccion = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	desplazamiento = offset
	guia = maxf(0.4, float(def.get("guia", 1.0)))
	duracion = float(def.get("duracion", 1.2))
	dps = float(def.get("dps", 24.0)) * Juego.factor(&"dano")
	alcance = float(def.get("alcance", 400.0))
	ancho = float(def.get("ancho", 2.0))
	modo = StringName(def.get("modo", SEGUIR))
	giro = float(def.get("giro", 0.4))
	eje = eje_giro.normalized() if eje_giro.length_squared() > 0.0001 else Vector3.UP
	largo = alcance
	fijar_antes = clampf(float(def.get("fijar_antes", 0.0)), 0.0, guia)
	carga_visible = bool(def.get("carga_visible", false))
	sonido_aviso = StringName(def.get("sonido_aviso", &"aviso_rayo"))
	sonido = StringName(def.get("sonido", &"rayo"))
	material_guia = def.get("material_guia", null) as Material
	material_activo = def.get("material_activo", null) as Material


func _ready() -> void:
	top_level = true
	_consulta.collision_mask = Capas.MUNDO
	_dibujo = MeshInstance3D.new()
	_dibujo.mesh = Mallas.obtener(&"rayo")
	_dibujo.material_override = material_guia if material_guia != null else Materiales.obtener(&"aviso")
	_dibujo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dibujo)
	if mision != null:
		mision.rayos.append(self)
	if sonido_aviso != &"":
		Sonido.efecto(sonido_aviso, global_position)
	_colocar()


func _exit_tree() -> void:
	if mision != null:
		mision.rayos.erase(self)


func en_guia() -> bool:
	return tiempo < guia


func activo() -> bool:
	return tiempo >= guia and tiempo < guia + duracion


## Segundos que faltan para que se encienda (0 si ya está encendido).
func falta_encender() -> float:
	return maxf(0.0, guia - tiempo)


## ¿La guía ya dejó de seguir al jugador? (solo con "fijar_antes" > 0).
func fijado() -> bool:
	return fijar_antes > 0.0 and en_guia() and tiempo >= guia - fijar_antes


func origen() -> Vector3:
	return global_position


func fin() -> Vector3:
	return global_position + direccion * largo


## Distancia de un punto a la línea del rayo.
func distancia_a(punto: Vector3) -> float:
	return Mision.segmento_distancia(punto, origen(), fin())


func _physics_process(delta: float) -> void:
	# Dueño aturdido por la Bomba EMP: el aviso queda congelado y el disparo ya encendido se corta (antes el rayo, que se
	# procesa solo, seguía cargando y disparaba igual).
	var duenio: Node = get_parent()
	if duenio is Enemigo and (duenio as Enemigo).aturdido > 0.0:
		if activo():
			queue_free()
		return
	var antes: bool = activo()
	tiempo += delta
	if tiempo >= guia + duracion:
		queue_free()
		return
	var nave: Nave = _nave()
	match modo:
		SEGUIR:
			if nave != null and not fijado():
				var velocidad_giro: float = giro * (FRENO_ACTIVO if activo() else 1.0)
				direccion = Util3D.girar_hacia(direccion, nave.global_position - global_position, velocidad_giro * delta)
		GIRAR:
			# La guía marca dónde empieza; gira solo encendido.
			if activo():
				direccion = direccion.rotated(eje, giro * delta).normalized()
	_colocar()
	if activo() and not antes:
		_dibujo.material_override = material_activo if material_activo != null else Materiales.obtener(&"laser_enemigo")
		Sonido.efecto(sonido, global_position)
	if not activo() or nave == null:
		return
	var alcance_nave: float = ancho + float(nave.datos["radio_colision"])
	if distancia_a(nave.global_position) <= alcance_nave:
		_acumulado += dps * delta
	_reloj_dano -= delta
	if _reloj_dano <= 0.0:
		_reloj_dano = TICK_DANO
		if _acumulado > 0.0:
			var golpe: Golpe = Golpe.new(_acumulado, Golpe.LASER, get_parent(), nave.global_position)
			golpe.bando = Capas.BANDO_ENEMIGO
			nave.salud.recibir(golpe)
			_acumulado = 0.0


func _nave() -> Nave:
	if mision == null or mision.nave == null or not mision.nave.activa:
		return null
	return mision.nave


## Sigue al emisor, recorta el largo con las rocas y estira la malla (fina en la guía, gruesa encendido).
func _colocar() -> void:
	var padre: Node3D = get_parent() as Node3D
	if padre != null:
		global_position = padre.global_transform * desplazamiento
	largo = alcance
	if is_inside_tree():
		_consulta.from = global_position
		_consulta.to = global_position + direccion * alcance
		var choque: Dictionary = get_world_3d().direct_space_state.intersect_ray(_consulta)
		if not choque.is_empty():
			largo = global_position.distance_to(choque["position"])
	var grosor: float = ancho * 0.8 if activo() else 0.18
	if carga_visible and not activo():
		# La guía se engrosa al cargar y, fija, parpadea.
		grosor = lerpf(0.1, 0.5, clampf(tiempo / maxf(guia, 0.01), 0.0, 1.0))
		if fijado() and fposmod(tiempo, 0.12) < 0.05:
			grosor *= 0.35
	_dibujo.transform = Transform3D(Util3D.mirando(direccion).scaled_local(Vector3(grosor, grosor, largo)), direccion * largo * 0.5)
