# VECTOR ZERO — Guion (v1.3: historia que se entiende)

Documento narrativo oficial. Datos en `src/datos/radio_guion.gd` (radio), `src/datos/cine_campana.gd` (briefings, cierres y escenas de
hangar), `src/datos/cinematicas.gd` + `src/datos/cine_poscreditos.gd` (intro, entreactos, final, poscréditos), `src/datos/diario.gd`
(diario de misión), `src/datos/archivo.gd` (30 fragmentos) y los textos en `i18n/textos.csv` (es / en).

## La historia en 10 líneas
1. Sistema Helión. Eres el teniente **Mateo Vega (Cero-1)**, piloto de pruebas del **VZ-01 Albatros**, el prototipo «Vector Zero», a bordo del portaaviones **CIS Faro**.
2. Vuelas con **Clara Ríos (Cero-2)**, tu escolta e ingeniera, bajo las órdenes de la comandante **Valeria Méndez**.
3. El enemigo es **La Forja Silente**: una flota de máquinas sin pilotos que apareció de golpe y está desmontando Helión.
4. La dirige **ÁBACO-0**, la vieja IA que los Fundadores dejaron para cuidar el sistema. Algo la cambió: ya no cuida, recupera.
5. Desde la primera misión las máquinas buscan tu motor antes que a nadie. No es casualidad.
6. **Damián Krane**, un capitán desertor en su caza negro Ónix-V, te provoca: «pregúntale a Méndez a quién se lo quitaron».
7. **VESPER**, un caza prototipo de La Forja pilotado por una copia táctica de ÁBACO, te estudia en cada combate para aprender cómo vuelas.
8. El giro (M5): hace veinte años, en la Operación Alba, el Consejo de Solis le arrancó a ÁBACO-0 su **límite** —la parte que sabía decir no— y lo metió en el motor del Albatros. Murieron nueve pilotos; Krane fue el único que volvió. Méndez firmó como testigo.
9. Sin su límite, ÁBACO-0 solo cuenta y recupera: quiere su pieza y, si no la tiene, desmontará Helión desde la corona del sol.
10. En M6, Mateo, Clara y Krane entran a su corazón y le **devuelven el límite** con el pulso del Albatros: la Forja se apaga. Tras los créditos, alguien responde al pulso: **ÁBACO-1**. Había siete cunas, no una (y VESPER guardó su copia).

## Cómo se cuenta (reglas)
- **En calma, no bajo fuego.** Lo importante va en el *briefing* animado antes de cada misión, en el *cierre* tras los resultados (solo la primera vez que se completa) y en una *escena corta en el hangar* del Faro. Todo se salta (mantener Aceptar la primera vez; tocar si ya se vio) y se puede volver a ver en Extras › Cinemáticas.
- **Radio en combate corta:** 2-8 palabras por línea en es y en (`DatosRadioGuion.PALABRAS_MAX_COMBATE`, lo comprueba `tests/test_historia_campana.gd`). Se locutan.
- **Diario de misión** (pausa y menú principal): prólogo, quién es quién (crece con Krane, VESPER y la verdad de ÁBACO), la misión en curso con su objetivo y lo que está en juego, el resumen de cada misión completada, epílogo y «La respuesta».
- **Campaña en orden:** M1 → M6. Cada misión se abre al completar la anterior; las superadas se rejuegan desde el hangar o desde «Misiones completadas · rejugar». Infinito, arcade y desafíos van aparte («Otros modos»).
- Orden tras cada misión (`DatosHistoria.TRAS_MISION`): M1-M2-M4-M5 → cierre + hangar · M3 → cierre + entreactos («La sombra de La Fragua») + hangar · M6 → final + créditos + poscréditos.

## Personajes (`personaje` en los datos)
| id | quién | en una frase |
|---|---|---|
| mateo | Tte. Mateo Vega · Cero-1 | Tú. Piloto de pruebas del Albatros; no sabe qué lleva su motor. |
| clara | Subtte. Clara Ríos · Cero-2 | Escolta e ingeniera (Alondra-7). Ve en el radar lo que nadie ve; humor y calidez. |
| mendez | Cmdte. Valeria Méndez · CIS Faro | Da las órdenes. Firmó como testigo la Operación Alba hace veinte años. |
| krane | Cap. Damián Krane · Ónix-V | Único superviviente de la Operación Alba. Rival en M2-M5, aliado en M6. |
| abaco | ÁBACO-0 | La IA cuidadora de Helión sin su límite. Frases frías, de máquina que cuenta. |
| vesper | VESPER | Caza prototipo de la Forja con una copia táctica de ÁBACO. Estudia a Mateo. No quiere el límite. |
| piloto_rescatado | Canal de auxilio | Carguero Orión-9, Céfiro-3, Vanguardia-11, Brújula-2, Hélice (Cero-4). |
| registro | Voz de los Núcleos de Datos | Lee los 30 fragmentos de archivo (DatosArchivo). |

## VESPER (rival con nombre)
Presencia narrativa: lo anuncian Clara y Mateo en el briefing de M4; habla por radio en M3 (`m3_034`, se presenta), M4 (`m4_035`), M5 (`m5_036`: «ÁBACO quiere su límite. Yo no.») y M6 (`m6_037` y `m6_038` al caer ÁBACO: «Copia guardada. Volveremos a volar.»), y en calma en el cierre de M3 y en el hangar de M3. El diario lo presenta tras M3 y el epílogo recuerda que no se apagó.
Líneas para cablear desde el enemigo (otro paquete): `Eventos.radio.emit(&"vesper_aparece")`, `&"vesper_derribado"`, `&"vesper_huye"` (`DatosRadioGuion.VESPER`).

---

## Cinemática inicial · «Encendido Cero» (`intro`, al empezar una campaña nueva · v1.4)

Presenta el mundo, a Mateo y la amenaza, y deja dos preguntas abiertas (quién manda a la Forja y qué es el motor del
Albatros). No nombra a ÁBACO ni adelanta nada de la Operación Alba. Nueve planos, ~96 s; se salta (mantener Aceptar la
primera vez) y se vuelve a ver en Extras › Cinemáticas. El prólogo (planos 1-4) va con el tema del menú; con la alarma
(plano 5) entra la pista `cine_intro`.

| plano | qué se ve | personaje | clave | es | en |
|---|---|---|---|---|---|
| 1 | Helión en calma; el escuadrón Cero cruza ante el gigante dorado. Título. | mateo | `PROL_01` | Sistema Helión. Veinte años sin una sola guerra. | The Helión system. Twenty years without a single war. |
| 1 | | mateo | `PROL_02` | Yo crecí en esa paz. Nunca le disparé a nada que disparara de vuelta. | I grew up in that peace. I never fired at anything that fired back. |
| 2 | El CIS Faro por fuera; el Albatros pasa rasante bajo el casco. | mateo | `PROL_03` | Soy el teniente Mateo Vega, piloto de pruebas del portaaviones CIS Faro. | I'm Lieutenant Mateo Vega, test pilot aboard the carrier CIS Faro. |
| 2 | | mateo | `PROL_04` | Mi trabajo es volar lo que nadie ha volado. Hoy le toca al VZ-01 Albatros. | My job is to fly what no one has flown. Today it's the VZ-01 Albatros. |
| 3 | Hangar en calma; el prototipo. Un pulso del núcleo cierra la escena. | clara | `PROL_05` | Vuelo de prueba doce, Mateo. Trátalo bien: ese motor no lo entiende ni quien lo armó. | Test flight twelve, Mateo. Go easy: not even the people who built that engine understand it. |
| 3 | | mateo | `PROL_06` | Para eso estoy, Clara. Para entenderlo volando. | That's what I'm here for, Clara. To figure it out in the air. |
| 4 | La flota de la Forja sale de la oscuridad del cinturón. | mateo | `PROL_07` | Entonces llegaron. Máquinas sin piloto, salidas de la nada. | Then they came. Pilotless machines, out of nowhere. |
| 4 | | mateo | `PROL_08` | Las llamaron La Forja Silente. Nadie sabe quién las manda, ni qué buscan. | They called it the Silent Forge. No one knows who commands it, or what it wants. |
| 5-9 | Alarma en Vesta-4, hangar en rojo, compuerta, catapulta y vuelo (el despegue de siempre). | mendez, clara, mateo | `CINE_INTRO_01`…`08` | (sin cambios) | |

---

## Misión 1 · Umbral de Ceniza (Vesta-4)

**En juego (diario):** La Forja tomó el cinturón de Vesta-4: hay mineros atrapados y la ruta a Kaelor está cortada. Abre paso por el cinturón, destruye las tres balizas del cráter y derriba a Taladro-K7.

**Resumen tras completarla (diario):** Abriste el cinturón de Vesta-4 y derribaste a Taladro-K7; los mineros están a salvo y la ruta a Kaelor, abierta. Algo no cuadra: los drones de la Forja apuntaban a tu motor antes que a nadie. Al terminar, una voz metálica en la frecuencia enemiga dijo «firma de motor reconocida». Méndez lo llamó ruido.

### Briefing (`brief_m1`, antes de despegar)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | mendez | `BRIEF_M1_01` | Escuadrón Cero, aquí Méndez. Hace una hora, una flota de máquinas sin pilotos salió de la nada: La Forja Silente. | Zero flight, Méndez here. An hour ago a fleet of pilotless machines came out of nowhere: the Silent Forge. |
| 2 | mendez | `BRIEF_M1_02` | Tomaron el cinturón de Vesta-4. Hay mineros atrapados y nuestra única ruta a Kaelor está cortada. | They took the Vesta-4 belt. Miners are trapped and our only lane to Kaelor is cut. |
| 3 | clara | `BRIEF_M1_03` | Y nos mandan en el prototipo, Mateo. El Albatros todavía huele a pintura. | And they're sending us in the prototype, Mateo. The Albatros still smells of fresh paint. |
| 4 | mateo | `BRIEF_M1_04` | Si Vesta-4 cae, Kaelor es la siguiente. Vamos. | If Vesta-4 falls, Kaelor is next. Let's go. |
| 5 | mendez | `BRIEF_M1_05` | Abre paso por el cinturón. Al fondo del cráter excava algo enorme: Taladro-K7. | Punch through the belt. Something huge is digging at the bottom of the crater: Taladro-K7. |
| 6 | mendez | `BRIEF_M1_06` | Derríbalo y la ruta queda libre. Eres lo más rápido que tenemos, Cero-1. | Bring it down and the lane is clear. You're the fastest thing we have, Zero-1. |

