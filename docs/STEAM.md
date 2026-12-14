# VECTOR ZERO · Listo para Steam

Estado de la preparación para publicar en Steam (v1.2). **No se ha instalado GodotSteam ni nada de Valve**: el juego solo lleva la capa preparada y sigue siendo idéntico sin Steam.

Regla para este documento: donde dice "confirmar en la documentación de Steamworks" es una cifra o un requisito de Valve del que no hay certeza; hay que comprobarlo ahí antes de actuar.

## 1. Lo que YA está listo

| Tema | Estado | Dónde |
|---|---|---|
| Logros | 30 logros definidos (algunos ocultos), guardados en el guardado actual (clave propia `logros`), con aviso animado y pantalla "Logros" en el menú principal. No se otorgan con el bot ni con `--inmortal`. | `src/datos/logros.gd`, `src/autoload/logros.gd`, `src/ui/logros.gd`, `tests/test_logros.gd` |
| Capa de plataforma | `Plataforma` (nula, por defecto) y `SteamOpcional` (solo actúa si existe el singleton `Steam`; nunca falla si no está). Logros avisa a la plataforma al desbloquear, la sincroniza al arrancar y envía una presencia básica ("En el menú principal", "En vuelo"). | `src/plataforma/` |
| Versión visible | Esquina del menú principal; lee `application/config/version` (o `Ajustes.version()` si existe). | `src/ui/menu_principal.gd` |
| Textos de la tienda | Descripción corta y larga en español e inglés, características, etiquetas sugeridas. | `store/descripcion_es.md`, `store/descripcion_en.md` |
| Requisitos | Plantilla con los datos conocidos y `POR MEDIR` donde faltan. | `store/requisitos.md`, `docs/REQUISITOS.md` |
| Cápsulas | 7 imágenes generadas por script reproducible (ver tamaños abajo). | `store/capsulas/`, `tools/store/generar_capsulas.py` (la carpeta `store/` lleva un `.gdignore`: Godot no la importa ni la mete en la exportación) |
| Capturas | 10 capturas de juego y su guía. | `store/capturas/` |
| Guion del tráiler | 70 s, plano a plano, con lo que ya hay en el juego. | `store/guion_trailer.md` |
| Lista de logros para Steamworks | API Name, nombre y descripción es/en, ocultos. | `store/logros_steamworks.md` y `.csv` (generados con `tools/store/exportar_logros.py`) |
| Mando | Menús y juego completos con mando; iconos Xbox/PlayStation/teclado. | v1.1 |
| Sin conexión, guardado local | El juego no usa internet; guardado atómico con copia `.bak`. | `src/autoload/guardado.gd` |
| Idiomas | Español e inglés. | `i18n/textos.csv` |

### Tamaños de las cápsulas

| Archivo | Tamaño (px) |
|---|---|
| `header_920x430.png` | 920x430 (header capsule) |
| `small_462x174.png` | 462x174 (small capsule) |
| `main_1232x706.png` | 1232x706 (main capsule) |
| `vertical_748x896.png` | 748x896 (vertical capsule) |
| `library_600x900.png` | 600x900 (library capsule) |
| `library_hero_3840x1240.png` | 3840x1240 (library hero) |
| `logo_1280x720.png` | 1280x720 con transparencia (library logo) |

Son los tamaños que conocemos como vigentes, pero Valve puede cambiarlos y no hay forma de verificarlos desde el repo: **confirmar en Steamworks** (sección de recursos gráficos de la página de la tienda) antes de subirlas. Si cambian, se edita la tabla `CAPSULAS` de `tools/store/generar_capsulas.py` y se ejecuta `python tools/store/generar_capsulas.py` (necesita Pillow). Las cápsulas son un recorte de `assets/ui/portada.png` con el logo `assets/ui/logo.png`; son una primera versión sobria, no arte final.

