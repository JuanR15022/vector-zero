class_name Cinematica
extends Node3D
## Reproductor de cinemáticas en motor dirigido por datos (DatosCinematicas).
## Crea su AnimationPlayer por código (pistas de valor + método), barras negras 2,39:1, subtítulos con retrato y máquina
## de escribir, fundidos y saltar con mantener Aceptar (0,8 s) o inmediato si ya se vio.
## En headless y con el bot se salta sola sin errores salvo que `forzar_reproduccion = true` (pruebas y capturas).

signal terminada(id: StringName, saltada: bool)
signal plano_cambiado(indice: int)

const VELOCIDAD_TEXTO: float = 44.0
const INTERVALO_BOCA: float = 0.11
const COOLDOWN_BEEP: float = 0.055
const BARRAS_ONDA: int = 10
## Las tiras de luz de los decorados se ven de cerca y con glow: con la energía normal de "luz_fria" (2,6) quemaban la
## imagen en blanco. En cinemáticas se dibujan con esta energía.
const ENERGIA_TIRA_LUZ: float = 0.85

static var _tira_luz: StandardMaterial3D = null

var id_cinematica: StringName = &""
var ya_vista: bool = false
var forzar_reproduccion: bool = false
## Versión ampliada de la escena poscréditos (30 Núcleos de Datos); las demás cinemáticas la ignoran. Antes de configurar().
var completa: bool = false
var modo_manual: bool = false
## Propiedad animada por el AnimationPlayer creado por código.
var tiempo_plano_anim: float = 0.0

var _datos: Dictionary = {}
var _planos: Array = []
var _indice_plano: int = -1
var _duracion_plano: float = 0.0
var _reloj_global: float = 0.0
var _terminada: bool = false
var _es_headless: bool = false

var _camara: Camera3D = null
var _anim_player: AnimationPlayer = null
var _escena_plano: Node3D = null
var _fx_mundo: EfectosMundo = null
var _actores: Array[Dictionary] = []
var _luces_dinamicas: Array[Dictionary] = []
var _eventos_plano: Array = []
var _eventos_disparados: Array[bool] = []
var _rng_escena: RandomNumberGenerator = RandomNumberGenerator.new()

var _capa: CanvasLayer = null
var _barra_arriba: ColorRect = null
var _barra_abajo: ColorRect = null
var _linea_arriba: ColorRect = null
var _linea_abajo: ColorRect = null
var _velo_negro: ColorRect = null
var _velo_destello: ColorRect = null
var _cabecera_panel: PanelContainer = null
var _cabecera_lbl: Label = null
var _rotulo_lbl: Label = null
var _narrador_lbl: Label = null

var _sub_panel: PanelContainer = null
var _sub_estilo: CajaHolo = null
var _marco_retrato: Panel = null
var _estilo_marco: CajaHolo = null
var _retrato: TextureRect = null
var _nombre_lbl: Label = null
var _texto_lbl: Label = null
var _onda: Control = null

var _saltar_caja: HBoxContainer = null
var _saltar_anillo: Control = null
var _saltar_lbl: Label = null
var _progreso_saltar: float = 0.0
var _aceptar_suelto: bool = false

var _cache_texturas: Dictionary = {}
var _tex_normal: Texture2D = null
var _tex_habla: Texture2D = null
var _sub_activo: int = -1
var _fase_onda: float = 0.0
var _reloj_boca: float = 0.0
var _boca_abierta: bool = false
var _caracteres_acum: float = 0.0
var _letras_previas: int = 0
var _cooldown_beep: float = 0.0
var _frecuencia: float = 520.0
var _frecuencia_extra: float = 0.0
var _sfx_beep: StringName = &""
var _color_hablante: Color = TemaUI.CIAN
var _hablando: bool = false
## v1.2 · Voces (DatosVoces): clave de la última voz lanzada (un briefing reparte la misma clave en dos planos y no se
## repite), si el subtítulo actual tiene voz (sin "beeps") y velocidad de la máquina de escribir.
var _voz_clave: String = ""
var _con_voz: bool = false
var _velocidad_texto: float = VELOCIDAD_TEXTO


func configurar(id: StringName, vista: bool = false) -> bool:
	id_cinematica = id
	ya_vista = vista
	_datos = DatosCinematicas.obtener(id, completa)
	if _datos.is_empty():
		_planos = []
		return false
	_planos = _datos.get("planos", []) as Array
	return not _planos.is_empty()


func _ready() -> void:
	_es_headless = DisplayServer.get_name() == "headless"
	if _datos.is_empty() and id_cinematica != &"":
		configurar(id_cinematica, ya_vista)
	if _planos.is_empty():
		_auto_saltar.call_deferred()
		return
	if not forzar_reproduccion and (_es_headless or _es_bot()):
		_auto_saltar.call_deferred()
		return

	_camara = Camera3D.new()
	_camara.name = "CamaraCine"
	_camara.current = true
	_camara.far = 1600.0
	add_child(_camara)

	_anim_player = AnimationPlayer.new()
	_anim_player.name = "AnimCine"
	_anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_anim_player.callback_mode_method = AnimationMixer.ANIMATION_CALLBACK_MODE_METHOD_IMMEDIATE
	add_child(_anim_player)
	_anim_player.root_node = NodePath("..")

	if not _es_headless:
		_fx_mundo = EfectosMundo.new()
		_fx_mundo.name = "EfectosMundoCine"
		_fx_mundo.configurar(Efectos.limites_preset())
		add_child(_fx_mundo)
		Efectos.mundo = _fx_mundo

	Traza.paso_inicio()
	_ajustar_a_voces()
	_construir_ui()
	Traza.paso("cine.ui_y_voces")
	var musica_id: StringName = StringName(_datos.get("musica", &""))
	if musica_id != &"" and not modo_manual:
		Sonido.musica(musica_id)
	_cargar_plano(0)
	_actualizar_estado(0.0, true)


func _exit_tree() -> void:
	_parar_voz_propia()
	if _anim_player != null and is_instance_valid(_anim_player):
		_anim_player.stop()
	if _fx_mundo != null and Efectos.mundo == _fx_mundo:
		Efectos.mundo = null


func _process(delta: float) -> void:
	if _terminada or _planos.is_empty() or modo_manual:
		return
	_procesar_salto(delta)
	if _terminada:
		return
	avanzar(delta)


func _unhandled_input(evento: InputEvent) -> void:
	if _terminada or modo_manual or _planos.is_empty():
		return
	if ya_vista and _es_accion_saltar(evento):
		get_viewport().set_input_as_handled()
		saltar()