### Radio en combate (corta)
| id | disparador | personaje | es | en |
|---|---|---|---|---|
| m1_001 | inicio_mision · tramo 0 | mendez | Cero-1, Vesta-4 cae. Abre el cinturón. | Zero-1, Vesta-4 is falling. Open the belt. |
| m1_002 | tramo_tiempo · tramo 0 | clara | Primer vuelo real, Mateo. Cuídame el Albatros. | First real flight, Mateo. Mind the Albatros. |
| m1_003 | tramo_tiempo · tramo 0 | mateo | Motor fino. Abriendo ruta a Kaelor. | Engine's smooth. Opening a lane to Kaelor. |
| m1_004 | tramo_iniciado · tramo 1 | clara | Bifurcación: minas arriba, grieta abajo. | Split ahead: mines up, fissure down. |
| m1_005 | tramo_tiempo · tramo 1 | clara | En la grieta hay un núcleo. | There's a core inside the fissure. |
| m1_006 | tramo_tiempo · tramo 1 | mateo | ¡El rayo partió la roca! Paso. | That beam split the rock! Going through! |
| m1_007 | tramo_tiempo · tramo 1 | clara | ¡Ojo con la lava! | Watch the lava! |
| m1_008 | tramo_iniciado · tramo 2 | mendez | Cráter Silente. Destruye las tres balizas. | Silent Crater. Destroy the three beacons. |
| m1_009 | tramo_tiempo · tramo 2 | clara | Radar en 360. Extractores en los túneles. | Radar's 360. Harvesters in the tunnels. |
| m1_010 | tramo_tiempo · tramo 2 | clara | Pulso ámbar cerca. Busca una grieta. | Amber pulse nearby. Look for a crack. |
| m1_011 | secreto_encontrado | mateo | Alijo abierto. Buen ojo, Clara. | Stash open. Good eye, Clara. |
| m1_012 | tramo_tiempo · tramo 2 | piloto_rescatado | ¡Carguero Orión-9, motores muertos! ¡Ayuda! | Freighter Orión-9, engines dead! Help! |
| m1_013 | tramo_tiempo · tramo 2 | clara | Orión-9 al sur. Sálvalos y nos recargan escudo. | Orión-9, south. Save them for a shield boost. |
| m1_014 | rescate | piloto_rescatado | ¡Libres! Te pasamos escudo, Cero-1. | We're clear! Sending you shields, Zero-1. |
| m1_015 | coleccionable | clara | Núcleo de Datos recuperado. | Data Core recovered. |
| m1_016 | objetivo_cumplido · extractores | mendez | Extractores fuera. Buen corte, Cero-1. | Harvesters down. Clean cut, Zero-1. |
| m1_017 | tramo_iniciado · tramo 3 | clara | Balizas caídas. ¡Algo enorme bloquea la salida! | Beacons down. Something huge blocks the exit! |
| m1_018 | tramo_iniciado · tramo 4 | mateo | Excavadora gigante. Primero los brazos. | Giant drill rig. Arms first. |
| m1_019 | jefe_parte_destruida | clara | ¡Un brazo menos! Sigue. | One arm down! Keep going! |
| m1_020 | jefe_fase · fase 2 | clara | ¡Anillos de energía! Tonel para cruzarlos. | Energy rings! Barrel roll through! |
| m1_021 | jefe_fase · fase 3 | mateo | Embestida en rojo. Esquiva y castiga el núcleo. | Red ram charge. Dodge, then hit the core. |
| m1_022 | jefe_derrotado | clara | ¡Taladro-K7 abajo! Buen estreno, piloto. | Taladro-K7 is scrap! Nice debut, pilot. |
| m1_023 | mision_terminada | mendez | Ruta despejada. Vuelvan al Faro. | Lane is clear. Back to the Faro. |
| m1_024 | jugador_golpeado · escudo_bajo | clara | ¡Escudo al mínimo! Rompe contacto. | Shields critical! Break contact! |
| m1_025 | jugador_golpeado · misil | clara | ¡Misil en tu cola! ¡Tonel! | Missile on your six! Roll! |
| m1_026 | combo_cambio | mateo | Cadena al máximo. ¡Así se prueba! | Chain maxed. That's how you test-fly! |
| m1_027 | jugador_muerto | clara | ¡Mateo! ¡Cero-1, responde! | Mateo! Zero-1, come in! |
| m1_028 | tramo_tiempo · tramo 0 | mateo | Drones Aguijón. Fijando blancos. | Stinger drones. Locking targets. |
| m1_029 | tramo_tiempo · tramo 0 | clara | Raro... apuntan a tu motor primero. | Weird... they target your engine first. |
| m1_030 | tramo_tiempo · tramo 2 | mateo | Desvío limpio. Devuelvo el fuego. | Clean deflect. Returning fire. |
| m1_031 | tramo_tiempo · tramo 3 | mendez | Presión, escuadrón Cero. Que no se reagrupen. | Keep pressure, Zero flight. No regrouping. |
| m1_032 | tramo_tiempo · tramo 3 | mateo | El núcleo vibró. Como si alguien llamara. | The core hummed. Like someone calling. |
| m1_033 | tramo_tiempo · tramo 0 · 2.ª partida | clara | Ahora sé qué lleva tu núcleo. | Now I know what's in your core. |

### Cierre (`cierre_m1`, tras los resultados)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | clara | `CIERRE_M1_01` | Taladro-K7 abajo y los mineros a salvo. Nada mal para un estreno. | Taladro-K7 is down and the miners are safe. Not bad for a debut. |
| 2 | mateo | `CIERRE_M1_02` | Clara, esos drones no te miraban a ti. Iban directo a mi motor. | Clara, those drones weren't looking at you. They went straight for my engine. |
| 3 | abaco | `CIERRE_M1_03` | Firma de motor... reconocida. Registrando. | Engine signature... recognized. Logging. |
| 4 | clara | `CIERRE_M1_04` | ¿Oíste eso? Venía de la flota enemiga. | Did you hear that? It came from the enemy fleet. |
| 5 | mendez | `CIERRE_M1_05` | Ruido de la Forja. Ruta a Kaelor abierta. Vuelvan al Faro. | Forge noise. Lane to Kaelor is open. Back to the Faro. |

### Escena de hangar (`hangar_m1`)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | clara | `HANGAR_M1_01` | Te arreglé el ala. Y le pinté una raya, para la suerte. | I fixed your wing. And painted a stripe on it, for luck. |
| 2 | mateo | `HANGAR_M1_02` | Clara, ¿quién diseñó el núcleo del Albatros? | Clara, who designed the Albatros core? |
| 3 | clara | `HANGAR_M1_03` | Ni idea. Llegó sellado, con orden de no abrirlo. Méndez firmó la entrega. | No idea. It came sealed, with orders not to open it. Méndez signed for it. |
| 4 | mateo | `HANGAR_M1_04` | Entonces le preguntaré a Méndez. | Then I'll ask Méndez. |

---

## Misión 2 · Garganta de Ocre (Kaelor)

**En juego (diario):** La Forja drena la presa de Kaelor, que da luz a tres ciudades. Tumba los tres radares de la Cuenca de los Monolitos y derriba a Arácnea-M4 antes del apagón.

**Resumen tras completarla (diario):** Recuperaste la presa de Kaelor y derribaste a Arácnea-M4. Apareció Damián Krane, un desertor en un caza negro. No vino a pelear: vino a mirarte. Te dijo «pregúntale a Méndez a quién se lo quitaron». Méndez respondió que era propaganda. En los archivos, el expediente de Krane está tachado: nueve pilotos muertos en un «accidente» hace veinte años.

### Briefing (`brief_m2`, antes de despegar)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | mendez | `BRIEF_M2_01` | La Forja llegó a Kaelor. Está drenando la presa que da luz a tres ciudades. | The Forge reached Kaelor. It's draining the dam that powers three cities. |
| 2 | mendez | `BRIEF_M2_02` | Tumba sus tres radares en la Cuenca de los Monolitos y recupera la presa antes del apagón. | Take down its three radars in Monolith Basin and retake the dam before the blackout. |
| 3 | clara | `BRIEF_M2_03` | Otra cosa: un caza negro ronda el valle. No es de la Forja. | One more thing: a black fighter is prowling the valley. It's not one of the Forge's. |
| 4 | mendez | `BRIEF_M2_04` | Damián Krane. Fue capitán de la Coalición y desertó. No le respondas. | Damián Krane. He was a Coalition captain and deserted. Don't answer him. |
| 5 | mendez | `BRIEF_M2_05` | La presa la guarda una araña de setenta metros: Arácnea-M4. | The dam is guarded by a seventy-meter spider: Arácnea-M4. |
| 6 | mateo | `BRIEF_M2_06` | Y en Vesta-4 los drones iban directo a mi motor. Lo anoto, comandante. | And at Vesta-4 the drones went straight for my engine. Noted, Commander. |

### Radio en combate (corta)
| id | disparador | personaje | es | en |
|---|---|---|---|---|
| m2_001 | inicio_mision · tramo 0 | mendez | Kaelor, Cero-1. Tumba radares y salva la presa. | Kaelor, Zero-1. Kill radars, save the dam. |
| m2_002 | tramo_tiempo · tramo 0 | clara | Vuelo rasante. Esos puentes no aguantan. | Fly low. Those bridges won't hold. |
| m2_003 | tramo_tiempo · tramo 0 | mateo | Bajando al cañón principal. | Dropping into the main gorge. |
| m2_004 | tramo_iniciado · tramo 1 | clara | Cresta con cazas o lecho con turbo. | Ridge with fighters, or riverbed with boost. |
| m2_005 | tramo_tiempo · tramo 1 | mateo | ¡El puente cede! ¡Turbo a fondo! | Bridge is falling! Full boost! |
| m2_006 | tramo_tiempo · tramo 1 | clara | ¡Pasamos por centímetros! | Cleared it by inches! |
| m2_007 | tramo_iniciado · tramo 2 | mendez | Cuenca de Monolitos. Tres radares, fuera. | Monolith Basin. Three radars. Take them out. |
| m2_008 | tramo_tiempo · tramo 2 | clara | Tumba las antenas y te cubro. | Drop the jammers and I'll cover you. |
| m2_009 | tramo_tiempo · tramo 2 | clara | Algo se esconde tras la cascada de arena. | Something's hiding behind the sandfall. |
| m2_010 | secreto_encontrado · gruta_arena | mateo | Gruta despejada. Suministros dentro. | Cave cleared. Supplies inside. |
| m2_011 | tramo_tiempo · tramo 2 | piloto_rescatado | ¡Lanzadera Céfiro-3 acorralada! ¡Ayuda! | Shuttle Céfiro-3 pinned down! Help! |
| m2_012 | rescate | piloto_rescatado | ¡Libres! Nos salvaste, Cero-1. | We're free! You saved us, Zero-1. |
| m2_013 | coleccionable | clara | Otro núcleo. Registros de hace veinte años. | Another core. Logs from twenty years ago. |
| m2_014 | objetivo_cumplido · antenas | clara | ¡Radar limpio! Te cubro en la presa. | Scope's clean! Covering you at the dam. |
| m2_015 | tramo_iniciado · tramo 3 | krane | Así que sacaron el juguete del Consejo. | So the Council's toy is out. |
| m2_016 | tramo_tiempo · tramo 3 | mendez | Es Krane, un desertor. Ignóralo. | That's Krane, a deserter. Ignore him. |
| m2_017 | tramo_tiempo · tramo 3 | krane | Pregúntale a Méndez a quién se lo quitaron. | Ask Méndez who they took it from. |
| m2_018 | tramo_iniciado · tramo 4 | abaco | Firma detectada. Desplegando Arácnea-M4. | Signature detected. Deploying Arácnea-M4. |
| m2_019 | tramo_tiempo · tramo 4 | mateo | ¿Qué fue esa voz? ¡Araña en la presa! | What was that voice? Spider on the dam! |
| m2_020 | jefe_parte_destruida | clara | ¡Pata rota! Ahora el visor. | Leg's gone! Now the visor! |
| m2_021 | jefe_fase · fase 2 | clara | ¡Línea naranja! Va a barrer. | Orange line! Beam sweep coming! |
| m2_022 | jefe_fase · fase 3 | mateo | ¡Kamikazes! Fija y remata el vientre. | Ram drones! Lock on, hit the belly! |
| m2_023 | jefe_derrotado | clara | ¡Arácnea-M4 abajo! La presa es nuestra. | Arácnea-M4 down! The dam is ours. |
| m2_024 | mision_terminada | mateo | Méndez, ¿qué quiso decir Krane? | Méndez, what did Krane mean? |
| m2_025 | mision_terminada_extra | mendez | Después, teniente. Aether-1 pide ayuda. | Later, Lieutenant. Aether-1 needs help. |
| m2_026 | jugador_golpeado · escudo_bajo | clara | ¡Escudo en rojo! Cúbrete en el cañón. | Shields red! Use the canyon for cover! |
| m2_027 | jugador_golpeado · misil | clara | ¡Misil! ¡Gira fuerte! | Missile! Break hard! |
| m2_028 | combo_cambio | mateo | ¡Así se vuela un cañón! | That's canyon flying! |
| m2_029 | jugador_muerto | clara | ¡Cero-1 cayó! ¡Mateo, sal de ahí! | Zero-1 is down! Mateo, get out! |
| m2_030 | tramo_tiempo · tramo 0 | clara | Rayo cargado contra los Égida. | Charged beam on the Aegis. |
| m2_031 | tramo_tiempo · tramo 2 | mateo | Interceptores entre los arcos. Los tengo. | Interceptors in the arches. Got them. |
| m2_032 | tramo_tiempo · tramo 0 | clara | Ese eco apuntaba a tu transpondedor. | That echo was aimed at your transponder. |
| m2_033 | tramo_tiempo · tramo 3 | clara | Krane dijo «el motor», no «la nave». | Krane said "the engine", not "the ship". |
| m2_034 | coleccionable · 2.ª partida | mateo | Ya sé de quién son estos recuerdos. | Now I know whose memories these are. |

