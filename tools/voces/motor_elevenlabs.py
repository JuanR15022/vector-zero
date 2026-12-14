"""Motor 'elevenlabs' de generar_voces.py: una petición por línea y toma, con caché, presupuesto y registro de créditos.

Qué voz usa cada personaje, el modelo, los ajustes, cuántas tomas se piden y la dirección de cada línea (lo que se DICE,
con etiquetas de emoción o pausa) viven en tools/voces/elevenlabs_voces.json (sin secretos). La toma elegida a mano de una
línea se fija en tools/voces/elevenlabs_tomas.json; si no hay, se elige sola por medidas (y se dice en el informe).
"""
from __future__ import annotations

import hashlib
import json
import re
import shutil
import subprocess
import zlib
from pathlib import Path

import numpy as np

import elevenlabs as el

DIR_VOCES = Path(__file__).resolve().parent
RAIZ = DIR_VOCES.parents[1]
CONFIG_EL = DIR_VOCES / "elevenlabs_voces.json"
TOMAS = DIR_VOCES / "elevenlabs_tomas.json"
DIR_CANDIDATAS = RAIZ / "logs" / "voces_tomas"
FICHA_CASTING = RAIZ / "logs" / "voces_casting" / "casting.json"


def cargar() -> dict:
    return json.loads(CONFIG_EL.read_text(encoding="utf-8")) if CONFIG_EL.exists() else {}


def leer_casting(ruta: Path) -> dict:
    return json.loads(ruta.read_text(encoding="utf-8")) if ruta.exists() else {}


def voces_guardadas(cfg_el: dict, ficha: dict) -> dict:
    """Relaciona cada candidata guardada con su voice_id definitivo, incluidas las del primer casting."""
    guardadas = dict(cfg_el.get("voces_creadas", {}))
    for p in cfg_el.get("personajes", {}).values():
        vid = p.get("voice_id")
        if vid and voz_permitida(vid, "generated", {}, ficha):
            guardadas.setdefault(vid, vid)
    return guardadas


def voz_permitida(vid: str, categoria: str, cfg_el: dict, ficha: dict) -> bool:
    if categoria not in el.CATEGORIAS_PERMITIDAS:
        return False
    if categoria == "premade":
        return True
    if vid in cfg_el.get("voces_creadas", {}).values() or vid in ficha.get("_candidatas_anteriores", []):
        return True
    return any(c["generated_voice_id"] == vid for nombre, candidatas in ficha.items() if not nombre.startswith("_")
               for c in candidatas)


def cargar_tomas() -> dict:
    datos = json.loads(TOMAS.read_text(encoding="utf-8")) if TOMAS.exists() else {}
    return {k: int(v) for k, v in datos.items() if not k.startswith("_")}


def personaje_previsto(cfg_el: dict, nombre: str) -> dict | None:
    """Ajustes de ElevenLabs del personaje aunque aún no tenga voice_id (para --presupuesto previo al casting)."""
    p = cfg_el.get("personajes", {}).get(nombre)
    if not p or p.get("motor", "elevenlabs") != "elevenlabs":
        return None
    return p


def personaje(cfg_el: dict, nombre: str) -> dict | None:
    """Ajustes de ElevenLabs del personaje, o None si se queda con el motor local (sin voz elegida o "motor": "piper")."""
    p = personaje_previsto(cfg_el, nombre)
    if not p or not str(p.get("voice_id", "")).strip():
        return None
    return p


def quitar_etiquetas(texto: str) -> str:
    """Elimina etiquetas de actuación de Eleven v3 ([thoughtful], [sigh]...) para el modelo de respaldo."""
    return re.sub(r"\s{2,}", " ", re.sub(r"\[[^\]]*\]\s*", "", texto)).strip()


def tomas_de(cfg_el: dict, clave: str, nombre: str, tipo: str) -> int:
    reglas = cfg_el.get("tomas", {})
    if clave in reglas.get("claves", {}):
        return max(1, int(reglas["claves"][clave]))
    for regla in reglas.get("reglas", []):
        if "tipo" in regla and regla["tipo"] != tipo:
            continue
        if "personajes" in regla and nombre not in regla["personajes"]:
            continue
        if "prefijo" in regla and not clave.startswith(regla["prefijo"]):
            continue
        return max(1, int(regla["tomas"]))
    return max(1, int(reglas.get("por_defecto", 1)))