func avanzar(delta: float) -> void:
	if _terminada or _planos.is_empty():
		return
	var restante: float = maxf(delta, 0.0)
	while restante > 0.0 and not _terminada:
		if _indice_plano < 0 or _indice_plano >= _planos.size():
			_finalizar(false)
			return
		var falta: float = maxf(_duracion_plano - tiempo_plano_anim, 0.0)
		if falta <= 0.00001:
			_siguiente_plano()
			continue
		var paso: float = minf(restante, falta)
		if _anim_player != null:
			_anim_player.advance(paso)
		else:
			tiempo_plano_anim += paso
		_reloj_global += paso
		restante -= paso
		_actualizar_estado(paso, false)
		if tiempo_plano_anim >= _duracion_plano - 0.0001:
			_siguiente_plano()


func ir_a_tiempo(t_global: float) -> void:
	if _planos.is_empty():
		return
	var acumulado: float = 0.0
	var objetivo: int = _planos.size() - 1
	var t_local: float = 0.0
	for i: int in range(_planos.size()):
		var dur: float = float((_planos[i] as Dictionary).get("duracion", 1.0))
		if t_global <= acumulado + dur or i == _planos.size() - 1:
			objetivo = i
			t_local = clampf(t_global - acumulado, 0.0, dur)
			break
		acumulado += dur
	_reloj_global = maxf(t_global, 0.0)
	if objetivo != _indice_plano:
		_cargar_plano(objetivo)
	tiempo_plano_anim = t_local
	if _anim_player != null:
		_anim_player.seek(t_local, true)
	# Marcar eventos previos al tiempo pedido como ya resueltos sin disparar audio acumulado.
	for j: int in range(_eventos_plano.size()):
		var ev: Dictionary = _eventos_plano[j] as Dictionary
		_eventos_disparados[j] = float(ev.get("t", 0.0)) <= t_local
	_actualizar_estado(0.0, true)


func saltar() -> void:
	if _terminada:
		return
	_finalizar(true)


## Segunda partida: ya se vio el final de campaña (algunas líneas tienen variante "clave_tras_final").
func _tras_final() -> bool:
	var p: Variant = Guardado.datos.get("progreso")
	return p is Dictionary and Progreso.tras_final(p as Dictionary)


func _auto_saltar() -> void:
	if _terminada:
		return
	_finalizar(true)


func _finalizar(saltada: bool) -> void:
	if _terminada:
		return
	_terminada = true
	_parar_voz_propia()
	if _anim_player != null and is_instance_valid(_anim_player):
		_anim_player.stop()
	if _fx_mundo != null and Efectos.mundo == _fx_mundo:
		Efectos.mundo = null
	terminada.emit(id_cinematica, saltada)


func _siguiente_plano() -> void:
	var sig: int = _indice_plano + 1
	if sig >= _planos.size():
		_finalizar(false)
		return
	_cargar_plano(sig)
	_actualizar_estado(0.0, true)


func _cargar_plano(indice: int) -> void:
	Traza.paso_inicio()
	_indice_plano = indice
	var plano: Dictionary = _planos[indice] as Dictionary
	_duracion_plano = maxf(float(plano.get("duracion", 1.0)), 0.1)
	tiempo_plano_anim = 0.0
	_sub_activo = -1
	_hablando = false
	_rng_escena.seed = int(plano.get("semilla", 1000 + indice))

	if _escena_plano != null:
		remove_child(_escena_plano)
		_escena_plano.queue_free()
		_escena_plano = null
	_actores.clear()
	_luces_dinamicas.clear()

	_escena_plano = Node3D.new()
	_escena_plano.name = "Plano_%d" % indice
	add_child(_escena_plano)

	var entorno_id: StringName = StringName(plano.get("entorno", &"m1"))
	var datos_entorno: Dictionary = DatosCinematicas.entorno_especial(entorno_id)
	Entorno.crear(_escena_plano, datos_entorno)
	_construir_escenario(_escena_plano, plano)
	_crear_actores(_escena_plano, plano.get("actores", []) as Array)
	_crear_luces(_escena_plano, plano.get("luces", []) as Array)

	_eventos_plano = plano.get("eventos", []) as Array
	_eventos_disparados.clear()
	_eventos_disparados.resize(_eventos_plano.size())
	_eventos_disparados.fill(false)

	_construir_animacion_plano(_duracion_plano, _eventos_plano)
	_actualizar_rotulo(plano)
	Traza.paso("cine.plano_%d" % (indice + 1))
	plano_cambiado.emit(indice)


func _construir_animacion_plano(duracion: float, eventos: Array) -> void:
	if _anim_player == null:
		return
	# v1.4: sin este stop(), si el plano anterior acababa justo al final de un paso, play() de una animación con el mismo
	# nombre seguía desde la posición vieja y el plano nuevo se recortaba o se saltaba entero.
	_anim_player.stop()
	for lib_nombre: StringName in _anim_player.get_animation_library_list():
		_anim_player.remove_animation_library(lib_nombre)
	var anim: Animation = Animation.new()
	anim.length = duracion

	var pista_val: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(pista_val, NodePath(".:tiempo_plano_anim"))
	anim.track_insert_key(pista_val, 0.0, 0.0)
	anim.track_insert_key(pista_val, duracion, duracion)

	var pista_met: int = anim.add_track(Animation.TYPE_METHOD)
	anim.track_set_path(pista_met, NodePath("."))
	for i: int in range(eventos.size()):
		var ev: Dictionary = eventos[i] as Dictionary
		var t_ev: float = clampf(float(ev.get("t", 0.0)), 0.0, maxf(duracion - 0.01, 0.0))
		anim.track_insert_key(pista_met, t_ev, {"method": &"_ejecutar_evento", "args": [i]})

	var lib: AnimationLibrary = AnimationLibrary.new()
	lib.add_animation(&"plano", anim)
	_anim_player.add_animation_library(&"", lib)
	_anim_player.play(&"plano")
	_anim_player.seek(0.0, true)
	tiempo_plano_anim = 0.0