### Logros: cómo funciona
- Se evalúan al guardar la partida (tras cada misión, compra en el hangar o Núcleo en vuelo libre) y al terminar una misión (contador de derribos por MANIOBRA).
- Se guardan en `Guardado.datos["logros"]` (`conseguidos`: id -> marca de tiempo; `contadores`). Un guardado de la v1.1 no tiene la clave y se crea vacía; se conserva al cargar y al migrar. "Nueva campaña" no borra los logros.
- El id de cada logro es el "API Name" de Steamworks (MAYÚSCULAS y guion bajo).
- Los logros ya ganados antes de instalar Steam se reenvían a Steam al arrancar (si Steam está disponible).
- Pendiente de arte: iconos de cada logro (conseguido y bloqueado). Hoy el juego dibuja un rombo de color por categoría; Steamworks pide imágenes propias (tamaño: confirmar en la documentación de Steamworks).

## 2. Lo que SOLO Juan puede hacer

Orden sugerido. Ninguno se puede hacer desde el repo.

1. **Cuenta de Steamworks:** crear la cuenta de socio, completar los datos de empresa o persona, impuestos y cuenta bancaria (confirmar los requisitos actuales en la documentación de Steamworks).
2. **Cuota de Steam Direct:** pagar la cuota por aplicación (confirmar el importe y la política de reembolso en la documentación de Steamworks).
3. **App ID:** se asigna al crear la aplicación. Con él se rellena `steam_appid.txt` (solo en desarrollo, no se distribuye) y la integración.
4. **Página de la tienda:** pegar los textos de `store/`, subir cápsulas y capturas, elegir etiquetas, idiomas y el apartado de contenido generado con IA (el código, los textos, el arte generado por código y el audio se hicieron con asistentes de IA; confirmar en la documentación de Steamworks qué debe declararse).
5. **Clasificación por edades:** rellenar el cuestionario de contenido de Steamworks (confirmar el proceso actual). Contenido del juego: combate de naves contra máquinas, sin sangre, sin apuestas, sin compras con dinero real, sin chat ni multijugador.
6. **Precio:** decidirlo y fijarlo (Steamworks propone precios regionales; confirmar reglas y plazos).
7. **Página "Próximamente":** publicar la página antes del lanzamiento y revisar el plazo mínimo de antelación y la revisión de Valve (confirmar en la documentación de Steamworks).
8. **Depósitos y subida con SteamPipe:** crear los depósitos, escribir los scripts de compilación (`app_build.vdf`, `depot_build.vdf`) y subir `build/VECTOR-ZERO.exe` (`bash tools/exportar.sh`) con SteamCMD o la herramienta de contenido de Steamworks. Asignar la compilación a una rama y a "default".
9. **Logros en Steamworks:** dar de alta los 30 logros con el API Name exacto de `store/logros_steamworks.md`, nombres y descripciones en es/en, marcar los ocultos y subir los iconos.
10. **Auto-Cloud:** ver abajo.
11. **Steam Deck:** ver abajo.
12. **Revisión de Valve de la compilación y de la tienda,** y la fecha de lanzamiento.

### Auto-Cloud (guardado en la nube)
Configurar en Steamworks (Configuración de Steam Cloud / Auto-Cloud; confirmar los nombres exactos de los campos) que apunte a la carpeta de guardado que usa hoy el juego:

- Carpeta real: `%APPDATA%\Godot\app_userdata\VECTOR ZERO\` (Windows; es `user://` de Godot).
- Raíz de Auto-Cloud en Windows: la carpeta de datos de aplicación itinerante (AppData/Roaming; confirmar el nombre de la raíz en Steamworks).
- Subcarpeta: `Godot/app_userdata/VECTOR ZERO`.
- Patrones de archivo recomendados: `vector_zero.save` y `vector_zero.save.bak`. **No** incluir los temporales: `vector_zero.save.tmp` y `vector_zero.save.corrupto` son transitorios.
- Todo el progreso (campaña, créditos, armas, logros, ajustes) viaja en ese único archivo JSON. Los ajustes del jugador (volumen, controles, resolución) también están dentro; si se prefiere que no se sincronicen entre equipos, habría que separarlos (cambio de código en `guardado.gd`, fuera de esta tarea).
- Probar: borrar el guardado local, instalar desde Steam en otra máquina y comprobar que llega el progreso. Probar también el conflicto (dos equipos con progreso distinto).

