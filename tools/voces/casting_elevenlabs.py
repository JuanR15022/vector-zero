"""Casting de voces de ElevenLabs para VECTOR ZERO (Voice Design: voces creadas para el juego; nada clonado).

Uso (desde la raíz):
    py -3.13 -X utf8 tools/voces/casting_elevenlabs.py estado                 # plan, créditos, ranuras de voz y casting hecho
    py -3.13 -X utf8 tools/voces/casting_elevenlabs.py disenar [personaje...] # candidatas (cobra créditos; antes comprueba presupuesto y reserva)
    py -3.13 -X utf8 tools/voces/casting_elevenlabs.py crear clara 2          # guarda la candidata 2 en la cuenta y anota su voice_id
    py -3.13 -X utf8 tools/voces/casting_elevenlabs.py premade                # lista las voces predeterminadas de ElevenLabs
    py -3.13 -X utf8 tools/voces/casting_elevenlabs.py fijar narrador <voice_id>   # usa una voz predeterminada

Las candidatas quedan en logs/voces_casting/ con nombres por generación y sus medidas en casting.json (la misma frase por
personaje, para comparar). La descripción y la frase de cada personaje están en tools/voces/elevenlabs_voces.json.
"""
from __future__ import annotations

import argparse
import hashlib
import sys
from collections.abc import Iterator
from contextlib import contextmanager
from pathlib import Path
from uuid import uuid4

DIR_VOCES = Path(__file__).resolve().parent
sys.path.insert(0, str(DIR_VOCES))
import elevenlabs as el  # noqa: E402
import medir  # noqa: E402
import motor_elevenlabs as mel  # noqa: E402

FICHA = mel.FICHA_CASTING
SALIDA = FICHA.parent


def guardar_config(cfg: dict) -> None:
    el.guardar_json(mel.CONFIG_EL, cfg)


def leer_ficha() -> dict:
    return mel.leer_casting(FICHA)


def comprobar_intento(orden: str, identificador: str) -> Path:
    clave = hashlib.sha256(identificador.encode("utf-8")).hexdigest()
    marca = SALIDA / f"{orden}-{clave}.incierto"
    if marca.exists():
        raise el.ErrorElevenLabs(0, f"hay un intento pendiente de {orden} ({identificador}). "
                                f"Reconcilia el resultado con ElevenLabs antes de retirar {marca.name}.")
    return marca


@contextmanager
def intento_casting(cliente: el.Cliente, orden: str, identificador: str) -> Iterator[None]:
    cliente.comprobar_red()
    marca = comprobar_intento(orden, identificador)
    with marca.open("x", encoding="utf-8") as archivo:
        archivo.write(identificador + "\n")
    try:
        yield
    except el.ErrorElevenLabs as e:
        if e.estado in (400, 401, 403, 404, 422, 429):
            marca.unlink(missing_ok=True)
        raise
    else:
        marca.unlink(missing_ok=True)


def guardar_candidatas(nombre: str, previas: list[dict], ficha: dict) -> None:
    # La respuesta ya está pagada: se guardan las candidatas completas aunque alguna llegue rota.
    completas = [p for p in previas if isinstance(p, dict) and isinstance(p.get("generated_voice_id"), str)
                 and p["generated_voice_id"].strip() and p.get("audio")]
    if not completas:
        raise el.ErrorElevenLabs(200, "respuesta de diseño sin candidatas completas")
    if len(completas) < len(previas):
        print(f"  {nombre}: {len(previas) - len(completas)} candidata(s) incompleta(s) descartada(s); se guardan las demás")
    previas = completas
    generacion = uuid4().hex
    nuevas = []
    for n, previa in enumerate(previas, 1):
        ext = ".mp3" if "mpeg" in str(previa.get("media_type") or "") else ".bin"
        ruta = SALIDA / f"{nombre}_{generacion}_{n}{ext}"
        ruta.write_bytes(previa["audio"])
        try:
            m = medir.medir(str(ruta))
        except Exception:  # la candidata ya está pagada: se guarda aunque falle la medición
            m = {"duracion": 0.0, "f0_hz": 0.0, "f0_dispersion_st": 0.0, "ancho_banda_hz": 0.0}
        nuevas.append({"n": n, "generated_voice_id": previa["generated_voice_id"], "archivo": ruta.name,
                       "duracion": m["duracion"], "tono_hz": m.get("f0_hz", 0.0),
                       "tono_st": m["f0_dispersion_st"], "banda_hz": m["ancho_banda_hz"]})
        print(f"  {nombre:18s} candidata {n}: {m['duracion']:5.2f} s, tono {m.get('f0_hz', 0.0):5.0f} Hz, "
              f"variación {m['f0_dispersion_st']:.2f} st")
    anteriores = {c["generated_voice_id"] for c in ficha.get(nombre, [])} | set(ficha.get("_candidatas_anteriores", []))
    if anteriores:
        ficha["_candidatas_anteriores"] = sorted(anteriores)
    ficha[nombre] = nuevas
    # Un --rehacer de varios personajes que se corta a medias: los ya rehechos no se vuelven a cobrar al repetirlo.
    lote = ficha.get("_rehacer_lote")
    if isinstance(lote, dict) and nombre in lote.get("pendientes", []):
        lote["pendientes"] = [n for n in lote["pendientes"] if n != nombre]
        if not lote["pendientes"]:
            ficha.pop("_rehacer_lote", None)
    el.guardar_json(FICHA, ficha)