func _ejecutar_evento(idx: int) -> void:
	if idx < 0 or idx >= _eventos_plano.size():
		return
	if _eventos_disparados[idx]:
		return
	_eventos_disparados[idx] = true
	if modo_manual and _es_headless:
		return
	var ev: Dictionary = _eventos_plano[idx] as Dictionary
	var tipo: StringName = StringName(ev.get("tipo", &""))
	match tipo:
		&"sonido":
			Sonido.efecto(StringName(ev.get("id", &"")))
		&"trauma":
			Efectos.agregar_trauma(float(ev.get("cantidad", 0.3)))
		&"destello":
			Efectos.destello_pantalla(ev.get("color", Color.WHITE) as Color, float(ev.get("intensidad", 0.35)), float(ev.get("duracion", 0.25)))
		&"explosion":
			Efectos.explosion(ev.get("pos", Vector3.ZERO) as Vector3, float(ev.get("tamano", 8.0)))
			Sonido.efecto(&"explosion_grande")
		&"onda":
			if _fx_mundo != null and is_instance_valid(_fx_mundo):
				_fx_mundo.onda(
					ev.get("pos", Vector3.ZERO) as Vector3,
					ev.get("normal", Vector3.UP) as Vector3,
					float(ev.get("r0", 1.0)),
					float(ev.get("r1", 12.0)),
					float(ev.get("duracion", 0.5)),
					ev.get("color", Paleta.CIAN_PULSO) as Color
				)
		&"chispas":
			if _fx_mundo != null and is_instance_valid(_fx_mundo):
				_fx_mundo.chispas(
					ev.get("pos", Vector3.ZERO) as Vector3,
					int(ev.get("cantidad", 14)),
					ev.get("color", Paleta.CIAN_PULSO) as Color,
					26.0,
					0.45,
					1.1
				)
		&"rescate":
			Efectos.rescate_aliado(ev.get("pos", Vector3.ZERO) as Vector3)
		&"musica":
			# v1.4: cambio de pista a mitad de la cinemática (la intro pasa del tema del menú al de la alarma).
			if not modo_manual:
				Sonido.musica(StringName(ev.get("id", &"")))


func _actualizar_estado(delta: float, inmediato: bool) -> void:
	if _indice_plano < 0 or _indice_plano >= _planos.size():
		return
	var plano: Dictionary = _planos[_indice_plano] as Dictionary
	var u: float = clampf(tiempo_plano_anim / _duracion_plano, 0.0, 1.0)
	_actualizar_camara(plano, u)
	_actualizar_actores(u, delta)
	_actualizar_luces(u)
	_actualizar_subtitulo(plano, delta, inmediato)
	_actualizar_fundidos(plano)
	_actualizar_barras_cine()


func _actualizar_camara(plano: Dictionary, u: float) -> void:
	if _camara == null:
		return
	var cam: Dictionary = plano.get("camara", {}) as Dictionary
	var puntos_pos: Array = cam.get("pos", [Vector3(0.0, 4.0, 20.0), Vector3(0.0, 4.0, 10.0)]) as Array
	var puntos_mirar: Array = cam.get("mirar", [Vector3.ZERO]) as Array
	var fovs: Array = cam.get("fov", [65.0]) as Array
	var pos_cam: Vector3 = _evaluar_trayectoria(puntos_pos, u)
	var pos_mirar: Vector3 = _evaluar_trayectoria(puntos_mirar, u)
	var fov_val: float = _evaluar_escalar(fovs, u, 65.0)
	var temblor_base: float = float(cam.get("temblor", 0.0))
	var intensidad: float = temblor_base + Efectos.trauma * Efectos.trauma
	if intensidad > 0.0005:
		var t: float = _reloj_global * 26.0
		pos_cam += Vector3(sin(t * 1.1), cos(t * 1.4), sin(t * 0.9)) * (0.45 * intensidad)
	_camara.global_position = pos_cam
	_camara.global_basis = _mirar_seguro(pos_cam, pos_mirar)
	_camara.fov = clampf(fov_val, 32.0, 105.0)


func _actualizar_actores(u: float, delta: float) -> void:
	for entrada: Dictionary in _actores:
		var nodo: Node3D = entrada["nodo"] as Node3D
		if not is_instance_valid(nodo):
			continue
		var puntos: Array = entrada["puntos"] as Array
		var pos: Vector3 = _evaluar_trayectoria(puntos, u)
		nodo.position = pos
		var rot_vel: Vector3 = entrada["rot_vel"] as Vector3
		if rot_vel != Vector3.ZERO:
			nodo.rotation += rot_vel * delta
			if delta == 0.0:
				nodo.rotation = rot_vel * (_reloj_global * 0.5)
		elif puntos.size() >= 2:
			var u_sig: float = minf(u + 0.02, 1.0)
			var u_ant: float = maxf(u - 0.02, 0.0)
			var p_ant: Vector3 = _evaluar_trayectoria(puntos, u_ant)
			var p_sig: Vector3 = _evaluar_trayectoria(puntos, u_sig)
			if p_ant.distance_squared_to(p_sig) > 0.001:
				var base_dir: Basis = _mirar_seguro(p_ant, p_sig)
				var alabeo: Array = entrada["alabeo"] as Array
				var grados_roll: float = _evaluar_escalar(alabeo, u, 0.0)
				if absf(grados_roll) > 0.01:
					base_dir = base_dir * Basis(Vector3.FORWARD, deg_to_rad(grados_roll))
				nodo.basis = base_dir


func _actualizar_luces(_u: float) -> void:
	for entrada: Dictionary in _luces_dinamicas:
		var foco: OmniLight3D = entrada["nodo"] as OmniLight3D
		if not is_instance_valid(foco):
			continue
		var energia_base: float = float(entrada["energia"])
		var hz: float = float(entrada["parpadeo_hz"])
		if hz > 0.0:
			var pulso: float = 0.25 + 0.75 * (0.5 + 0.5 * sin(_reloj_global * TAU * hz))
			foco.light_energy = energia_base * pulso
		else:
			foco.light_energy = energia_base


func _crear_actores(padre: Node3D, lista: Array) -> void:
	for def: Dictionary in lista:
		var modelo_id: StringName = StringName(def.get("modelo", &"nave"))
		var nodo: Node3D = _instanciar_actor(modelo_id, StringName(def.get("pintura", &"")), StringName(def.get("id", &"")))
		var escala: float = float(def.get("escala", 1.0))
		if not is_equal_approx(escala, 1.0):
			nodo.scale = Vector3.ONE * escala
		if bool(def.get("estela", false)):
			var cola: Vector3 = nodo.get_meta(&"cola", Vector3(0.0, 0.0, 2.0)) as Vector3
			var chorro: MeshInstance3D = MeshInstance3D.new()
			var cono: CylinderMesh = CylinderMesh.new()
			cono.top_radius = 0.06
			cono.bottom_radius = 0.45
			cono.height = 5.5
			cono.radial_segments = 8
			var mat: StandardMaterial3D = StandardMaterial3D.new()
			var col_e: Color = def.get("color_estela", Paleta.CIAN_PULSO) as Color
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.albedo_color = Color(col_e.r * 1.4, col_e.g * 1.4, col_e.b * 1.4, 0.78)
			chorro.mesh = cono
			chorro.material_override = mat
			chorro.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			chorro.position = cola + Vector3(0.0, 0.0, 2.6)
			chorro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			nodo.add_child(chorro)
		padre.add_child(nodo)
		_actores.append({
			"nodo": nodo,
			"puntos": def.get("puntos", [Vector3.ZERO]) as Array,
			"alabeo": def.get("alabeo", [0.0]) as Array,
			"rot_vel": def.get("rot_vel", Vector3.ZERO) as Vector3,
		})