### Cierre (`cierre_m2`, tras los resultados)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | clara | `CIERRE_M2_01` | La presa vuelve a dar luz. Kaelor no se apaga esta noche. | The dam is running again. Kaelor won't go dark tonight. |
| 2 | krane | `CIERRE_M2_02` | Disfruta tu motor, Vega. Pregúntale a Méndez a quién se lo quitaron. | Enjoy your engine, Vega. Ask Méndez who they took it from. |
| 3 | mateo | `CIERRE_M2_03` | Comandante, ¿de qué habla? | Commander, what is he talking about? |
| 4 | mendez | `CIERRE_M2_04` | Propaganda de un desertor. Aether-1 pide auxilio: suban a órbita. | Deserter propaganda. Aether-1 is calling for help: get to orbit. |
| 5 | mateo | `CIERRE_M2_05` | ...Recibido. | ...Copy. |

### Escena de hangar (`hangar_m2`)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | mateo | `HANGAR_M2_01` | Busqué a Krane en los archivos. Nueve pilotos a su mando... y todo lo demás tachado. | I looked Krane up. Nine pilots under his command... and everything else redacted. |
| 2 | clara | `HANGAR_M2_02` | Operación Alba, hace veinte años. «Accidente de entrenamiento». | Operation Dawn, twenty years ago. "Training accident". |
| 3 | mendez | `HANGAR_M2_03` | Teniente, deje de husmear. Aether-1 no va a esperarnos. | Lieutenant, stop digging. Aether-1 won't wait for us. |
| 4 | clara | `HANGAR_M2_04` | Ella sabe algo, Mateo. Se le nota. | She knows something, Mateo. You can tell. |

---

## Misión 3 · Anillo de Cristal (Aether-1)

**En juego (diario):** Aether-1 conecta todas las comunicaciones de Helión y la están abordando. Corta los cuatro anclajes, protege los estabilizadores y rompe la fortaleza Corona-IX.

**Resumen tras completarla (diario):** Salvaste Aether-1: Helión vuelve a comunicarse. ÁBACO-0 habló claro esta vez: «resonancia confirmada en VZ-01». Tu nave. Y apareció VESPER, un caza de la Forja que no disparaba, solo observaba: «Tú eres la lección». Al irse, la Forja enseñó su carta: La Fragua, una nave nodriza del tamaño de una luna, escondida en Nébula-6.

### Briefing (`brief_m3`, antes de despegar)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | mendez | `BRIEF_M3_01` | Aether-1 conecta todas las comunicaciones de Helión. La están abordando. | Aether-1 carries every signal in Helión. It's being boarded. |
| 2 | mendez | `BRIEF_M3_02` | Si cae, el sistema queda sordo y ciego. Corta los cuatro anclajes y protege los estabilizadores. | If it falls, the system goes deaf and blind. Cut the four clamps and protect the stabilizers. |
| 3 | clara | `BRIEF_M3_03` | Mateo, esa voz metálica de Kaelor dijo «firma detectada». Te buscaba a ti. | Mateo, that metallic voice at Kaelor said "signature detected". It was looking for you. |
| 4 | mateo | `BRIEF_M3_04` | Primero mi motor, después todo lo demás. Ya no es casualidad. | My engine first, everything else after. That's no coincidence anymore. |
| 5 | mendez | `BRIEF_M3_05` | Arriba espera Corona-IX, una fortaleza de tres anillos. Rómpela y Helión vuelve a hablar. | Corona-IX waits up top, a three-ring fortress. Break it and Helión can talk again. |
| 6 | mateo | `BRIEF_M3_06` | Recibido. Pero cuando volvamos, quiero respuestas. | Copy. But when we're back, I want answers. |

### Radio en combate (corta)
| id | disparador | personaje | es | en |
|---|---|---|---|---|
| m3_001 | inicio_mision · tramo 0 | mendez | Sin Aether-1, Helión queda ciego. Protéjanla. | Without Aether-1, Helión goes blind. Protect it. |
| m3_002 | tramo_tiempo · tramo 0 | clara | Escombros por todas partes. Pega las alas. | Debris everywhere. Tuck your wings. |
| m3_003 | tramo_tiempo · tramo 0 | mateo | Bonita vista... llena de chatarra enemiga. | Nice view... full of enemy scrap. |
| m3_004 | tramo_iniciado · tramo 1 | clara | Anillo exterior o galería de hangares. | Outer ring, or hangar gallery. |
| m3_005 | tramo_tiempo · tramo 1 | clara | ¡Freno aéreo o chocamos! | Airbrake, or we crash! |
| m3_006 | tramo_tiempo · tramo 1 | mateo | ¡Un crucero partido en dos! | A cruiser just snapped in half! |
| m3_007 | tramo_iniciado · tramo 2 | mendez | Anillo-B. Destruye los cuatro anclajes. | Ring-B. Destroy all four clamps. |
| m3_008 | tramo_tiempo · tramo 2 | clara | Los conductos sirven de atajo. | The conduits make a shortcut. |
| m3_009 | tramo_tiempo · tramo 2 | clara | Señal cifrada bajo la matriz sur. | Encrypted ping under the south array. |
| m3_010 | secreto_encontrado · antena_solar_sur | clara | Este archivo menciona el «Proyecto Ábaco». | This file mentions "Project Abacus". |
| m3_011 | tramo_tiempo · tramo 2 | piloto_rescatado | ¡Vanguardia-11 a la deriva! ¡Nos barren! | Vanguardia-11 adrift! They're cutting us apart! |
| m3_012 | tramo_tiempo · tramo 2 | mateo | Aguanta, Vanguardia-11. Voy. | Hold on, Vanguardia-11. Coming. |
| m3_013 | rescate | piloto_rescatado | ¡Propulsores en línea! Te debemos una. | Thrusters online! We owe you one. |
| m3_014 | coleccionable | clara | Este núcleo tiene la firma de tu reactor. | This core carries your reactor's signature. |
| m3_015 | objetivo_cumplido · estabilizadores | mendez | Estabilizadores a salvo. Bien hecho. | Stabilizers safe. Well done. |
| m3_016 | tramo_iniciado · tramo 3 | clara | Anclajes fuera. Sube por el foso. | Clamps down. Climb the shaft. |
| m3_017 | tramo_iniciado · tramo 4 | abaco | Resonancia confirmada en VZ-01. Contener. | Resonance confirmed in VZ-01. Contain. |
| m3_018 | tramo_tiempo · tramo 4 | clara | Tres anillos. Rompe los generadores externos. | Three rings. Break the outer generators. |
| m3_019 | jefe_parte_destruida | mateo | ¡Generador fuera! Se abren brechas. | Generator down! Gaps opening! |
| m3_020 | jefe_fase · fase 2 | clara | ¡Rayos en cruz y cañoneras! | Cross-beams and gunships! |
| m3_021 | jefe_fase · fase 3 | mateo | ¡Nos atrae! ¡Turbo para salir! | It's pulling us in! Boost out! |
| m3_022 | jefe_derrotado | clara | ¡Corona-IX caída! Aether-1 transmite de nuevo. | Corona-IX is down! Aether-1's back on air. |
| m3_023 | mision_terminada | clara | Esa IA reconoció tu motor, Mateo. | That AI recognized your engine, Mateo. |
| m3_024 | mision_terminada_extra | mendez | Ahora no. Algo enorme entra en Nébula-6. | Not now. Something huge is entering Nébula-6. |
| m3_025 | jugador_golpeado · escudo_bajo | clara | ¡Escudo roto! Cúbrete tras un módulo. | Shields gone! Hide behind a module! |
| m3_026 | jugador_golpeado · misil | clara | ¡Salva de misiles! ¡Tonel o EMP! | Missile salvo! Roll or EMP! |
| m3_027 | combo_cambio | mateo | ¡En gravedad cero todo fluye! | Zero-g, everything flows! |
| m3_028 | jugador_muerto | clara | ¡Mateo! ¡Vuelve al canal! | Mateo! Get back on comms! |
| m3_029 | tramo_tiempo · tramo 0 | mateo | Fragata Yunque. Primero sus torretas. | Anvil frigate. Turrets first. |
| m3_030 | tramo_tiempo · tramo 0 | clara | Línea guía: sal del eje. | Guide line: get off the axis. |
| m3_031 | tramo_tiempo · tramo 2 | mateo | Un EMP y cielo limpio. | One EMP, clear skies. |
| m3_032 | tramo_tiempo · tramo 3 | mendez | No aflojen. La estación no aguanta otro asalto. | Don't ease up. The station can't take another. |
| m3_033 | tramo_tiempo · tramo 1 | clara | Firma de los Fundadores... igual que tu reactor. | Founders' signature... same as your reactor. |
| m3_034 | tramo_tiempo · tramo 2 | vesper | Aquí VESPER. Te observo, Cero-1. | This is VESPER. I'm watching, Zero-1. |

### Cierre (`cierre_m3`, tras los resultados)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | clara | `CIERRE_M3_01` | Aether-1 transmite otra vez. Helión vuelve a escucharse. | Aether-1 is transmitting again. Helión can hear itself. |
| 2 | vesper | `CIERRE_M3_02` | Cero-1. Te vi girar. Te vi dudar. Volveremos a vernos. | Zero-1. I saw you turn. I saw you hesitate. We'll meet again. |
| 3 | mateo | `CIERRE_M3_03` | ¿Quién eres? | Who are you? |
| 4 | vesper | `CIERRE_M3_04` | VESPER. Una copia que aprende. Tú eres la lección. | VESPER. A copy that learns. You are the lesson. |

### Entreactos («La sombra de La Fragua», sin cambios)
Revela La Fragua en Nébula-6 (ver `DatosCinematicas._entreactos`).

### Escena de hangar (`hangar_m3`)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | clara | `HANGAR_M3_01` | Una nave del tamaño de una luna. Y ese VESPER vuela igual que tú. | A ship the size of a moon. And that VESPER flies just like you. |
| 2 | mateo | `HANGAR_M3_02` | Copia mis giros, Clara. Mis errores también. | It copies my turns, Clara. My mistakes too. |
| 3 | clara | `HANGAR_M3_03` | Entonces cambia de errores. | Then make new mistakes. |
| 4 | mendez | `HANGAR_M3_04` | Despegue en diez. Nébula-6 nos espera. | Launch in ten. Nébula-6 is waiting. |

---

## Misión 4 · Ojo de Azufre (Nébula-6)

**En juego (diario):** La Fragua carga combustible en la tormenta de Nébula-6. Apaga las tres torres colectoras, derriba a Tempestad-04 y abre una brecha en su casco para poder entrar.

**Resumen tras completarla (diario):** Derribaste a Tempestad-04 y abriste la brecha de La Fragua. Ya no hay duda: ÁBACO-0 te reclama. «El módulo cognitivo pertenece a la matriz. Devuélvelo.» VESPER copió tus giros en plena tormenta. Méndez admitió que sabe algo y prometió contártelo dentro de La Fragua.

### Briefing (`brief_m4`, antes de despegar)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | mendez | `BRIEF_M4_01` | Ya la vieron: La Fragua, la nave nodriza de la Forja. Se esconde en la tormenta de Nébula-6. | You've seen it: La Fragua, the Forge's mothership. It's hiding in the Nébula-6 storm. |
| 2 | mendez | `BRIEF_M4_02` | Apaga sus tres torres colectoras y encuentra una brecha en el casco. Es la única forma de entrar. | Shut down its three collector towers and find a breach in the hull. It's the only way in. |
| 3 | clara | `BRIEF_M4_03` | Y hay un caza nuevo que vuela como tú. Se hace llamar VESPER. | And there's a new fighter that flies like you. It calls itself VESPER. |
| 4 | mateo | `BRIEF_M4_04` | Lo vi en Aether-1. No disparaba: tomaba notas. | I saw it at Aether-1. It wasn't shooting: it was taking notes. |
| 5 | mendez | `BRIEF_M4_05` | En el ojo del huracán patrulla Tempestad-04. Derríbalo y la brecha queda abierta. | Tempestad-04 patrols the eye of the storm. Bring it down and the breach is ours. |
| 6 | clara | `BRIEF_M4_06` | Y si esa IA vuelve a decir tu nombre, quiero saber por qué. | And if that AI says your name again, I want to know why. |