def texto_dicho(cfg_el: dict, config: dict, clave: str, texto: str, gv) -> str:
    """Lo que se le manda al TTS: la dirección de la línea si la hay (tal cual, con sus etiquetas) o el texto normalizado."""
    dirigido = cfg_el.get("direccion", {}).get(clave)
    if dirigido and not clave.startswith("_"):
        return str(dirigido)
    return gv.texto_para_voz(str(config.get("textos_voz", {}).get(clave, texto)), config)


def ajustes_api(cfg_el: dict, p: dict) -> dict:
    return {**cfg_el.get("ajustes", {}), **p.get("ajustes", {})}


def modelo_de(cfg_el: dict, p: dict) -> str:
    if cfg_el.get("modelo_forzado"):
        return str(cfg_el["modelo_forzado"])
    return str(p.get("modelo", cfg_el.get("modelo", "eleven_v3")))


def filtro_de(cfg_el: dict, config: dict, filtro_id: str) -> dict:
    return dict(cfg_el.get("filtros", {}).get(filtro_id) or config["filtros"][filtro_id])


def hash_linea(texto: str, nombre: str, tipo: str, p: dict, filtro_id: str, tomas: int, elegida: int, cfg_el: dict,
               config: dict) -> str:
    datos = {
        "motor": "elevenlabs", "texto": texto, "personaje": nombre, "tipo": tipo, "voz": p.get("voice_id", ""),
        "modelo": modelo_de(cfg_el, p), "ajustes": ajustes_api(cfg_el, p), "formato": cfg_el.get("formato"),
        "extra": el.extra_tts(cfg_el.get("extra")), "filtro": filtro_id, "filtro_datos": filtro_de(cfg_el, config, filtro_id),
        "presencia_db": p.get("presencia_db", 0.0), "tomas": tomas, "elegida": elegida,
        "salida": [cfg_el.get("frecuencia"), cfg_el.get("calidad_ogg"), config["rms_objetivo_db"], config["pico_max_db"]],
        "pausa_max": cfg_el.get("pausa_max", {}), "version": cfg_el.get("version_proceso", 1),
        "modelo_respaldo": cfg_el.get("modelo_respaldo", ""), "ritmo_ref": p.get("ritmo_ref"),
    }
    return hashlib.sha1(json.dumps(datos, sort_keys=True, ensure_ascii=False).encode("utf-8")).hexdigest()


def semilla(clave: str, toma: int) -> int:
    return zlib.crc32(f"{clave}#{toma}".encode("utf-8"))


class AudioCorrupto(RuntimeError):
    """FFmpeg identificó un problema en los datos de entrada."""


def decodificar(audio: bytes, formato: str, sr: int) -> np.ndarray:
    """Audio de la API (mp3_*, pcm_*, wav_*, opus_*) -> float64 mono a 'sr' Hz, con ffmpeg."""
    entrada = ["-f", "s16le", "-ar", formato.split("_")[1], "-ac", "1"] if formato.startswith("pcm_") else []
    try:
        r = subprocess.run(["ffmpeg", "-v", "error", *entrada, "-i", "pipe:0", "-f", "s16le", "-ac", "1", "-ar",
                            str(sr), "pipe:1"], input=audio, capture_output=True)
    except OSError as e:
        raise RuntimeError(f"no se pudo ejecutar ffmpeg: {e}") from e
    if r.returncode != 0 or len(r.stdout) < 2 or len(r.stdout) % 2:
        detalle = r.stderr.decode("utf-8", "replace")
        # Solo apartar audio ante diagnósticos de entrada. Los errores de ejecución, códec o conversión son locales.
        corrupto = ("Invalid data found when processing input", "Failed to find two consecutive MPEG audio frames",
                    "Failed to read frame size", "Header missing", "Invalid PCM packet")
        if len(r.stdout) < 2 and any(mensaje in detalle for mensaje in corrupto):
            raise AudioCorrupto("audio de ElevenLabs corrupto: " + detalle[:300])
        raise RuntimeError("fallo de ffmpeg al decodificar: " + detalle[:300])
    return np.frombuffer(r.stdout, dtype=np.int16).astype(np.float64) / 32768.0