## Actor de la nave del jugador en las escenas (v1.3 M: sale con la silueta de la nave elegida, no siempre la base).
const ACTOR_JUGADOR: StringName = &"albatros"


func _instanciar_actor(modelo_id: StringName, pintura: StringName, id_actor: StringName = &"") -> Node3D:
	if modelo_id == &"nave" and id_actor == ACTOR_JUGADOR and DatosNaves.FICHAS.has(Juego.nave_elegida):
		var propia: Node3D = Modelos.visual_nave(Juego.nave_elegida)
		if pintura != &"":
			TemaUI.aplicar_pintura_visual(propia, pintura)
		return propia
	if modelo_id == &"capsula":
		var cap: Node3D = Node3D.new()
		cap.name = "Capsula"
		var cuerpo: MeshInstance3D = MeshInstance3D.new()
		var cil: CylinderMesh = CylinderMesh.new()
		cil.top_radius = 0.8
		cil.bottom_radius = 1.1
		cil.height = 3.2
		cuerpo.mesh = cil
		cuerpo.material_override = Materiales.obtener(&"estacion_acero")
		cap.add_child(cuerpo)
		var baliza: MeshInstance3D = MeshInstance3D.new()
		var esf: SphereMesh = SphereMesh.new()
		esf.radius = 0.55
		esf.height = 1.1
		var mat_v: StandardMaterial3D = StandardMaterial3D.new()
		mat_v.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_v.albedo_color = Paleta.VERDE_VITAL * 2.2
		baliza.mesh = esf
		baliza.material_override = mat_v
		baliza.position = Vector3(0.0, 1.9, 0.0)
		cap.add_child(baliza)
		return cap
	if modelo_id == &"holograma_marco":
		var holo: Node3D = Node3D.new()
		holo.name = "HologramaMarco"
		for i: int in range(3):
			var aro: MeshInstance3D = MeshInstance3D.new()
			aro.mesh = Mallas.obtener(&"onda")
			var mat_h: StandardMaterial3D = StandardMaterial3D.new()
			mat_h.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat_h.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat_h.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat_h.albedo_color = Color(0.0, 0.898, 1.0, 0.55)
			aro.material_override = mat_h
			aro.scale = Vector3.ONE * (3.6 + float(i) * 1.5)
			aro.rotation_degrees = Vector3(float(i) * 24.0, float(i) * 35.0, 0.0)
			holo.add_child(aro)
		return holo
	var visual_nodo: Node3D = Modelos.visual(modelo_id)
	if pintura != &"":
		TemaUI.aplicar_pintura_visual(visual_nodo, pintura)
	return visual_nodo


func _crear_luces(padre: Node3D, lista: Array) -> void:
	for def: Dictionary in lista:
		var foco: OmniLight3D = OmniLight3D.new()
		foco.position = def.get("pos", Vector3.ZERO) as Vector3
		foco.light_color = def.get("color", Color.WHITE) as Color
		var energia: float = float(def.get("energia", 4.0))
		foco.light_energy = energia
		foco.omni_range = float(def.get("alcance", 35.0))
		foco.shadow_enabled = false
		padre.add_child(foco)
		_luces_dinamicas.append({
			"nodo": foco,
			"energia": energia,
			"parpadeo_hz": float(def.get("parpadeo_hz", 0.0)),
		})