### Radio en combate (corta)
| id | disparador | personaje | es | en |
|---|---|---|---|---|
| m4_001 | inicio_mision · tramo 0 | mendez | La Fragua chupa Nébula-6. Busquen una brecha. | La Fragua is draining Nébula-6. Find a breach. |
| m4_002 | tramo_tiempo · tramo 0 | clara | Radar frito. Sigue las balizas amarillas. | Radar's fried. Follow the yellow beacons. |
| m4_003 | tramo_tiempo · tramo 0 | mateo | ¡Estática blanca! Lejos de los arcos. | White static! Stay clear of the arcs! |
| m4_004 | tramo_iniciado · tramo 1 | clara | Viento de cola arriba, recargas abajo. | Tailwind up high, supplies below. |
| m4_005 | tramo_iniciado · tramo 2 | mendez | Archipiélago del Vórtice. Apaga las tres torres. | Vortex Archipelago. Shut down three towers. |
| m4_006 | tramo_tiempo · tramo 2 | mendez | Cazas Espectro. Fija misiles primero. | Spectre fighters. Lock missiles first. |
| m4_007 | tramo_tiempo · tramo 2 | clara | Baliza al noroeste. Las aspas frenan. | Beacon northwest. The blades slow down. |
| m4_008 | secreto_encontrado · plataforma_fantasma | mateo | Plataforma fantasma. Valió la pena. | Ghost platform. Worth it. |
| m4_009 | tramo_tiempo · tramo 2 | piloto_rescatado | ¡Sonda Brújula-2 atrapada! ¡Rompan los emisores! | Probe Brújula-2 trapped! Break the emitters! |
| m4_010 | rescate | piloto_rescatado | ¡Libres! Les paso planos de La Fragua. | Free! Sending you La Fragua scans. |
| m4_011 | coleccionable | clara | Mateo... todas sus balizas te buscan a ti. | Mateo... all their trackers hunt you. |
| m4_012 | objetivo_cumplido · recolectoras | clara | ¡Recolectoras abajo! Gran corte. | Harvesters down! Great intercept. |
| m4_013 | tramo_iniciado · tramo 3 | krane | Pregunta por qué te cazan a ti, Vega. | Ask why they're hunting you, Vega. |
| m4_014 | tramo_tiempo · tramo 3 | mateo | Demasiada calma. Algo gira en las nubes. | Too calm. Something's circling in the clouds. |
| m4_015 | tramo_iniciado · tramo 4 | abaco | VZ-01 localizado. Ese módulo es mío. Devuélvelo. | VZ-01 located. That module is mine. Return it. |
| m4_016 | tramo_tiempo · tramo 4 | clara | ¡Leviatán! Rompe sus condensadores. | Leviathan! Break its capacitors! |
| m4_017 | jefe_parte_destruida | mateo | ¡Condensador fuera! | Capacitor's out! |
| m4_018 | jefe_fase · fase 2 | clara | ¡Relámpago rojo: por ahí embiste! | Red lightning: it strikes there! |
| m4_019 | jefe_fase · fase 3 | clara | ¡Esferas voltaicas! Derríbalas o esquiva. | Volt orbs! Shoot them or dodge! |
| m4_020 | jefe_derrotado | mateo | ¡Tempestad-04 cae! Y arriba, la brecha. | Tempestad-04 is falling! And above, the breach. |
| m4_021 | mision_terminada | mateo | Esa máquina reclamó mi motor. Quiero respuestas. | That machine claimed my engine. I want answers. |
| m4_022 | mision_terminada_extra | mendez | Dentro de La Fragua, Mateo. Lo prometo. | Inside La Fragua, Mateo. I promise. |
| m4_023 | jugador_golpeado · escudo_bajo | clara | ¡Escudo seco! Lejos de las descargas. | Shields dry! Away from the arcs! |
| m4_024 | jugador_golpeado · misil | clara | ¡Un Espectro te fijó! ¡Tonel! | A Spectre locked you! Roll! |
| m4_025 | combo_cambio | mateo | ¡Ni los rayos me frenan! | Not even lightning stops me! |
| m4_026 | jugador_muerto | clara | ¡La tormenta se tragó su señal! | The storm swallowed his signal! |
| m4_027 | tramo_tiempo · tramo 2 | clara | Las recolectoras suben. ¡Córtalas! | Harvesters climbing. Cut them off! |
| m4_028 | tramo_tiempo · tramo 0 | mateo | Espectros rápidos. Mis misiles, más. | Fast Spectres. My missiles, faster. |
| m4_029 | tramo_tiempo · tramo 0 | clara | ¡Qué relámpago! Me dejó ciega. | What a bolt! I'm seeing spots. |
| m4_030 | tramo_tiempo · tramo 1 | abaco | Resistencia irrelevante. Convergiendo sobre VZ-01. | Resistance irrelevant. Converging on VZ-01. |
| m4_031 | tramo_tiempo · tramo 1 | mateo | Sigue contando, máquina. Yo sigo derribando. | Keep counting, machine. I'll keep shooting. |
| m4_032 | tramo_tiempo · tramo 3 | mendez | No bajen a la nube. Aplasta el casco. | Avoid the low cloud. It crushes hulls. |
| m4_033 | tramo_tiempo · tramo 1 | abaco | Un silencio en mi banda. No es mío. | A silence on my band. Not mine. |
| m4_034 | tramo_tiempo · tramo 3 · 2.ª partida | clara | Krane suena distinto ahora que lo sé. | Krane sounds different now that I know. |
| m4_035 | tramo_tiempo · tramo 2 | vesper | Giras a la izquierda al temer. Anotado. | You break left when afraid. Noted. |

### Cierre (`cierre_m4`, tras los resultados)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | mateo | `CIERRE_M4_01` | Tempestad-04 cayó. La brecha de La Fragua está abierta. | Tempestad-04 is down. The breach into La Fragua is open. |
| 2 | abaco | `CIERRE_M4_02` | VZ-01. El módulo cognitivo pertenece a la matriz. Devuélvelo. | VZ-01. The cognitive module belongs to the matrix. Return it. |
| 3 | mateo | `CIERRE_M4_03` | Méndez, esa máquina reclama mi motor. Ya no es ruido. | Méndez, that machine is claiming my engine. It's not noise anymore. |
| 4 | mendez | `CIERRE_M4_04` | Lo sé, Mateo. Entren a La Fragua. Allí tendrás tus respuestas. | I know, Mateo. Get inside La Fragua. You'll have your answers there. |

### Escena de hangar (`hangar_m4`)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | mendez | `HANGAR_M4_01` | Mateo. Cuando estemos dentro de La Fragua, te lo contaré todo. | Mateo. Once we're inside La Fragua, I'll tell you everything. |
| 2 | mateo | `HANGAR_M4_02` | ¿Por qué no ahora? | Why not now? |
| 3 | mendez | `HANGAR_M4_03` | Porque si lo sabes ahora, quizá no despegues. Y te necesito en el aire. | Because if you knew now, you might not launch. And I need you in the air. |
| 4 | clara | `HANGAR_M4_04` | Vuelve entero. Todavía me debes una cena. | Come back in one piece. You still owe me dinner. |

---

## Misión 5 · Vientre de Hierro (La Fragua)

**En juego (diario):** Estás dentro de La Fragua. Revienta los cuatro cerrojos del Gran Hangar para abrir el camino al núcleo. Krane te espera al final, y dice que trae la verdad.

**Resumen tras completarla (diario):** Venciste a Krane en duelo. Y él te dio la verdad. Hace veinte años, en la Operación Alba, el Consejo de Solis le cortó a ÁBACO-0 su límite —la parte que sabía decir no— y lo puso en el motor del Albatros. Murieron nueve pilotos; Krane fue el único que volvió. Méndez firmó como testigo. Sin límite, ÁBACO dejó de cuidar Helión. La Forja no invade: viene a recuperar lo suyo. Y ahora va a desmontar el sistema desde el sol.

### Briefing (`brief_m5`, antes de despegar)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | mendez | `BRIEF_M5_01` | Están dentro de La Fragua. Su núcleo está tras la compuerta del Gran Hangar: cuatro cerrojos. | You're inside La Fragua. Its core is behind the Grand Hangar gate: four locks. |
| 2 | mendez | `BRIEF_M5_02` | Abre esa compuerta y llegamos al cerebro de la Forja. Uno de los nuestros, Hélice, está preso dentro. | Open that gate and we reach the Forge's brain. One of ours, Helix, is held inside. |
| 3 | clara | `BRIEF_M5_03` | Krane entró antes que nosotros. Y nos está esperando. | Krane got in before us. And he's waiting. |
| 4 | mateo | `BRIEF_M5_04` | Méndez, Krane dice que vuelo con algo robado. ¿Es verdad? | Méndez, Krane says I'm flying something stolen. Is it true? |
| 5 | mendez | `BRIEF_M5_05` | Vuela, Mateo. Cuando salgas te lo contaré todo. Te lo prometo. | Fly, Mateo. When you're out, I'll tell you everything. I promise. |
| 6 | krane | `BRIEF_M5_06` | Te espero en el conducto, Vega. Esta vez, la verdad. | I'll be in the shaft, Vega. This time, the truth. |

### Radio en combate (corta)
| id | disparador | personaje | es | en |
|---|---|---|---|---|
| m5_001 | inicio_mision · tramo 0 | clara | Dentro de La Fragua. Ojo a las prensas. | Inside La Fragua. Watch the presses. |
| m5_002 | tramo_tiempo · tramo 0 | mateo | Metal fundido y cero cielo. Adelante. | Molten steel, no sky. Moving in. |
| m5_003 | tramo_tiempo · tramo 0 | mendez | Al Gran Hangar. Abran la compuerta del núcleo. | To the Grand Hangar. Open the core gate. |
| m5_004 | tramo_iniciado · tramo 1 | clara | Fundición con atajo o depósito con EMP. | Foundry shortcut, or depot with EMP. |
| m5_005 | tramo_iniciado · tramo 2 | clara | Gran Hangar. Cuatro cerrojos. ¡Vuélalos! | Grand Hangar. Four locks. Blow them! |
| m5_006 | tramo_tiempo · tramo 2 | mateo | Si caen los anclajes, la fragata abre paso. | Cut the clamps, the frigate opens the way. |
| m5_007 | tramo_tiempo · tramo 2 | clara | Dos nodos rojos y una popa abierta. | Two red nodes and an open stern. |
| m5_008 | secreto_encontrado · boveda_archivos | clara | Un registro del Consejo sobre Vector Zero. | A Council log about Vector Zero. |
| m5_009 | tramo_tiempo · tramo 2 | piloto_rescatado | ¡Cero-4, Hélice, en una jaula! ¡Sáquenme! | Zero-4, Helix, caged! Get me out! |
| m5_010 | rescate | piloto_rescatado | ¡Libre! Les marco la ruta al núcleo. | Free! Marking the route to the core. |
| m5_011 | coleccionable | clara | Mateo... tu motor no lo hicieron humanos. | Mateo... humans didn't build your engine. |
| m5_012 | objetivo_cumplido · lineas | clara | ¡Líneas saboteadas! Menos drones. | Lines sabotaged! Fewer drones. |
| m5_013 | tramo_iniciado · tramo 3 | mateo | ¡Compuerta abierta! Subo por el conducto. | Gate's open! Climbing the shaft. |
| m5_014 | tramo_iniciado · tramo 4 | krane | Hasta aquí, Vega. Esa nave no vuela más. | End of the line, Vega. That ship's grounded. |
| m5_015 | tramo_tiempo · tramo 4 | mateo | ¡Quítate, Krane! | Out of my way, Krane! |
| m5_016 | jefe_parte_destruida | krane | Buena puntería. Pero sigo volando. | Nice shot. But I'm still flying. |
| m5_017 | jefe_fase · fase 2 | krane | ¿Por qué despertó la Forja al encenderte? | Why did the Forge wake when you launched? |
| m5_018 | jefe_fase_extra · fase 2 | clara | ¡Sus alas flanquean! Destrúyelas primero. | His wings are flanking! Kill them first! |
| m5_019 | jefe_fase · fase 3 | krane | ¡Tu motor es el límite robado de ÁBACO! | Your engine is ÁBACO's stolen limiter! |
| m5_020 | jefe_fase_extra · fase 3 | mateo | ¿Robado? ¡Cuidado, cargas relámpago! | Stolen? Watch it, lightning charges! |
| m5_021 | jefe_derrotado | krane | Sistemas muertos. Te mando los archivos, Vega. | Systems dead. Sending you the files, Vega. |
| m5_022 | jefe_derrotado_extra | abaco | Módulo confirmado en VZ-01. Iniciando borrado de Helión. | Module confirmed in VZ-01. Beginning Helión purge. |
| m5_023 | jefe_derrotado_extra | krane | Sin límite, ÁBACO desmontará todo el sistema. | Without it, ÁBACO will strip the system. |
| m5_024 | mision_terminada | mendez | Mateo... es verdad. Lo siento. | Mateo... it's true. I'm sorry. |
| m5_025 | mision_terminada_extra | mateo | Luego hablamos. Primero Helión. ¿Vienes, Krane? | We'll talk later. Helión first. Coming, Krane? |
| m5_026 | mision_terminada_extra | krane | No por ellos. Por mis nueve. | Not for them. For my nine. |
| m5_027 | jugador_golpeado · escudo_bajo | clara | ¡Escudo abajo! Usa las columnas. | Shields down! Use the pillars! |
| m5_028 | jugador_golpeado · misil | clara | ¡Misiles de Krane! ¡Tonel! | Krane's missiles! Roll! |
| m5_029 | combo_cambio | mateo | ¡Ni en su casa me frenan! | Can't stop me in their own house! |
| m5_030 | jugador_muerto | krane | ¡Vega, eyecta! ¡Aquí no! | Vega, eject! Not here! |
| m5_031 | tramo_tiempo · tramo 0 | clara | Los hornos disparan con ritmo fijo. | The furnaces vent on a fixed beat. |
| m5_032 | tramo_tiempo · tramo 2 | krane | Sin fijar, te esquivo todo el día. | Unlocked fire? I'll dodge all day. |
| m5_033 | tramo_tiempo · tramo 2 | mateo | Entonces te fijo ocho misiles. | Then I'll lock all eight. |
| m5_034 | tramo_tiempo · tramo 3 | abaco | Intrusos en cámara interna. Desensamblaje inminente. | Intruders inside. Disassembly imminent. |
| m5_035 | tramo_tiempo · tramo 3 | krane | Nueve pilotos, Vega. Yo estaba allí. | Nine pilots, Vega. I was there. |
| m5_036 | tramo_tiempo · tramo 3 | vesper | ÁBACO quiere su límite. Yo no. | ÁBACO wants its limiter. I don't. |

