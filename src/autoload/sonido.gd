extends Node
## Mezcla del juego. En headless conserva el estado lógico sin instanciar reproductores.

class BancoMusical:
	var capas: Array[AudioStreamPlayer] = []
	var mezcla: Vector3 = Vector3.ZERO
	var nivel: float = 0.0
	var destino: float = 0.0
	var velocidad: float = 0.0


## Cada efecto pedido con un id válido (suene o no: en headless no suena). Lo usan las pruebas para contar sonidos.
signal efecto_pedido(id: StringName)

var intensidad: float = 0.0
var activo: bool = false
var ultimo_efecto: StringName = &""
var pista_actual: StringName = &""
var modo_jefe: bool = false

var _voces_2d: Array[AudioStreamPlayer] = []
var _voces_3d: Array[AudioStreamPlayer3D] = []
var _streams_sfx: Dictionary = {}
var _proximo_efecto: Dictionary = {}
var _beeps: Dictionary = {}
var _reproductor_radio: AudioStreamPlayer = null
var _bancos: Array[BancoMusical] = []
var _banco_actual: int = -1
var _banco_siguiente: int = 0
var _reloj: float = 0.0
var _pico_intensidad: float = 0.0
var _calma_restante: float = 0.0
var _multiplicador_previo: float = 1.0
var _combo_previo: int = 0
var _fase_jefe: int = 0
var _mision: Mision = null
var _proxima_alerta: float = 0.0
var _proxima_fijacion: float = 0.0
var _sinteticos: Dictionary = {}
var _salud: Salud = null

## v1.2 · Voces habladas (DatosVoces). Clave de la voz que suena ("" = ninguna) y segundos que le quedan (estado lógico:
## también en headless). `ducking` 0..1: cuánto están bajadas la música y los efectos.
var voz_clave: String = ""
var ducking: float = 0.0
## Pruebas: en headless las voces son un no-op (duración 0); con esto se simulan (duración real del archivo, sin sonar).
var voces_simuladas: bool = false
var _voz_restante: float = 0.0
var _reproductor_voz: AudioStreamPlayer = null
var _efectos_ducking: Dictionary = {}
var _ducking_aplicado: float = -1.0


func _ready() -> void:
	# v1.5: con Movie Maker (--write-movie) el driver es Dummy pero el audio se graba en el video: también cuenta.
	activo = DisplayServer.get_name() != "headless" and (AudioServer.get_driver_name() != "Dummy" or OS.has_feature("movie"))
	Eventos.enemigo_destruido.connect(_al_derribo)
	Eventos.jugador_golpeado.connect(_al_golpe)
	Eventos.combo_cambio.connect(_al_combo)
	Eventos.jefe_fase.connect(_al_jefe)
	Eventos.tramo_iniciado.connect(_al_tramo)
	Eventos.mision_terminada.connect(_al_terminar)
	Eventos.coleccionable.connect(_al_coleccionable)
	Eventos.secreto_encontrado.connect(_al_secreto)
	get_tree().node_added.connect(_al_agregar_nodo)
	if not activo:
		return
	# Ajustes ya prepara los buses al arrancar y aplica cambios de volumen en vivo.
	Ajustes._preparar_buses()
	_crear_reproductores()


func efecto(id: StringName, posicion: Vector3 = Vector3.ZERO, tono_extra: float = 1.0) -> void:
	if not DatosAudio.EFECTOS.has(id) or not posicion.is_finite():
		return
	ultimo_efecto = id
	efecto_pedido.emit(id)
	if not activo or _reloj < float(_proximo_efecto.get(id, 0.0)):
		return
	var ficha: Array = DatosAudio.EFECTOS[id]
	var posicional: bool = bool(ficha[DatosAudio.CampoEfecto.POSICIONAL])
	var maximo: int = int(ficha[DatosAudio.CampoEfecto.VOCES])
	var voz: Node = _voz_libre(_voces_3d if posicional else _voces_2d, id, maximo)
	if voz == null:
		return
	var audio: AudioStream = _obtener_sintetico(id) if id in [&"aviso_fijacion", &"bengalas", &"misil_silbido", &"esquivado"] else _cargar_sfx(String(ficha[DatosAudio.CampoEfecto.RUTA]))
	if audio == null:
		return
	var volumen: float = float(ficha[DatosAudio.CampoEfecto.VOLUMEN_DB])
	if String(id).begins_with("ui_"):
		volumen += Ajustes.volumen_interfaz_db()
	var variacion: float = float(ficha[DatosAudio.CampoEfecto.VARIACION_TONO])
	var tono: float = 1.0 + Juego.rng.randf_range(-variacion, variacion) if variacion > 0.0 else 1.0
	tono = clampf(tono * tono_extra, 0.5, 2.2)
	voz.set_meta(&"efecto", id)
	if posicional:
		var voz_3d: AudioStreamPlayer3D = voz as AudioStreamPlayer3D
		voz_3d.global_position = posicion
		voz_3d.stream = audio
		voz_3d.volume_db = volumen
		voz_3d.pitch_scale = tono
		voz_3d.play()
	else:
		var voz_2d: AudioStreamPlayer = voz as AudioStreamPlayer
		voz_2d.stream = audio
		voz_2d.volume_db = volumen
		voz_2d.pitch_scale = tono
		voz_2d.play()
	_proximo_efecto[id] = _reloj + float(ficha[DatosAudio.CampoEfecto.INTERVALO])