def letras(texto: str) -> int:
    """Caracteres que se pronuncian (sin etiquetas [..] ni signos): para medir el ritmo."""
    import re
    return len(re.sub(r"\[[^\]]*\]|[^0-9A-Za-zÁÉÍÓÚÑÜáéíóúñü]", "", texto))


def puntuar(m: dict, texto: str, ritmo_ref: float) -> float:
    """Puntuación objetiva de una toma (más es mejor). No reemplaza oírla: descarta tomas rotas (recortes, ritmo raro,
    silencios largos: señales de una lectura fallida) y, entre las sanas, prefiere la de entonación más viva."""
    n = max(1, letras(texto))
    ritmo = n / max(0.2, m["duracion"])
    puntos = min(4.0, float(m.get("f0_dispersion_st", 0.0)))
    puntos -= 6.0 * abs(np.log2(max(1e-3, ritmo) / ritmo_ref)) ** 2
    puntos -= 2.0 * max(0.0, float(m.get("pausa_max", 0.0)) - 0.8)
    puntos -= 0.01 * float(m.get("muestras_recortadas", 0))
    return float(puntos)


def a_ogg(wav: Path, destino: Path, sr: int, calidad: int) -> None:
    """Codifica en un temporal y solo al final reemplaza el destino: un fallo nunca deja un .ogg truncado."""
    destino.parent.mkdir(parents=True, exist_ok=True)
    temporal = destino.with_name(destino.stem + ".tmp.ogg")
    r = subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-ac", "1", "-ar", str(sr), "-c:a", "libvorbis",
                        "-q:a", str(calidad), "-map_metadata", "-1", "-f", "ogg", str(temporal)],
                       capture_output=True, text=True)
    if r.returncode != 0 or not temporal.exists() or temporal.stat().st_size == 0:
        temporal.unlink(missing_ok=True)
        raise RuntimeError(f"ffmpeg falló con {destino.name}: {r.stderr[:300]}")
    temporal.replace(destino)


def _peticion(t: dict, p: dict, cfg_el: dict, toma: int, modelo: str) -> tuple[str, str, dict, int, dict]:
    """(texto, voice_id, ajustes, semilla, extra) de una toma con 'modelo'. Fuera de eleven_v3 van sin etiquetas [..]."""
    texto = t["texto_voz"]
    if modelo != "eleven_v3":
        texto = quitar_etiquetas(texto) or texto
    return texto, p["voice_id"], ajustes_api(cfg_el, p), semilla(t["clave"], toma), cfg_el.get("extra", {})


def _hash_toma(t: dict, p: dict, cfg_el: dict, toma: int, modelo: str) -> str:
    texto, vid, ajustes, sem, extra = _peticion(t, p, cfg_el, toma, modelo)
    return el.hash_peticion(texto, vid, modelo, ajustes, cfg_el["formato"], sem, extra)


def _hash_vigente(cliente: el.Cliente, t: dict, p: dict, cfg_el: dict, toma: int, modelo: str) -> str:
    h = _hash_toma(t, p, cfg_el, toma, modelo)
    respaldo = str(cfg_el.get("modelo_respaldo", "")).strip()
    if respaldo and not cliente.en_cache(h) and not cliente.en_cuarentena(h):
        h_respaldo = _hash_toma(t, p, cfg_el, toma, respaldo)
        if cliente.resuelta_por(h) == h_respaldo:
            return h_respaldo
    return h


