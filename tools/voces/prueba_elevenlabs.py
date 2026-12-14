"""Pruebas del motor elevenlabs SIN red y SIN clave real (API simulada): caché, reintentos ante 429, presupuesto con
reserva, que la clave no salga en ningún sitio y una generación completa de punta a punta con audio de mentira.

Uso: py -3.13 -X utf8 tools/voces/prueba_elevenlabs.py   (sale 0 si todo pasa)
"""
from __future__ import annotations

import base64
import io
import http.client
import json
import subprocess
import sys
import tempfile
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path
from unittest.mock import patch

DIR_VOCES = Path(__file__).resolve().parent
sys.path.insert(0, str(DIR_VOCES))
import casting_elevenlabs as cal  # noqa: E402
import elevenlabs as el  # noqa: E402
import generar_voces as gv  # noqa: E402
import motor_elevenlabs as mel  # noqa: E402
import muestra_elevenlabs as mue  # noqa: E402

CLAVE_FALSA = "sk_prueba_NO_ES_REAL_123456"
fallos: list[str] = []


def comprobar(condicion: bool, nombre: str) -> None:
    print(("  ok    " if condicion else "  FALLA ") + nombre)
    if not condicion:
        fallos.append(nombre)


def audio_falso(segundos: float = 1.2) -> bytes:
    """Un mp3 con una 'voz' sintética (tono con vibrato y dos pausas) para pasar por toda la cadena."""
    r = subprocess.run(["ffmpeg", "-v", "error", "-f", "lavfi", "-i",
                        f"sine=frequency=170:duration={segundos},tremolo=f=4:d=0.9", "-ac", "1", "-ar", "44100",
                        "-b:a", "128k", "-f", "mp3", "pipe:1"], capture_output=True, check=True)
    return r.stdout


class ApiFalsa:
    def __init__(self, limite: int = 30000, usados: int = 0, plan: str = "starter", fallos_429: int = 0,
                 rechazar_v3: bool = False, fallos_500: int = 0, fallos_500_get: int = 0):
        self.limite, self.usados, self.plan, self.fallos_429 = limite, usados, plan, fallos_429
        self.fallos_500, self.fallos_500_get = fallos_500, fallos_500_get
        self.rechazar_v3 = rechazar_v3
        self.llamadas: list[tuple[str, str]] = []
        self.cuerpos: list[dict] = []
        self.cabeceras: list[dict] = []
        self.audio = audio_falso()

    def __call__(self, metodo, url, cabeceras, cuerpo, espera):
        self.llamadas.append((metodo, url))
        self.cabeceras.append(dict(cabeceras))
        if "/v1/user/subscription" in url:
            if self.fallos_500_get > 0:
                self.fallos_500_get -= 1
                return 503, {}, b'{"detail":"ocupado"}'
            return 200, {}, json.dumps({"tier": self.plan, "status": "active", "character_count": self.usados,
                                        "character_limit": self.limite, "next_character_count_reset_unix": 1798761600,
                                        "voice_slots_used": 0, "voice_limit": 10}).encode()
        if "/v1/voices/" in url:
            vid = url.rsplit("/", 1)[-1]
            categoria = "premade" if vid.startswith("pre_") else ("generated" if vid.startswith(("gen_", "voz_")) else "cloned")
            return 200, {}, json.dumps({"voice_id": vid, "category": categoria}).encode()
        if "/v2/voices" in url:
            return 200, {}, json.dumps({"voices": [{"voice_id": "pre_1", "name": "Mateo Pre",
                                                    "labels": {"gender": "male", "age": "young",
                                                               "accent": "latin american", "language": "es"}}]}).encode()
        if "/v1/text-to-voice/design" in url:
            datos = json.loads(cuerpo.decode("utf-8"))
            self.cuerpos.append(datos)
            b64 = base64.b64encode(self.audio).decode("ascii")
            generacion = self.posts("/v1/text-to-voice/design")
            previews = [{"generated_voice_id": f"gen_{generacion}_{i}", "audio_base_64": b64,
                         "media_type": "audio/mpeg", "duration_secs": 1.2} for i in (1, 2, 3)]
            self.usados += len(datos["text"]) * 3
            return 200, {}, json.dumps({"previews": previews}).encode()
        if "/v1/text-to-voice" in url:
            datos = json.loads(cuerpo.decode("utf-8"))
            self.cuerpos.append(datos)
            return 200, {}, json.dumps({"voice_id": "voz_creada_" + datos["generated_voice_id"]}).encode()
        if "/v1/text-to-speech/" in url:
            if self.fallos_500 > 0:
                self.fallos_500 -= 1
                return 500, {}, b'{"detail":"error interno"}'
            if self.fallos_429 > 0:
                self.fallos_429 -= 1
                return 429, {"retry-after": "3"}, json.dumps({"detail": {"status": "too_many_concurrent_requests",
                                                                          "message": "espera " + cabeceras["xi-api-key"]}}).encode()
            datos = json.loads(cuerpo.decode("utf-8"))
            if self.rechazar_v3 and datos.get("model_id") == "eleven_v3":
                return 422, {}, json.dumps({"detail": {"status": "invalid_model", "message": "v3 no disponible"}}).encode()
            self.cuerpos.append(datos)
            self.usados += len(datos["text"])
            return 200, {"character-cost": str(len(datos["text"])), "request-id": "r1"}, self.audio
        return 404, {}, b'{"detail":"no"}'

    def tts(self) -> int:
        return sum(1 for _, u in self.llamadas if "/v1/text-to-speech/" in u)

    def posts(self, ruta: str) -> int:
        return sum(m == "POST" and u.endswith(ruta) for m, u in self.llamadas)


def probar_cerrojo() -> None:
    leer = Path.read_text
    guardar = el.guardar_json
    fases = []

    def verificar(fase: str) -> None:
        try:
            with el.CerrojoLote():
                fases.append(f"{fase} sin cerrojo")
        except el.LoteOcupado:
            fases.append(fase)

    def leer_indice(ruta, *args, **kwargs):
        if ruta == gv.INDICE:
            verificar("lectura")
        return leer(ruta, *args, **kwargs)

    def guardar_indice(ruta, datos):
        if ruta == gv.INDICE:
            verificar("escritura")
        guardar(ruta, datos)

    for opciones in (["--motor=piper"], ["--motor=elevenlabs", "--sin-red"]):
        fases.clear()
        with patch.object(Path, "read_text", leer_indice), patch.object(el, "guardar_json", guardar_indice), \
             patch.object(gv, "informe"), redirect_stdout(io.StringIO()):
            rc = gv.main([*opciones, "--solo=sin_lineas_de_prueba"])
        comprobar(rc == 0 and fases == ["lectura", "escritura"], f"el cerrojo cubre el índice con {' '.join(opciones)}")


def probar_cuarentena(base: Path, cliente: el.Cliente, t: dict, cfg: dict, api: ApiFalsa) -> None:
    h = mel._hash_toma(t, t["el"], cfg, 1, cfg["modelo_respaldo"])
    archivo = cliente.cache / (h + ".bin")
    original = archivo.read_bytes()

    def generar():
        with redirect_stdout(io.StringIO()):
            return mel.generar([t], {}, cfg, cliente, gv, None, base, {}, base, "cuarentena")

    simulaciones = (FileNotFoundError("falta ffmpeg"),
                    subprocess.CompletedProcess([], 1, b"", b"Decoder (codec mp3) not found"))
    for fallo in simulaciones:
        conector = {"side_effect": fallo} if isinstance(fallo, OSError) else {"return_value": fallo}
        with patch.object(mel.subprocess, "run", **conector):
            rc = generar()
        comprobar(rc == 1 and archivo.read_bytes() == original and not cliente.en_cuarentena(h),
                  f"fallo local de FFmpeg conserva la caché ({type(fallo).__name__})")
    corrupto = b"no es un mp3" * 30
    archivo.write_bytes(corrupto)
    comprobar(generar() == 1 and cliente.en_cuarentena(h) and not archivo.exists()
              and (cliente.cache / "cuarentena" / archivo.name).read_bytes() == corrupto,
              "FFmpeg identifica audio corrupto y se conserva en cuarentena con marcador")
    antes = len(api.llamadas)
    comprobar(generar() == 1 and len(api.llamadas) == antes,
              "un respaldo en cuarentena bloquea ambas peticiones al repetir el lote")
    try:
        mel._tts_con_respaldo(cliente, t, t["el"], cfg, 1)
    except el.ErrorElevenLabs as e:
        comprobar("cuarentena" in str(e) and len(api.llamadas) == antes, "TTS respeta la cuarentena del hash")
    else:
        comprobar(False, "TTS respeta la cuarentena del hash")


