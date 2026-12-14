# VECTOR ZERO · Guion del tráiler (70 s)

Duración objetivo: **70 s** (dentro de 60-75 s). Todo lo que se ve ya existe en el juego: se graba con el juego abierto (OBS u otro) a 1920x1080 y 60 fps, preset Alto o Ultra, HUD visible salvo donde se indique. La música sale de las pistas del propio juego (`assets/audio/musica/`); el tráiler no necesita voz: los rótulos van en pantalla, en español y en inglés (dos versiones del montaje).

Estructura: gancho (0-6 s) · mundo y misión (6-24 s) · variedad de combate (24-46 s) · jefe y giro (46-58 s) · contenido y cierre (58-70 s).

| Tiempo | Plano (qué se ve) | Dónde se graba | Rótulo ES / EN | Sonido |
|---|---|---|---|---|
| 0:00-0:04 | Negro; el núcleo cian del Vector Zero se enciende en el hangar del CIS Faro, luces de alerta rojas girando | Cinemática 1, plano 2 (menú principal › Cinemáticas) | — | Pulso grave, `cine_intro` |
| 0:04-0:07 | Siluetas rojas de La Forja emergiendo entre asteroides con estelas naranja | Cinemática 1, plano 1 | "La Forja Silente ataca." / "The Silent Forge attacks." | Sube la música |
| 0:07-0:12 | Seguimiento pegado a las toberas, ignición del turbo y salto fuera del portaaviones | Cinemática 1, plano 4 | "Un solo prototipo puede detenerla." / "One prototype can stop it." | Whoosh de turbo |
| 0:12-0:18 | Cartel "UMBRAL DE CENIZA" y vuelo sobre raíl entre torres y asteroides con lava; HUD completo | Misión 1, inicio (captura `06_m1_inicio_cartel`) | "6 misiones" / "6 missions" | `m1_base` |
| 0:18-0:24 | Entrada a un cañón o túnel a toda velocidad; bifurcación con indicador amarillo, elegir la grieta | Misión 1, bifurcación 1 | "Elige tu ruta." / "Choose your path." | Música acelera |
| 0:24-0:30 | Fijación de varios blancos y salva de misiles; explosiones encadenadas; sube el combo y el puntaje | Misión 1, tramo 2-3 (captura `07b_puntaje_combo`) | "Encadena derribos." / "Chain your kills." | `m1_combate`, sonidos de fijación |
| 0:30-0:35 | Barrel roll con desvío perfecto: bala que rebota con chispas doradas | Cualquier misión, con una oleada de cazas disparando de frente | "Desvía su fuego." / "Deflect their fire." | Metálico agudo del desvío |
| 0:35-0:41 | Perseguidor pegado a la cola; la nave se mete por un túnel y el caza se estrella: aviso "MANIOBRA +250" | Pista de persecución del bot (`-- --bot --mision=persecucion`) o una zona abierta con túneles | "Usa el terreno." / "Use the terrain." | Choque + aviso MANIOBRA |
| 0:41-0:46 | Zona abierta 360°: anillos amarillos de un desafío de vuelo libre y secreto encontrado | Vuelo libre, M1 (capturas `14_vuelo_libre`, `08b_secreto`) | "Vuelo libre, secretos y desafíos." / "Free flight, secrets and challenges." | Música de zona abierta |
| 0:46-0:52 | Aparece el Taladro-K7: barra de jefe, cartel de alerta, partes que saltan en pedazos | Misión 1, jefe (captura `12_jefe_inicio`) | "Jefes de varias fases." / "Multi-phase bosses." | `m1_jefe` |
| 0:52-0:58 | Montaje rápido de 5 mundos (cañón ocre, estación orbital, tormenta amarilla, La Fragua en rojo, corona solar) | Capturas de `store/capturas/05` a `09`, o vuelo real | "Seis mundos, un secreto." / "Six worlds, one secret." | Crescendo |
| 0:58-1:03 | Pantalla de resultados con medalla de Oro y aparición de la insignia As; breve vistazo al hangar con mejoras | Resultados de una misión (`11c_resultados_oro`) y Hangar | "Medallas, hangar y 30 logros." / "Medals, hangar and 30 achievements." | Sonido de medalla y de insignia del propio juego |
| 1:03-1:07 | Tres planos de 1,3 s: Arcade con récords, Modo Infinito, Asalto | Menú › Arcade / Modo extra | "Arcade, Infinito y Asalto." / "Arcade, Endless and Assault." | Música sostenida |
| 1:07-1:10 | Logo VECTOR ZERO centrado sobre el fondo del menú, con "Jugable con mando" y "Próximamente en Steam" (o la fecha) | `store/capsulas/logo_1280x720.png` sobre `assets/ui/fondo_menu.png` | "Próximamente en Steam" / "Coming soon to Steam" | Acorde final, silencio |

## Notas de producción
- Grabar cada plano 2-3 veces y elegir el mejor. Para planos repetibles (jefe, desvío, MANIOBRA) se puede usar `--bot` en la máquina de Juan, fuera de los logros: el bot no otorga logros y el guardado no se toca.
- Ocultar el cursor y apagar subtítulos de radio salvo en el plano 0:12-0:18, donde ayudan a contar la historia.
- Evitar planos con mucho texto de HUD en pantalla más de 3 s seguidos.
- Si hay que recortar a 60 s: quitar el plano de 0:41-0:46 y el de 1:03-1:07.
- Steam pide el tráiler en un formato y resolución concretos: confirmar en la documentación de Steamworks antes de exportar el vídeo.