def costo(trabajos: list[dict], cfg_el: dict, cliente: el.Cliente) -> tuple[int, int]:
    """(créditos pendientes, peticiones pendientes), sin contar caché ni tomas bloqueadas en cuarentena."""
    creditos = 0
    peticiones = 0
    for t in trabajos:
        p = t["el"]
        vid = str(p.get("voice_id", "")).strip()
        for toma in range(1, t["tomas"] + 1):
            sin_cobro = False
            modelo = modelo_de(cfg_el, p)
            if vid:
                h = _hash_vigente(cliente, t, p, cfg_el, toma, modelo)
                sin_cobro = cliente.en_cache(h) or cliente.en_cuarentena(h)
            if not sin_cobro:
                texto = _peticion(t, p, cfg_el, toma, modelo)[0] if vid else t["texto_voz"]
                creditos += int(np.ceil(len(texto) * max(1.0, float(cfg_el.get("creditos_por_caracter", 1.0)))))  # nunca menos de 1: el tope es conservador
                peticiones += 1
    return creditos, peticiones


CERROJO_TOMADO = False


def _tts_con_respaldo(cliente: el.Cliente, t: dict, p: dict, cfg_el: dict, toma: int) -> tuple[bytes, str]:
    modelo_req = modelo_de(cfg_el, p)
    respaldo = str(cfg_el.get("modelo_respaldo", "")).strip()
    h_req = _hash_toma(t, p, cfg_el, toma, modelo_req)
    if _hash_vigente(cliente, t, p, cfg_el, toma, modelo_req) != h_req:
        # Ya se resolvió antes con el respaldo (pagado y en caché): se usa ese audio, sin red y sin volver a pedir v3.
        texto, vid, ajustes, sem, extra = _peticion(t, p, cfg_el, toma, respaldo)
        audio, _h, _cache = cliente.tts(texto, vid, respaldo, ajustes, cfg_el["formato"], sem, extra)
        return audio, respaldo
    try:
        texto, vid, ajustes, sem, extra = _peticion(t, p, cfg_el, toma, modelo_req)
        audio, _h, _cache = cliente.tts(texto, vid, modelo_req, ajustes, cfg_el["formato"], sem, extra)
        return audio, modelo_req
    except el.ErrorElevenLabs as e:
        if e.estado in (400, 422) and modelo_req == "eleven_v3" and respaldo and respaldo != modelo_req:
            print(f"  Aviso: {t['clave']} toma {toma}: {modelo_req} devolvió {e.estado}; reintento con {respaldo} (sin etiquetas)")
            texto, vid, ajustes, sem, extra = _peticion(t, p, cfg_el, toma, respaldo)
            audio, h_resp, _cache = cliente.tts(texto, vid, respaldo, ajustes, cfg_el["formato"], sem, extra)
            cliente.anotar_respaldo(h_req, h_resp)
            return audio, respaldo
        raise


def generar(trabajos: list[dict], config: dict, cfg_el: dict, cliente: el.Cliente, gv, medir, salida_dir: Path,
            indice: dict, temporal: Path, lote: str, tope: int | None = None, guardar_candidatas: bool = True) -> int:
    """Genera las líneas de 'trabajos' (ya con "el", "tomas", "elegida", "texto_voz", "hash", "filtro", "archivo").
    Un solo lote a la vez por PC y cuenta, compartido con NULL//RUNNER (cerrojo): la reserva se comprueba y se gasta sin que otro lote se cuele."""
    try:
        if CERROJO_TOMADO:  # generar_voces.main ya tiene el cerrojo (cubre también el índice)
            return _generar(trabajos, config, cfg_el, cliente, gv, medir, salida_dir, indice, temporal, lote, tope,
                            guardar_candidatas)
        with el.CerrojoLote():
            return _generar(trabajos, config, cfg_el, cliente, gv, medir, salida_dir, indice, temporal, lote, tope,
                            guardar_candidatas)
    except el.LoteOcupado as e:
        print(f"ElevenLabs: no se genera nada: {e}")
        return 1