## v1.2 · Foco (cámara lenta al fijar): sonido amortiguado con un filtro paso bajo en los buses de música y efectos
## (DatosFoco). `nivel` 0 = sin efecto (el filtro se apaga), 1 = máximo. En headless solo guarda el estado lógico.
var amortiguado: float = 0.0
var _filtros_foco: Dictionary = {}


func amortiguar(nivel: float) -> void:
	amortiguado = clampf(nivel, 0.0, 1.0)
	if not activo:
		return
	for bus: StringName in DatosFoco.BUSES_AMORTIGUADOS:
		var indice: int = AudioServer.get_bus_index(bus)
		if indice < 0:
			continue
		var filtro: AudioEffectLowPassFilter = _filtros_foco.get(bus) as AudioEffectLowPassFilter
		if filtro == null:
			if amortiguado <= 0.0:
				continue
			filtro = AudioEffectLowPassFilter.new()
			AudioServer.add_bus_effect(indice, filtro)
			_filtros_foco[bus] = filtro
		filtro.cutoff_hz = lerpf(DatosFoco.CORTE_LIBRE_HZ, DatosFoco.CORTE_HZ, amortiguado)
		for k: int in range(AudioServer.get_bus_effect_count(indice)):
			if AudioServer.get_bus_effect(indice, k) == filtro:
				AudioServer.set_bus_effect_enabled(indice, k, amortiguado > 0.001)


func fijar_intensidad(valor: float) -> void:
	intensidad = clampf(valor, 0.0, 1.0)
	_pico_intensidad = intensidad
	_calma_restante = DatosAudio.SEGUNDOS_CALMA if intensidad > 0.0 else 0.0


func musica_mision(id: StringName) -> void:
	var tema: StringName = id
	if tema == &"prueba":
		tema = &"m1"
	elif tema == &"infinito":
		tema = &"m4"
	elif tema == &"asalto":
		tema = &"m5"
	elif tema == &"relevo":
		tema = Juego.relevo_mundo if Juego.relevo_mundo in DatosCampana.ORDEN else &"m3"
	elif String(tema).begins_with("jefe_j"):
		tema = StringName("m" + String(tema).trim_prefix("jefe_j"))
	if not DatosAudio.MISIONES.has(tema) or pista_actual == tema:
		return
	_reiniciar_combate()
	var rutas: Array = DatosAudio.MISIONES[tema]
	_cambiar_pista(tema, rutas, true)


func musica(id_simple: StringName) -> void:
	if not DatosAudio.PISTAS.has(id_simple):
		return
	if pista_actual == id_simple and (not activo or _bancos[_banco_actual].capas[0].playing):
		return
	_reiniciar_combate()
	_cambiar_pista(id_simple, [DatosAudio.PISTAS[id_simple]], id_simple in DatosAudio.PISTAS_EN_BUCLE)


func parar_musica(fundido: float = DatosAudio.FUNDIDO) -> void:
	pista_actual = &""
	_reiniciar_combate()
	_banco_actual = -1
	for banco: BancoMusical in _bancos:
		_fundir(banco, 0.0, fundido)


func _process(delta: float) -> void:
	_reloj += delta
	if _calma_restante > 0.0:
		_calma_restante = maxf(0.0, _calma_restante - delta)
		intensidad = _pico_intensidad * _calma_restante / DatosAudio.SEGUNDOS_CALMA
	_actualizar_voz(delta)
	if not activo:
		return
	if _reloj >= _proxima_alerta:
		_proxima_alerta = _reloj + DatosAudio.SONDEO_ALERTAS
		_comprobar_alertas()
	_mezclar_musica(delta)