def _probar() -> int:
    cerrojo_real = el.CerrojoLote().ruta
    comprobar(cerrojo_real == el.ruta_cerrojo_cuenta() and el.DIR_VOCES not in cerrojo_real.parents,
              "el cerrojo es uno por cuenta en el PC (compartido con NULL//RUNNER), fuera del repo")
    with tempfile.TemporaryDirectory() as tmp, \
         patch.object(el, "ruta_cerrojo_cuenta", lambda: Path(tmp) / "cerrojo_cuenta" / "lote.lock"):
        base = Path(tmp)
        el.DIR_VOCES = base
        gv.DIR_PIPER = base / "piper"
        gv.INDICE = base / "indice_voces.json"
        gv.INDICE.write_text("{}\n", encoding="utf-8")
        mel.FICHA_CASTING = base / "casting.json"
        print("Cliente")
        api = ApiFalsa(fallos_429=2)
        esperas: list[float] = []
        c = el.Cliente(CLAVE_FALSA, api, esperas.append, base / "cache", base / "creditos.jsonl")
        a1, h1, cache1 = c.tts("Hola, Mateo.", "voz1", "eleven_v3", {"stability": 0.5}, "mp3_44100_128", 7)
        comprobar(not cache1 and api.tts() == 3 and len(esperas) == 2, "429 dos veces: reintenta y acaba bien")
        comprobar(esperas[0] >= 3.0, "respeta Retry-After")
        a2, h2, cache2 = c.tts("Hola, Mateo.", "voz1", "eleven_v3", {"stability": 0.5}, "mp3_44100_128", 7)
        comprobar(cache2 and a1 == a2 and h1 == h2 and api.tts() == 3, "la misma petición sale de la caché, sin red")
        _, h3, _ = c.tts("Hola, Mateo.", "voz1", "eleven_v3", {"stability": 0.4}, "mp3_44100_128", 7)
        _, h4, _ = c.tts("Hola, Mateo.", "voz1", "eleven_v3", {"stability": 0.5}, "mp3_44100_128", 8)
        comprobar(len({h1, h3, h4}) == 3 and api.tts() == 5, "otro ajuste u otra semilla (toma) = otra petición")
        comprobar(c.caracteres_pagados == 36 and c.creditos_cabecera == 36, "cuenta los caracteres pagados")
        comprobar(api.cuerpos[0]["seed"] == 7 and api.cuerpos[0]["model_id"] == "eleven_v3"
                  and "output_format=mp3_44100_128" in api.llamadas[0][1], "cuerpo y formato de la petición")
        args_tts = ("Texto con idioma.", "voz1", "eleven_v3", {}, "mp3_44100_128", 7)
        _, h_extra, _ = c.tts(*args_tts, {"language_code": "es", "text": "ignorado", "seed": 99})
        llamadas_extra = len(api.llamadas)
        _, h_limpio, cache_limpio = c.tts(*args_tts, {"language_code": "es", "model_id": "ignorado", "voice_settings": {}})
        comprobar(h_extra == h_limpio == el.hash_peticion(*args_tts, {"language_code": "es"}) and cache_limpio
                  and len(api.llamadas) == llamadas_extra and api.cuerpos[-1] ==
                  {"text": args_tts[0], "model_id": "eleven_v3", "seed": 7, "language_code": "es"},
                  "el hash y el POST usan el mismo extra filtrado")
        comprobar(all(k["xi-api-key"] == CLAVE_FALSA for k in api.cabeceras), "la clave va solo en la cabecera")
        fila = c.registrar("prueba", {"usados": 0, "libres": 30000, "plan": "starter"},
                           c.resumen_suscripcion(c.suscripcion()), 1)
        comprobar(fila["creditos_reales"] == 36 + len(args_tts[0]), "el registro apunta los créditos reales (antes y después)")
        escrito = "".join(p.read_text(encoding="utf-8", errors="replace") for p in base.rglob("*") if p.suffix in (".json", ".jsonl"))
        comprobar(CLAVE_FALSA not in escrito and CLAVE_FALSA not in repr(c), "la clave no queda en la caché, el registro ni repr()")
        try:
            el.Cliente(CLAVE_FALSA, ApiFalsa(fallos_429=99), lambda s: None, base / "c2", base / "r2.jsonl", reintentos=2).tts(
                "x", "v", "m", {}, "mp3_44100_128")
            comprobar(False, "429 sin fin: se rinde con error")
        except el.ErrorElevenLabs as e:
            comprobar(e.estado == 429 and CLAVE_FALSA not in str(e), "429 sin fin: se rinde con error y sin mostrar la clave")
        try:
            el.Cliente("", api).suscripcion()
            comprobar(False, "sin clave no llama")
        except el.ErrorElevenLabs:
            comprobar(True, "sin clave no llama a la red")
        sin_red = el.Cliente(CLAVE_FALSA, api, cache=base / "cache", registro=base / "creditos.jsonl", sin_red=True)
        antes = len(api.llamadas)
        sin_red.tts("Hola, Mateo.", "voz1", "eleven_v3", {"stability": 0.5}, "mp3_44100_128", 7)
        try:
            sin_red.tts("Otra cosa.", "voz1", "eleven_v3", {}, "mp3_44100_128", 7)
            comprobar(False, "--sin-red no pide nada")
        except el.ErrorElevenLabs:
            comprobar(len(api.llamadas) == antes, "--sin-red: solo caché, ninguna petición")
        comprobar(not list((base / "cache").glob("*.incierto")), "--sin-red: una toma que falta no deja marca .incierto")
        sin_clave = el.Cliente("", api, cache=base / "cache_sin_clave")
        try:
            sin_clave.tts("Sin clave.", "v", "eleven_v3", {}, "mp3_44100_128")
            rechazado = False
        except el.ErrorElevenLabs as e:
            rechazado = "falta ELEVENLABS_API_KEY" in str(e)
        comprobar(rechazado and not sin_clave.cache.exists() and len(api.llamadas) == antes,
                  "TTS sin clave no toca el transporte ni escribe marcas")
        con_red = el.Cliente(CLAVE_FALSA, api, lambda s: None, cache=base / "cache", registro=base / "creditos.jsonl")
        _, _, de_cache = con_red.tts("Otra cosa.", "voz1", "eleven_v3", {}, "mp3_44100_128", 7)
        comprobar(not de_cache and len(api.llamadas) == antes + 1, "tras --sin-red la misma toma se pide con red")
        cerrojo = el.CerrojoLote().ruta
        comprobar(cerrojo == base / "cerrojo_cuenta" / "lote.lock",
                  "la suite aísla el cerrojo en el directorio temporal sin tocar %LOCALAPPDATA%")
        cfg_real = mel.cargar()
        comprobar(all(mel.voz_permitida(p["voice_id"], "generated", cfg_real, {})
                      for p in cfg_real["personajes"].values() if p.get("voice_id")),
                  "las voces diseñadas constan en elevenlabs_voces.json (un checkout limpio sin ficha puede regenerar)")
        c_atr = el.Cliente(CLAVE_FALSA, api, cache=base / "c_atr", registro=base / "r_atr.jsonl")
        c_atr.peticiones, c_atr.peticiones_con_coste, c_atr.creditos_cabecera = 2, 2, 40
        f_atr = c_atr.registrar("atr", {"usados": 100, "libres": 0, "plan": "creator"},
                                {"usados": 190, "libres": 0, "plan": "creator"}, 2)
        comprobar(f_atr["creditos_reales"] == 40 and f_atr["movimiento_saldo_cuenta"] == 90,
                  "el registro separa el gasto del lote del movimiento del saldo de la cuenta")
        c_sin_cab = el.Cliente(CLAVE_FALSA, api, cache=base / "c_sc", registro=base / "r_sc.jsonl")
        c_sin_cab.peticiones, c_sin_cab.peticiones_con_coste, c_sin_cab.creditos_cabecera = 1, 0, 0
        f_sin_cab = c_sin_cab.registrar("sin_cab", {"usados": 100, "libres": 0, "plan": "creator"},
                                        {"usados": 190, "libres": 0, "plan": "creator"}, 1)
        comprobar(f_sin_cab["creditos_reales"] is None and f_sin_cab["movimiento_saldo_cuenta"] == 90,
                  "sin cabecera de coste, creditos_reales queda None y no atribuye el movimiento de la cuenta")
        c_parc = el.Cliente(CLAVE_FALSA, api, cache=base / "c_pa", registro=base / "r_pa.jsonl")
        c_parc.peticiones, c_parc.peticiones_con_coste, c_parc.creditos_cabecera = 2, 1, 40
        f_parc = c_parc.registrar("parc", {"usados": 100, "libres": 0, "plan": "creator"},
                                  {"usados": 190, "libres": 0, "plan": "creator"}, 2)
        comprobar(f_parc["creditos_reales"] is None and f_parc["movimiento_saldo_cuenta"] == 90,
                  "con cabeceras parciales, creditos_reales queda None")
        c_cero = el.Cliente(CLAVE_FALSA, api, cache=base / "c_ce", registro=base / "r_ce.jsonl")
        c_cero.peticiones, c_cero.peticiones_con_coste, c_cero.creditos_cabecera = 1, 1, 0
        f_cero = c_cero.registrar("cero", {"usados": 100, "libres": 0, "plan": "creator"},
                                  {"usados": 190, "libres": 0, "plan": "creator"}, 1)
        comprobar(f_cero["creditos_reales"] == 0 and f_cero["movimiento_saldo_cuenta"] == 90,
                  "coste cero informado en cabecera queda 0 sin tomar el saldo de la cuenta")
        c_vacio = el.Cliente(CLAVE_FALSA, api, cache=base / "c_va", registro=base / "r_va.jsonl")
        f_vacio = c_vacio.registrar("vacio", {"usados": 100, "libres": 0, "plan": "creator"},
                                    {"usados": 190, "libres": 0, "plan": "creator"}, 0)
        comprobar(f_vacio["creditos_reales"] == 0 and f_vacio["movimiento_saldo_cuenta"] == 90,
                  "sin peticiones pagadas, creditos_reales queda 0")

        print("Correcciones de la revisión de Codex (v1.6)")
        api5 = ApiFalsa(fallos_500=1)
        c5 = el.Cliente(CLAVE_FALSA, api5, lambda s: None, base / "c5", base / "r5.jsonl")
        try:
            c5.tts("Uno.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
            comprobar(False, "un POST con 5xx no se repite (podría cobrar dos veces)")
        except el.ErrorElevenLabs as e:
            comprobar(e.estado == 500 and api5.tts() == 1, "un POST con 5xx no se repite (podría cobrar dos veces)")
        for estado in (408, 409):
            peticiones = []

            def responder(*a):
                peticiones.append(a[0])
                return estado, {}, b"{}"

            cache = base / f"c{estado}"
            cliente = el.Cliente(CLAVE_FALSA, responder, lambda s: None, cache, base / "r-ambiguo.jsonl")
            recibidos = []
            for _ in range(2):
                try:
                    cliente.tts("Hola.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
                except el.ErrorElevenLabs as error:
                    recibidos.append(error.estado)
            condicion = (recibidos == [estado, 0] and peticiones == ["POST"] and cliente.cobros_inciertos == 1
                         and len(list(cache.glob("*.incierto"))) == 1)
            comprobar(condicion, f"un POST con {estado} conserva el cobro incierto y no vuelve a enviarse")

        api6 = ApiFalsa(fallos_500_get=2)
        c6 = el.Cliente(CLAVE_FALSA, api6, lambda s: None, base / "c6", base / "r6.jsonl")
        comprobar(c6.suscripcion().get("tier") == "starter", "un GET con 5xx sí se repite")
        trozo = c6._detalle(("x" * 590 + CLAVE_FALSA).encode())
        comprobar("sk_prueba" not in trozo and "NO_ES" not in trozo, "la clave se oculta antes de recortar el error")
        (base / "c6").mkdir(parents=True, exist_ok=True)
        (base / "c6" / ("0" * 64 + ".bin")).write_bytes(b"")
        comprobar(not c6.en_cache("0" * 64), "un archivo de caché vacío no cuenta como pagado (presupuesto = tts)")
        try:
            with el.CerrojoLote(base / "lote.lock"):
                with el.CerrojoLote(base / "lote.lock"):
                    comprobar(False, "dos lotes a la vez: el segundo no arranca")
        except el.LoteOcupado:
            comprobar(True, "dos lotes a la vez: el segundo no arranca")
        with el.CerrojoLote(base / "lote.lock"):
            pass
        comprobar(True, "el cerrojo se suelta al terminar el lote")
        probar_cerrojo()
        destino = base / "ogg" / "linea.ogg"
        destino.parent.mkdir(parents=True, exist_ok=True)
        destino.write_bytes(b"ORIGINAL")
        try:
            mel.a_ogg(base / "no_existe.wav", destino, 32000, 5)
            comprobar(False, "si ffmpeg falla el .ogg vigente queda intacto")
        except RuntimeError:
            comprobar(destino.read_bytes() == b"ORIGINAL" and not list(destino.parent.glob("*.tmp*")),
                      "si ffmpeg falla el .ogg vigente queda intacto")
        cfg_r = dict(mel.cargar())
        cfg_r["modelo_respaldo"] = "eleven_multilingual_v2"
        p_r = {"voice_id": "voz_r"}
        t_r = {"clave": "PRUEBA_R", "texto_voz": "[thoughtful] Hola, Clara.", "tomas": 1, "el": p_r}
        api7 = ApiFalsa(rechazar_v3=True)
        c7 = el.Cliente(CLAVE_FALSA, api7, lambda s: None, base / "c7", base / "r7.jsonl")
        with redirect_stdout(io.StringIO()):
            audio7, modelo7 = mel._tts_con_respaldo(c7, t_r, p_r, cfg_r, 1)
        c7_sin_red = el.Cliente(CLAVE_FALSA, api7, cache=base / "c7", registro=base / "r7.jsonl", sin_red=True)
        audio7b, modelo7b = mel._tts_con_respaldo(c7_sin_red, t_r, p_r, cfg_r, 1)
        comprobar(modelo7 == modelo7b == "eleven_multilingual_v2" and audio7 == audio7b,
                  "lo resuelto con el respaldo sale de la caché con --sin-red")
        comprobar(mel.costo([t_r], cfg_r, c7) == (0, 0), "lo resuelto con el respaldo no se vuelve a presupuestar")
        cfg_otro = dict(cfg_r, modelo_respaldo="eleven_turbo_v2_5")
        comprobar(mel.costo([t_r], cfg_otro, c7)[0] > 0, "si cambia modelo_respaldo la marca vieja no vale: se presupuesta")
        c7_reg = el.Cliente(CLAVE_FALSA, api7, lambda s: None, cache=c7.cache, registro=base / "r7.jsonl")
        c7_reg.peticiones = 1  # como si el lote ya hubiera cobrado algo antes del fallo
        with patch.object(mel.subprocess, "run", side_effect=FileNotFoundError("falta ffmpeg")), \
             patch.object(el.Cliente, "registrar", side_effect=PermissionError("registro bloqueado")), \
             redirect_stdout(io.StringIO()) as salida_reg7:
            rc_reg7 = mel.generar([t_r], {}, cfg_r, c7_reg, gv, None, base, {}, base, "registro")
        comprobar(rc_reg7 == 1 and "Anótalo a mano" in salida_reg7.getvalue(),
                  "si falla el registro del gasto, el lote termina con error sin excepción (quien llama guarda el índice)")
        api9 = ApiFalsa()
        c9 = el.Cliente(CLAVE_FALSA, api9, lambda s: None, base / "c9", base / "r9.jsonl")
        c9.cache.mkdir(parents=True, exist_ok=True)
        h9 = mel._hash_vigente(c9, t_r, p_r, cfg_r, 1, mel.modelo_de(cfg_r, p_r))
        (c9.cache / (h9 + ".incierto")).write_text("en vuelo", encoding="utf-8")
        t_ok = dict(t_r, clave="PRUEBA_OK", texto_voz="Otra línea distinta.")
        with redirect_stdout(io.StringIO()):
            rc9 = mel.generar([t_ok, t_r], {}, cfg_r, c9, gv, None, base, {}, base, "incierto_previo")
        comprobar(rc9 == 1 and not api9.llamadas,
                  "una marca .incierto de una toma posterior para el lote antes de cobrar las anteriores")
        api10 = ApiFalsa()
        c10 = el.Cliente(CLAVE_FALSA, api10, lambda s: None, base / "c10", base / "r10.jsonl")
        c10.cache.mkdir(parents=True, exist_ok=True)
        p_v3 = dict(p_r)
        t_v3 = dict(t_r, el=p_v3)
        if mel.modelo_de(cfg_r, p_v3) == "eleven_v3":
            h10 = mel._hash_toma(t_v3, p_v3, cfg_r, 1, cfg_r["modelo_respaldo"])
            (c10.cache / (h10 + ".incierto")).write_text("en vuelo", encoding="utf-8")
            with redirect_stdout(io.StringIO()):
                rc10 = mel.generar([dict(t_ok, el=p_v3), t_v3], {}, cfg_r, c10, gv, None, base, {}, base, "incierto_respaldo")
            comprobar(rc10 == 1 and not api10.llamadas,
                      "un .incierto del POST de respaldo (sin vínculo aún) también para el lote antes de cobrar")
        else:
            comprobar(False, "la prueba del respaldo necesita eleven_v3 como modelo pedido")
        c7_nuevo = el.Cliente(CLAVE_FALSA, api7, cache=c7.cache, registro=base / "r7.jsonl")
        probar_cuarentena(base, c7_nuevo, t_r, cfg_r, api7)
        cfg_f = dict(cfg_r)
        cfg_f["modelo_forzado"] = "eleven_multilingual_v2"
        api8 = ApiFalsa()
        c8 = el.Cliente(CLAVE_FALSA, api8, lambda s: None, base / "c8", base / "r8.jsonl")
        mel._tts_con_respaldo(c8, t_r, p_r, cfg_f, 1)
        comprobar(api8.cuerpos[-1]["text"] == "Hola, Clara.", "con --modelo=eleven_multilingual_v2 van sin etiquetas")
        registro_sub = io.StringIO()
        api9 = ApiFalsa()
        el_leer, el_trans = el.leer_clave, el._transporte_urllib
        el.leer_clave, el._transporte_urllib = (lambda: CLAVE_FALSA), api9
        with redirect_stdout(registro_sub), redirect_stderr(registro_sub):
            rc_sub = gv.main(["--motor=elevenlabs", "--sin-red", "--suscripcion"])
        el.leer_clave, el._transporte_urllib = el_leer, el_trans
        comprobar(rc_sub == 2 and not api9.llamadas, "--sin-red --suscripcion no toca la red")

        print("Presupuesto")
        c = el.Cliente(CLAVE_FALSA, ApiFalsa(limite=30000, usados=20000), cache=base / "c3", registro=base / "r3.jsonl")
        r = c.comprobar_presupuesto(7000)
        comprobar(r["reserva"] == 3000 and r["gastables"] == 7000, "reserva del 10 % de la cuota")
        for costo, tope, nombre in ((7001, None, "no deja bajar de la reserva"), (500, 400, "respeta el tope del lote")):
            try:
                c.comprobar_presupuesto(costo, tope)
                comprobar(False, nombre)
            except el.SinPresupuesto:
                comprobar(True, nombre)
        try:
            el.Cliente(CLAVE_FALSA, ApiFalsa(plan="free"), cache=base / "c4", registro=base / "r4.jsonl").comprobar_presupuesto(10)
            comprobar(False, "plan gratis: no genera")
        except el.SinPresupuesto:
            comprobar(True, "plan gratis (sin uso comercial): no genera")

        print("Generación completa (generar_voces.py --motor=elevenlabs, API simulada)")
        api = ApiFalsa()
        cfg = mel.cargar()
        cfg["personajes"]["clara"]["voice_id"] = "voz_clara"
        cfg["personajes"]["mateo"]["voice_id"] = "voz_mateo"
        cfg["voces_creadas"] = {"gen_clara": "voz_clara", "gen_mateo": "voz_mateo"}
        cfg["direccion"]["HANGAR_M1_02"] = "[thoughtful] Clara... ¿quién diseñó el núcleo del Albatros?"
        tomas_archivo = base / "tomas.json"
        tomas_archivo.write_text(json.dumps({"HANGAR_M1_01": 2}), encoding="utf-8")
        mel.cargar = lambda: cfg
        mel.TOMAS = tomas_archivo
        mel.DIR_CANDIDATAS = base / "logs_nuevos" / "candidatas"
        el.DIR_CACHE = base / "cache_lote"
        el.REGISTRO = base / "creditos_lote.jsonl"
        el.leer_clave = lambda: CLAVE_FALSA
        el._transporte_urllib = api
        indice_antes = gv.INDICE.read_bytes()
        salida = base / "muestras"
        argumentos = ["--motor=elevenlabs", "--solo=hangar_m1", f"--muestras={salida}"]
        cfg["personajes"]["clara"]["voice_id"] = "gen_otro_juego"
        with redirect_stdout(io.StringIO()) as registro_ajena:
            rc_ajena = gv.main(argumentos)
        comprobar(rc_ajena == 1 and api.tts() == 0 and "casting de VECTOR ZERO" in registro_ajena.getvalue(),
                  "el motor rechaza una voz generated ajena aunque se ponga en el personaje")
        cfg["personajes"]["clara"]["voice_id"] = "voz_clara"
        registro = io.StringIO()
        with redirect_stdout(registro):
            codigo = gv.main(argumentos)
        texto = registro.getvalue()
        oggs = sorted(p.name for p in salida.glob("*.ogg"))
        comprobar(codigo == 0 and oggs == ["hangar_m1_01.ogg", "hangar_m1_02.ogg", "hangar_m1_03.ogg", "hangar_m1_04.ogg"],
                  "salen los 4 .ogg de la escena")
        comprobar(api.tts() == 12, "3 tomas por línea de cine de Clara y Mateo (12 peticiones)")
        comprobar(any(d["text"].startswith("[thoughtful]") for d in api.cuerpos), "la dirección de la línea llega tal cual al TTS")
        comprobar("toma 2/3" in next(l for l in texto.splitlines() if "HANGAR_M1_01" in l), "la toma elegida a mano manda")
        comprobar(len(list(mel.DIR_CANDIDATAS.glob("hangar_m1_01_t*.ogg"))) == 3
                  and (mel.DIR_CANDIDATAS.parent / ".gdignore").is_file(),
                  "en un checkout limpio se crean las candidatas y logs/.gdignore")
        comprobar(CLAVE_FALSA not in texto, "la clave no sale en la salida")
        comprobar(gv.INDICE.read_bytes() == indice_antes, "--muestras no toca el índice del catálogo")
        info = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=sample_rate,channels,codec_name", "-of",
                               "csv=p=0", str(salida / "hangar_m1_01.ogg")], capture_output=True, text=True).stdout.strip()
        comprobar(info == f"vorbis,{cfg['frecuencia']},1", f"Ogg Vorbis mono a {cfg['frecuencia']} Hz ({info})")
        fila = json.loads((base / "creditos_lote.jsonl").read_text(encoding="utf-8").splitlines()[-1])
        comprobar(fila["peticiones"] == 12 and fila["creditos_reales"] == fila["caracteres_pagados"] > 0,
                  "registro de créditos del lote")
        with redirect_stdout(io.StringIO()):
            codigo = gv.main([*argumentos, "--rehacer", "--sin-red", "--tope=0"])
        comprobar(codigo == 0 and api.tts() == 12, "repetir el lote no paga nada (todo de caché)")
        probar_reanudacion(base, cfg)
        indice_real = gv.INDICE.read_bytes()

        def generar_cortado(trabajos, config, cfg_el, cliente, gv_, medir_, salida_dir, indice, *resto, **kw):
            indice["PRUEBA_PAGADA"] = {"motor": "elevenlabs", "hash": "x"}
            raise KeyboardInterrupt

        with patch.object(mel, "generar", generar_cortado), redirect_stdout(io.StringIO()):
            try:
                gv.main(["--motor=elevenlabs", "--solo=hangar_m1"])
                cortado = False
            except KeyboardInterrupt:
                cortado = True
        guardado = json.loads(gv.INDICE.read_text(encoding="utf-8"))
        comprobar(cortado and guardado.get("PRUEBA_PAGADA", {}).get("motor") == "elevenlabs",
                  "Ctrl+C o fallo después de ElevenLabs: lo pagado queda en el índice (Piper no lo pisa luego)")
        gv.INDICE.write_bytes(indice_real)
        api.usados = api.limite - 100
        el.DIR_CACHE = base / "cache_vacia"
        registro = io.StringIO()
        with redirect_stdout(registro):
            codigo = gv.main(argumentos)
        comprobar(codigo == 1 and api.tts() == 12 and "no se genera nada" in registro.getvalue(),
                  "sin presupuesto: no pide ni una línea")
        registro = io.StringIO()
        with redirect_stdout(registro):
            codigo = gv.main(["--motor=elevenlabs", "--presupuesto"])
        comprobar(codigo == 0 and "faltan por pagar" in registro.getvalue() and api.tts() == 12, "--presupuesto no gasta")

        print("Validación de elevenlabs_voces.json y --presupuesto previo al casting")
        cfg_real = json.loads(mel.CONFIG_EL.read_text(encoding="utf-8"))
        config_gv = json.loads(gv.CONFIG.read_text(encoding="utf-8"))
        textos_csv = gv.leer_textos()
        descubiertas = gv.descubrir(textos_csv, config_gv)
        malas_desc = [k for k, p in cfg_real["personajes"].items() if not (20 <= len(p["descripcion"]) <= 1000)]
        malas_frases = [k for k, p in cfg_real["personajes"].items() if not (100 <= len(p["frase_casting"]) <= 1000)]
        claves_dir = [k for k in cfg_real.get("direccion", {}) if not k.startswith("_")]
        dir_faltantes = [k for k in claves_dir if k not in textos_csv or k not in descubiertas]
        comprobar(not malas_desc, f"descripciones de Voice Design en 20..1000 caracteres ({malas_desc})")
        comprobar(not malas_frases, f"frases de casting en 100..1000 caracteres ({malas_frases})")
        comprobar(not dir_faltantes and len(claves_dir) >= 10, f"dirección actoral con claves válidas ({dir_faltantes})")

        def _sin_voces():  # el casting real ya tiene voice_id: se simula el estado previo
            c = json.loads(mel.CONFIG_EL.read_text(encoding="utf-8"))
            for p in c["personajes"].values():
                p["voice_id"] = ""
            c["previews_por_diseno"] = 1
            return c
        mel.cargar = _sin_voces
        registro = io.StringIO()
        with redirect_stdout(registro):
            codigo = gv.main(["--motor=elevenlabs", "--presupuesto"])
        salida_pres = registro.getvalue()
        comprobar(codigo == 0 and "457 líneas" in salida_pres and "sin voice_id" in salida_pres
                  and "Casting pendiente" in salida_pres and "3 previews por diseño" in salida_pres,
                  "--presupuesto previo al casting estima 457 líneas y tres candidatas por diseño")

        print("Respaldo a eleven_multilingual_v2 y sin etiquetas")
        api_respaldo = ApiFalsa(rechazar_v3=True)
        el._transporte_urllib = api_respaldo
        el.DIR_CACHE = base / "cache_respaldo"
        el.REGISTRO = base / "creditos_respaldo.jsonl"
        cfg_resp = json.loads(mel.CONFIG_EL.read_text(encoding="utf-8"))
        cfg_resp["personajes"]["clara"]["voice_id"] = "voz_clara"
        cfg_resp["personajes"]["mateo"]["voice_id"] = "voz_mateo"
        cfg_resp["voces_creadas"] = cfg["voces_creadas"]
        mel.cargar = lambda: cfg_resp
        salida_resp = base / "muestras_resp"
        registro = io.StringIO()
        with redirect_stdout(registro):
            codigo = gv.main(["--motor=elevenlabs", "--solo=hangar_m1", f"--muestras={salida_resp}"])
        comprobar(codigo == 0 and any(d["model_id"] == "eleven_multilingual_v2" for d in api_respaldo.cuerpos),
                  "si eleven_v3 devuelve 422 reintenta con eleven_multilingual_v2")
        comprobar(all("[" not in d["text"] for d in api_respaldo.cuerpos if d["model_id"] == "eleven_multilingual_v2"),
                  "al pasar a modelo de respaldo quita las etiquetas [..]")

        print("Casting (estado, premade, disenar, crear, fijar)")
        api_cast = ApiFalsa()
        el.REGISTRO = base / "creditos_casting.jsonl"
        cfg_cast = json.loads(mel.CONFIG_EL.read_text(encoding="utf-8"))
        cfg_cast["previews_por_diseno"] = 1  # la opción antigua no cambia el número fijo que devuelve la API
        mel.CONFIG_EL = base / "elevenlabs_voces.json"
        cal.guardar_config(cfg_cast)
        mel.cargar = lambda: json.loads(mel.CONFIG_EL.read_text(encoding="utf-8"))
        cal.SALIDA = base / "casting_out"
        cal.FICHA = cal.SALIDA / "casting.json"
        post_diseno = "/v1/text-to-voice/design"
        post_crear = "/v1/text-to-voice"
        marcas_antes_post = []

        def api_con_marcas(metodo, url, cabeceras, cuerpo, espera):
            if metodo == "POST" and url.endswith((post_diseno, post_crear)):
                orden = "disenar" if url.endswith(post_diseno) else "crear"
                marcas_antes_post.append((orden, bool(list(cal.SALIDA.glob(f"{orden}-*.incierto")))))
            return api_cast(metodo, url, cabeceras, cuerpo, espera)

        el._transporte_urllib = api_con_marcas
        with redirect_stdout(io.StringIO()):
            rc_est = cal.main(["estado"])
            rc_pre = cal.main(["premade"])
        costo_clara = len(cfg_cast["personajes"]["clara"]["frase_casting"]) * 3
        consultas = len(api_cast.llamadas)
        with redirect_stdout(io.StringIO()):
            rc_bajo = cal.main(["disenar", "clara", f"--tope={costo_clara - 1}"])
            rc_simulado = cal.main(["disenar", "clara", "--sin-red", "--rehacer", f"--tope={costo_clara}"])
            with patch.object(el, "leer_clave", return_value=""):
                rc_sin_clave = cal.main(["disenar", "clara"])
        comprobar(rc_bajo == rc_sin_clave == 1 and rc_simulado == 0 and consultas == len(api_cast.llamadas)
                  and not cal.SALIDA.exists(),
                  "casting respeta el tope y deja intactas la red y las marcas al estimar o al faltar clave")
        api_cast.usados = 27000 - (costo_clara - 1)
        with redirect_stdout(io.StringIO()):
            rc_tope = cal.main(["disenar", "clara"])
        comprobar(rc_tope == 1 and api_cast.posts(post_diseno) == 0,
                  "el presupuesto de casting reserva tres candidatas aunque se configure una")
        api_cast.usados = 0
        with redirect_stdout(io.StringIO()):
            rc_dis = cal.main(["disenar", "clara", f"--tope={costo_clara}"])
            rc_cre = cal.main(["crear", "clara", "2"])
            rc_otra_vez = cal.main(["crear", "clara", "2"])
            rc_para_cambiar = cal.main(["fijar", "clara", "pre_1"])
            rc_reusar = cal.main(["crear", "clara", "2"])
            rc_fij = cal.main(["fijar", "narrador", "pre_1"])
            rc_bad = cal.main(["disenar", "no_existe"])
            rc_bad_fij = cal.main(["fijar", "no_existe", "pre_1"])
            rc_clon = cal.main(["fijar", "mateo", "clonada_9"])
            rc_ajena = cal.main(["fijar", "mateo", "gen_otro_juego"])
            rc_propia = cal.main(["fijar", "mendez", "voz_creada_gen_1_2"])
        ficha = json.loads(cal.FICHA.read_text(encoding="utf-8"))
        cfg_cast = mel.cargar()
        consultas = len(api_cast.llamadas)
        with redirect_stdout(io.StringIO()) as sin_pendientes:
            rc_sin_pendientes = cal.main(["disenar", "clara", "--presupuesto"])
        comprobar(rc_sin_pendientes == 0 and "No quedan diseños pendientes." in sin_pendientes.getvalue()
                  and consultas == len(api_cast.llamadas), "casting explica si ya tiene candidatas y no hace peticiones")
        comprobar(rc_est == 0 and rc_pre == 0 and rc_dis == 0 and rc_cre == 0 and rc_fij == 0,
                  "casting_elevenlabs ejecuta todos sus subcomandos sin errores")
        comprobar(rc_otra_vez == rc_para_cambiar == rc_reusar == 0 and api_cast.posts(post_crear) == 1,
                  "crear reutiliza la misma candidata aunque haya cambiado la selección")
        comprobar(rc_bad == 1 and rc_bad_fij == 1, "personaje inexistente devuelve 1 sin romper")
        comprobar(len(ficha["clara"]) == 3 and api_cast.usados == costo_clara
                  and all((cal.SALIDA / c["archivo"]).is_file() and c["duracion"] > 0 for c in ficha["clara"]),
                  "disenar guarda y mide tres MP3 y su costo coincide con el presupuesto")
        comprobar(cfg_cast["personajes"]["clara"]["voice_id"] == "voz_creada_gen_1_2"
                  and cfg_cast["personajes"]["narrador"]["voice_id"] == "pre_1",
                  "crear y fijar anotan voice_id en la configuración")
        comprobar(rc_clon == rc_ajena == 1 and rc_propia == 0
                  and cfg_cast["personajes"]["mateo"]["voice_id"] not in ("clonada_9", "gen_otro_juego"),
                  "fijar rechaza una voz clonada o generated ajena y admite una voz propia registrada")
        comprobar(marcas_antes_post == [("disenar", True), ("crear", True)] and not list(cal.SALIDA.glob("*.incierto")),
                  "disenar y crear escriben su marca antes del POST y la retiran tras guardar")
        p_original = cfg_cast["personajes"]["registro"]
        ficha["registro"] = [{"n": p_original["candidata"], "generated_voice_id": p_original["voice_id"]}]
        el.guardar_json(cal.FICHA, ficha)
        with redirect_stdout(io.StringIO()):
            rc_original = cal.main(["crear", "registro", str(p_original["candidata"])])
        comprobar(rc_original == 0 and api_cast.posts(post_crear) == 1, "crear reconoce una candidata del casting original")

        def api_interrumpida(metodo, url, cabeceras, cuerpo, espera):
            respuesta = api_con_marcas(metodo, url, cabeceras, cuerpo, espera)
            if metodo == "POST" and url.endswith(post_diseno):
                raise KeyboardInterrupt
            return respuesta

        with patch.object(el, "_transporte_urllib", api_interrumpida), redirect_stdout(io.StringIO()):
            try:
                cal.main(["disenar", "mateo"])
            except KeyboardInterrupt:
                pass
        vistas = api_cast.posts(post_diseno)
        with redirect_stdout(io.StringIO()):
            rc_marca_diseno = cal.main(["disenar", "clara", "mateo", "--rehacer"])
        comprobar(rc_marca_diseno == 1 and api_cast.posts(post_diseno) == vistas and "mateo" not in cal.leer_ficha(),
                  "corte tras POST de diseño bloquea el lote completo antes de otro cobro con --rehacer")

        audios_originales = {c["archivo"]: (cal.SALIDA / c["archivo"]).read_bytes() for c in ficha["clara"]}
        with redirect_stdout(io.StringIO()):
            rc_rehacer = cal.main(["disenar", "clara", "--rehacer"])
        ficha_nueva = cal.leer_ficha()
        comprobar(rc_rehacer == 0 and not audios_originales.keys() & {c["archivo"] for c in ficha_nueva["clara"]}
                  and all((cal.SALIDA / n).read_bytes() == b for n, b in audios_originales.items()),
                  "--rehacer publica nombres nuevos y conserva los audios anteriores")
        par = [n for n in cfg_cast["personajes"] if n not in ("clara", "mateo", "registro", "narrador")][:2]
        desc_2 = cfg_cast["personajes"][par[1]]["descripcion"]

        def api_falla_segundo(metodo, url, cabeceras, cuerpo, espera):
            if metodo == "POST" and url.endswith(post_diseno) and json.loads(cuerpo)["voice_description"] == desc_2:
                return 422, {}, b'{"detail": "rechazada"}'
            return api_con_marcas(metodo, url, cabeceras, cuerpo, espera)

        with patch.object(el, "_transporte_urllib", api_falla_segundo), redirect_stdout(io.StringIO()):
            rc_medio = cal.main(["disenar", *par, "--rehacer"])
        vistas = api_cast.posts(post_diseno)
        lote_medio = cal.leer_ficha().get("_rehacer_lote")
        ficha_tmp = cal.leer_ficha()
        ficha_tmp["_rehacer_lote"] = {"nombres": ["mateo"], "pendientes": ["mateo"]}  # lote que no llegó a cobrar a nadie
        el.guardar_json(cal.FICHA, ficha_tmp)
        vistas_0 = api_cast.posts(post_diseno)
        with redirect_stdout(io.StringIO()):
            rc_libre = cal.main(["disenar", par[0], "--rehacer"])
        comprobar(rc_libre == 0 and api_cast.posts(post_diseno) == vistas_0 + 1 and "_rehacer_lote" not in cal.leer_ficha(),
                  "un --rehacer que falló sin rehacer a nadie no bloquea otro --rehacer")
        with patch.object(el, "_transporte_urllib", api_falla_segundo), redirect_stdout(io.StringIO()):
            cal.main(["disenar", *par, "--rehacer"])
        vistas = api_cast.posts(post_diseno)
        lote_medio = cal.leer_ficha().get("_rehacer_lote")
        with redirect_stdout(io.StringIO()):
            rc_otro = cal.main(["disenar", "clara", "--rehacer"])
        comprobar(rc_otro == 1 and api_cast.posts(post_diseno) == vistas and cal.leer_ficha().get("_rehacer_lote") == lote_medio,
                  "otro --rehacer no pisa el que quedó a medias (no se vuelve a cobrar lo ya rehecho)")
        with redirect_stdout(io.StringIO()):
            rc_sigue = cal.main(["disenar", *par, "--rehacer"])
        comprobar(rc_medio != 0 and rc_sigue == 0 and api_cast.posts(post_diseno) == vistas + 1
                  and "_rehacer_lote" not in cal.leer_ficha() and cal.leer_ficha().get(par[1]),
                  "--rehacer cortado a medias: repetirlo solo cobra los personajes que faltaron")
        ficha_par = cal.leer_ficha()
        with redirect_stdout(io.StringIO()):
            cal.guardar_candidatas(par[0], [
                {"generated_voice_id": "g_buena", "audio": audio_falso(), "media_type": "audio/mpeg"},
                {"generated_voice_id": "", "audio": audio_falso(), "media_type": "audio/mpeg"}], ficha_par)
        comprobar([c["generated_voice_id"] for c in cal.leer_ficha()[par[0]]] == ["g_buena"],
                  "una candidata incompleta no hace perder las válidas de la misma respuesta pagada")

        reemplazar = Path.replace
        ficha_vigente = cal.FICHA.read_bytes()
        fichas_completas = []

        def fallar_publicacion(ruta, destino):
            if destino == cal.FICHA:
                nuevas = json.loads(ruta.read_text(encoding="utf-8"))["clara"]
                fichas_completas.append(all((cal.SALIDA / c["archivo"]).is_file() for c in nuevas))
                raise OSError("fallo local al publicar ficha")
            return reemplazar(ruta, destino)

        with patch.object(Path, "replace", fallar_publicacion), redirect_stdout(io.StringIO()):
            rc_publicar = cal.main(["disenar", "clara", "--rehacer"])
        comprobar(rc_publicar == 1 and fichas_completas == [True] and cal.FICHA.read_bytes() == ficha_vigente
                  and all((cal.SALIDA / c["archivo"]).is_file() for c in ficha_nueva["clara"]),
                  "si falla el reemplazo de casting.json, la ficha y los audios vigentes quedan intactos")

        ficha_antes_reg = cal.FICHA.read_bytes()
        with patch.object(el.Cliente, "registrar", side_effect=PermissionError("registro bloqueado")), \
             redirect_stdout(io.StringIO()) as salida_reg:
            rc_reg = cal.main(["disenar", "clara", "--rehacer"])
        comprobar(rc_reg == 1 and "Anótalo a mano" in salida_reg.getvalue(),
                  "si no se puede escribir el registro del gasto, el casting termina con error y deja el gasto impreso")
        cal.FICHA.write_bytes(ficha_antes_reg)

        config_vigente = mel.CONFIG_EL.read_bytes()
        configs_completas = []

        def fallar_config(ruta, destino):
            if destino == mel.CONFIG_EL:
                nueva = json.loads(ruta.read_text(encoding="utf-8"))
                configs_completas.append(nueva["personajes"]["clara"]["voice_id"] !=
                                          cfg_cast["personajes"]["clara"]["voice_id"])
                raise OSError("fallo local al publicar configuración")
            return reemplazar(ruta, destino)

        with patch.object(Path, "replace", fallar_config), redirect_stdout(io.StringIO()):
            rc_config = cal.main(["crear", "clara", "2"])
        with redirect_stdout(io.StringIO()):
            rc_marca_crear = cal.main(["crear", "clara", "2"])
        comprobar(rc_config == rc_marca_crear == 1 and configs_completas == [True]
                  and mel.CONFIG_EL.read_bytes() == config_vigente and api_cast.posts(post_crear) == 2
                  and marcas_antes_post[-1] == ("crear", True) and len(list(cal.SALIDA.glob("crear-*.incierto"))) == 1,
                  "crear una candidata nueva protege la configuración y no repite el POST si falla el guardado")

        # Si disenar falla a mitad de camino tras cobrar el primer personaje, igual registra lo gastado.
        dis_vistas = 0
        def api_falla_segundo(metodo, url, cabeceras, cuerpo, espera):
            nonlocal dis_vistas
            if "/v1/text-to-voice/design" in url:
                dis_vistas += 1
                if dis_vistas >= 2:
                    return 401, {}, b'{"detail":"invalid"}'
            return api_cast(metodo, url, cabeceras, cuerpo, espera)

        el._transporte_urllib = api_falla_segundo
        el.REGISTRO = base / "creditos_cast_parcial.jsonl"
        salida_parcial = io.StringIO()
        with redirect_stdout(salida_parcial):
            rc_parcial = cal.main(["disenar", "krane", "abaco", "--rehacer"])
        reg_parcial = [json.loads(l) for l in el.REGISTRO.read_text(encoding="utf-8").splitlines() if l.strip()] if el.REGISTRO.exists() else []
        texto_parcial = salida_parcial.getvalue()
        comprobar(rc_parcial == 1 and len(reg_parcial) == 1 and reg_parcial[0]["peticiones"] == 1
                  and reg_parcial[0]["creditos_reales"] is None and reg_parcial[0]["movimiento_saldo_cuenta"] > 0
                  and "Créditos reales del casting: desconocido (movimiento saldo cuenta:" in texto_parcial,
                  "si disenar no trae cabecera de coste queda desconocido y separa el movimiento de la cuenta")

        def api_disenar_cab(metodo, url, cabeceras, cuerpo, espera):
            est, cab, cont = api_cast(metodo, url, cabeceras, cuerpo, espera)
            if est == 200 and url.endswith(post_diseno):
                cab = dict(cab, **{"character-cost": "150"})
            return est, cab, cont

        c_dis_cab = el.Cliente(CLAVE_FALSA, api_disenar_cab, cache=base / "c_dc", registro=base / "r_dc.jsonl")
        c_dis_cab.disenar("desc", "frase")
        f_dis_cab = c_dis_cab.registrar("dis_cab", {"usados": 100, "libres": 900, "plan": "creator"},
                                        {"usados": 290, "libres": 710, "plan": "creator"}, 1)
        comprobar(f_dis_cab["creditos_reales"] == 150 and f_dis_cab["movimiento_saldo_cuenta"] == 190,
                  "disenar() con cabecera character-cost registra el coste exacto del diseño")

        print("Muestra comparativa (muestra_elevenlabs.py)")
        api_mue = ApiFalsa()
        el._transporte_urllib = api_mue
        el.DIR_CACHE = base / "cache_mue"
        el.REGISTRO = base / "creditos_mue.jsonl"
        cfg_mue = json.loads(mel.CONFIG_EL.read_text(encoding="utf-8"))
        cfg_mue["personajes"]["clara"]["voice_id"] = "voz_clara"
        cfg_mue["personajes"]["mateo"]["voice_id"] = "voz_mateo"
        cfg_mue["voces_creadas"] = cfg["voces_creadas"]
        mel.cargar = lambda: cfg_mue
        mel.TOMAS = base / "tomas_vacia.json"
        docs_tmp = base / "docs_muestra"
        juego_tmp = base / "juego_muestra"
        with redirect_stdout(io.StringIO()):
            rc_mue = mue.main(["--instalar-muestra", f"--salida-docs={docs_tmp}", f"--salida-juego={juego_tmp}"])
        comprobar(rc_mue == 0 and len(list(docs_tmp.glob("*_elevenlabs.ogg"))) == 10
                  and len(list(juego_tmp.glob("*.ogg"))) == 10
                  and (docs_tmp / "MEDIDAS_COMPARATIVA.md").exists(),
                  "muestra_elevenlabs genera los 10 .ogg y MEDIDAS_COMPARATIVA.md")

        # El audio pagado se guarda antes de tocar .gdignore: si este falla, la síntesis no se pierde.
        tocar = Path.touch

        def touch_bloqueado(ruta, *a, **k):
            if ruta.name == ".gdignore":
                raise OSError("bloqueado")
            return tocar(ruta, *a, **k)

        cli_gd = el.Cliente(clave="k", transporte=lambda *a: (200, {}, audio_falso()), dormir=lambda s: None,
                            cache=base / "cache_gdignore", registro=base / "reg_gdignore.jsonl")
        with patch.object(Path, "touch", touch_bloqueado):
            try:
                _, h_gd, _ = cli_gd.tts("hola", "voz_x", "eleven_v3", {}, "mp3_44100_128", 1)
                gd_ok = cli_gd.en_cache(h_gd)
            except OSError:
                gd_ok = False
        comprobar(gd_ok, "un .gdignore bloqueado no hace perder el audio ya pagado")

        buena_b64 = base64.b64encode(audio_falso()).decode("ascii")
        cuerpo_diseno = json.dumps({"previews": [
            {"generated_voice_id": "g1", "audio_base_64": buena_b64},
            {"generated_voice_id": "g2", "audio_base_64": None},
            {"generated_voice_id": "g3", "audio_base_64": "%%no-es-base64%%"}]}).encode("utf-8")
        cli_dis = el.Cliente(clave="k", transporte=lambda *a: (200, {}, cuerpo_diseno), dormir=lambda s: None,
                             cache=base / "cache_dis", registro=base / "reg_dis.jsonl")
        try:
            previas_dis = cli_dis.disenar("desc", "frase")
            dis_ok = [bool(p["audio"]) for p in previas_dis] == [True, False, False]
        except Exception:
            dis_ok = False
        comprobar(dis_ok, "una candidata con Base64 nulo o roto no tumba las válidas de la misma respuesta")
    probar_cobros_inciertos()
    print("PRUEBAS ELEVENLABS: " + ("OK" if not fallos else f"{len(fallos)} FALLOS: " + "; ".join(fallos)))
    return 1 if fallos else 0