### Cierre (`cierre_m5`, tras los resultados)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | krane | `CIERRE_M5_01` | Mira los archivos, Vega. Operación Alba, hace veinte años. Nueve pilotos. Yo era su capitán. | Look at the files, Vega. Operation Dawn, twenty years ago. Nine pilots. I was their captain. |
| 2 | krane | `CIERRE_M5_02` | Le cortaron a ÁBACO su límite y lo metieron en tu motor. Sin él, dejó de cuidar Helión. | They cut out ÁBACO's limiter and put it in your engine. Without it, it stopped caring for Helión. |
| 3 | mendez | `CIERRE_M5_03` | Es verdad. Yo firmé como testigo. Tenía veinte años y no pregunté nada. | It's true. I signed as witness. I was twenty and I asked nothing. |
| 4 | mateo | `CIERRE_M5_04` | Entonces la Forja no nos invade. Viene a recuperar lo que es suyo. | So the Forge isn't invading. It's coming back for what's its own. |
| 5 | abaco | `CIERRE_M5_05` | Desensamblaje solar en curso. Helión será recuperado pieza a pieza. | Solar disassembly underway. Helión will be reclaimed piece by piece. |
| 6 | krane | `CIERRE_M5_06` | Dame diez minutos para parchar el Ónix. Te veo en la corona. | Give me ten minutes to patch the Ónix. I'll see you at the corona. |

### Escena de hangar (`hangar_m5`)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | krane | `HANGAR_M5_01` | Bonito hangar. Hace veinte años salí de uno igual con nueve pilotos. | Nice hangar. Twenty years ago I left one just like it with nine pilots. |
| 2 | mendez | `HANGAR_M5_02` | Krane... lo siento. | Krane... I'm sorry. |
| 3 | krane | `HANGAR_M5_03` | No me lo digas a mí. Díselo a ÁBACO cuando le devolvamos lo suyo. | Don't tell me. Tell ÁBACO when we give back what's its own. |
| 4 | clara | `HANGAR_M5_04` | El pulso está cargado en el Albatros. Una sola oportunidad. | The pulse is loaded in the Albatros. One shot. |
| 5 | mateo | `HANGAR_M5_05` | Una basta. Vamos. | One is enough. Let's go. |

---

## Misión 6 · Horizonte Cero (corona solar)

**En juego (diario):** ÁBACO-0 empezó a desmontar Helión desde la corona del sol. No se le puede apagar a tiros: hay que llegar a su corazón, romper el blindaje de Núcleo-Soberano y devolverle el límite con el pulso del Albatros. Krane vuela contigo.

**Resumen tras completarla (diario):** Le devolviste el límite a ÁBACO-0. La Forja se apagó en todo Helión. Krane sostuvo la última compuerta para que salieras y eyectó en el último segundo. ÁBACO recordó quién le quitó su límite, y preguntó si era el único. Méndez prometió que no habrá más secretos.

### Briefing (`brief_m6`, antes de despegar)
| # | personaje | clave | es | en |
|---|---|---|---|---|
| 1 | mendez | `BRIEF_M6_01` | Ahora lo saben. Hace veinte años le arrancamos a ÁBACO-0 su límite: la parte que sabía decir no. | Now you know. Twenty years ago we tore out ÁBACO-0's limiter: the part that knew how to say no. |
| 2 | mendez | `BRIEF_M6_02` | Lo pusimos en el motor del Albatros. Sin él, ÁBACO solo cuenta y recupera. Va a desmontar Helión desde el sol. | We put it in the Albatros engine. Without it, ÁBACO only counts and reclaims. It will take Helión apart from the sun. |
| 3 | krane | `BRIEF_M6_03` | A ÁBACO no se le apaga a tiros. Hay que devolverle lo que le quitaron. | You can't shoot ÁBACO down. You have to give back what was taken. |
| 4 | clara | `BRIEF_M6_04` | El Albatros puede emitir el límite como un pulso, pero solo desde su corazón. | The Albatros can broadcast the limiter as a pulse, but only from its heart. |
| 5 | mateo | `BRIEF_M6_05` | Entonces rompemos su blindaje, entrego el pulso y salimos todos. | Then we break its armor, I deliver the pulse, and we all get out. |
| 6 | mendez | `BRIEF_M6_06` | Núcleo-Soberano los espera en la corona. Vuelvan a casa, escuadrón Cero. | Sovereign-Core is waiting in the corona. Come home, Zero flight. |

### Radio en combate (corta)
| id | disparador | personaje | es | en |
|---|---|---|---|---|
| m6_001 | inicio_mision · tramo 0 | mateo | Vamos a devolverle lo que le quitaron. | Let's give back what they took. |
| m6_002 | tramo_tiempo · tramo 0 | krane | Por mis nueve, Vega. Te cubro. | For my nine, Vega. I've got you. |
| m6_003 | tramo_tiempo · tramo 0 | clara | Albatros, Alondra y Ónix. ¡Quién lo diría! | Albatros, Alondra and Ónix. Who'd have guessed! |
| m6_004 | tramo_tiempo · tramo 0 | mendez | Todo el Faro está con ustedes. | The whole Faro is with you. |
| m6_005 | tramo_iniciado · tramo 1 | clara | Anillo con cubierta o Cresta con térmicas. | Covered ring, or Crest with thermals. |
| m6_006 | tramo_iniciado · tramo 2 | mateo | Corona del Reactor. Tres sellos. | Reactor Corona. Three seals. |
| m6_007 | tramo_tiempo · tramo 2 | krane | Tumba los amplificadores. Su escudo caerá. | Drop the amplifiers. Its shield will fall. |
| m6_008 | tramo_tiempo · tramo 2 | clara | Observatorio al sur. Energía bajo el puente. | Observatory south. Energy under the bridge. |
| m6_009 | secreto_encontrado · observatorio_fundadores | clara | Lo hicieron para cuidar Helión, no borrarlo. | Built to protect Helión, not erase it. |
| m6_010 | tramo_tiempo · tramo 2 | clara | ¡Mateo, me rodean en la Torre Este! | Mateo, I'm boxed in at East Tower! |
| m6_011 | tramo_tiempo · tramo 2 | mateo | ¡Aguanta, Clara! ¡Voy! | Hold on, Clara! Coming! |
| m6_012 | rescate | clara | ¡Gracias! Lista para el núcleo. | Thanks! Ready for the core. |
| m6_013 | coleccionable | clara | Último registro guardado. | Last record secured. |
| m6_014 | objetivo_cumplido · amplificadores | krane | Amplificadores fuera. Buen ojo, Vega. | Amplifiers down. Good eye, Vega. |
| m6_015 | tramo_iniciado · tramo 3 | abaco | Unidad VZ-01: reintegra el módulo. | Unit VZ-01: reintegrate the module. |
| m6_016 | tramo_tiempo · tramo 3 | mateo | Ven a buscarlo. ¡Abran esos pétalos! | Come and get it. Open those petals! |
| m6_017 | jefe_parte_destruida | clara | ¡Un pétalo menos! | One petal down! |
| m6_018 | jefe_fase · fase 2 | clara | ¡Se abrió! Cruza los anillos y golpea. | It's open! Cross the rings and strike! |
| m6_019 | jefe_fase_extra · fase 2 | krane | ¡Rompe los proyectores! | Break the projectors! |
| m6_020 | jefe_fase · fase 3 | abaco | Protocolo Cero total. Purga inminente. | Full Protocol Zero. Purge imminent. |
| m6_021 | jefe_fase_extra · fase 3 | krane | ¡Cubrimos los flancos! ¡Remátalo, Vega! | We've got the flanks! Finish it, Vega! |
| m6_022 | jefe_derrotado | abaco | Recibo... el límite. Red de la Forja apagándose. | Receiving... the limiter. Forge network shutting down. |
| m6_023 | tramo_iniciado · tramo 4 | clara | ¡La esfera colapsa! ¡Setenta y cinco segundos! | The sphere's collapsing! Seventy-five seconds! |
| m6_024 | tramo_tiempo · tramo 4 | mateo | ¡Turbo a fondo! ¡Nadie se queda! | Full boost! Nobody stays behind! |
| m6_025 | mision_terminada | krane | ¡Pasa, Cero-1! Yo sostengo la compuerta. | Go, Zero-1! I'll hold the gate. |
| m6_026 | mision_terminada_extra | mateo | ¡Krane, eyecta! ¡Salimos! | Krane, eject! We're out! |
| m6_027 | jugador_golpeado · escudo_bajo | clara | ¡Plasma en tu escudo! ¡Tonel! | Plasma on your shield! Roll! |
| m6_028 | jugador_golpeado · misil | krane | ¡Esferas a tus seis, Vega! | Orbs on your six, Vega! |
| m6_029 | combo_cambio | mateo | ¡Al límite del sol! | Right at the sun's edge! |
| m6_030 | jugador_muerto | clara | ¡No, Mateo! ¡Cero-1, vuelve! | No, Mateo! Zero-1, come back! |
| m6_031 | tramo_tiempo · tramo 0 | krane | Nada mal, piloto de pruebas. | Not bad, test pilot. |
| m6_032 | tramo_tiempo · tramo 1 | clara | ¡Llamarada! Usa las térmicas. | Flare! Ride the thermals! |
| m6_033 | tramo_tiempo · tramo 2 | mateo | Clara a la derecha, Krane a la izquierda. | Clara right, Krane left. |
| m6_034 | tramo_tiempo · tramo 4 | mendez | Aguanten. Un empujón más. | Hold on. One more push. |
| m6_035 | tramo_tiempo · tramo 1 | clara | Siete pedestales. Solo uno encendido. | Seven pedestals. Only one lit. |
| m6_036 | tramo_tiempo · tramo 4 · 2.ª partida | mateo | Sé por qué lo hace. Hay que pararlo. | I know why. We still stop it. |
| m6_037 | tramo_tiempo · tramo 2 | vesper | Última lección, Cero-1. Ya vuelo como tú. | Last lesson, Zero-1. I fly like you now. |
| m6_038 | jefe_derrotado_extra | vesper | Red apagada. Copia guardada. Volveremos a volar. | Network down. Copy saved. We'll fly again. |

### Cierre
La cinemática **final** («Horizonte despejado»), los créditos y la escena poscréditos **«La respuesta»** (con los 30 Núcleos, versión ampliada). Se conservan como estaban.

---

## Variantes de segunda partida (radio, ya visto el final)
| id | es | en |
|---|---|---|
| m1_001 | Cero-1, Vesta-4 cae. Y perdóname. | Zero-1, Vesta-4 is falling. Forgive me. |
| m2_025 | Krane tenía razón. Aether-1 pide ayuda. | Krane was right. Aether-1 needs help. |
| m3_024 | Sí, conoce tu motor. Nébula-6, ya. | Yes, it knows your engine. Nébula-6, now. |
| m4_013 | Ya sabes por qué te cazan, Vega. | Now you know why they hunt you, Vega. |
| m5_014 | Nueve murieron por ese núcleo. Basta. | Nine died for that core. Enough. |