func _crear_reproductores() -> void:
	for _i: int in range(DatosAudio.POOL_2D):
		_voces_2d.append(_crear_player(&"Efectos"))
	for _i: int in range(DatosAudio.POOL_3D):
		var voz: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		voz.bus = &"Efectos"
		voz.unit_size = DatosAudio.UNIDAD_3D
		voz.max_distance = DatosAudio.DISTANCIA_3D
		add_child(voz)
		_voces_3d.append(voz)
	_reproductor_radio = _crear_player(&"Voces")
	_reproductor_voz = _crear_player(DatosVoces.BUS)
	_reproductor_voz.volume_db = DatosVoces.VOLUMEN_DB
	for _i: int in range(2):
		var banco: BancoMusical = BancoMusical.new()
		for _capa: int in range(3):
			banco.capas.append(_crear_player(&"Musica"))
		_bancos.append(banco)


func _crear_player(bus: StringName) -> AudioStreamPlayer:
	var reproductor: AudioStreamPlayer = AudioStreamPlayer.new()
	reproductor.bus = bus
	add_child(reproductor)
	return reproductor


func _voz_libre(voces: Array, id: StringName, maximo: int) -> Node:
	var libre: Node = null
	var simultaneas: int = 0
	for voz: Node in voces:
		if bool(voz.get("playing")):
			if voz.get_meta(&"efecto", &"") == id:
				simultaneas += 1
		elif libre == null:
			libre = voz
	return libre if simultaneas < maximo else null


func _cargar_sfx(ruta: String) -> AudioStream:
	if not _streams_sfx.has(ruta):
		_streams_sfx[ruta] = ResourceLoader.load(ruta) as AudioStream if ResourceLoader.exists(ruta) else null
	return _streams_sfx[ruta] as AudioStream


func _cambiar_pista(id: StringName, rutas: Array, bucle: bool) -> void:
	pista_actual = id
	if not activo:
		return
	var entrante: BancoMusical = _bancos[_banco_siguiente]
	var saliente: BancoMusical = _bancos[1 - _banco_siguiente]
	_banco_actual = _banco_siguiente
	_banco_siguiente = 1 - _banco_siguiente
	_fundir(saliente, 0.0, DatosAudio.FUNDIDO)
	_apagar_banco(entrante)
	entrante.mezcla = _objetivo_mezcla()
	for i: int in range(rutas.size()):
		var ruta: String = String(rutas[i])
		if not ResourceLoader.exists(ruta):
			continue
		var audio: AudioStreamOggVorbis = ResourceLoader.load(ruta) as AudioStreamOggVorbis
		if audio != null:
			audio.loop = bucle
			entrante.capas[i].stream = audio
			entrante.capas[i].volume_db = linear_to_db(DatosAudio.GANANCIA_MINIMA)
	# Ningún ciclo de mezcla puede intercalarse entre los play() de las tres capas.
	AudioServer.lock()
	for reproductor: AudioStreamPlayer in entrante.capas:
		if reproductor.stream != null:
			reproductor.play()
	AudioServer.unlock()
	_fundir(entrante, 1.0, DatosAudio.FUNDIDO)


func _fundir(banco: BancoMusical, destino: float, segundos: float) -> void:
	banco.destino = destino
	if segundos <= 0.0 or is_equal_approx(banco.nivel, destino):
		banco.nivel = destino
		banco.velocidad = 0.0
		if is_zero_approx(destino):
			_apagar_banco(banco)
		return
	banco.velocidad = absf(destino - banco.nivel) / segundos


func _apagar_banco(banco: BancoMusical) -> void:
	for reproductor: AudioStreamPlayer in banco.capas:
		reproductor.stop()
		reproductor.stream = null
	banco.nivel = 0.0
	banco.destino = 0.0
	banco.velocidad = 0.0


func _objetivo_mezcla() -> Vector3:
	var climax: float = clampf(inverse_lerp(DatosAudio.UMBRAL_CLIMAX, 1.0, intensidad), 0.0, 1.0)
	if DatosAudio.MISIONES.has(pista_actual):
		climax = maxf(climax, DatosAudio.MEZCLA_FASE_JEFE[_fase_jefe])
		return Vector3(1.0 - climax, intensidad * (1.0 - climax), climax)
	return Vector3(1.0, 0.0, 0.0)