def probar_reanudacion(base: Path, cfg: dict) -> None:
    api = ApiFalsa()
    cache = base / "cache_reanudar"
    muestras = base / "muestras_reanudar"
    args = ["--motor=elevenlabs", "--solo=hangar_m1_01,hangar_m1_02", f"--muestras={muestras}"]
    tope_restante = len(cfg["direccion"]["HANGAR_M1_02"])

    def cortar_segunda(metodo, url, cabeceras, cuerpo, espera):
        if "/v1/text-to-speech/" in url and api.tts() == 1:
            raise ConnectionResetError("corte simulado antes del cobro de la segunda línea")
        return api(metodo, url, cabeceras, cuerpo, espera)

    with patch.object(el, "DIR_CACHE", cache), patch.object(el, "REGISTRO", base / "reanudar" / "creditos.jsonl"), \
         patch.object(mel, "cargar", return_value=dict(cfg, tomas={"por_defecto": 1})), redirect_stdout(io.StringIO()):
        with patch.object(el, "_transporte_urllib", cortar_segunda):
            limitado = gv.main([*args, "--tope=0"])
            corte = gv.main(args)
        marca, = cache.glob("*.incierto")
        primera = (muestras / "hangar_m1_01.ogg").is_file()
        with patch.object(el, "_transporte_urllib", api):
            bloqueado = gv.main(args)
            # El saldo de la API falsa confirma que el intento cortado no llegó a cobrarse.
            assert api.usados == len(api.cuerpos[0]["text"])
            marca.unlink()
            reanudado = gv.main([*args, f"--tope={tope_restante}"])
            llamadas = len(api.llamadas)
            sin_red = gv.main([*args, "--sin-red", "--tope=0"])
            comprobo_cache = sin_red == 0 and len(api.llamadas) == llamadas
    comprobar(limitado == corte == bloqueado == 1 and primera and reanudado == 0 and api.tts() == 2
              and (muestras / "hangar_m1_02.ogg").is_file() and not list(cache.glob("*.incierto")),
              "la CLI limita el lote y reanuda después de un corte sin volver a pedir la primera línea")
    comprobar(comprobo_cache, "el lote reanudado se puede volver a mezclar con --sin-red y tope 0")