def main(args: list[str]) -> int:
    """Las escrituras de casting corren con el mismo cerrojo de lote que la generación."""
    parser = argparse.ArgumentParser(description="Gestiona el casting de VECTOR ZERO.", allow_abbrev=False)
    parser.add_argument("orden", choices=("estado", "premade", "disenar", "crear", "fijar"))
    parser.add_argument("resto", nargs="*", type=el.argumento_no_vacio, metavar="ARG")
    parser.add_argument("--rehacer", action="store_true", help="vuelve a diseñar las candidatas indicadas")
    parser.add_argument("--tope", type=el.argumento_tope, help="máximo de créditos para el diseño")
    parser.add_argument("--presupuesto", action="store_true", help="estima el diseño sin consultar ElevenLabs")
    parser.add_argument("--sin-red", action="store_true")
    try:
        opciones = parser.parse_intermixed_args(args)
        orden, resto = opciones.orden, opciones.resto
        if orden != "disenar" and (opciones.rehacer or opciones.presupuesto or opciones.tope is not None or opciones.sin_red):
            parser.error("--rehacer, --presupuesto, --tope y --sin-red solo se usan con disenar")
        if orden in ("crear", "fijar") and len(resto) != 2:
            parser.error(f"{orden} requiere PERSONAJE y " + ("NÚMERO DE CANDIDATA" if orden == "crear" else "VOICE_ID"))
        if orden in ("estado", "premade") and resto:
            parser.error(f"{orden} no admite argumentos")
        if orden == "crear":
            try:
                opciones.candidata = el.argumento_tope(resto[1])
            except argparse.ArgumentTypeError:
                opciones.candidata = 0
            if not opciones.candidata:
                parser.error("crear requiere un número de candidata positivo")
    except SystemExit as e:
        return int(e.code)
    try:
        if orden in ("disenar", "crear", "fijar") and not (opciones.sin_red or opciones.presupuesto):
            with el.CerrojoLote():
                return _main(opciones)
        return _main(opciones)
    except el.SinPresupuesto as e:
        print(f"No se hace: {e}")
        return 1
    except (el.ErrorElevenLabs, OSError, ValueError) as e:
        print(f"No se pudo completar el casting: {e}")
        return 1