func _mezclar_musica(delta: float) -> void:
	for i: int in range(_bancos.size()):
		var banco: BancoMusical = _bancos[i]
		if banco.nivel != banco.destino:
			banco.nivel = move_toward(banco.nivel, banco.destino, banco.velocidad * delta)
			if is_zero_approx(banco.nivel) and banco.destino == 0.0:
				_apagar_banco(banco)
		if banco.nivel <= 0.0:
			continue
		if i == _banco_actual:
			var paso: float = delta / DatosAudio.FUNDIDO
			var objetivo: Vector3 = _objetivo_mezcla()
			banco.mezcla = Vector3(
				move_toward(banco.mezcla.x, objetivo.x, paso),
				move_toward(banco.mezcla.y, objetivo.y, paso),
				move_toward(banco.mezcla.z, objetivo.z, paso))
		for capa: int in range(banco.capas.size()):
			var ganancia: float = banco.mezcla[capa] * banco.nivel * DatosAudio.VOLUMEN_CAPAS
			banco.capas[capa].volume_db = linear_to_db(maxf(ganancia, DatosAudio.GANANCIA_MINIMA))


func _reiniciar_combate() -> void:
	fijar_intensidad(0.0)
	_al_jefe(0)
	_combo_previo = 0
	_multiplicador_previo = 1.0


func _subir_intensidad(cantidad: float) -> void:
	fijar_intensidad(maxf(intensidad, minf(DatosAudio.UMBRAL_CLIMAX, intensidad + cantidad)))


func _al_agregar_nodo(nodo: Node) -> void:
	if nodo is Mision:
		_conectar_salud(null)
		_mision = nodo as Mision
		_reiniciar_combate()
	elif nodo is Hangar:
		musica(&"hangar")


func _al_derribo(_enemigo: Node3D, por_jugador: bool) -> void:
	if por_jugador:
		_subir_intensidad(DatosAudio.SUBIDA_DERRIBO)


func _al_golpe(_golpe: Golpe, dano: float) -> void:
	if dano > 0.0:
		_subir_intensidad(DatosAudio.SUBIDA_GOLPE)


func _al_combo(combo: int, multiplicador: float) -> void:
	if combo > _combo_previo:
		if multiplicador >= DatosAudio.MULTIPLICADOR_CLIMAX:
			fijar_intensidad(1.0)
		else:
			_subir_intensidad(DatosAudio.SUBIDA_COMBO)
	if multiplicador > _multiplicador_previo:
		efecto(&"combo_sube")
	elif combo == 0 and _combo_previo > 0:
		efecto(&"combo_pierde")
	_combo_previo = combo
	_multiplicador_previo = multiplicador


func _al_jefe(fase: int) -> void:
	_fase_jefe = clampi(fase, 0, DatosAudio.MEZCLA_FASE_JEFE.size() - 1)
	modo_jefe = _fase_jefe > 0


func _al_tramo(indice: int) -> void:
	musica_mision(Juego.mision_actual)
	if is_instance_valid(_mision) and _mision.is_inside_tree() and _mision.nave != null:
		_conectar_salud(_mision.nave.salud)
		var jefe: Jefe = _mision.jefe
		_al_jefe(jefe.fase if is_instance_valid(jefe) and not jefe.vencido else 0)
	if indice > 0:
		efecto(&"checkpoint")


func _al_terminar(resultado: Dictionary) -> void:
	musica(&"victoria" if bool(resultado.get("completada", false)) else &"derrota")


func _al_coleccionable(_id: StringName) -> void:
	efecto(&"coleccionable")


func _al_secreto(_id: StringName) -> void:
	efecto(&"secreto")


func _conectar_salud(salud: Salud) -> void:
	if is_instance_valid(_salud):
		if _salud == salud:
			return
		_salud.reparto.disconnect(_al_reparto)
	_salud = salud
	if _salud != null:
		_salud.reparto.connect(_al_reparto)


func _al_reparto(al_escudo: float, al_casco: float) -> void:
	if not is_instance_valid(_mision) or not _mision.is_inside_tree():
		return
	var posicion: Vector3 = _mision.nave.global_position
	if al_escudo > 0.0:
		efecto(&"escudo_roto" if _salud.escudo <= 0.0 else &"impacto_escudo", posicion)
	if al_casco > 0.0:
		efecto(&"impacto_casco")