func _construir_escenario(padre: Node3D, plano: Dictionary) -> void:
	var escenario: StringName = StringName(plano.get("escenario", &"cinturon_vesta"))
	match escenario:
		&"cinturon_vesta":
			_poblar_rocas(padre, 26, Vector3(0.0, 0.0, -55.0), Vector3(130.0, 55.0, 120.0), Vector2(4.0, 16.0), &"roca_ceniza")
			_agregar_bloque(padre, Vector3(12.0, 2.0, -24.0), Vector3(2.4, 2.4, 2.4), &"baliza_secreto", Vector3(25.0, 35.0, 0.0))
		&"hangar_faro":
			_agregar_bloque(padre, Vector3(0.0, -1.8, 0.0), Vector3(36.0, 1.0, 54.0), &"estacion_acero")
			_agregar_bloque(padre, Vector3(0.0, 11.0, 0.0), Vector3(36.0, 1.2, 54.0), &"obsidiana")
			for lado: float in [-1.0, 1.0]:
				_agregar_bloque(padre, Vector3(lado * 16.0, 4.6, 0.0), Vector3(2.0, 12.0, 54.0), &"estacion_acero")
				_agregar_bloque(padre, Vector3(lado * 6.5, -1.2, 0.0), Vector3(0.45, 0.15, 44.0), &"luz_fria")
		&"compuerta_faro":
			for lado: float in [-1.0, 1.0]:
				_agregar_bloque(padre, Vector3(lado * 13.0, 2.0, -14.0), Vector3(12.0, 24.0, 4.0), &"estacion_acero")
				_agregar_bloque(padre, Vector3(lado * 7.2, 2.0, -13.5), Vector3(0.7, 20.0, 0.8), &"luz_fria")
			_poblar_rocas(padre, 16, Vector3(0.0, 0.0, -90.0), Vector3(90.0, 40.0, 80.0), Vector2(5.0, 14.0), &"roca_ceniza")
		&"catapulta_faro":
			for i: int in range(8):
				var z: float = -float(i) * 18.0
				_agregar_bloque(padre, Vector3(0.0, -2.5, z), Vector3(12.0, 0.8, 12.0), &"estacion_acero")
				for lado: float in [-1.0, 1.0]:
					_agregar_bloque(padre, Vector3(lado * 5.2, -1.6, z), Vector3(0.4, 0.4, 14.0), &"luz_fria")
			_poblar_rocas(padre, 18, Vector3(0.0, 0.0, -180.0), Vector3(110.0, 45.0, 90.0), Vector2(4.0, 12.0), &"roca_ceniza")
		&"orbita_aether":
			for i: int in range(12):
				var ang: float = TAU * float(i) / 12.0
				var pos: Vector3 = Vector3(cos(ang) * 44.0, -4.0, -16.0 + sin(ang) * 44.0)
				_agregar_bloque(padre, pos, Vector3(14.0, 4.0, 10.0), &"estacion_blanco", Vector3(0.0, rad_to_deg(-ang), 0.0))
				_agregar_bloque(padre, pos + Vector3(0.0, 3.0, 0.0), Vector3(12.0, 0.5, 6.0), &"panel_solar", Vector3(15.0, rad_to_deg(-ang), 0.0))
		&"puente_holograma", &"consola_expediente", &"holograma_mision":
			var col_mat: StringName = &"luz_fria" if escenario != &"consola_expediente" else &"linea_carmesi"
			_agregar_bloque(padre, Vector3(0.0, -2.5, 0.0), Vector3(24.0, 1.0, 24.0), &"obsidiana")
			_agregar_bloque(padre, Vector3(0.0, -1.9, 0.0), Vector3(7.0, 0.08, 7.0), col_mat)
			for i: int in range(6):
				var ang: float = TAU * float(i) / 6.0
				# Consolas bajas alrededor de la mesa (antes pilares de 14 m: tapaban al actor según el ángulo de la cámara).
				var pie: Vector3 = Vector3(cos(ang) * 14.0, -1.2, sin(ang) * 14.0)
				_agregar_bloque(padre, pie, Vector3(1.8, 1.6, 1.8), &"grafito_claro", Vector3(0.0, -rad_to_deg(ang), 0.0))
				_agregar_bloque(padre, pie + Vector3(0.0, 0.85, 0.0), Vector3(1.3, 0.08, 1.3), col_mat, Vector3(0.0, -rad_to_deg(ang), 0.0))
		&"nubes_fragua":
			_poblar_rocas(padre, 22, Vector3(0.0, -4.0, -35.0), Vector3(120.0, 50.0, 110.0), Vector2(10.0, 24.0), &"nube_ambar", &"nube")
			_agregar_bloque(padre, Vector3(0.0, 12.0, -85.0), Vector3(44.0, 24.0, 95.0), &"obsidiana")
			_agregar_bloque(padre, Vector3(0.0, 12.0, -42.0), Vector3(26.0, 2.0, 70.0), &"linea_carmesi")
		&"rumbo_nebula":
			_poblar_rocas(padre, 24, Vector3(0.0, 0.0, -50.0), Vector3(100.0, 40.0, 120.0), Vector2(8.0, 20.0), &"nube_turquesa", &"nube")
		&"compuerta_solar":
			for lado: float in [-1.0, 1.0]:
				_agregar_bloque(padre, Vector3(lado * 18.0, 2.0, -36.0), Vector3(18.0, 32.0, 6.0), &"poliedro_negro")
				_agregar_bloque(padre, Vector3(lado * 9.5, 2.0, -33.0), Vector3(1.2, 26.0, 1.2), &"filigrana_oro")
			_agregar_bloque(padre, Vector3(0.0, 2.0, -88.0), Vector3(32.0, 32.0, 6.0), &"plasma")
		&"flota_inerte":
			_poblar_rocas(padre, 18, Vector3(0.0, -10.0, -30.0), Vector3(140.0, 40.0, 90.0), Vector2(3.0, 9.0), &"estacion_acero")
		&"corona_calma", &"baliza_krane", &"sistema_calma":
			_poblar_rocas(padre, 18, Vector3(0.0, -4.0, -40.0), Vector3(110.0, 45.0, 100.0), Vector2(6.0, 18.0), &"nube_ambar", &"nube")
		&"regreso_faro":
			_agregar_bloque(padre, Vector3(0.0, 14.0, -34.0), Vector3(36.0, 14.0, 90.0), &"estacion_blanco")
			_agregar_bloque(padre, Vector3(0.0, 7.2, -34.0), Vector3(22.0, 1.2, 76.0), &"estacion_acero")
			for lado: float in [-1.0, 1.0]:
				_agregar_bloque(padre, Vector3(lado * 9.0, 6.4, -34.0), Vector3(0.8, 0.5, 70.0), &"luz_fria")
		&"faro_exterior":
			# v1.4: el portaaviones CIS Faro visto desde fuera y por debajo (casco, cubierta de vuelo, torre, motores y
			# balizas), con el gigante de Helión al fondo.
			_agregar_bloque(padre, Vector3(0.0, 16.0, -30.0), Vector3(40.0, 16.0, 150.0), &"estacion_blanco")
			_agregar_bloque(padre, Vector3(0.0, 7.4, -30.0), Vector3(26.0, 1.4, 132.0), &"estacion_acero")
			_agregar_bloque(padre, Vector3(0.0, 29.0, -62.0), Vector3(14.0, 12.0, 26.0), &"estacion_acero")
			_agregar_bloque(padre, Vector3(0.0, 38.0, -66.0), Vector3(3.0, 8.0, 3.0), &"grafito_claro")
			for lado: float in [-1.0, 1.0]:
				_agregar_bloque(padre, Vector3(lado * 10.0, 6.5, -30.0), Vector3(0.8, 0.5, 124.0), &"luz_fria")
				_agregar_bloque(padre, Vector3(lado * 22.0, 12.0, -30.0), Vector3(4.0, 6.0, 110.0), &"estacion_acero")
				_agregar_bloque(padre, Vector3(lado * 12.0, 16.0, -108.0), Vector3(9.0, 9.0, 6.0), &"luz_fria")
			for i: int in range(6):
				_agregar_bloque(padre, Vector3(0.0, 6.5, 30.0 - float(i) * 24.0), Vector3(20.0, 0.3, 0.8), &"luz_fria")
			_poblar_rocas(padre, 10, Vector3(0.0, -30.0, -60.0), Vector3(220.0, 40.0, 200.0), Vector2(8.0, 20.0), &"nube_ambar", &"nube")
		&"holograma_jefe":
			_poblar_rocas(padre, 14, Vector3(0.0, -6.0, -30.0), Vector3(95.0, 35.0, 80.0), Vector2(3.0, 10.0), &"roca")


func _agregar_bloque(padre: Node3D, pos: Vector3, tam: Vector3, mat_id: StringName, rot_deg: Vector3 = Vector3.ZERO, malla_id: StringName = &"caja") -> void:
	var malla: MeshInstance3D = MeshInstance3D.new()
	malla.mesh = Mallas.obtener(malla_id)
	malla.material_override = _tira_de_luz() if mat_id == &"luz_fria" else Materiales.obtener(mat_id)
	malla.position = pos
	malla.scale = tam
	malla.rotation_degrees = rot_deg
	malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(malla)


## "luz_fria" con menos energía para los decorados (copia propia: no cambia el material del resto del juego).
static func _tira_de_luz() -> Material:
	if _tira_luz == null:
		var base: Material = Materiales.obtener(&"luz_fria")
		if not base is StandardMaterial3D:
			return base
		_tira_luz = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
		_tira_luz.emission_energy_multiplier = ENERGIA_TIRA_LUZ
	return _tira_luz


func _poblar_rocas(padre: Node3D, cantidad: int, centro: Vector3, rango: Vector3, radio_rango: Vector2, mat_id: StringName, malla_id: StringName = &"roca_0") -> void:
	for _i: int in range(cantidad):
		var pos: Vector3 = centro + Vector3(
			_rng_escena.randf_range(-rango.x, rango.x),
			_rng_escena.randf_range(-rango.y, rango.y),
			_rng_escena.randf_range(-rango.z, rango.z)
		)
		if pos.length() < 18.0:
			continue
		var r: float = _rng_escena.randf_range(radio_rango.x, radio_rango.y)
		var rot: Vector3 = Vector3(_rng_escena.randf() * 360.0, _rng_escena.randf() * 360.0, _rng_escena.randf() * 360.0)
		_agregar_bloque(padre, pos, Vector3.ONE * r, mat_id, rot, malla_id)