def probar_respuestas_api() -> None:
    casos = [
        ("suscripcion", (), b"null"), ("suscripcion", (), b'{"tier":"starter"}'),
        ("suscripcion", (), b"\xff"), ("voces", (), b"[]"),
        ("voces", (), b'{"voices":[{"voice_id":"v","name":"V","labels":[]}]}'),
        ("voz", ("v",), b"[]"), ("voz", ("v",), b'{"voice_id":"otra","category":"premade"}'),
        ("voz", ("v",), b'{"voice_id":"v","category":[]}'),
    ]
    for metodo, args, contenido in casos:
        cliente = el.Cliente(CLAVE_FALSA, lambda *a: (200, {}, contenido))
        try:
            getattr(cliente, metodo)(*args)
            rechazado = False
        except el.ErrorElevenLabs as e:
            rechazado = e.estado == 200 and "respuesta" in str(e)
        comprobar(rechazado, f"{metodo} rechaza la respuesta inválida {contenido!r}")
    with patch.object(el, "leer_clave", return_value=CLAVE_FALSA), \
         patch.object(el, "_transporte_urllib", return_value=(200, {}, b"null")), redirect_stdout(io.StringIO()) as salida:
        rc = gv.main(["--suscripcion"])
    comprobar(rc == 1 and "suscripción" in salida.getvalue(), "la CLI informa una suscripción inválida sin traceback")
    cliente = el.Cliente(CLAVE_FALSA, lambda *a: (401, {}, b""), reintentos=0)
    try:
        cliente.suscripcion()
        autenticacion = False
    except el.ErrorElevenLabs as e:
        autenticacion = e.estado == 401 and "Revisa la clave" in str(e)
    comprobar(autenticacion, "401 sin detalle indica cómo revisar la autenticación")
    with tempfile.TemporaryDirectory() as tmp:
        ruta = Path(tmp) / "nuevo" / "registro.jsonl"
        el.Cliente(clave="", registro=ruta).registrar("prueba", None, None, 0)
        comprobar(ruta.is_file(), "el registro crea su directorio padre")