### Steam Deck: qué revisar para "Verificado"
Los criterios exactos los fija Valve y cambian: **confirmar en la documentación de Steamworks** (programa de compatibilidad de Steam Deck). Lo que hay que revisar en el juego:

- **Entrada:** todo se maneja con mando (menús y juego); comprobar los glifos con la configuración de Steam Input y que el esquema por defecto sea correcto. Revisar la entrada de iniciales de los récords arcade (usa ruedas de letras con mando; si en algún caso aparece un campo de texto, debe poder escribirse con el teclado en pantalla de Steam).
- **Pantalla:** la Steam Deck tiene pantalla de 1280x800 (16:10); el juego usa estiramiento `canvas_items` con aspecto `expand`. Comprobar legibilidad del texto del HUD y los menús a esa resolución y a 800p en modo portátil.
- **Rendimiento:** probar los presets en la consola real; hay que decidir qué preset va por defecto (POR MEDIR; ver `docs/REQUISITOS.md`).
- **Sistema:** el juego es solo para Windows; en la Steam Deck corre con Proton. Probar la compilación completa (menús, misión, jefe, cinemáticas, guardado) bajo Proton. Una exportación nativa de Linux sería otra opción (requiere plantillas de Godot para Linux y no está hecha).
- **Sin inicio con ventanas extra:** el juego abre directo, sin lanzador ni diálogos del sistema. El instalador no pide acciones.
- **Textos e idiomas:** español e inglés; comprobar que ningún texto se corta.

### Cómo integrar GodotSteam después (pasos)
1. **Antes de instalar nada:** el paquete de GodotSteam (y cualquier extensión o binario) debe pasar por el escáner de seguridad del sistema de Juan. Si no pasa, no se instala. Descargarlo solo de su sitio oficial.
2. Elegir la versión de GodotSteam compatible con Godot 4.7.2 (confirmar la compatibilidad en la página del proyecto; si no hay una versión para 4.7, valorar GodotSteam como GDExtension para 4.x u otra opción).
3. Copiar la extensión en `addons/godotsteam/` (GDExtension) y reimportar. Esto sí toca el proyecto: pasa por el arquitecto y por una nueva ejecución de `bash tools/check.sh`.
4. Crear un autoload pequeño `SteamInicio` que llame a `Steam.steamInitEx(...)` con el App ID al arrancar y a `Steam.run_callbacks()` en cada `_process` (confirmar los nombres exactos de la API en la documentación de GodotSteam de la versión elegida). Debe ir **antes** de `Logros` en la lista de autoloads.
5. `Logros.detectar_plataforma()` ya detecta el singleton `Steam` al arrancar y usa `SteamOpcional` solo: llama a `setAchievement` y `storeStats`, y a `setRichPresence` para la presencia. No hace falta tocar `logros.gd`.
6. Poner `steam_appid.txt` junto al ejecutable **solo en desarrollo**; no se distribuye en la compilación de Steam.
7. Dar de alta los logros en Steamworks (punto 9 de arriba) y probarlos con una cuenta de prueba: desbloquear uno jugando y ver que aparece en Steam.
8. Exportar con `bash tools/exportar.sh` y comprobar que la compilación arranca también **sin** Steam (debe seguir idéntica).
9. Si la extensión da avisos o errores en `--headless`, el bot y las pruebas deben seguir corriendo: la capa no depende de Steam.

## 3. Límites y dudas de esta preparación
- No se ha podido ver lo visual en este entorno (sin ventana): la pantalla de Logros, el aviso y la versión están probados por código y en `--headless`, pero hay que mirarlos jugando una vez.
- Los iconos de los logros no están hechos.
- Las cifras de rendimiento y requisitos mínimos están por medir.
- El arte de la tienda es una primera versión generada con el arte existente.