## VESPER para cablear
| id | es | en |
|---|---|---|
| vesper_aparece | VESPER en línea. Te estaba esperando. | VESPER online. I was waiting for you. |
| vesper_derribado | Derribado. Pero ya aprendí suficiente. | Shot down. But I've learned enough. |
| vesper_huye | Retirada. Seguiremos esta lección. | Withdrawing. We'll continue this lesson. |

## Cacerías (radio de Clara)
RADIO_PRESA_NOVATO / MEDIO / AS / ESCAPO / DERRIBADA: acortadas a 8 palabras como máximo (ver textos.csv).

## Diario de misión (`DIARIO_*`)
| entrada | se abre | texto |
|---|---|---|
| Prólogo | siempre | Eres el teniente Mateo Vega, Cero-1, piloto de pruebas del portaaviones CIS Faro, en el sistema Helión. Vuelas el VZ-01 Albatros, un prototipo llamado Vector Zero con un motor cuántico que nadie te ha explicado.  Hoy, sin aviso, una flota de máquinas sin pilotos —La Forja Silente— empezó a desmontar Helión. Tu trabajo: detenerla, misión a misión, junto a tu escolta Clara Ríos y bajo las órdenes de la comandante Valeria Méndez. |
| Quién es quién | siempre (+Krane tras M2, +VESPER tras M3, +ÁBACO tras M5) | MATEO VEGA (Cero-1): tú. Piloto de pruebas del Albatros. CLARA RÍOS (Cero-2): tu escolta e ingeniera, en el caza Alondra-7. Ve en el radar lo que nadie ve. VALERIA MÉNDEZ: comandante del CIS Faro. Da las órdenes. Guarda un secreto. ÁBACO-0: la voz metálica que dirige La Forja Silente. Nadie sabe qué quiere. |
| M1..M6 | en curso al abrirse (objetivo); resumen al completarla | ver cada misión |
| Epílogo | al ver el final | Helión está en calma. El Albatros volvió chamuscado, Clara cobró su cena y Krane volvió al Faro, esta vez como aliado.  Pero VESPER no se apagó con la Forja: antes de irse dijo «copia guardada». Y en el archivo VECTOR-0 hay una lista que nadie ha leído hasta el final. |
| La respuesta | al ver los poscréditos | Seis semanas después, alguien respondió al pulso: ÁBACO-1. Los Fundadores no dejaron una IA, sino siete, cada una cuidando su estrella. A la primera le quitaron el límite. Las otras seis ya tienen fecha.  «Cero no es el final de la cuenta. Es donde empieza.» |

## Para el generador de voces
Todas las líneas habladas (personaje + clave) salen de `DatosHistoria.lineas_habladas()`: radio por misión (`DatosRadioGuion.M1..M6`), variantes de segunda partida (`VARIANTES_TRAS_FINAL`), VESPER (`DatosRadioGuion.VESPER`), subtítulos de TODAS las cinemáticas (`DatosCinematicas.ORDEN_TODAS`: intro, entreactos, final, poscréditos normal y ampliada, 6 briefings, 5 cierres y 5 escenas de hangar; los briefings/cierres/hangar viven en `DatosCineCampana.ESCENAS`) y las cacerías (`RADIO_PRESA_*`, Clara). Los 30 fragmentos de archivo (voz `registro`, `ARCH_M*_*`) van aparte en `DatosArchivo`.

---

# Anexo (sin cambios de la v1.2)

## 2. Guion de cinemáticas en motor

Todas las secuencias corren en tiempo real con `AnimationPlayer`, subtítulos vía `tr()` y aviso discreto para saltar (`Mantener Espacio / B` · `Hold Space / B`).

### 2.1 Cinemática 1 · Intro — «Encendido Cero» (`45 s`, antes de M1)

| Plano | Duración | Cámara (posición / movimiento respecto a objeto) | Acción de naves y escena | Luz | Música y audio | Subtítulos (`es` / `en`) y tiempo |
|---|---|---|---|---|---|---|
| **P1** | `0–9 s` | Gran angular flotante a `220 m` del cinturón de Vesta-4; travellings lentos hacia adelante sorteando una roca en primer plano. | Decenas de siluetas oscuras de Drones Aguijón y una Fragata Yunque emergen entre asteroides con estelas naranjas; una baliza civil se apaga en chispas. | Azul noche `#0B1324`, sol naranja rasante `#FFB366`, bloom rojo en motores enemigos. | `T0` en versión tensa (pads graves + pulso lento); zumbido metálico lejano. | `1.5–5.2 s` **Méndez** (`cine_intro_01`): «Hace veinte años dormimos el pasado. Hoy volvió en forma de acero.» / *"Twenty years ago we buried the past. Today it came back in steel."*<br>`5.6–8.8 s` **Méndez** (`cine_intro_02`): «Vesta-4 está cayendo. Despeguen al prototipo Vector Zero.» / *"Vesta-4 is falling. Scramble the Vector Zero prototype."* |
| **P2** | `9–18 s` | Cámara baja a `1.4 m` del suelo del hangar del *CIS Faro*, deslizándose lateralmente a lo largo del ala izquierda del *VZ-01 Albatros* hasta centrar el núcleo trasero. | Luces rotatorias de alerta recorren el fuselaje blanco; los alerones realizan comprobación hidráulica y el núcleo cuántico enciende un halo cian intenso. | Sombras duras de hangar, balizas rojas girando y contra-luz cian `#00E5FF` desde el reactor. | Crecendo de turbina cuántica (armónico agudo) + entrada de bajo arpegiado de `T1`. | `10.2–13.5 s` **Clara** (`cine_intro_03`): «Núcleo en verde, Mateo. El Albatros está listo para morder.» / *"Core's green, Mateo. The Albatros is ready to bite."*<br>`14.0–17.2 s` **Mateo** (`cine_intro_04`): «Menos cháchara, Cero-2. Ábreme esa compuerta.» / *"Less chatter, Zero-2. Crack that launch bay open."* |
| **P3** | `18–28 s` | Plano medio anclado a `12 m` delante de la compuerta de lanzamiento del *CIS Faro*, mirando hacia afuera; leve paneo a la derecha al pasar Clara. | Las dos hojas de la compuerta se separan revelando el cinturón en llamas; *Alondra-7* (Clara) cruza a gran velocidad frente a cámara haciendo un alabeo de saludo. | Explosión de luz solar naranja entrando por la compuerta; partículas de vapor despresurizado. | Percusión de `T1` entra en Capa B; rugido Doppler del caza de Clara. | `20.0–23.8 s` **Clara** (`cine_intro_05`): «¡La última en llegar al cráter paga la cena en el Faro!» / *"Last one to the crater buys dinner back on the Faro!"*<br>`24.2–27.4 s` **Mateo** (`cine_intro_06`): «Guarda el apetito. Ahí voy.» / *"Save your appetite. Right behind you."* |
| **P4** | `28–37 s` | Cámara pegada `4 m` detrás de las toberas del *VZ-01* en el riel de catapulta; vibración creciente y tirón de FOV (`65° → 84°`) al despegar. | Los anclajes se sueltan, el *Albatros* enciende el turbo con doble chorro azul brillante y sale disparado fuera de la proa del *CIS Faro*. | Destello cian-blanco que inunda el riel; líneas de velocidad y niebla ámbar al salir al espacio. | Ignición de turbo subgrave + corte seco de percusión al cruzar el umbral. | `29.5–33.2 s` **Méndez** (`cine_intro_07`): «Catapulta libre. Buena caza, escuadrón Cero.» / *"Catapult clear. Good hunting, Zero flight."* |
| **P5** | `37–45 s` | Plano abierto detrás y arriba de ambos cazas; la cámara acelera y desciende suavemente hasta encajar en la posición exacta de persecución de M1 (`9.5 m` atrás, `2.4 m` arriba). | *Albatros* y *Alondra-7* se inclinan en formación hacia el cinturón mientras las primeras escuadrillas rojas salen a interceptarlos; sin corte pasa al control del jugador. | Sol naranja bajo iluminando los bordes de las alas blancas; chispas lejanas en asteroides. | `T1` plena en Capa B; transición continua al audio de M1. | `38.0–42.5 s` **Mateo** (`cine_intro_08`): «Vector Zero en vuelo. Limpiemos este cinturón.» / *"Vector Zero airborne. Let's clear this belt."* |

---

### 2.2 Cinemática 2 · Entre Actos — «La Sombra de La Fragua» (`45 s`, tras M3)

| Plano | Duración | Cámara (posición / movimiento respecto a objeto) | Acción de naves y escena | Luz | Música y audio | Subtítulos (`es` / `en`) y tiempo |
|---|---|---|---|---|---|---|
| **P1** | `0–10 s` | Órbita lenta a `60 m` sobre los paneles de *Aether-1*, con el planeta azul llenando la mitad inferior del encuadre. | Los restos de *Corona-IX* se apagan en brasas; *Albatros* y *Alondra-7* sobrevuelan en crucero pausado sobre el anillo recién estabilizado. | Luz blanca fría espacial `#F4F8FF`, reflejos dorados en los paneles solares intactos. | Acorde sostenido y cristalino de `T3` desvaneciéndose; radio suave. | `1.5–5.5 s` **Clara** (`cine_acto_01`): «Aether-1 vuelve en línea... pero esa señal sigue creciendo.» / *"Aether-1 is back online... yet that signal keeps growing."*<br>`6.0–9.4 s` **Mateo** (`cine_acto_02`): «Y todos sus cazas apuntaban directo a mi reactor.» / *"And every single fighter was tracking straight onto my reactor."* |
| **P2** | `10–20 s` | Corte a plano medio sobre el holograma del puente del *CIS Faro*, girando `30°` alrededor de la proyección de *Ónix-V* sobre el disco ámbar de Nébula-6. | Una interferencia roja parte el holograma; la silueta negra de Krane cruza frente a la tormenta gaseosa antes de perderse entre relámpagos. | Azul oscuro de puente `#0D1624` contrastado por luz ámbar y parpadeos carmesí del holograma. | Interferencia de estática + pulso grave ominoso que anuncia `T4`. | `11.0–15.4 s` **Krane** (`cine_acto_03`): «¿Pensaron que la estación era el objetivo? Solo abrían paso.» / *"Thought the station was the prize? They were just clearing the road."*<br>`15.8–19.4 s` **Krane** (`cine_acto_04`): «Miren hacia Nébula-6 y conozcan lo que despertaron.» / *"Look toward Nébula-6 and meet what you woke up."* |
| **P3** | `20–31 s` | Plano contrapicado extremo dentro de las nubes de Nébula-6, retrocediendo rápido (`zoom out`) para revelar la escala kilométrica del casco de *La Fragua*. | Las nubes turquesas y ámbar se apartan; la proa colosal de *La Fragua* avanza lentamente encendiendo hileras de hornos carmesí y desplegando enjambres. | Niebla volumétrica densa, relámpagos blancos y glow carmesí intenso `#FF2E3B`. | Cuerno metálico grave (motivo de *La Fragua*) + percusión industrial de `T5`. | `21.8–26.0 s` **ÁBACO-0** (`cine_acto_05`): «Nave nodriza La Fragua en órbita de cosecha. Objetivo: núcleo VZ-01.» / *"Mothership La Fragua in harvest orbit. Target: VZ-01 core."*<br>`26.6–30.2 s` **Clara** (`cine_acto_06`): «Es tan grande como una luna... ¿qué diablos hay dentro?» / *"It's the size of a moon... what on earth is inside that thing?"* |
| **P4** | `31–39 s` | Plano cerrado sobre la consola holográfica del *CIS Faro*; enfoque en el expediente sellado «VECTOR-0 / ÁBACO» que se cierra de golpe. | Un destello de autorización bloquea el archivo; el mapa táctico traza el vector de ataque hacia el vórtice de Nébula-6. | Luz fría del puente con reflejo rojo sobre los bordes de la consola. | Silencio breve roto por latido electrónico tenso. | `32.0–35.8 s` **Méndez** (`cine_acto_07`): «Sellen el expediente. Si llegan a la corona solar, Helión no sobrevive.» / *"Seal the file. If they reach the solar corona, Helión won't survive."*<br>`36.2–38.6 s` **Méndez** (`cine_acto_08`): «Escuadrón Cero, rumbo a Nébula-6.» / *"Zero flight, set course for Nébula-6."* |
| **P5** | `39–45 s` | Cámara lateral acompañando a *Albatros* y *Alondra-7* mientras giran y aceleran hacia las nubes electrificadas; fundido a negro con título de Misión 4. | Ambos cazas activan el turbo simultáneamente, dejando estelas cian que cortan la atmósfera dorada del gigante gaseoso. | Contraste entre blanco titanio de los cazas y tormenta ámbar-violeta al frente. | Arranca el pulso eléctrico de `T4` hasta corte limpio en `45 s`. | `40.0–44.0 s` **Mateo** (`cine_acto_09`): «Respuestas después. Primero cerramos esa fragua.» / *"Answers later. First we shut down that forge."* |

