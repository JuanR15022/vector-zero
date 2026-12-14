# Créditos — VECTOR ZERO

Versión 1.6.0 · 2026 · Proyecto de Juan José Restrepo.

## Idea, dirección y decisiones
Juan José Restrepo. Las decisiones de diseño y dirección del proyecto están documentadas en `docs/GDD.md` y `docs/ARQUITECTURA.md`.

## Programación, diseño, textos y pruebas
Hechos con asistentes de inteligencia artificial bajo la dirección de Juan:
- **Claude** (Anthropic): arquitectura, diseño, programación, integración y revisiones.
- **Codex** (OpenAI): programación y revisiones de código.
- **Gemini / Antigravity** (Google): diseño de sistemas, síntesis de audio, programación especificada y revisiones.

Todo el código del juego (`src/`), las pruebas (`tests/`) y las herramientas (`tools/`) se escribieron para este proyecto.

## Arte 2D
Arte 2D: generado por código propio (`tools/arte/`). Todos los retratos de radio (`assets/retratos/*.png`, 36 archivos: 6 personajes con expresión normal, alerta y herido), el ícono de aplicación (`assets/ui/icono.png`, `assets/ui/icono.ico`), el logo (`assets/ui/logo.png`), la portada (`assets/ui/portada.png`) y el fondo del menú (`assets/ui/fondo_menu.png`) están generados mediante algoritmos geométricos *low-poly* en Python + Pillow + `numpy` con semilla fija (`comun.py`, `gen_retratos.py`, `gen_ui.py` y `verificar_arte.py`), sin usar imágenes ni tipografías externas.

## Sonido y música
Todos los efectos de sonido (`assets/audio/sfx/*.wav`, 53 archivos) y toda la música (`assets/audio/musica/*.ogg`, 26 pistas) están **generados por código propio**, mediante síntesis procedural en Python + `numpy` con los scripts de `tools/audio/` (`dsp.py`, `gen_sfx.py`, `gen_musica.py`; verificación automatizada en `verificar_audio.py`).

No se utiliza ningún sample, librería comercial, pack externo ni descarga de terceros: todo el audio es original y propiedad del proyecto. La semilla es fija por identificador y pista, por lo que volver a ejecutar los scripts reproduce exactamente los mismos archivos.

## Voces
**v1.6: las voces habladas (`assets/voces/es/*.ogg`) se generaron con ElevenLabs (plan de pago Creator, 1 dic 2026, uso comercial permitido)**, con voces diseñadas para el juego con Voice Design (sin clonar, sin Voice Library, sin grabaciones de personas) y procesadas con código propio (`tools/voces/`, `docs/VOCES.md` §10). El índice del catálogo registra 457 líneas de ElevenLabs.

Las versiones anteriores usaron **Piper** (https://github.com/OHF-Voice/piper1-gpl,
herramienta GPL-3.0; no forma parte del juego) y estas voces de https://huggingface.co/rhasspy/piper-voices, procesadas
con código propio (`tools/voces/`, detalle en `docs/VOCES.md`):
- **es_ES-sharvard-medium**: entrenada con el corpus *Sharvard* (Aubanel, García Lecumberri y Cooke, Universidad de
  Edimburgo, https://datashare.ed.ac.uk/handle/10283/574), licencia CC BY 3.0; afinada desde una voz base entrenada con
  *Hi-Fi TTS* (lectora 92), CC BY 4.0. Desde la v1.4 también es la voz del copiloto (el computador de a bordo).
- **es_MX-ald-medium**: dataset *Ald Mexican Spanish* (rmcpantoja), Unlicense; base rdh, CC0.
- **es_ES-davefx-medium**: dataset de davefx (OHF-Voice/voice-datasets), CC0; base rdh, CC0.
- **es_ES-carlfm-x_low**: dataset de carlfm01, dominio público.
- **es_MX-claude-high**: HirCoir/Piper-TTS-Spanish. El Space declara Apache-2.0, pero la procedencia de la grabación no está verificada. El catálogo v1.6 ya reemplazó esas líneas.

## Modelos 3D
Las naves, estaciones y piezas espaciales parten de los packs **Ultimate Spaceships** y **Ultimate Space Kit** de **Quaternius** (https://quaternius.com), licencia **CC0 1.0** (dominio público); cada carpeta de `assets/modelos/` conserva su `License.txt` y el detalle está en `docs/MODELOS.md`. Los mundos, la decoración, los efectos y el HUD se generan por código propio.

## Tipografía
El proyecto no incluye archivos de fuente externos: utiliza la fuente integrada por defecto de Godot Engine (**Open Sans**, licencia **SIL Open Font License 1.1**).

## Material de terceros
- **Muestra v1.5** (`assets/voces/muestra_v15/`, solo suena con `--voces=muestra`): generada en local con **Kokoro-82M**
  (hexgrad, https://huggingface.co/hexgrad/Kokoro-82M), licencia Apache-2.0, vía kokoro-onnx (MIT); voces `ef_dora` y
  `em_alex`. Su entrenamiento incluye audio de Koniwa tnc (CC BY 3.0) y SIWIS (CC BY 4.0).

Aparte de esos modelos CC0, de las voces de arriba y del motor Godot Engine (licencia MIT, abajo), el proyecto no incluye audio, música, texturas, tipografías descargadas ni addons de terceros. No hay compras ni enlaces de pago: todo se desbloquea con los créditos del juego.

## Motor: Godot Engine 4.7.2
Hecho con Godot Engine (https://godotengine.org), licencia MIT:

```
Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).
Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

Permission is hereby granted, free of charge, to any person obtaining
a copy of this software and associated documentation files (the
"Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish,
distribute, sublicense, and/or sell copies of the Software, and to
permit persons to whom the Software is furnished to do so, subject to
the following conditions:

The above copyright notice and this permission notice shall be
included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
```