def probar_cobros_inciertos() -> None:
    """Un POST que falla con 5xx pudo cobrar: el gasto del lote queda desconocido. Una respuesta 200 con audio inválido
    también cobró: su cabecera de coste se cuenta antes de rechazar el audio."""
    with tempfile.TemporaryDirectory() as t:
        b = Path(t)
        c503 = el.Cliente(clave="k", transporte=lambda *a: (503, {}, b"caido"), dormir=lambda s: None,
                          cache=b / "c503", registro=b / "r503.jsonl")
        try:
            c503.tts("Hola.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
        except el.ErrorElevenLabs:
            pass
        fila = c503.registrar("incierto", {"usados": 10, "libres": 0, "plan": "creator"},
                              {"usados": 14, "libres": 0, "plan": "creator"}, 1)
        comprobar_inv("un 5xx en un POST deja el gasto del lote desconocido (no 0)",
           c503.cobros_inciertos == 1 and fila["creditos_reales"] is None and fila["movimiento_saldo_cuenta"] == 4)
        cvac = el.Cliente(clave="k", transporte=lambda *a: (200, {"character-cost": "9"}, b""), dormir=lambda s: None,
                          cache=b / "cvac", registro=b / "rvac.jsonl")
        try:
            cvac.tts("Hola.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
            rechazado = False
        except el.ErrorElevenLabs:
            rechazado = True
        comprobar_inv("un 200 con audio vacío se rechaza pero su coste de cabecera se cuenta",
           rechazado and cvac.peticiones == 1 and cvac.registrar("vacio", None, None, 1)["creditos_reales"] == 9)

        def truncada(*a):
            raise http.client.IncompleteRead(b"parcial", 100)
        ctr = el.Cliente(clave="k", transporte=truncada, dormir=lambda s: None, cache=b / "ctr", registro=b / "rtr.jsonl")
        try:
            ctr.tts("Hola.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
        except el.ErrorElevenLabs:
            pass
        comprobar_inv("una respuesta truncada (IncompleteRead) en un POST cuenta como cobro incierto",
           ctr.cobros_inciertos == 1 and ctr.registrar("trunc", None, None, 1)["creditos_reales"] is None)
        cxc = el.Cliente(clave="k", transporte=lambda *a: (200, {"x-character-count": "99"}, b""), dormir=lambda s: None,
                         cache=b / "cxc", registro=b / "rxc.jsonl")
        try:
            cxc.tts("Hola.", "v", "eleven_v3", {}, "mp3_44100_128", 1)
        except el.ErrorElevenLabs:
            pass
        comprobar_inv("x-character-count no es el coste: sin character-cost el gasto queda desconocido",
           cxc.registrar("xcc", None, None, 1)["creditos_reales"] is None)
        malas = []
        for resp in (None, [], {}, {"character_limit": 100}, {"character_limit": "100", "character_count": 5},
                     {"character_limit": 100, "character_count": 5, "tier": None},
                     {"character_limit": 100, "character_count": 5, "tier": {}}):
            try:
                el.Cliente.resumen_suscripcion(resp)
                malas.append(repr(resp))
            except ValueError:
                pass
        comprobar_inv("un saldo mal formado (null, lista, sin cuota, sin plan) se rechaza en vez de leerse como cero " + str(malas), not malas)
        cnull = el.Cliente(clave="k", transporte=lambda *a: (200, {}, b'{"voice_id": null}'), dormir=lambda s: None,
                           cache=b / "cnull", registro=b / "rnull.jsonl")
        try:
            cnull.crear_voz("n", "d", "g")
            null_ok = False
        except el.ErrorElevenLabs:
            null_ok = True
        comprobar_inv("crear voz con voice_id nulo no devuelve un ID inválido", null_ok)
        fechas = [el.Cliente.resumen_suscripcion({"character_limit": 100, "character_count": 5, "tier": "creator",
                                                  "next_character_count_reset_unix": v})["renueva"] for v in (-1, 10 ** 30, "x", True)]
        comprobar_inv("una fecha de renovación fuera de rango no rompe el resumen del saldo", fechas == ["?", "?", "?", "?"])
        buena_b64 = base64.b64encode(audio_falso()).decode("ascii")
        cuerpo_mixto = json.dumps({"previews": [
            None, "basura",
            {"generated_voice_id": "g_ok", "audio_base_64": buena_b64, "media_type": None}]}).encode("utf-8")
        c_mix = el.Cliente(clave="k", transporte=lambda *a: (200, {"character-cost": "45"}, cuerpo_mixto),
                           dormir=lambda s: None, cache=b / "cmix", registro=b / "rmix.jsonl")
        previas_mix = c_mix.disenar("desc", "frase")
        comprobar_inv("previews con elementos null o basura conserva las candidatas válidas",
                      len(previas_mix) == 1 and previas_mix[0]["generated_voice_id"] == "g_ok"
                      and bool(previas_mix[0]["audio"]) and previas_mix[0]["media_type"] == "audio/mpeg")
        for etiqueta, cuerpo_malo in (("previews null", b'{"previews": null}'), ("JSON inválido", b"{roto")):
            cm = el.Cliente(clave="k", transporte=lambda *a, c=cuerpo_malo: (200, {"character-cost": "12"}, c),
                            dormir=lambda s: None, cache=b / "cmal", registro=b / "rmal.jsonl")
            try:
                cm.disenar("desc", "frase")
                mal_ok = False
            except el.ErrorElevenLabs as e:
                mal_ok = e.estado == 200 and cm.peticiones == 1 and cm.creditos_cabecera == 12
            comprobar_inv(f"disenar con {etiqueta} falla conservando peticiones y coste", mal_ok)
        cuerpo_raro = json.dumps({"previews": [
            {"generated_voice_id": "g_corrupta", "audio_base_64": "bm90IG1wMw==", "media_type": "audio/mpeg"},
            {"generated_voice_id": "g_dur", "audio_base_64": buena_b64, "duration_secs": 10 ** 400}]}).encode("utf-8")
        c_raro = el.Cliente(clave="k", transporte=lambda *a: (200, {"character-cost": "45"}, cuerpo_raro),
                            dormir=lambda s: None, cache=b / "craro", registro=b / "rraro.jsonl")
        previas_raro = c_raro.disenar("desc", "frase")
        comprobar_inv("bytes que no son MP3 dejan la candidata sin audio y una duración 10**400 no tumba la respuesta",
                      [bool(p["audio"]) for p in previas_raro] == [False, True] and previas_raro[1]["duration_secs"] == 0.0)
        id3_solo = base64.b64encode(bytes.fromhex("49443304000000000000")).decode("ascii")
        c_id3 = el.Cliente(clave="k", transporte=lambda *a: (200, {"character-cost": "45"}, json.dumps({"previews": [
            {"generated_voice_id": "g_id3", "audio_base_64": id3_solo, "media_type": "audio/wav"}]}).encode("utf-8")),
                           dormir=lambda s: None, cache=b / "cid3", registro=b / "rid3.jsonl")
        comprobar_inv("una etiqueta ID3 sin tramas (con cualquier media_type) no cuenta como audio",
                      [bool(p["audio"]) for p in c_id3.disenar("desc", "frase")] == [False])

        def cortar(*a):
            raise KeyboardInterrupt
        c_kb = el.Cliente(clave="k", transporte=cortar, dormir=lambda s: None, cache=b / "ckb", registro=b / "rkb.jsonl")
        try:
            c_kb.disenar("desc", "frase")
        except KeyboardInterrupt:
            pass
        comprobar_inv("Ctrl+C esperando un POST lo cuenta como cobro incierto",
                      c_kb.cobros_inciertos == 1 and c_kb.registrar("kb", None, None, 0)["creditos_reales"] is None)
        res_grande = el.Cliente.resumen_suscripcion({"character_limit": 10 ** 400, "character_count": 0, "tier": "creator"})
        comprobar_inv("cuota enorme (10**400) calcula reserva entera sin OverflowError", res_grande["reserva"] == 10 ** 399)


def comprobar_inv(nombre: str, condicion: bool) -> None:
    comprobar(condicion, nombre)


def main() -> int:
    with patch.object(el, "leer_clave", side_effect=AssertionError("acceso a clave real")), \
         patch.object(el._ABRIDOR, "open", side_effect=AssertionError("acceso a red real")):
        casos = [(gv, ["--tope=no", "--presupuesto"]), (gv, ["--solo=,"]),
                 (gv, ["--presupuesto", "--suscripcion"]), (gv, ["--mo=elevenlabs"]),
                 (cal, ["disenar", "clara", "--desconocida"]), (cal, ["crear", "clara"]),
                 (cal, ["crear", "clara", "0"]), (cal, ["premade", "--rehacer"]),
                 (cal, ["estado", "--tope=10"]), (cal, ["crear", "clara", "1", "--sin-red"]),
                 (mue, ["--tope=-1"]), (mue, ["--salida-juego=x"])]
        for cli, args in casos:
            with redirect_stderr(io.StringIO()):
                rc = cli.main(args)
            comprobar(rc == 2, f"{cli.__name__} rechaza {' '.join(args)} antes de trabajar")
        probar_respuestas_api()
        return _probar()


if __name__ == "__main__":
    sys.exit(main())