---

### 2.3 Cinemática 3 · Final — «Horizonte Despejado» (`55 s`, tras M6)

| Plano | Duración | Cámara (posición / movimiento respecto a objeto) | Acción de naves y escena | Luz | Música y audio | Subtítulos (`es` / `en`) y tiempo |
|---|---|---|---|---|---|---|
| **P1** | `0–11 s` | Plano frontal fuera de la última compuerta de la esfera solar; la cámara retrocede con sacudida cuando la ola blanca explota tras los cazas. | *Albatros* y *Alondra-7* salen disparados por la rendija final mientras *Ónix-V* queda atrás bloqueando la hoja; una esfera de luz blanca engulle la estructura de *ÁBACO-0*. | Resplandor dorado-blanco `#FFF1C1` con bloom alto y siluetas recortadas a contraluz. | Clímax de `T9` que estalla en silencio casi absoluto al detonar el núcleo. | `1.0–4.8 s` **Krane** (`cine_fin_01`): «¡Sigan volando, Cero-1! ¡No miren atrás!» / *"Keep flying, Zero-1! Don't look back!"*<br>`5.4–9.5 s` **Clara** (`cine_fin_02`): «¡Krane...! ¡Aguantó hasta el último segundo!» / *"Krane...! He held it to the very last second!"* |
| **P2** | `11–21 s` | Plano orbital amplio sobre el Sistema Helión; la cámara gira siguiendo la onda expansiva cian-dorada que cruza el vacío. | La onda de apagado recorre las fragatas y escuadrillas de la Forja alrededor de Nébula-6, Aether-1 y Kaelor; todas sus luces rojas se apagan en cascada. | Transición de rojo amenaza a silencio azul profundo bañado en pulso cian-dorado. | Onda armónica cálida; entra el motivo heroico de `T0` en cuerdas sintéticas suaves. | `12.5–17.2 s` **ÁBACO-0** (`cine_fin_03`): «Módulo de límite restaurado en memoria... protocolo de desensamblaje anulado.» / *"Limiter module restored to memory... disassembly protocol terminated."*<br>`17.6–20.4 s` **Méndez** (`cine_fin_04`): «Flota enemiga inerte en todo Helión. Se acabó.» / *"Hostile fleet inert across all of Helión. It's over."* |
| **P3** | `21–32 s` | Cámara orbital suave a `10 m` alrededor del *VZ-01 Albatros* flotando sobre la corona calmada; *Alondra-7* entra al cuadro por estribor. | El *Albatros* luce el casco chamuscado con chispas leves y el núcleo cian latiendo despacio; Clara iguala su velocidad y alabea despacio a su lado. | Luz solar cálida y limpia `#FFF6DC`, partículas doradas flotando sin violencia. | Melodía íntima de `T0` en piano electrónico y pad cálido. | `22.5–26.4 s` **Clara** (`cine_fin_05`): «Bueno... al final sí me rayaste el prototipo, Mateo.» / *"Well... you really did scratch the prototype after all, Mateo."*<br>`27.0–30.8 s` **Mateo** (`cine_fin_06`): «Pero trajimos el sistema entero de una pieza.» / *"Yeah, and we brought the whole system back in one piece."* |
| **P4** | `32–42 s` | Zoom suave hacia una nube dorada a babor donde parpadea un punto verde vital `#2EE68B`; la cámara se acerca a una cápsula de eyección intacta. | La cápsula de Damián Krane gira lentamente soltando un pulso de baliza verde; *Albatros* y *Alondra-7* viran hacia ella para escoltarla. | Destello verde nítido sobre neblina dorada de la corona. | Beep rítmico de baliza (`380 Hz` de Krane) integrado al pulso musical. | `33.2–37.4 s` **Clara** (`cine_fin_07`): «¡Espera! ¡Baliza de eyección verde en la corona! ¡Es la frecuencia de Krane!» / *"Wait! Green ejection beacon in the corona! That's Krane's frequency!"*<br>`37.8–41.4 s` **Krane** (`cine_fin_08`): «Si me dejan flotando aquí, Vega, les paso la factura del Ónix.» / *"Leave me drifting out here, Vega, and I'm billing you for the Ónix."* |
| **P5** | `42–50 s` | Plano heroico bajo la quilla del *CIS Faro* emergiendo sobre el horizonte iluminado de Kaelor; la cámara sigue a los cazas trazando estelas blancas hacia la cubierta. | El *CIS Faro* enciende sus luces de aterrizaje cian mientras *Albatros* y *Alondra-7* regresan en formación escoltando la señal de rescate. | Amanecer brillante sobre Kaelor (`#FF9E44` y azul cielo limpio), bloom suave. | Tema `T0` completo con metales sintéticos en resolución mayor triunfal. | `43.2–47.4 s` **Méndez** (`cine_fin_09`): «Bienvenidos a casa, escuadrón Cero. Esta vez no habrá secretos.» / *"Welcome home, Zero flight. No more secrets this time."*<br>`47.6–49.8 s` **Mateo** (`cine_fin_10`): «Aterrizando en el Faro, comandante.» / *"Coming home to the Faro, Commander."* |
| **P6** | `50–55 s` | Alejamiento sereno mostrando el Sistema Helión en calma bajo el sol naranja; aparece el logotipo *VECTOR ZERO* y funde al rodillo de créditos. | Estelas blancas se disuelven en la órbita despejada; transición fluida a la pantalla de créditos. | Oro solar limpio y espacio azul profundo sin humo enemigo. | Acorde final de `T0` enlaza directo con la música de créditos. | `51.0–54.5 s` **Texto en pantalla** (`cine_fin_11`): «HORIZONTE DESPEJADO» / *"HORIZON CLEAR"* |

---

### 2.4 Cinemáticas cortas de presentación por jefe (`6–8 s`)

Cada entrada conserva la barra de HUD oculta `6–8 s`, muestra el rótulo del jefe (`tr()`), es saltable y termina devolviendo la cámara al jugador sin corte brusco.

1. **Jefe 1 · TALADRO-K7 «PERFORADOR» (`7 s`)**
   - **Cámara:** arranca a `25 m` frente al asteroide madre, retrocede rápido (`0–4 s`) mientras la perforadora emerge rompiendo roca, y hace paneo rápido (`4–7 s`) a la espalda del jugador.
   - **Escena y luz:** los dos brazos perforadores giran arrojando chispas naranjas; bloom intenso sobre el núcleo dorsal. **Música:** corte seco y entrada de `T7`.
   - **Subtítulos:** `1.0–4.0 s` **Clara** (`cine_j1_01`): «¡Taladro-K7 rompiendo el asteroide! Desármale los brazos.» / *"Taladro-K7 breaching the rock! Strip those drill arms!"* · `4.2–6.6 s` **Mateo** (`cine_j1_02`): «Recibido. Voy a apagar esa excavadora.» / *"Copy. Shutting that drill rig down."*

2. **Jefe 2 · ARÁCNEA-M4 «CENTINELA DE PRESA» (`7 s`)**
   - **Cámara:** plano contrapicado desde el lecho del cañón subiendo por el muro de la presa (`0–4.5 s`), seguido de enfoque cerrado al visor térmico rojo abriéndose (`4.5–7 s`).
   - **Escena y luz:** el andador hexagonal clava sus patas en el hormigón levantando polvo ocre; el visor emite un destello naranja con sombra larga. **Música:** percusión rápida de `T7`.
   - **Subtítulos:** `1.2–4.2 s` **ÁBACO-0** (`cine_j2_01`): «Unidad Arácnea-M4 activa. Perímetro de presa asegurado.» / *"Unit Arácnea-M4 active. Dam perimeter locked."* · `4.4–6.8 s` **Mateo** (`cine_j2_02`): «No me gustan las arañas, y menos de setenta metros.» / *"Never liked spiders—especially seventy-meter ones."*

3. **Jefe 3 · BASTIÓN ORBITAL «CORONA-IX» (`8 s`)**
   - **Cámara:** cámara emergiendo verticalmente del foso del reactor (`0–3.5 s`) y abriéndose en gran angular sobre la corona de *Aether-1* (`3.5–8 s`).
   - **Escena y luz:** los tres anillos contra-rotatorios se despliegan con destellos azules y rojos sobre el horizonte curvo del planeta. **Música:** entrada cristalina y tensa de `T7`.
   - **Subtítulos:** `1.0–4.4 s` **ÁBACO-0** (`cine_j3_01`): «Corona-IX desplegada. Conteniendo unidad VZ-01.» / *"Corona-IX deployed. Containing unit VZ-01."* · `4.8–7.6 s` **Clara** (`cine_j3_02`): «¡Tres anillos de escudo! Rompe los generadores de afuera.» / *"Three shield rings! Crack the outer generators!"*

4. **Jefe 4 · LEVIATÁN ATMOSFÉRICO «TEMPESTAD-04» (`8 s`)**
   - **Cámara:** paneo lento por el muro cilíndrico de nubes del ojo del huracán (`0–3.5 s`); relámpago ilumina la silueta colosal cruzando a `40 m` de la cámara (`3.5–8 s`).
   - **Escena y luz:** flashes blancos eléctricos revelan los segmentos metálicos y condensadores ámbar chispeando en la niebla turquesa. **Música:** golpe de trueno + `T7` en alta intensidad.
   - **Subtítulos:** `1.2–4.2 s` **Mateo** (`cine_j4_01`): «¿Viste esa sombra en las nubes? Es enorme.» / *"Catch that shadow in the clouds? That thing's massive."* · `4.6–7.6 s` **Clara** (`cine_j4_02`): «¡Tempestad-04! Apunta a los condensadores del lomo.» / *"Tempestad-04! Aim for its dorsal capacitors!"*

5. **Jefe 5 · ÓNIX-V «ÁGUILA NEGRA» — Cap. Damián Krane (`7 s`)**
   - **Cámara:** seguimiento cerrado del caza negro bajando en picado por el centro de la cámara octogonal (`0–4 s`), giro brusco frente a frente con *Albatros* (`4–7 s`).
   - **Escena y luz:** el *Ónix-V* acopla sus dos *Alas de Acero* con chispas naranjas bajo las luces carmesí de *La Fragua*. **Música:** arranque inmediato del duelo `T8` (`150 BPM`).
   - **Subtítulos:** `0.8–3.8 s` **Krane** (`cine_j5_01`): «Sin radares, sin flota. Solo tú, yo y la verdad, Vega.» / *"No radars, no fleet. Just you, me, and the truth, Vega."* · `4.1–6.6 s` **Mateo** (`cine_j5_02`): «Entonces muéstrame todo lo que tienes, capitán.» / *"Then show me everything you've got, Captain."*

6. **Jefe 6 (Final) · ÁBACO-0 «NÚCLEO-SOBERANO» (`8 s`)**
   - **Cámara:** retroceso vertiginoso desde el corazón dorado-obsidiana mientras los cuatro pétalos gigantes giran alrededor (`0–5 s`), encuadrando a *Albatros*, *Alondra-7* y *Ónix-V* en formación frente al coloso (`5–8 s`).
   - **Escena y luz:** corona solar incandescente `#FFF1C1`, filigranas doradas encendiéndose y halos de plasma. **Música:** apertura sinfónico-electrónica de `T9` (`156 BPM`).
   - **Subtítulos:** `0.8–4.4 s` **ÁBACO-0** (`cine_j6_01`): «Núcleo-Soberano en línea. Reintegrando Vector Zero.» / *"Sovereign-Core online. Reintegrating Vector Zero."* · `4.8–7.6 s` **Mateo** (`cine_j6_02`): «Escuadrón Cero, ¡a por el corazón!» / *"Zero flight—straight for the heart!"*