func _construir_ui() -> void:
	_capa = CanvasLayer.new()
	_capa.name = "CapaCine"
	_capa.layer = 20
	add_child(_capa)

	_barra_arriba = ColorRect.new()
	_barra_arriba.color = Color(0.01, 0.015, 0.025, 1.0)
	_barra_arriba.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(_barra_arriba)

	_barra_abajo = ColorRect.new()
	_barra_abajo.color = Color(0.01, 0.015, 0.025, 1.0)
	_barra_abajo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(_barra_abajo)

	_linea_arriba = ColorRect.new()
	_linea_arriba.color = Color(TemaUI.CIAN.r, TemaUI.CIAN.g, TemaUI.CIAN.b, 0.45)
	_linea_arriba.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(_linea_arriba)

	_linea_abajo = ColorRect.new()
	_linea_abajo.color = Color(TemaUI.CIAN.r, TemaUI.CIAN.g, TemaUI.CIAN.b, 0.45)
	_linea_abajo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(_linea_abajo)

	# Cabecera de briefing (arriba a la izquierda).
	_cabecera_panel = PanelContainer.new()
	_cabecera_panel.visible = StringName(_datos.get("tipo", &"")) == &"briefing"
	_cabecera_panel.position = Vector2(36.0, 20.0)
	_cabecera_panel.add_theme_stylebox_override("panel", TemaUI.caja(TemaUI.PANEL_OSCURO, TemaUI.CIAN, 2, 6, 16, 10))
	_capa.add_child(_cabecera_panel)

	_cabecera_lbl = Label.new()
	_cabecera_lbl.text = "%s · %s" % [tr(String(_datos.get("subtitulo", ""))), tr(String(_datos.get("titulo", "")))]
	_cabecera_lbl.add_theme_font_size_override("font_size", 18)
	_cabecera_lbl.add_theme_color_override("font_color", TemaUI.CIAN)
	_cabecera_panel.add_child(_cabecera_lbl)

	# Rótulo de título de cinemática (esquina superior izquierda discreta).
	_rotulo_lbl = Label.new()
	_rotulo_lbl.position = Vector2(44.0, 26.0)
	_rotulo_lbl.add_theme_font_size_override("font_size", 26)
	_rotulo_lbl.add_theme_color_override("font_color", TemaUI.TITANIO)
	_rotulo_lbl.visible = false
	_capa.add_child(_rotulo_lbl)

	# Texto de narrador centrado para rótulo final ("HORIZONTE DESPEJADO").
	_narrador_lbl = Label.new()
	_narrador_lbl.set_anchors_preset(Control.PRESET_CENTER)
	_narrador_lbl.offset_left = -520.0
	_narrador_lbl.offset_right = 520.0
	_narrador_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_narrador_lbl.offset_top = -36.0
	_narrador_lbl.offset_bottom = 36.0
	_narrador_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_narrador_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_narrador_lbl.add_theme_font_size_override("font_size", 42)
	_narrador_lbl.add_theme_color_override("font_color", TemaUI.AMARILLO)
	_narrador_lbl.visible = false
	_capa.add_child(_narrador_lbl)

	# Panel de subtítulos abajo al centro con retrato y onda.
	_sub_estilo = TemaUI.caja(Color(0.04, 0.07, 0.12, 0.90), TemaUI.CIAN, 2, 8, 16, 12)
	_sub_panel = PanelContainer.new()
	_sub_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_sub_panel.offset_left = 180.0
	_sub_panel.offset_right = -260.0
	_sub_panel.offset_top = -152.0
	_sub_panel.offset_bottom = -28.0
	_sub_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# v1.2: el texto grande (tamaño de subtítulos) hace crecer el panel hacia arriba, nunca sobre el borde inferior.
	_sub_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if Ajustes.subtitulos_fondo_opaco():
		_sub_estilo.bg_color = DatosAccesibilidad.SUBTITULOS_FONDO
	_sub_panel.add_theme_stylebox_override("panel", _sub_estilo)
	_sub_panel.visible = false
	_capa.add_child(_sub_panel)

	var fila: HBoxContainer = HBoxContainer.new()
	fila.add_theme_constant_override("separation", 16)
	_sub_panel.add_child(fila)

	_estilo_marco = TemaUI.caja(Color(0.02, 0.04, 0.08, 0.95), TemaUI.CIAN, 2, 4, 2, 2)
	_marco_retrato = Panel.new()
	_marco_retrato.custom_minimum_size = Vector2(88.0, 88.0)
	_marco_retrato.add_theme_stylebox_override("panel", _estilo_marco)
	fila.add_child(_marco_retrato)

	_retrato = TextureRect.new()
	_retrato.set_anchors_preset(Control.PRESET_FULL_RECT)
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_marco_retrato.add_child(_retrato)

	var col_txt: VBoxContainer = VBoxContainer.new()
	col_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_txt.add_theme_constant_override("separation", 4)
	fila.add_child(col_txt)

	var cab_sub: HBoxContainer = HBoxContainer.new()
	cab_sub.add_theme_constant_override("separation", 12)
	col_txt.add_child(cab_sub)

	_nombre_lbl = Label.new()
	_nombre_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nombre_lbl.add_theme_font_size_override("font_size", roundi(float(DatosVoces.CINE_NOMBRE) * Ajustes.subtitulos_escala()))
	cab_sub.add_child(_nombre_lbl)

	_onda = Control.new()
	_onda.custom_minimum_size = Vector2(84.0, 20.0)
	_onda.draw.connect(_dibujar_onda)
	cab_sub.add_child(_onda)

	_texto_lbl = Label.new()
	_texto_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto_lbl.add_theme_font_size_override("font_size", roundi(float(DatosVoces.CINE_FUENTE) * Ajustes.subtitulos_escala()))
	_texto_lbl.add_theme_color_override("font_color", TemaUI.TEXTO)
	col_txt.add_child(_texto_lbl)

	# Indicador de saltar abajo a la derecha.
	_saltar_caja = HBoxContainer.new()
	_saltar_caja.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_saltar_caja.offset_left = -400.0
	_saltar_caja.offset_right = -24.0
	_saltar_caja.offset_top = -54.0
	_saltar_caja.offset_bottom = -16.0
	_saltar_caja.alignment = BoxContainer.ALIGNMENT_END
	_saltar_caja.add_theme_constant_override("separation", 10)
	_capa.add_child(_saltar_caja)

	_saltar_anillo = Control.new()
	_saltar_anillo.custom_minimum_size = Vector2(30.0, 30.0)
	_saltar_anillo.draw.connect(_dibujar_anillo_saltar)
	_saltar_caja.add_child(_saltar_anillo)

	_saltar_lbl = Label.new()
	_saltar_lbl.text = tr("CINE_SALTAR_YA" if ya_vista else "CINE_SALTAR_MANTENER")
	_saltar_lbl.add_theme_font_size_override("font_size", 14)
	_saltar_lbl.add_theme_color_override("font_color", TemaUI.TEXTO_TENUE)
	_saltar_caja.add_child(_saltar_lbl)

	_velo_destello = ColorRect.new()
	_velo_destello.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo_destello.color = Color(1.0, 1.0, 1.0, 0.0)
	_velo_destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(_velo_destello)

	_velo_negro = ColorRect.new()
	_velo_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo_negro.color = Color(0.0, 0.0, 0.0, 0.0)
	_velo_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(_velo_negro)