func _comprobar_alertas() -> void:
	if not is_instance_valid(_mision) or not _mision.is_inside_tree() or _mision.finalizada:
		return
	if _mision.nave == null or not _mision.nave.activa or not is_instance_valid(_salud) or not _salud.viva():
		return
	var hay_misil: bool = _mision.amenaza_misil() < DatosAudio.ALERTA_MISIL_DISTANCIA
	if hay_misil:
		efecto(&"alerta_misil")
	else:
		var fij: Dictionary = _mision.estado_fijacion_enemiga()
		if bool(fij.get("activo", false)) and _reloj >= _proxima_fijacion:
			var prog: float = clampf(float(fij.get("progreso", 0.0)), 0.0, 1.0)
			_proxima_fijacion = _reloj + lerpf(0.42, 0.09, prog)
			efecto(&"aviso_fijacion", Vector3.ZERO, lerpf(0.95, 1.45, prog))
			Dispositivos.vibrar(&"fijacion", lerpf(0.35, 0.85, prog))
	if _salud.vida < _salud.vida_max * DatosAudio.ALERTA_CASCO_FRACCION:
		efecto(&"latido")


func _obtener_sintetico(id: StringName) -> AudioStream:
	if _sinteticos.has(id):
		return _sinteticos[id] as AudioStream
	var wav: AudioStreamWAV = _sintetizar_efecto_top_gun(id)
	_sinteticos[id] = wav
	return wav


func _sintetizar_efecto_top_gun(id: StringName) -> AudioStreamWAV:
	var tasa: int = 22050
	var dur: float = 0.075
	if id == &"bengalas":
		dur = 0.22
	elif id == &"misil_silbido":
		dur = 0.28
	elif id == &"esquivado":
		dur = 0.16
	var muestras: int = int(roundf(dur * float(tasa)))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(muestras * 2)
	var semilla: int = 137
	for i: int in range(muestras):
		var t: float = float(i) / float(tasa)
		var fr: float = float(i) / float(maxi(muestras - 1, 1))
		var onda: float = 0.0
		if id == &"aviso_fijacion":
			var env_f: float = sin(PI * fr) * exp(-t * 14.0)
			onda = sin(TAU * 1120.0 * t) * env_f
		elif id == &"bengalas":
			semilla = (semilla * 1103515245 + 12345) & 0x7fffffff
			var ruido: float = (float(semilla % 2000) / 1000.0) - 1.0
			var env_b: float = minf(1.0, fr * 8.0) * exp(-t * 9.0)
			onda = (ruido * 0.65 + sin(TAU * (320.0 - 140.0 * fr) * t) * 0.35) * env_b
		elif id == &"misil_silbido":
			var freq_s: float = lerpf(1600.0, 460.0, fr)
			var env_s: float = sin(PI * fr)
			onda = sin(TAU * freq_s * t) * env_s * 0.85
		else:
			var f_e: float = 780.0 if fr < 0.45 else 1180.0
			var env_e: float = sin(PI * fr) * exp(-t * 8.0)
			onda = sin(TAU * f_e * t) * env_e
		var muestra: int = clampi(int(roundf(onda * 15000.0)), -32768, 32767)
		bytes.encode_s16(i * 2, muestra)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = tasa
	wav.stereo = false
	wav.data = bytes
	return wav


func beep_radio(frecuencia: float, frecuencia_extra: float = 0.0, sfx_id: StringName = &"") -> void:
	ultimo_efecto = sfx_id if not sfx_id.is_empty() else &"beep_radio"
	if not activo:
		return
	var ficha: Array = DatosAudio.EFECTOS.get(sfx_id, [])
	var audio: AudioStream = null
	var volumen: float = DatosAudio.VOLUMEN_BEEP_SINTETICO
	if not ficha.is_empty():
		audio = _cargar_sfx(String(ficha[DatosAudio.CampoEfecto.RUTA]))
		volumen = float(ficha[DatosAudio.CampoEfecto.VOLUMEN_DB])
	if audio == null:
		audio = _obtener_beep(frecuencia, frecuencia_extra)
	_reproductor_radio.volume_db = volumen
	_reproductor_radio.stream = audio
	_reproductor_radio.play()


func _obtener_beep(frecuencia: float, frecuencia_extra: float) -> AudioStream:
	var clave_cache: String = "%.1f_%.1f" % [frecuencia, frecuencia_extra]
	if not _beeps.has(clave_cache):
		_beeps[clave_cache] = _sintetizar_beep(frecuencia, frecuencia_extra)
	return _beeps[clave_cache] as AudioStream


