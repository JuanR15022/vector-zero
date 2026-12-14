# Arte 2D — VECTOR ZERO

Todo el arte 2D del proyecto está generado por código propio en Python (`Pillow` + `numpy`) con semilla fija desde `tools/arte/`, siguiendo el estilo **low-poly facetado** (caras planas de 2–3 tonos, iluminación direccional fuerte y luz de borde cian/naranja) y la paleta oficial HEX de `docs/GDD.md` (§12.1).

## Catálogo de archivos (`archivo → uso`)

| Archivo | Formato / Tamaño | Uso |
|---|---|---|
| `assets/retratos/mateo.png` | PNG RGBA · 256×256 | Retrato de radio en reposo — Tte. Mateo Vega (`Cero-1`) |
| `assets/retratos/mateo_habla.png` | PNG RGBA · 256×256 | Retrato de radio hablando (boca abierta y onda de voz) — Mateo |
| `assets/retratos/clara.png` | PNG RGBA · 256×256 | Retrato de radio en reposo — Subtte. Clara Ríos (`Cero-2`) |
| `assets/retratos/clara_habla.png` | PNG RGBA · 256×256 | Retrato de radio hablando — Clara |
| `assets/retratos/krane.png` | PNG RGBA · 256×256 | Retrato de radio en reposo — Cap. Damián Krane (`Águila Negra`) |
| `assets/retratos/krane_habla.png` | PNG RGBA · 256×256 | Retrato de radio hablando — Krane |
| `assets/retratos/mendez.png` | PNG RGBA · 256×256 | Retrato de radio en reposo — Comandante Valeria Méndez |
| `assets/retratos/mendez_habla.png` | PNG RGBA · 256×256 | Retrato de radio hablando — Méndez |
| `assets/retratos/abaco.png` | PNG RGBA · 256×256 | Retrato de radio en reposo — ÁBACO-0 (`Núcleo-Soberano`) |
| `assets/retratos/abaco_habla.png` | PNG RGBA · 256×256 | Retrato de radio hablando (placa inferior abierta y pulso rojo) — ÁBACO-0 |
| `assets/retratos/piloto_rescatado.png` | PNG RGBA · 256×256 | Retrato de radio genérico para pilotos aliados rescatados |
| `assets/retratos/piloto_rescatado_habla.png` | PNG RGBA · 256×256 | Retrato de radio hablando — piloto aliado rescatado |
| `assets/ui/icono.png` | PNG RGBA · 256×256 | Ícono de la aplicación en ventanas, Linux/Godot y UI |
| `assets/ui/icono.ico` | ICO · 16, 32, 48, 64, 128, 256 | Ícono nativo del ejecutable Windows (`.exe`) y acceso directo |
| `assets/ui/logo.png` | PNG RGBA · 1600×400 | Logotipo principal «VECTOR ZERO» (polígonos propios, fondo transparente) |
| `assets/ui/portada.png` | PNG RGBA · 1920×1080 | Ilustración promocional / pantalla de bienvenida y splash |
| `assets/ui/fondo_menu.png` | PNG RGBA · 1920×1080 | Fondo orbital del menú principal (sin texto para no competir con la UI) |
| `docs/arte/contacto.png` | PNG RGBA · 1600×1340 | Hoja de contacto con todos los retratos y piezas UI para revisión visual |

## Scripts y regeneración

- `tools/arte/comun.py`: paleta HEX de `docs/GDD.md`, lienzo RGBA seguro, proyección low-poly 3D y marco octogonal de pantalla de radio.
- `tools/arte/gen_retratos.py`: genera los 12 retratos de `assets/retratos/` (render 512×512 con supermuestreo 2× y reducción `LANCZOS` a 256×256).
- `tools/arte/gen_ui.py`: genera `icono.png`, `icono.ico`, `logo.png`, `portada.png` y `fondo_menu.png` en `assets/ui/`.
- `tools/arte/verificar_arte.py`: verifica tamaños, canal alfa, variantes `_habla`, resoluciones del `.ico` y construye `docs/arte/contacto.png`.