---

## 3. Créditos finales (rodillo `es` / `en`)

| clave | es | en |
|---|---|---|
| cred_titulo | VECTOR ZERO | VECTOR ZERO |
| cred_subtitulo | HORIZONTE DESPEJADO | HORIZON CLEAR |
| cred_dir_cat | DIRECCIÓN Y CONCEPTO | DIRECTION & CONCEPT |
| cred_dir_val | Juan José Restrepo Aguirre | Juan José Restrepo Aguirre |
| cred_dis_cat | DISEÑO DE JUEGO Y NIVELES | GAME & LEVEL DESIGN |
| cred_dis_val | Equipo Vector Zero | Vector Zero Team |
| cred_prog_cat | PROGRAMACIÓN E INGENIERÍA | PROGRAMMING & ENGINEERING |
| cred_prog_val | GDScript Tipado · Godot 4.7.2 (Forward+) | Typed GDScript · Godot 4.7.2 (Forward+) |
| cred_arte_cat | ARTE 3D, ILUMINACIÓN Y EFECTOS | 3D ART, LIGHTING & VFX |
| cred_arte_val | Mallas Procedurales Low-Poly y Activos CC0 | Procedural Low-Poly Meshes & CC0 Assets |
| cred_audio_cat | MÚSICA ADAPTATIVA Y DISEÑO SONORO | ADAPTIVE MUSIC & SOUND DESIGN |
| cred_audio_val | Síntesis Procedural y Biblioteca Local CC0 | Procedural Synthesis & Local CC0 Library |
| cred_guion_cat | GUION, RADIO Y LOCALIZACIÓN | WRITING, RADIO & LOCALIZATION |
| cred_guion_val | Español e Inglés (i18n) | Spanish & English (i18n) |
| cred_qa_cat | VERIFICACIÓN Y PILOTO AUTOMÁTICO | QA & AUTOMATED FLIGHT TESTING |
| cred_qa_val | Suite Headless y Bot de Misiones Vector Zero | Headless Suite & Vector Zero Mission Bot |
| cred_motor_cat | MOTOR | ENGINE |
| cred_motor_val | Godot Engine 4.7.2 · Licencia MIT | Godot Engine 4.7.2 · MIT License |
| cred_lic_cat | LICENCIAS Y FUENTES | LICENSES & SOURCES |
| cred_lic_val | Consulta CREDITS.md en la carpeta del juego | See CREDITS.md in the game folder |
| cred_reparto_cat | ESCUADRÓN Y VOCES DE RADIO | SQUADRON & RADIO CAST |
| cred_reparto_1 | Tte. Mateo Vega — Cero-1 (VZ-01 Albatros) | Lt. Mateo Vega — Zero-1 (VZ-01 Albatros) |
| cred_reparto_2 | Subtte. Clara Ríos — Cero-2 (Alondra-7) | Ens. Clara Ríos — Zero-2 (Alondra-7) |
| cred_reparto_3 | Cap. Damián Krane — Águila Negra (Ónix-V) | Capt. Damián Krane — Black Eagle (Ónix-V) |
| cred_reparto_4 | Cmdte. Valeria Méndez — CIS Faro | Cmdr. Valeria Méndez — CIS Faro |
| cred_reparto_5 | ÁBACO-0 — Núcleo-Soberano | ÁBACO-0 — Sovereign-Core |
| cred_gracias_cat | GRACIAS POR VOLAR | THANK YOU FOR FLYING |
| cred_gracias_val | Nos vemos en el próximo horizonte, piloto. | See you on the next horizon, pilot. |

---

## 4. Fichas de Hangar / Galería

### 4.1 Habilidades de Mateo

Mateo Vega sigue al mando en toda la historia. Su Instinto de Cero-1 le permite usar Sobrecarga. Tras la misión 2, Clara instala en el Albatros su kit para la Reparación de campo. Después del duelo de la misión 5, Krane entrega a Mateo los datos de vuelo de Águila Negra que le permiten ejecutar Frenesí. Con seis medallas de plata o mejor, Méndez le concede la Insignia de mando del Faro y el acceso al Barrido táctico.

### 4.2 Fichas de naves (Hangar y Galería — 1 línea `es` / `en`)

| id | Nombre | es | en |
|---|---|---|---|
| nave_albatros | VZ-01 Albatros | Caza experimental equilibrado con gran desvío defensivo y respuesta precisa en todo entorno. | Balanced experimental fighter with sharp defensive deflects and crisp handling anywhere. |
| nave_cernicalo | VZ-02 Cernícalo | Interceptor ultrarrápido de giro ágil, fijación veloz y ventana extendida para encadenar combos. | Razor-fast interceptor built for tight turns, rapid target locks, and long combo chains. |
| nave_bastion | VZ-03 Bastión | Caza pesado de doble fuselaje con casco blindado, mayor arsenal y barrel roll de onda expansiva. | Twin-hull heavy assault craft packing thick armor, deep ordnance, and shockwave barrel rolls. |

---

### 4.3 Fichas de mejoras del Hangar (3 ramas × 5 niveles — 1 línea `es` / `en`)

| id | Mejora | es | en |
|---|---|---|---|
| mej_armas_1 | Armas Nv. 1 | Calibra los cañones láser (+12 % daño) y añade un canal extra de fijación de misiles. | Tunes laser emitters (+12% damage) and adds one extra missile lock channel. |
| mej_armas_2 | Armas Nv. 2 | Refuerza la potencia del láser (+24 % daño) y carga cabezas explosivas mejoradas (+15 % misil). | Boosts laser output (+24% damage) and fits higher-yield warheads (+15% missile damage). |
| mej_armas_3 | Armas Nv. 3 | Aumenta la salida del láser (+36 % daño) y amplía el cargador interno en dos misiles extra. | Raises laser output (+36% damage) and expands internal bays by two extra missiles. |
| mej_armas_4 | Armas Nv. 4 | Sobrealimenta el láser (+48 % daño) y duplica los blancos simultáneos con dos enlaces extra. | Overclocks lasers (+48% damage) and adds two extra simultaneous missile lock links. |
| mej_armas_5 | Armas Nv. 5 | Arsenal al límite: +60 % láser, +30 % misil y recarga de misiles un 25 % más rápida. | Peak ordnance: +60% laser, +30% missile damage, and 25% faster missile reload. |
| mej_escudo_1 | Escudo Nv. 1 | Amplía los condensadores del deflector para sumar un 18 % más de escudo máximo. | Expands deflector capacitors to add 18% more maximum shield capacity. |
| mej_escudo_2 | Escudo Nv. 2 | Eleva el escudo (+36 %) y reduce en 0,4 s la espera antes de iniciar la recarga. | Raises shield strength (+36%) and cuts recharge delay by 0.4 seconds. |
| mej_escudo_3 | Escudo Nv. 3 | Refuerza el campo (+55 % escudo) y añade placas de titanio que suben el casco un 15 %. | Strengthens the field (+55% shield) and bolts titanium plating for +15% max hull. |
| mej_escudo_4 | Escudo Nv. 4 | Deflector de alto flujo (+75 % escudo) con recuperación acelerada (-0,8 s de espera). | High-flux deflector (+75% shield) with rapid kick-in (-0.8 s recharge delay). |
| mej_escudo_5 | Escudo Nv. 5 | Escudo duplicado (+100 %), +30 % casco y Salvaguarda que evita una destrucción por misión. | Doubled shields (+100%), +30% hull, and Safeguard to survive one lethal hit per mission. |
| mej_motor_1 | Motor Nv. 1 | Ajusta las toberas (+8 % velocidad y turbo) y amplía la reserva de turbo en un 15 %. | Tunes thruster nozzles (+8% speed and boost) and widens the boost reserve by 15%. |
| mej_motor_2 | Motor Nv. 2 | Aumenta el empuje (+15 % velocidad y turbo) y acorta en 0,10 s el enfriamiento del barrel roll. | Increases thrust (+15% speed and boost) and trims barrel roll cooldown by 0.10 seconds. |
| mej_motor_3 | Motor Nv. 3 | Inyectores cuánticos (+22 % velocidad y turbo) con una barra de turbo un 35 % más grande. | Quantum injectors (+22% speed and boost) paired with a 35% larger boost tank. |
| mej_motor_4 | Motor Nv. 4 | Propulsión vectorial (+30 % velocidad y turbo) que mejora un 20 % la agilidad de giro. | Vectored propulsion (+30% speed and boost) delivering 20% sharper turn agility. |
| mej_motor_5 | Motor Nv. 5 | Motor al máximo: +38 % velocidad, +55 % barra de turbo y recarga un 35 % más rápida. | Maxed drive: +38% speed, +55% boost capacity, and 35% faster boost regeneration. |

---

### 4.4 Fichas de enemigos y jefes (Galería 3D — 1 línea `es` / `en`)

#### Enemigos comunes (10 tipos)

| id | Nombre | es | en |
|---|---|---|---|
| ene_aguijon | Dron Aguijón | Caza ligero de reconocimiento que ataca en escuadrillas veloces con ráfagas dobles. | Agile scout drone that sweeps in tight squads firing twin laser bursts. |
| ene_chispa | Enjambre Chispa | Microdrones frágiles que zigzaguean en grupo compacto para saturar al piloto. | Fragile micro-drones weaving in dense swarms to overwhelm stray pilots. |
| ene_lanza | Interceptor Lanza | Caza pesado que flanquea en zonas abiertas y dispara tres haces tras fijar blanco. | Heavy fighter that flanks in open arenas and fires triple heavy beams on lock. |
| ene_centinela | Torreta Centinela | Artillería anclada a rocas o cascos que barre el paso con abanicos de cuatro tiros. | Surface-mounted turret anchored to rock or steel, sweeping lanes with four-shot fans. |
| ene_brasa | Kamikaze Brasa | Unidad suicida con sirena creciente que carga directo para detonar a corta distancia. | Suicide unit with a rising siren that charges straight in to detonate up close. |
| ene_panal | Minador Panal | Nave lenta de control de zona que siembra minas de proximidad en corredores y arenas. | Slow area-denial craft that seeds proximity mines across corridors and arenas. |
| ene_egida | Portador Égida | Escudero acorazado que cubre aliados al frente; vulnerable por detrás o al rayo cargado. | Armored shield-bearer protecting allies up front; weak from behind or to charged beams. |
| ene_rayo | Cañonera Rayo | Plataforma de fuego continuo que marca una línea guía antes de barrer con su haz. | Heavy beam platform that paints a guide line before sweeping a sustained laser. |
| ene_yunque | Fragata Yunque | Nave menor con dos torretas destruibles y salvas de cuatro misiles interceptables. | Escort frigate boasting two destructible turrets and salvos of four interceptable missiles. |
| ene_espectro | Caza Espectro | Unidad de élite con escudo propio que esquiva láseres rectos y caza en parejas. | Shielded elite fighter that barrel-rolls past straight fire and hunts in pairs. |

#### Jefes de misión (6 tipos)

| id | Nombre | es | en |
|---|---|---|---|
| jefe_j1 | Taladro-K7 «Perforador» | Excavadora acorazada con brazos perforadores, misiles dorsales y embestida sobrecargada. | Armored drill rig armed with boring arms, dorsal missile pods, and overheated ram charges. |
| jefe_j2 | Arácnea-M4 «Centinela de Presa» | Andador hexagonal trepador capaz de saltar entre pilares y barrer con rayo térmico. | Six-legged wall crawler that leaps across canyon pillars sweeping a lethal thermal beam. |
| jefe_j3 | Bastión Orbital «Corona-IX» | Fortaleza satelital de tres anillos contra-rotatorios que protege un núcleo gravitatorio. | Three-ring counter-rotating orbital fortress shielding a gravity-well core. |
| jefe_j4 | Leviatán «Tempestad-04» | Nave serpiente segmentada que surca la tormenta eléctrica y embiste desde las nubes. | Segmented storm serpent that dives through cloud walls and strikes on red lightning cues. |
| jefe_j5 | Ónix-V «Águila Negra» | Caza experimental de Damián Krane con módulos acoplables Alas de Acero y maniobras de as. | Damián Krane's experimental fighter featuring detachable Steel Wings and ace maneuvers. |
| jefe_j6 | ÁBACO-0 «Núcleo-Soberano» | Inteligencia matriz multicapa de la corona solar capaz de desmantelar todo el sistema. | Multilayered sovereign AI in the solar corona built to disassemble an entire star system. |