func _sintetizar_beep(frecuencia: float, frecuencia_extra: float) -> AudioStreamWAV:
	var tasa: int = 22050
	var muestras: int = int(roundf(0.045 * float(tasa)))
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(muestras * 2)
	var freq_a: float = maxf(frecuencia, 60.0)
	for i: int in range(muestras):
		var t: float = float(i) / float(tasa)
		var env: float = minf(1.0, float(i) / 60.0) * exp(-t * 48.0)
		var onda: float = sin(TAU * freq_a * t)
		if frecuencia_extra > 0.0:
			onda = onda * 0.5 + sin(TAU * frecuencia_extra * t) * 0.5
		var muestra: int = clampi(int(roundf(onda * env * 14000.0)), -32768, 32767)
		bytes.encode_s16(i * 2, muestra)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = tasa
	wav.stereo = false
	wav.data = bytes
	return wav


# --- Voces habladas (v1.2) -----------------------------------------------------------------------------------------

## ¿Las voces cuentan? Con audio real, o simuladas en pruebas. En headless sin simular, todo es un no-op.
func voces_disponibles() -> bool:
	return activo or voces_simuladas


## Reproduce la voz de una línea (si tiene archivo) y devuelve su duración en segundos; 0 si no hay voz o no hay audio.
## Corta la voz anterior. Nunca da error por faltar el archivo.
func reproducir_voz(clave: String) -> float:
	if not voces_disponibles():
		return 0.0
	var audio: AudioStream = DatosVoces.cargar(clave)
	if audio == null:
		return 0.0
	var duracion: float = audio.get_length()
	if duracion <= 0.0:
		return 0.0
	voz_clave = clave
	_voz_restante = duracion
	if activo and _reproductor_voz != null:
		_reproductor_voz.stream = audio
		_reproductor_voz.play()
	return duracion


func parar_voz() -> void:
	voz_clave = ""
	_voz_restante = 0.0
	if _reproductor_voz != null:
		_reproductor_voz.stop()


func voz_sonando() -> bool:
	return _voz_restante > 0.0


## Duración de la voz de cada clave que tenga archivo (para alargar subtítulos de cinemáticas). Vacío sin audio.
func duraciones_voz(claves: Array) -> Dictionary:
	var salida: Dictionary = {}
	if not voces_disponibles():
		return salida
	for clave: Variant in claves:
		var audio: AudioStream = DatosVoces.cargar(String(clave))
		if audio != null and audio.get_length() > 0.0:
			salida[String(clave)] = audio.get_length()
	return salida


func _actualizar_voz(delta: float) -> void:
	if _voz_restante > 0.0:
		_voz_restante = maxf(0.0, _voz_restante - delta)
		# Con audio real manda el reproductor (la cámara lenta del foco no estira el audio).
		if activo and _reproductor_voz != null and not _reproductor_voz.playing and _reproductor_voz.stream != null \
				and not get_tree().paused:
			_voz_restante = 0.0
		if _voz_restante <= 0.0:
			voz_clave = ""
	var destino: float = 1.0 if _voz_restante > 0.0 else 0.0
	if ducking != destino:
		var rampa: float = DatosVoces.DUCKING_ENTRADA if destino > ducking else DatosVoces.DUCKING_SALIDA
		ducking = move_toward(ducking, destino, delta / maxf(rampa, 0.001))
	if activo and not is_equal_approx(ducking, _ducking_aplicado):
		_aplicar_ducking()


## Baja la música y los efectos con un Amplify propio en cada bus (no toca el volumen que eligió el jugador).
func _aplicar_ducking() -> void:
	_ducking_aplicado = ducking
	for bus: Variant in DatosVoces.DUCKING_DB:
		var indice: int = AudioServer.get_bus_index(StringName(bus))
		if indice < 0:
			continue
		var efecto_bus: AudioEffectAmplify = _efectos_ducking.get(bus) as AudioEffectAmplify
		if efecto_bus == null:
			efecto_bus = AudioEffectAmplify.new()
			AudioServer.add_bus_effect(indice, efecto_bus)
			_efectos_ducking[bus] = efecto_bus
		efecto_bus.volume_db = float(DatosVoces.DUCKING_DB[bus]) * ducking
		for k: int in range(AudioServer.get_bus_effect_count(indice)):
			if AudioServer.get_bus_effect(indice, k) == efecto_bus:
				AudioServer.set_bus_effect_enabled(indice, k, ducking > 0.001)