def _generar(trabajos: list[dict], config: dict, cfg_el: dict, cliente: el.Cliente, gv, medir, salida_dir: Path,
             indice: dict, temporal: Path, lote: str, tope: int | None, guardar_candidatas: bool) -> int:
    try:
        for t in trabajos:
            p = t["el"]
            modelo_req = modelo_de(cfg_el, p)
            respaldo = str(cfg_el.get("modelo_respaldo", "")).strip()
            for toma in range(1, t["tomas"] + 1):
                cliente.comprobar_previo(_hash_vigente(cliente, t, p, cfg_el, toma, modelo_req))
                if modelo_req == "eleven_v3" and respaldo and respaldo != modelo_req:
                    # Un POST de respaldo con cobro incierto deja su .incierto antes de existir el vínculo .respaldo.
                    cliente.comprobar_previo(_hash_toma(t, p, cfg_el, toma, respaldo))
    except el.ErrorElevenLabs as e:
        print(f"ElevenLabs: no se genera nada: {e}")
        return 1
    falta, peticiones = costo(trabajos, cfg_el, cliente)
    if falta > 0 and cliente.sin_red:
        print(f"ElevenLabs: en modo --sin-red faltan {peticiones} tomas en la caché.")
        return 1
    antes = None
    if falta > 0:
        try:
            antes = cliente.comprobar_presupuesto(falta, tope)
        except el.SinPresupuesto as e:
            print(f"ElevenLabs: no se genera nada: {e}")
            return 1
        except el.ErrorElevenLabs as e:
            print(f"ElevenLabs: no se pudo leer la suscripción: {e}")
            return 1
        print(f"ElevenLabs: plan {antes['plan']}, libres {antes['libres']}, reserva {antes['reserva']}; este lote: "
              f"~{falta} créditos en {peticiones} peticiones")
    if falta > 0:
        faltan = [h for h in ("ffmpeg", "ffprobe") if shutil.which(h) is None]
        if faltan:  # antes de pedir audio de pago: sin esto no se podría mezclar
            print(f"ElevenLabs: falta {', '.join(faltan)} en el PATH. No se pidió nada.")
            return 1
        try:
            ficha = leer_casting(FICHA_CASTING)
            for vid in sorted({str(t["el"].get("voice_id", "")).strip() for t in trabajos} - {""}):
                categoria = str(cliente.voz(vid).get("category", "")).strip().lower()
                if not voz_permitida(vid, categoria, cfg_el, ficha):
                    print(f"ElevenLabs: la voz {vid} ({categoria or '?'}) debe ser predeterminada o "
                          "constar en el casting de VECTOR ZERO. No se pidió nada.")
                    return 1
        except el.ErrorElevenLabs as e:
            print(f"ElevenLabs: no se pudo comprobar la categoría de las voces: {e}")
            return 1
        except (OSError, ValueError) as e:
            print(f"ElevenLabs: no se pudo leer la ficha de casting: {e}")
            return 1
    sr = int(cfg_el.get("frecuencia", 32000))
    calidad = int(cfg_el.get("calidad_ogg", 5))
    pausas_max = cfg_el.get("pausa_max", {})
    # Ritmo de referencia por personaje (letras por segundo): mediana de sus tomas; sirve para detectar lecturas rotas.
    hechas = 0
    error = 0
    try:
        if guardar_candidatas and any(t["tomas"] > 1 for t in trabajos):
            el.preparar_logs(DIR_CANDIDATAS.parent)
        for t in trabajos:
            p = t["el"]
            candidatas = []
            modelo_por_toma: dict[int, str] = {}
            for toma in range(1, t["tomas"] + 1):
                audio, modelo_usado = _tts_con_respaldo(cliente, t, p, cfg_el, toma)
                modelo_por_toma[toma] = modelo_usado
                try:
                    x = decodificar(audio, cfg_el["formato"], sr)
                except AudioCorrupto:
                    cliente.poner_en_cuarentena(_hash_toma(t, p, cfg_el, toma, modelo_usado))
                    raise
                x = gv.recortar_silencio(x, sr, 0.03)
                x = gv.limitar_pausas(x, sr, float(pausas_max.get(t["tipo"], pausas_max.get("por_defecto", 0.9))))
                filtro = filtro_de(cfg_el, config, t["filtro"])
                filtro["presencia_db"] = float(filtro.get("presencia_db", 0.0)) + float(p.get("presencia_db", 0.0))
                x = gv.procesar(x, sr, filtro, config, zlib.crc32(t["clave"].encode()))
                wav = temporal / f"{t['clave'].lower()}_t{toma}.wav"
                gv.escribir_wav(wav, x, sr)
                candidatas.append((toma, wav, medir.medir(str(wav))))
            ritmos = [letras(t["texto_voz"]) / max(0.2, m["duracion"]) for _, _, m in candidatas]
            ritmo_ref = float(p.get("ritmo_ref", np.median(ritmos)))
            puntos = {toma: puntuar(m, t["texto_voz"], ritmo_ref) for toma, _, m in candidatas}
            elegida = t["elegida"] if t["elegida"] in puntos else max(puntos, key=lambda k: (puntos[k], -k))
            for toma, wav, m in candidatas:
                if guardar_candidatas and len(candidatas) > 1:
                    a_ogg(wav, DIR_CANDIDATAS / f"{t['clave'].lower()}_t{toma}.ogg", sr, calidad)
                if toma != elegida:
                    continue
                a_ogg(wav, t["archivo"], sr, calidad)
                indice[t["clave"]] = {
                    "hash": t["hash"], "personaje": t["personaje"], "tipo": t["tipo"], "filtro": t["filtro"],
                    "duracion": m["duracion"], "rms_db": m["rms_hablado_db"], "pico_db": m["pico_db"],
                    "recortadas": m["muestras_recortadas"], "bytes": t["archivo"].stat().st_size,
                    "tono_st": m["f0_dispersion_st"], "banda_hz": m["ancho_banda_hz"], "pausa_max": m["pausa_max"],
                    "motor": "elevenlabs", "voz": p["voice_id"], "modelo": modelo_por_toma[elegida], "toma": elegida,
                    "tomas": len(candidatas), "toma_a_mano": t["elegida"] in puntos,
                    "puntos": {str(k): round(v, 2) for k, v in puntos.items()},
                }
                print(f"  {t['clave']:28s} {t['personaje']:16s} {m['duracion']:6.2f} s  rms {m['rms_hablado_db']:6.1f} dB  "
                      f"pico {m['pico_db']:5.1f} dB  toma {elegida}/{len(candidatas)}")
            hechas += 1
    except (el.ErrorElevenLabs, RuntimeError, OSError) as e:
        print(f"ElevenLabs: se paró en la línea {hechas + 1} de {len(trabajos)}: {e}")
        error = 1
    finally:
        if cliente.peticiones > 0 or cliente.cobros_inciertos > 0:
            despues = None
            try:
                despues = cliente.resumen_suscripcion(cliente.suscripcion())
            except BaseException:  # saldo final ilegible o consulta interrumpida (Ctrl+C): el gasto se registra igual
                pass
            try:
                fila = cliente.registrar(lote, antes, despues, hechas)
            except OSError as e:  # los .ogg ya están publicados: el lote termina con error, pero quien llama guarda el índice
                error = 1
                print(f"ERROR: no se pudo anotar el gasto en {el.REGISTRO.name}: {e}. Anótalo a mano: {cliente.peticiones} "
                      f"peticiones, {cliente.caracteres_pagados} caracteres, cabecera character-cost "
                      f"{cliente.creditos_cabecera} créditos, {cliente.cobros_inciertos} cobros inciertos. Lo generado sí "
                      "quedó en la caché y en el índice: no repitas el lote.")
            else:
                coste_txt = str(fila["creditos_reales"]) if fila["creditos_reales"] is not None else "desconocido"
                mov = fila["movimiento_saldo_cuenta"]
                mov_txt = f", movimiento saldo cuenta: {mov}" if fila["creditos_reales"] is None and mov is not None else ""
                print(f"ElevenLabs: {fila['peticiones']} peticiones, {fila['caracteres_pagados']} caracteres pagados "
                      f"(créditos reales: {coste_txt}{mov_txt}), {fila['de_cache']} de caché; libres ahora: "
                      f"{fila['libres_despues']}. Registro: {el.REGISTRO.name}")
    return error