func _actualizar_barras_cine() -> void:
	if _capa == null or not is_inside_tree():
		return
	var vista_rect: Vector2 = get_viewport().get_visible_rect().size
	if vista_rect.x <= 0.0 or vista_rect.y <= 0.0:
		return
	var alto_util: float = vista_rect.x / DatosCinematicas.PROPORCION_CINE
	var alto_barra: float = maxf((vista_rect.y - alto_util) * 0.5, 42.0)
	_barra_arriba.position = Vector2.ZERO
	_barra_arriba.size = Vector2(vista_rect.x, alto_barra)
	_barra_abajo.position = Vector2(0.0, vista_rect.y - alto_barra)
	_barra_abajo.size = Vector2(vista_rect.x, alto_barra)
	_linea_arriba.position = Vector2(0.0, alto_barra)
	_linea_arriba.size = Vector2(vista_rect.x, 1.5)
	_linea_abajo.position = Vector2(0.0, vista_rect.y - alto_barra - 1.5)
	_linea_abajo.size = Vector2(vista_rect.x, 1.5)


func _actualizar_rotulo(plano: Dictionary) -> void:
	var clave: String = String(plano.get("rotulo", ""))
	if clave.is_empty():
		_rotulo_lbl.visible = false
		return
	_rotulo_lbl.text = tr(clave)
	_rotulo_lbl.visible = true


func _actualizar_subtitulo(plano: Dictionary, delta: float, inmediato: bool) -> void:
	var subs: Array = plano.get("subtitulos", []) as Array
	var encontrado: int = -1
	for i: int in range(subs.size()):
		var sub: Dictionary = subs[i] as Dictionary
		if tiempo_plano_anim >= float(sub.get("t0", 0.0)) and tiempo_plano_anim <= float(sub.get("t1", 0.0)):
			encontrado = i
			break
	if encontrado < 0:
		_sub_activo = -1
		_hablando = false
		_sub_panel.visible = false
		_narrador_lbl.visible = false
		return
	var actual: Dictionary = subs[encontrado] as Dictionary
	var personaje_id: StringName = StringName(actual.get("personaje", &"mateo"))
	if encontrado != _sub_activo:
		_sub_activo = encontrado
		var clave_sub: String = String(actual.get("clave", ""))
		if actual.has("clave_tras_final") and _tras_final():
			clave_sub = String(actual["clave_tras_final"])
		var texto_tr: String = tr(clave_sub)
		_lanzar_voz(clave_sub, texto_tr.length())
		if personaje_id == &"narrador":
			_sub_panel.visible = false
			_narrador_lbl.text = texto_tr
			_narrador_lbl.visible = true
			_hablando = false
			return
		_narrador_lbl.visible = false
		var info: Dictionary = DatosRadioGuion.personaje(personaje_id)
		_color_hablante = info["color"] as Color
		_sub_estilo.border_color = _color_hablante
		_estilo_marco.border_color = _color_hablante
		_nombre_lbl.add_theme_color_override("font_color", _color_hablante)
		_nombre_lbl.text = tr(String(info["nombre"]))
		_texto_lbl.text = texto_tr
		_frecuencia = float(info["frecuencia"])
		_frecuencia_extra = float(info.get("frecuencia_extra", 0.0))
		_sfx_beep = StringName(info.get("sfx", &""))
		_tex_normal = _cargar_textura(String(info["retrato"]))
		_tex_habla = _cargar_textura(String(info["retrato_habla"]))
		_retrato.texture = _tex_normal
		_sub_panel.visible = Ajustes.subtitulos_activos()
		if inmediato:
			_texto_lbl.visible_characters = -1
			_hablando = false
		else:
			_texto_lbl.visible_characters = 0
			_caracteres_acum = 0.0
			_letras_previas = 0
			_cooldown_beep = 0.0
			_reloj_boca = 0.0
			_boca_abierta = false
			_hablando = true
		return
	if personaje_id == &"narrador":
		return
	if inmediato:
		_texto_lbl.visible_characters = -1
		_hablando = false
		return
	_cooldown_beep = maxf(0.0, _cooldown_beep - delta)
	if _hablando:
		_fase_onda += delta * 14.0
		_reloj_boca += delta
		if _reloj_boca >= INTERVALO_BOCA:
			_reloj_boca = 0.0
			_boca_abierta = not _boca_abierta
			_retrato.texture = _tex_habla if (_boca_abierta and _tex_habla != null) else _tex_normal
		_caracteres_acum += delta * _velocidad_texto
		var total_chars: int = _texto_lbl.get_total_character_count()
		var nuevos: int = mini(total_chars, int(floorf(_caracteres_acum)))
		if nuevos > _letras_previas:
			if _cooldown_beep <= 0.0 and not modo_manual and not _con_voz:
				Sonido.beep_radio(_frecuencia, _frecuencia_extra, _sfx_beep)
				_cooldown_beep = COOLDOWN_BEEP
			_letras_previas = nuevos
			_texto_lbl.visible_characters = nuevos
		if nuevos >= total_chars:
			_hablando = false
			_boca_abierta = false
			_retrato.texture = _tex_normal
	_onda.queue_redraw()


## v1.2: con audio de verdad, los subtítulos con voz (y sus planos) se alargan para que cada voz quepa entera.
func _ajustar_a_voces() -> void:
	if modo_manual or not Sonido.voces_disponibles():
		return
	var claves: Array = []
	for plano: Variant in _planos:
		for sub: Variant in ((plano as Dictionary).get("subtitulos", []) as Array):
			claves.append(DatosVoces.clave_subtitulo(sub as Dictionary, _tras_final()))
	var duraciones: Dictionary = Sonido.duraciones_voz(claves)
	if not duraciones.is_empty():
		_planos = DatosVoces.ajustar_planos(_planos, duraciones, _tras_final())