def _main(opciones: argparse.Namespace) -> int:
    orden, resto = opciones.orden, opciones.resto
    solo_estimar = opciones.presupuesto or opciones.sin_red
    cfg = mel.cargar()
    cliente = el.Cliente(sin_red=solo_estimar)
    if orden != "disenar" or not solo_estimar:
        cliente.comprobar_red()
    try:
        if orden == "estado":
            r = cliente.resumen_suscripcion(cliente.suscripcion())
            print("Suscripción: " + ", ".join(f"{k} {v}" for k, v in r.items()))
            for nombre, p in cfg["personajes"].items():
                print(f"  {nombre:18s} voz {p.get('voice_id') or '(sin elegir)'}  candidatas: {len(leer_ficha().get(nombre, []))}")
            return 0
        if orden == "premade":
            for v in cliente.voces("premade"):
                etiquetas = {k: str(v) for k, v in (v.get("labels") or {}).items()}
                print(f"  {v.get('voice_id', ''):24s} {v.get('name', ''):28s} {etiquetas.get('gender', ''):8s} "
                      f"{etiquetas.get('age', ''):12s} {etiquetas.get('accent', ''):14s} {etiquetas.get('language', '')}")
            return 0
        if orden == "disenar":
            rehacer = opciones.rehacer
            nuevo_lote = False
            nombres = list(dict.fromkeys(resto or [n for n, p in cfg["personajes"].items() if not p.get("voice_id")]))
            desconocidos = [n for n in nombres if n not in cfg["personajes"]]
            if desconocidos:
                print(f"Personaje(s) desconocido(s): {', '.join(desconocidos)}")
                return 1
            ficha = leer_ficha()
            if rehacer:
                lote = ficha.get("_rehacer_lote")
                if isinstance(lote, dict) and sorted(lote.get("nombres", [])) == sorted(nombres):
                    hechos_antes = [n for n in nombres if n not in lote.get("pendientes", [])]
                    if hechos_antes:
                        print(f"Ya rehechos en este mismo --rehacer (no se cobra otra vez): {', '.join(hechos_antes)}")
                    nombres = [n for n in nombres if n in lote.get("pendientes", [])]
                else:
                    ya_hechos = isinstance(lote, dict) and len(lote.get("pendientes", [])) < len(lote.get("nombres", []))
                    if ya_hechos and lote.get("pendientes"):  # un lote que no llegó a rehacer a nadie no protege nada
                        # Pisar este registro haría que se cobren otra vez los personajes ya rehechos del lote a medias.
                        print(f"Hay un --rehacer a medias de {', '.join(lote.get('nombres', []))} (faltan "
                              f"{', '.join(lote['pendientes'])}). Termínalo antes con: disenar "
                              f"{' '.join(lote.get('nombres', []))} --rehacer. No se cobró nada.")
                        return 1
                    ficha["_rehacer_lote"] = {"nombres": sorted(nombres), "pendientes": list(nombres)}
                    nuevo_lote = True
            if not rehacer:  # no se vuelve a cobrar un personaje que ya tiene candidatas
                saltados = [n for n in nombres if ficha.get(n)]
                if saltados:
                    print(f"Ya tienen candidatas (no se cobra otra vez; usa --rehacer): {', '.join(saltados)}")
                nombres = [n for n in nombres if not ficha.get(n)]
            if not nombres:
                if rehacer and not nuevo_lote and not solo_estimar:
                    ficha.pop("_rehacer_lote", None)
                    el.guardar_json(FICHA, ficha)
                print("No quedan diseños pendientes.")
                return 0
            costo = sum(len(cfg["personajes"][n]["frase_casting"]) for n in nombres) * el.PREVIEWS_POR_DISENO
            if solo_estimar:
                print(f"Casting de {len(nombres)} personajes: hasta ~{costo} créditos. Estimación sin red.")
                if opciones.tope is not None and costo > opciones.tope:
                    raise el.SinPresupuesto(f"el tope pedido es {opciones.tope}")
                return 0
            for nombre in nombres:
                comprobar_intento("disenar", nombre)
            antes = cliente.comprobar_presupuesto(costo, opciones.tope)
            print(f"Casting de {len(nombres)} personajes: como mucho ~{costo} créditos (libres {antes['libres']}, reserva {antes['reserva']})")
            SALIDA.mkdir(parents=True, exist_ok=True)
            el.preparar_logs(SALIDA.parent)
            if rehacer and nuevo_lote:  # se publica justo antes del primer cobro
                el.guardar_json(FICHA, ficha)
            hechos = 0
            registro_fallido = False
            try:
                for nombre in nombres:
                    p = cfg["personajes"][nombre]
                    with intento_casting(cliente, "disenar", nombre):
                        previas = cliente.disenar(p["descripcion"], p["frase_casting"],
                                                  cfg.get("modelo_diseno", "eleven_ttv_v3"))
                        guardar_candidatas(nombre, previas, ficha)
                    hechos += 1
            finally:
                if cliente.peticiones > 0 or cliente.cobros_inciertos > 0:
                    despues = None
                    try:
                        despues = cliente.resumen_suscripcion(cliente.suscripcion())
                    except BaseException:  # saldo final ilegible o consulta interrumpida (Ctrl+C): el gasto se registra igual
                        pass
                    fila = None
                    try:  # el gasto ya ocurrió y la ficha ya está guardada: un registro fallido no es un error del casting
                        fila = cliente.registrar("casting:" + ",".join(nombres), antes, despues, hechos)
                    except OSError as e:  # el comando no termina bien: el gasto queda impreso para anotarlo a mano
                        registro_fallido = True
                        print(f"ERROR: no se pudo anotar el gasto en {el.REGISTRO.name}: {e}. Anótalo a mano: "
                              f"{cliente.peticiones} peticiones, cabecera character-cost {cliente.creditos_cabecera} créditos, "
                              f"{cliente.cobros_inciertos} cobros inciertos. Lo diseñado sí quedó guardado: no repitas el comando.")
                    if fila is not None:
                        coste_txt = str(fila["creditos_reales"]) if fila["creditos_reales"] is not None else "desconocido"
                        mov = fila["movimiento_saldo_cuenta"]
                        mov_txt = f" (movimiento saldo cuenta: {mov})" if mov is not None else ""
                        libres_txt = fila["libres_despues"] if fila["libres_despues"] is not None else "?"
                        print(f"Créditos reales del casting: {coste_txt}{mov_txt}; libres: {libres_txt}")
                    elif despues is not None:
                        print(f"Créditos reales del casting: desconocido (movimiento saldo cuenta: "
                              f"{despues['usados'] - antes['usados']}); libres: {despues['libres']}")
            return 1 if registro_fallido else 0
        if orden == "crear" and len(resto) == 2:
            nombre = resto[0]
            if nombre not in cfg["personajes"]:
                print(f"Personaje desconocido: {nombre}")
                return 1
            n = opciones.candidata
            ficha = leer_ficha()
            candidata = next((c for c in ficha.get(nombre, []) if c["n"] == n), None)
            if candidata is None:
                print(f"No existe la candidata {n} para {nombre}")
                return 1
            p = cfg["personajes"][nombre]
            id_candidata = candidata["generated_voice_id"]
            guardadas = mel.voces_guardadas(cfg, ficha)
            voz = guardadas.get(id_candidata)
            if voz:
                if p.get("voice_id") != voz or p.get("candidata") != n:
                    p.update(voice_id=voz, candidata=n)
                    cfg["voces_creadas"] = guardadas
                    guardar_config(cfg)
                print(f"{nombre}: la candidata ya estaba guardada ({voz})")
                return 0
            el.preparar_logs(SALIDA.parent)
            with intento_casting(cliente, "crear", id_candidata):
                voz = cliente.crear_voz(p["nombre_voz"], p["descripcion"], id_candidata)
                if not voz:
                    raise el.ErrorElevenLabs(200, "la API no devolvió voice_id")
                p.update(voice_id=voz, candidata=n)
                guardadas[id_candidata] = voz
                cfg["voces_creadas"] = guardadas
                guardar_config(cfg)
            print(f"{nombre}: voz creada y anotada ({voz})")
            return 0
        if orden == "fijar" and len(resto) == 2:
            nombre, vid = resto[0], resto[1]
            if nombre not in cfg["personajes"]:
                print(f"Personaje desconocido: {nombre}")
                return 1
            categoria = str(cliente.voz(vid).get("category", "")).strip().lower()
            ficha = leer_ficha()
            if not mel.voz_permitida(vid, categoria, cfg, ficha):
                print(f"{nombre}: la voz {vid} ({categoria or '?'}) debe ser predeterminada o constar "
                      "en el casting de VECTOR ZERO. No se guardó.")
                return 1
            guardadas = mel.voces_guardadas(cfg, ficha)
            if categoria == "generated" and vid not in guardadas.values():
                guardadas[vid] = vid
            if guardadas:
                cfg["voces_creadas"] = guardadas
            cfg["personajes"][nombre]["voice_id"] = vid
            cfg["personajes"][nombre]["candidata"] = "predeterminada" if categoria == "premade" else "diseñada"
            guardar_config(cfg)
            print(f"{nombre}: voz fijada ({vid})")
            return 0
    except el.SinPresupuesto as e:
        print(f"No se hace: {e}")
        return 1
    except el.ErrorElevenLabs as e:
        print(f"ElevenLabs: {e}")
        return 1
    except (OSError, ValueError) as e:
        print(f"No se pudo completar el casting: {e}")
        return 1
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