Comandos de ejecución desde la raíz del proyecto:

```bash
python tools/arte/gen_retratos.py
python tools/arte/gen_ui.py
python tools/arte/verificar_arte.py
```

## Fase 11 · retratos con expresiones y HUD holográfico

- `tools/arte/gen_retratos.py` genera ahora 36 retratos: 6 personajes x 3 expresiones x 2 (reposo/habla): `<id>.png`, `<id>_habla.png`, `<id>_alerta.png`, `<id>_alerta_habla.png`, `<id>_herido.png`, `<id>_herido_habla.png`.
- Todos pasan por un pase de iluminación y legibilidad (luz principal cálida arriba a la izquierda, relleno frío del color del marco, viñeta, contorno oscuro de silueta con filo de color, contraste en S y nitidez final) para leerse a 96 px.
- Alerta: cejas fruncidas, ojos abiertos, luz de emergencia roja por la derecha y triángulo amarillo de aviso en la esquina. Herido: gesto de dolor (un ojo entrecerrado, comisuras caídas), desaturado, rasguños, chispas, cristal roto y bandas de señal desplazadas, con cruz roja en la esquina.
- En juego, el panel de radio aplica `src/arte/shaders/ui_retrato_radio.gdshader` (scanlines, ruido, estática al abrir/cerrar canal, brillo por sílaba, fallos si está herido). El HUD se dibuja por código (sin texturas): `src/ui/hud/estilo_hud.gd`.
- Regenerar: `py -3.13 tools/arte/gen_retratos.py` y `py -3.13 tools/arte/verificar_arte.py` (comprueba también las variantes).

## Fase 13 · capa de interfaz: paneles con forma, tipografía y fondos

- Sin texturas nuevas ni fuentes descargadas: todo por código sobre la fuente del proyecto (la de reserva de Godot).
- `src/ui/caja_holo.gd` (`CajaHolo`, StyleBox propia): esquinas cortadas en chaflán (máscara SI/SD/ID/II), degradado vertical translúcido, borde fino con halo, escuadras luminosas en las esquinas sin cortar, líneas de escaneo recortadas al contorno y barra de acento a la izquierda para el foco. `TemaUI.caja()` la devuelve en lugar de StyleBoxFlat (mismos nombres: `bg_color`, `border_color`, `set_border_width_all`, `set_corner_radius_all`), así que todos los paneles y botones del juego cambian a la vez.
- Estados de botón en `TemaUI.estilo_boton()`: normal (placa oscura, borde fino), hover (borde iluminado), foco (relleno cian oscuro, borde brillante con halo y barra de acento: se lee con el mando a distancia), pulsado (relleno cian), deshabilitado (apagado, sin halo). El ratón encima da el foco (nunca hay dos botones "encendidos").
- Tipografía (`TemaUI.fuente_titulo/fuente_dato/fuente_cuerpo`, FontVariation): títulos en MAYÚSCULAS gruesas con tracking y halo del color (`TemaUI.titulo`), encabezados de sección pequeños con tracking (`seccion`), cifras gruesas con contorno (`cifra`), y `subrayado()` (rombo + filo que se desvanece).
- Shaders de UI: `src/arte/shaders/ui_fondo.gdshader` (fondo de menús: rejilla holográfica que se apaga hacia los bordes, resplandor, banda de escaneo lenta, viñeta y grano; todo en GPU) y `ui_desenfoque.gdshader` (velo de pausa y resultados: desenfoque en dos anillos sobre el mipmap de pantalla, tinte azul noche, viñeta; `fuerza` anima la entrada).
- Medalla de resultados dibujada por código (`Resultados.MedallaUI`): cinta, disco con anillos de degradado, aro con marcas, estrella, alas para el As, brillo especular y barrido; cae con rebote, destello, onda y chispas del color (oro, plata, bronce).