## Lanza la voz de un subtítulo nuevo (una sola vez por clave seguida) y ajusta la máquina de escribir a su duración.
func _lanzar_voz(clave_sub: String, caracteres: int) -> void:
	if modo_manual:
		return
	if clave_sub == _voz_clave:
		return
	_voz_clave = clave_sub
	var voz: float = Sonido.reproducir_voz(clave_sub)
	_con_voz = voz > 0.0
	_velocidad_texto = VELOCIDAD_TEXTO
	if _con_voz:
		_velocidad_texto = maxf(float(caracteres) / maxf(voz * DatosVoces.FRACCION_TEXTO, 0.3), 6.0)


func _parar_voz_propia() -> void:
	if not _voz_clave.is_empty() and Sonido.voz_clave == _voz_clave:
		Sonido.parar_voz()
	_voz_clave = ""
	_con_voz = false


func _actualizar_fundidos(plano: Dictionary) -> void:
	var ent: float = float(plano.get("fundido_entrada", 0.0))
	var sal: float = float(plano.get("fundido_salida", 0.0))
	var alfa_negro: float = 0.0
	if ent > 0.0 and tiempo_plano_anim < ent:
		alfa_negro = maxf(alfa_negro, 1.0 - tiempo_plano_anim / ent)
	if sal > 0.0 and tiempo_plano_anim > _duracion_plano - sal:
		alfa_negro = maxf(alfa_negro, 1.0 - (_duracion_plano - tiempo_plano_anim) / sal)
	_velo_negro.color.a = clampf(alfa_negro, 0.0, 1.0)
	_velo_destello.color = Color(Efectos.destello_color.r, Efectos.destello_color.g, Efectos.destello_color.b, Efectos.destello_alfa)


func _procesar_salto(delta: float) -> void:
	# v1.5 (revisión Codex): lo pulsado con la transición todavía delante tampoco salta la escena (hay que soltarlo).
	if Transicion.bloqueando:
		_aceptar_suelto = false
		return
	# v1.5: el botón con que se llegó a la escena (Despegar, Continuar, saltar la anterior) no la salta: hasta que se
	# suelta una vez, mantenerlo no cuenta. Antes una escena ya vista se saltaba sola con ese mismo toque.
	if not _aceptar_suelto:
		_aceptar_suelto = not _manteniendo_aceptar()
		return
	if _manteniendo_aceptar():
		if ya_vista:
			saltar()
			return
		_progreso_saltar = minf(1.0, _progreso_saltar + delta / DatosCinematicas.DURACION_SALTAR)
		_saltar_anillo.queue_redraw()
		if _progreso_saltar >= 1.0:
			saltar()
	elif _progreso_saltar > 0.0:
		_progreso_saltar = maxf(0.0, _progreso_saltar - delta * 2.5)
		_saltar_anillo.queue_redraw()


static func _manteniendo_aceptar() -> bool:
	return (
		Input.is_action_pressed(&"ui_accept")
		or Input.is_action_pressed(&"barrel")
		or Input.is_action_pressed(&"disparo")
	)


static func _es_accion_saltar(evento: InputEvent) -> bool:
	return (
		evento.is_action_pressed(&"ui_accept")
		or evento.is_action_pressed(&"barrel")
		or evento.is_action_pressed(&"ui_cancel")
	)


func _dibujar_anillo_saltar() -> void:
	var centro: Vector2 = _saltar_anillo.size * 0.5
	var radio: float = minf(centro.x, centro.y) - 3.0
	_saltar_anillo.draw_arc(centro, radio, 0.0, TAU, 24, Color(0.35, 0.45, 0.60, 0.6), 2.5)
	if _progreso_saltar > 0.0:
		var fin_ang: float = -PI * 0.5 + TAU * _progreso_saltar
		_saltar_anillo.draw_arc(centro, radio, -PI * 0.5, fin_ang, 28, TemaUI.CIAN, 3.2)


func _dibujar_onda() -> void:
	var ancho: float = _onda.size.x
	var alto: float = _onda.size.y
	var paso: float = ancho / float(BARRAS_ONDA)
	for i: int in range(BARRAS_ONDA):
		var h: float = 3.0
		if _hablando:
			var onda_val: float = 0.5 + 0.5 * sin(_fase_onda + float(i) * 0.75)
			h = 4.0 + onda_val * (alto - 6.0)
		var x: float = float(i) * paso + 1.0
		var y: float = (alto - h) * 0.5
		_onda.draw_rect(Rect2(Vector2(x, y), Vector2(maxf(paso - 3.0, 2.0), h)), _color_hablante)


func _cargar_textura(ruta: String) -> Texture2D:
	if _cache_texturas.has(ruta):
		return _cache_texturas[ruta] as Texture2D
	if not ResourceLoader.exists(ruta):
		return null
	var tex: Texture2D = ResourceLoader.load(ruta) as Texture2D
	_cache_texturas[ruta] = tex
	return tex


static func _evaluar_trayectoria(puntos: Array, u: float) -> Vector3:
	var n: int = puntos.size()
	if n == 0:
		return Vector3.ZERO
	if n == 1:
		return puntos[0] as Vector3
	var t_norm: float = clampf(u, 0.0, 1.0) * float(n - 1)
	var i1: int = clampi(int(floorf(t_norm)), 0, n - 2)
	var frac: float = t_norm - float(i1)
	var p0: Vector3 = puntos[maxi(i1 - 1, 0)] as Vector3
	var p1: Vector3 = puntos[i1] as Vector3
	var p2: Vector3 = puntos[mini(i1 + 1, n - 1)] as Vector3
	var p3: Vector3 = puntos[mini(i1 + 2, n - 1)] as Vector3
	return _catmull_rom(p0, p1, p2, p3, frac)


static func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2: float = t * t
	var t3: float = t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


static func _evaluar_escalar(valores: Array, u: float, defecto: float) -> float:
	var n: int = valores.size()
	if n == 0:
		return defecto
	if n == 1:
		return float(valores[0])
	var t_norm: float = clampf(u, 0.0, 1.0) * float(n - 1)
	var i: int = clampi(int(floorf(t_norm)), 0, n - 2)
	var frac: float = smoothstep(0.0, 1.0, t_norm - float(i))
	return lerpf(float(valores[i]), float(valores[i + 1]), frac)


static func _mirar_seguro(origen: Vector3, destino: Vector3) -> Basis:
	var dir: Vector3 = destino - origen
	if dir.length_squared() < 0.0001:
		return Basis.IDENTITY
	var eje_z: Vector3 = dir.normalized()
	var arriba: Vector3 = Vector3.UP if absf(eje_z.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	return Basis.looking_at(eje_z, arriba)


static func _es_bot() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if arg == "--bot" or arg.begins_with("--jefe="):
			return true
	return false
