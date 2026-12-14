# VECTOR ZERO — Documento de Diseño de Juego (GDD)

**Versión:** 1.0 (Fase 0)  
**Motor y plataforma:** Godot 4.7.2 · GDScript tipado · 3D Forward+ · Windows 11 (`.exe` sin internet)  
**Género:** Acción espacial arcade en tercera persona (tramos sobre raíl con bifurcaciones + arenas abiertas 360° + jefes multiparte)  
**Duración objetivo:** 60–90 minutos de campaña (6 misiones de 10–15 min) + alta rejugabilidad (medallas, 3 dificultades, Modo Arcade y Modo Vuelo Libre)  
**Idiomas:** Español por defecto (`es`) e inglés (`en`) mediante `i18n/textos.csv` y `tr("CLAVE")`.

---

## 1. Pilares y bucle de juego

### 1.1 Los 5 pilares
1. **Velocidad siempre legible:** acción a 60 fps con siluetas low-poly limpias, códigos de color universales y avisos claros antes de cada ataque enemigo.
2. **Dirección con libertad real:** los tramos sobre raíl garantizan ritmo cinematográfico con bifurcaciones, mientras cada misión se abre en una gran zona 360° llena de túneles, secretos y rescates.
3. **Combate táctil de riesgo y recompensa:** encadenar derribos, desviar proyectiles con el barrel roll en el momento exacto y soltar salvas de misiles fijados multiplica el puntaje y el ritmo.
4. **Respuesta audiovisual total:** cada disparo, giro, impacto, apertura de contenedor o cambio de fase tiene animación, partículas, destello de luz y efecto sonoro (sin añadir complejidad innecesaria).
5. **Progresión clara y rejugable:** campaña sin relleno con hangar táctico, 3 naves con estilos propios, Modo Arcade clásico con récords locales y Modo Vuelo Libre para exprimir cada mapa.

### 1.2 Bucles de juego
- **Bucle de 30 segundos (combate):** identificar amenaza por color y aviso → fijar blancos mientras se dispara láser → esquivar o hacer barrel roll defensivo (desvío perfecto si coincide) → soltar salva de misiles → encadenar bajas dentro de la ventana de combo → recoger núcleos de sobrecarga o escudos soltados.
- **Bucle de misión (10–15 min):** lanzamiento por tramo guiado (con bifurcación de ruta) → llegada sin cortes a la **Zona Abierta Grande** (cumplir objetivo principal + explorar secretos, 5 Núcleos de Datos, objetivo opcional y rescate aliado) → tramo de aceleración o clímax → batalla contra **Jefe de 3 fases** con partes destruibles → pantalla de medallas, créditos y desbloqueos.
- **Bucle de campaña (60–90 min):** completar misión → invertir créditos en el **Hangar** (3 ramas × 5 niveles) o cambiar de nave → desbloquear esa zona en **Modo Vuelo Libre** → avanzar a la siguiente misión → al terminar, desbloquear rejugabilidad en **Difícil**, **Pesadilla**, **Modo Arcade** y galería completa.

---

## 2. Controles, modelo de vuelo y cámara

### 2.1 Esquema de controles (remapeable)
Todas las acciones se leen a través de `ControlFuente` (jugador o bot en pruebas), nunca con `Input` directo desde la nave. Incluye ajuste de sensibilidad (`0.2` a `2.5`, por defecto `1.0`), inversión del eje Y independiente para ratón y mando, y zona muerta configurable (`0.05` a `0.30`, por defecto `0.12`).

| Acción | Teclado + Ratón | Mando (Xbox / genérico) | Notas |
|---|---|---|---|
| Mover nave (X/Y) | `W A S D` o Flechas | Stick izquierdo | En 360° controla cabeceo y guiñada |
| Apuntar retícula fina | Movimiento del ratón | Stick derecho (opcional) / autoasistido suave | Retícula proyectada a `45 m` y `110 m` |
| Láser principal | Clic izquierdo (mantener) | `RT` o `A` | Ráfaga automática continua |
| Fijación múltiple / Tiro cargado | Clic derecho (mantener y soltar) | `LT` o `X` | Con blancos: misiles; sin blancos (`≥0.75 s`): rayo perforante |
| Barrel Roll (tonel) | `Espacio` o doble toque `A/D` | `B` / Círculo | Hacia el lado de movimiento (o derecha por defecto) |
| Inclinar (roll) | — | `D-Pad Izquierda` / `D-Pad Derecha` | Alabeo manual |
| Bengalas (contramedidas) | `F` | `LB` / `L1` | Desvían misiles entrantes; 4 cargas con recarga sola |
| Turbo (Boost) | `Shift Izq.` (mantener) | `Y` / Triángulo | Consume barra de turbo |
| Freno aéreo | `Ctrl Izq.` o `C` | Mantener `B` (en corredor) / `L2` suave | Reduce velocidad para maniobras finas |
| Vuelta en U (180°) | `Q` | `D-Pad Abajo` | Solo en arenas abiertas y Vuelo Libre |
| Bomba de Pulso EMP | `E` o clic central | `D-Pad Arriba` o `R3` | Pulsar de nuevo en vuelo para detonación manual |
| Habilidad | `X` | Pulsar `L3` (`LS`) | Sobrecarga, Reparación de campo, Frenesí o Barrido táctico según la habilidad equipada; con enfriamiento. En el HUD, la ranura muestra el botón y "LISTA". El bot la activa automáticamente |
| Vista trasera (mantener) | `V` | `RB` / `R1` | La cámara mira atrás suavemente; los controles siguen relativos a la nave |
| Pausa / Mapa táctico | `Esc` / `M` | `Start` / `Select` | Pausa detiene simulación y audio de combate |

### 2.2 Modelo de vuelo arcade
Los valores base corresponden a la nave inicial (**VZ-01 Albatros**) y viven en `src/datos/vuelo.gd`.

- **Modo Corredor (sobre raíl / `Path3D`):**
  - La cámara y un pivote guía avanzan por el `Path3D` a `48 m/s` base.
  - La nave se desplaza libremente dentro de una sección transversal de `±18 m` en X y `±11 m` en Y (con amortiguación suave en los bordes para evitar rebotes bruscos).
  - **Turbo:** sube el avance a `82 m/s` (duración máxima continua `2.4 s`; consumo `41.7 %/s`; espera antes de recargar `0.8 s`; recarga `22 %/s`).
  - **Freno aéreo:** baja el avance a `24 m/s` (consumo `30 %/s` de la misma barra).
  - **Alabeo visual (bank):** hasta `38°` en desplazamientos laterales; inclinación vertical hasta `24°`.
  - **Bifurcaciones:** al llegar a un punto de desvío (`150 m` antes aparece un indicador direccional amarillo y un aviso de Clara), volar por la mitad izquierda o derecha (o atravesar una compuerta destruida) cambia sin corte a la spline alternativa.

- **Modo Arena Abierta y Vuelo Libre (360°):**
  - Vuelo libre completo en volúmenes de `1000×1000×350 m` hasta `1600×1600×600 m` (borde blando de retorno automático al salir `60 m` del perímetro).
  - Velocidad crucero `52 m/s`; turbo `95 m/s`; freno `18 m/s`; velocidad angular base `95°/s` en cabeceo y guiñada; auto-nivelación suave de horizonte (`1.8 s` sin entrada, desactivable en opciones).
  - **Vuelta en U (giro Immelmann):** maniobra automatizada de `0.85 s` que realiza medio rizo y medio tonel para invertir `180°` la orientación. Cuesta `35 %` de barra de turbo, cooldown `1.8 s`, otorga `0.30 s` de invulnerabilidad contra proyectiles en el arranque.

- **Barrel Roll (tonel defensivo):**
  - Duración total `0.48 s` (giro de `360°` sobre eje Z), desplazamiento lateral rápido de `6.5 m`, cooldown `0.65 s`, coste `0 %` de barra.
  - **Invulnerabilidad (`i-frames`):** durante los primeros `0.36 s` la nave ignora daño de balas y proyectiles láser (no bloquea colisiones con terreno, explosiones de minas ni rayos continuos de jefes).
  - **Desvío perfecto:** si un proyectil impacta durante los primeros `0.16 s`, rebota en un cono frontal de `±25°` hacia su origen con `60 %` de daño reflejado, añade `+2` al combo, emite chispas doradas y un sonido metálico agudo.

### 2.3 Cámara de persecución y respuesta visual
- **Seguimiento amortiguado:** brazo elástico (`rigidez 10.5`, `amortiguación 0.85`). Posición relativa en corredor: `9.5 m` atrás, `2.4 m` arriba (desplaza `35 %` de la posición lateral de la nave para conservar vista limpia del corredor). En arena 360°: `11.0 m` atrás, `2.8 m` arriba.
- **FOV dinámico:** `68°` normal → `82°` en turbo → `60°` en freno (interpolación `6.0/s`).
- **Temblor de cámara:** sistema de trauma (`intensidad = trauma²`, decaimiento `2.2/s`), máximo `0.45 m` de traslación y `3.5°` de rotación.
- **Motion blur leve:** solo se activa por encima de `70 m/s` (turbo o escape final), con interruptor en opciones gráficas.

### 2.4 Feedback obligatorio por acción
| Acción | Animación | Partículas | Luz | Sonido |
|---|---|---|---|---|
| Disparo láser | Retroceso de cañones (`0.06 s`) | Destello en bocacha (`6` partículas) | Luz puntual cian `0.05 s` | Pulso agudo con variación de tono `±6 %` |
| Fijación de blanco | Retícula gira y se contrae | Ninguna (UI 3D limpia) | Brillo amarillo en marcador | "Lock" ascendente por cada blanco fijado |
| Salva de misiles | Apertura de compuertas alares | Estelas de humo + chispas | Destello ámbar `0.10 s` | Silbido escalonado (`0.06 s` entre misiles) |
| Barrel Roll | Rotación `360°` + estela espiral | Aro de aire/chispas en puntas de ala | Pulso cian breve (dorado si desvía) | Barrido aerodinámico + timbre si desvía |
| Turbo / Freno | Alas se repliegan / abren aerofrenos | Chorro alargado + líneas de velocidad | Intensidad motor `×2.2` | Turbina grave ascendente / silbido neumático |
| Impacto en escudo | Parpadeo de malla hexagonal | Ondas azules en punto de impacto | Destello azul `0.12 s` | Golpe cristalino resonante |
| Impacto en casco | Sacudida de nave + humo leve | Chispas naranjas + fragmentos | Destello rojo en borde HUD | Crujido metálico + alarma breve |

---

## 3. Armas, daño y sistema de combos

Todo daño del juego se resuelve exclusivamente mediante `Salud.recibir(golpe)` (estructura con `cantidad`, `tipo`, `origen`, `posicion`, `perforante`).

### 3.1 Arsenal principal y secundario
| Arma | Daño base | Cadencia / Recarga | Velocidad / Alcance | Mecánica clave |
|---|---|---|---|---|
| **Láser Gemelo (Nv. Base)** | `14 × 2` (`28`/ráfaga) | `6.5` disp/s (`182 DPS`) | `240 m/s` / `260 m` | Arma primaria infinita; escala con mejoras del hangar |
| **Láser Reforzado (Recogible A)** | `18 × 2` (`36`/ráfaga) | `6.5` disp/s (`234 DPS`) | `250 m/s` / `275 m` | Haces más anchos (`+25 %` hitbox); se pierde si baja el casco |
| **Hiperplasma Triple (Recogible B)** | `15.5 × 3` (`46.5`/ráfaga) | `6.5` disp/s (`302 DPS`) | `260 m/s` / `290 m` | 3 haces paralelos cian-blanco; baja a Nv. A al recibir daño al casco |
| **Rayo Perforante Cargado** | `95` directo | Carga `0.75 s` (sin blancos fijados) | `320 m/s` / `300 m` | Ancho `1.8 m`; atraviesa enemigos en línea y rompe escudos frontales |
| **Misiles con Fijación** | `55` impacto + `25` área (`r=9 m`) | Fija `1` blanco cada `0.20 s`; recarga `1.6 s`/misil | `155 m/s` · giro `210°/s` | Fija `4–8` blancos simultáneos (puede repetir blancos en jefes) |
| **Bomba de Pulso EMP** | `160` enemigos (`90` partes jefe) | Capacidad `2–4` cargas · CD `4.0 s` | `95 m/s` · radio `38 m` | Borra proyectiles enemigos en el radio y aturde torretas `2.5 s` |

### 3.2 Recogibles en misión
- **Núcleo de Sobrecarga (icono azul eléctrico):** sube el láser un escalón temporal (Base → A → B). Si ya está en B, otorga `+500` pts y recarga el escudo `35 %`.
- **Célula de Reparación (icono verde):** restaura `+30 HP` de casco y `+50` de escudo.
- **Carga EMP (icono amarillo hexagonal):** añade `+1` Bomba de Pulso EMP (si está lleno, `+600` pts).

### 3.3 Sistema de combos
- Destruir cualquier enemigo o parte destructible suma `+1` a la cadena y reinicia el temporizador: `4.5 s` en tramos guiados, `6.0 s` en arenas abiertas.
- Un **desvío perfecto** con barrel roll suma `+2` a la cadena y renueva el temporizador.
- **Escalones de multiplicador:**
  - `1–2` bajas: **`×1.0`**
  - `3–5` bajas: **`×1.5`**
  - `6–9` bajas: **`×2.0`**
  - `10–14` bajas: **`×3.0`**
  - `15–21` bajas: **`×4.0`**
  - `22+` bajas: **`×5.0` (Estado SOBRECARGA):** estelas doradas, `+10 %` cadencia de disparo y capa musical C activa.
- **Penalización:** si se acaba el tiempo la cadena vuelve a `0`. Recibir daño al **casco** divide la cadena a la mitad; perder solo escudo acorta `1.5 s` el temporizador actual sin romper la cadena.

---

## 4. Las 3 naves jugables

Las 3 naves comparten el control base pero cambian radicalmente la sensación en vuelo y la estrategia. Todas las estadísticas se definen en `src/datos/naves.gd`.

| Estadística | VZ-01 Albatros | VZ-02 Cernícalo | VZ-03 Bastión |
|---|---|---|---|
| **Rol / Estilo** | Equilibrada multipropósito | Interceptor veloz de combos | Caza pesado de asalto |
| **Silueta** | Alas en flecha media, doble motor | Alas finas invertidas, fuselaje aguja | Doble fuselaje acorazado, toberas anchas |
| **Casco (HP)** | `100` | `75` | `145` |
| **Escudo (HP)** | `100` (`14/s` tras `3.5 s`) | `80` (`20/s` tras `2.4 s`) | `150` (`12/s` tras `4.2 s`) |
| **Crucero / Turbo (arena)** | `52 / 95 m/s` | `62 / 114 m/s` | `44 / 80 m/s` |
| **Agilidad de giro** | `95°/s` | `128°/s` | `74°/s` |
| **Láser base (daño × cad.)** | `14×2` a `6.5/s` (`182 DPS`) | `12×2` a `8.0/s` (`192 DPS`) | `20×2` a `5.5/s` (`220 DPS`) |
| **Blancos fijables / Cargador** | `4` blancos / `6` misiles | `6` blancos / `8` misiles | `8` blancos / `10` misiles |
| **Bombas EMP máx.** | `3` | `2` | `4` |
| **Rasgo único** | Desvío perfecto devuelve `75 %` daño | Ventana de combo `+1.2 s` y fijación `25 %` más rápida | Barrel roll emite onda corta (`r=12 m`, `25` daño) |
| **Cómo se desbloquea** | Disponible desde el inicio | Completar Misión 3 **o** lograr `3` medallas de Plata | Completar campaña en Normal **o** recoger `18` Núcleos de Datos |

---

## 5. Mejoras del hangar y economía

Las mejoras se compran en el **Hangar** entre misiones y se aplican a las 3 naves (en Modo Arcade se desactivan). Datos en `src/datos/mejoras.gd`.

**Mateo Vega (Cero-1) pilota durante toda la campaña.** En Habilidades se equipa una ficha con un rasgo pasivo y una acción. Instinto de Cero-1 viene de serie. Las otras se pueden comprar con créditos o desbloquear jugando: Kit de campo de Clara tras la misión 2, Maniobras Águila Negra tras la misión 5 e Insignia de mando del Faro con seis medallas de plata o mejor. Los precios y desbloqueos se definen en `src/datos/pilotos.gd`.

### 5.1 Las 3 ramas × 5 niveles
**Costes por nivel (idénticos por rama):** Nv.1 `350` · Nv.2 `650` · Nv.3 `1.100` · Nv.4 `1.700` · Nv.5 `2.500` créditos.  
**Coste por rama completa:** `6.300` créditos. **Total 15 mejoras (100 %):** `18.900` créditos.

| Nivel | Coste | Rama Armas | Rama Escudo | Rama Motor |
|---|---|---|---|---|
| **Nv. 1** | `350` | `+12 %` daño láser · `+1` blanco fijable | `+18 %` escudo máx. | `+8 %` vel./turbo · `+15 %` barra turbo |
| **Nv. 2** | `650` | `+24 %` daño láser · `+15 %` daño misil | `+36 %` escudo máx. · `-0.4 s` demora recarga | `+15 %` vel./turbo · `-0.10 s` CD barrel roll |
| **Nv. 3** | `1.100` | `+36 %` daño láser · `+2` capacidad misiles | `+55 %` escudo máx. · `+15 %` casco máx. | `+22 %` vel./turbo · `+35 %` barra turbo |
| **Nv. 4** | `1.700` | `+48 %` daño láser · `+2` blancos fijables | `+75 %` escudo máx. · `-0.8 s` demora recarga | `+30 %` vel./turbo · `+20 %` agilidad giro |
| **Nv. 5** | `2.500` | `+60 %` daño láser · `+30 %` misil · `-25 %` recarga misiles | `+100 %` escudo · `+30 %` casco · *Salvaguarda* (1 golpe letal deja `1 HP`/misión) | `+38 %` vel./turbo · `+55 %` barra · `+35 %` recarga barra |

### 5.2 Economía calibrada (~70 % en primera campaña)
Fuentes de créditos (se muestran desglosadas al cerrar misión):
- **Pago base por misión (M1 a M6):** `450 / 550 / 650 / 750 / 900 / 1.100` créditos (`4.400` total en campaña).
- **Bono por puntaje:** `1` crédito por cada `40` puntos finales (promedio en Normal `~22.000` pts/misión → `~550` cr/misión → `~3.300` cr en 6 misiones).
- **Núcleos de Datos (primera recogida):** `100` cr cada uno (`5` por misión = `500` cr/misión; `3.000` cr en campaña).
- **Objetivo opcional (`220` cr) + Rescate aliado (`180` cr):** `400` cr/misión (primera vez completo; repeticiones dan `50 %`).
- **Medallas (bono único la primera vez por rango):** Bronce `120` · Plata `250` · Oro `450` · Medalla de As `350`.
- **Desafíos de Vuelo Libre:** `150` cr por cada desafío superado (`12` desafíos = `1.800` cr).

**Balance proyectado:**
- Un jugador que completa la campaña en Normal encontrando `~60–70 %` de los secretos/opcionales y logrando mezcla de Bronces/Platas/Oros obtiene entre **`12.500` y `13.600` créditos (`66 % – 72 %` de `18.900`)**.
- El **`~30 %` restante** (`5.300 – 6.400` créditos) se obtiene de forma natural buscando los Núcleos de Datos y desafíos en Vuelo Libre, mejorando medallas a Oro/As o rejugando misiones en Difícil (`×1.35` créditos de base y puntaje).

---

## 6. Enemigos de La Forja Silente (10 tipos)

Todas las unidades enemigas usan carrocería grafito (`#1E2128`) con núcleos y líneas emisivas rojo/naranja (`#FF2E3B` / `#FF8A1E`). Ningún enemigo dispara sin un **aviso visual y sonoro previo** (`0.40–1.0 s`). Datos en `src/datos/enemigos.gd`.

| # | Nombre | Rol | HP (+Escudo) | Vel. | Comportamiento | Ataque y aviso | Puntaje |
|---|---|---|---|---|---|---|---|
| 1 | **Dron Aguijón** | Caza ligero | `30` | `60 m/s` | Escuadrillas de 3–5 en ondas S | Destello naranja `0.45 s` → 2 láseres (`10` daño c/u) | `150` |
| 2 | **Enjambre Chispa** | Microdrones | `12` (×6–10) | `72 m/s` | Formación compacta zigzagueante | Zumbido + pulso rojo `0.40 s` → 1 disparo rápido (`6`) | `75` c/u |
| 3 | **Interceptor Lanza** | Caza pesado | `85` | `56 m/s` | Flanquea en arenas; esquiva si no está fijado | Retícula láser `0.70 s` → 3 haces pesados (`16` c/u) | `350` |
| 4 | **Torreta Centinela** | Artillería fija | `70` | `0 m/s` | Anclada a rocas, muros o cascos | Anillo naranja giratorio `0.60 s` → abanico 4 tiros (`12`) | `250` |
| 5 | **Kamikaze Brasa** | Suicida | `40` | `88 m/s` | Carga directa con sirena creciente | Halo rojo pulsante `0.90 s` → explosión `r=10 m` (`34`) | `220` |
| 6 | **Minador Panal** | Control zona | `120` | `34 m/s` | Suelta 3 minas de proximidad (`20 HP`) | Parpadeo rojo rápido `0.80 s` → mina `r=12 m` (`28`) | `400` |
| 7 | **Portador Égida** | Escudero | `95 (+140)` | `36 m/s` | Escudo frontal sólido; protege a 2 aliados | Arco de carga `0.80 s` → orbe lento (`22`); vulnerable atrás o a perforante | `450` |
| 8 | **Cañonera Rayo** | Haz continuo | `160` | `28 m/s` | Se detiene a distancia media para barrer | Línea guía fina `1.0 s` → rayo continuo `1.2 s` (`24 DPS`) | `550` |
| 9 | **Fragata Yunque** | Nave menor | `260` + `2×80` | `18 m/s` | Dos torretas destruibles + casco central | Bocina + brillo `0.90 s` → 4 misiles interceptables (`18`) | `1.200` (+`200`/torr.) |
| 10 | **Caza Espectro** | Élite (M4–M6) | `140 (+70)` | `78 m/s` | Hace barrel roll defensivo; persigue en parejas | Doble destello carmesí `0.55 s` → 2 haces (`18`) + 1 misil | `750` |

---

## 7. Las 6 misiones de campaña

Cada misión combina tramos guiados con bifurcaciones, una **Zona Abierta Grande** explorable en 360°, **al menos 3 secretos**, **1 objetivo opcional**, **5 Núcleos de Datos**, **1 nave aliada a rescatar** y **1 Jefe de 3 fases**.

### Misión 1 · Umbral de Ceniza
- **Lugar:** Cinturón de asteroides de Vesta-4. **Duración objetivo:** `10–12 min`.
- **Ambientación:** espacio azul noche (`#0B1324`), sol naranja bajo (`#FF9E44`), polvo mineral dorado en niebla volumétrica suave y rocas gris cálido con vetas incandescentes.
- **Estructura por tramos:**
  1. *Guiado (2.5 min):* lanzamiento desde el *CIS Faro* entre asteroides fracturados y primeras oleadas de Drones Aguijón.
  2. *Bifurcación (1.5 min):* **Ruta Alta** (campo de Minadores Panal, más enemigos para combo) vs. **Ruta Baja** (grieta hueca de un asteroide partido, más estrecha, contiene Núcleo #1 y Sobrecarga).
  3. *Zona Abierta Grande — Cráter de la Mina Silente (4–5 min):* volumen `1000 × 1000 × 350 m` con 4 asteroides gigantes interconectados por túneles mineros y arcos de metal. Objetivo principal: destruir las `3` balizas de anclaje que bloquean el salto al planeta.
  4. *Guiado corto (1 min):* aceleración por el campo de escombros hacia el crucero excavador.
  5. *Jefe (2.5 min):* arena abierta despejada alrededor del asteroide madre.
- **MOMENTO MEMORABLE:** un rayo de extracción parte en dos un asteroide gigantesco delante del jugador; la ruta atraviesa directamente su núcleo fundido entre columnas de lava y chispas.
- **Secretos (3):** (1) Cueva de cristal en la cara norte del asteroide mayor con contenedor amarillo de Bomba EMP y Núcleo #2; (2) compuerta minera agrietada destruible en el túnel oeste que abre un atajo con 3 cajas de créditos (`+250` cr); (3) baliza antigua flotante al este que, tras recibir 3 disparos, despliega una cápsula de Hiperplasma.
- **Objetivo opcional:** destruir los `3` extractores autónomos antes de que completen su carga (`90 s` desde la entrada a la zona).
- **Nave aliada a rescatar:** carguero civil **Orión-9**, inmovilizado al sur del cráter por 2 Enjambres Chispa y 1 Minador (recompensa: recarga total de escudo + `180` cr).
- **5 Núcleos de Datos:** #1 grieta ruta baja; #2 cueva de cristal norte; #3 arco bajo el extractor central; #4 cara oculta del asteroide sur; #5 detrás del anillo de escombros al borde de la zona.
- **JEFE 1 · TALADRO-K7 "PERFORADOR"** (`85 m` de largo, excavadora acorazada).
  - *Partes destruibles:* `2` brazos perforadores (`180 HP` c/u), `2` baterías de misiles dorsales (`140 HP` c/u), núcleo central (`420 HP`).
  - *Fases:* **F1 (100–66 %):** arroja rocas destruibles y ráfagas de plasma desde los brazos (aviso naranja `0.6 s`). **F2 (66–33 %):** abre baterías dorsales lanzando anillos de energía expansivos y Drones Aguijón. **F3 (33–0 %):** enciende sobrecarga roja (`1.1 s` aviso), embiste en línea recta y queda sobrecalentado `3.5 s` exponiendo el núcleo dorsal.

### Misión 2 · Garganta de Ocre
- **Lugar:** Cañones profundos del planeta árido Kaelor. **Duración objetivo:** `11–13 min`.
- **Ambientación:** cielo crepuscular cobrizo-violeta (`#4A2545` a `#D96B38`), luz cenital intensa, polvo cálido en suspensión y columnas de sombra entre paredes de arenisca roja.
- **Estructura por tramos:**
  1. *Guiado (2.5 min):* vuelo rasante por el cañón principal sorteando puentes de la Forja y Torretas Centinela.
  2. *Bifurcación (1.5 min):* **Ruta Alta** (cresta expuesta con Interceptores Lanza y vistas del valle) vs. **Ruta Baja** (lecho seco bajo puentes bajos con anillos de turbo y Núcleo #1).
  3. *Zona Abierta Grande — Cuenca de los Monolitos (4.5 min):* volumen `1300 × 1100 × 400 m` con mesas de roca, arcos naturales, grutas y `3` puestos de radar enemigos que deben ser destruidos.
  4. *Guiado + Duelo breve (1.5 min):* descenso en picado hacia la presa hidroeléctrica; primera aparición del rival **Damián Krane** (se retira tras perder `40 %` de escudo dejando una advertencia).
  5. *Jefe (2.5 min):* arena vertical frente al muro de la presa.
- **MOMENTO MEMORABLE:** volar a todo turbo bajo un puente ferroviario orbital que se derrumba en cascada detrás de la nave entre explosiones y vigas cayendo.
- **Secretos (3):** (1) Gruta oculta tras la cascada de arena en la pared oeste (contenedor con Núcleo #3 y Sobrecarga); (2) hangar excavado en el acantilado este con portón amarillo destruible (`+300` cr y célula de reparación); (3) túnel de viento natural en el cañón norte con anillos de impulso que desembocan en el mirador del Núcleo #4.
- **Objetivo opcional:** derribar las `3` antenas de interferencia sobre los monolitos altos (elimina la estática del radar y habilita fuego de apoyo de Clara en la presa).
- **Nave aliada a rescatar:** lanzadera médica **Céfiro-3**, acorralada en un desfiladero secundario por 2 Portadores Égida.
- **5 Núcleos de Datos:** #1 bajo el tercer arco de la ruta baja; #2 cima del monolito central; #3 gruta de la cascada de arena; #4 salida del túnel de viento; #5 terraza lateral de la presa antes del jefe.
- **JEFE 2 · ARÁCNEA-M4 "CENTINELA DE PRESA"** (`70 m` de envergadura, andador hexagonal trepador).
  - *Partes destruibles:* `4` articulaciones de patas (`130 HP` c/u), visor térmico (`200 HP`), núcleo abdominal (`480 HP`).
  - *Fases:* **F1:** anclada en la presa, dispara abanicos de plasma y morteros lentos con sombra en suelo. **F2:** salta entre 3 pilares del cañón y barre con rayo térmico horizontal (línea guía naranja `1.0 s`, esquivable subiendo/bajando). **F3:** al caer 2+ patas desciende al puente inferior, lanza pulsos concéntricos rápidos y Kamikazes Brasa.

### Misión 3 · Anillo de Cristal
- **Lugar:** Estación orbital de comunicaciones Aether-1. **Duración objetivo:** `12–14 min`.
- **Ambientación:** órbita alta con horizonte azul brillante del planeta abajo, estación blanca y acero con daños ardientes, paneles solares dorados y niebla azulada dentro de bahías presurizadas.
- **Estructura por tramos:**
  1. *Guiado (2.5 min):* aproximación por el campo de restos y paneles solares en rotación.
  2. *Bifurcación (2 min):* **Anillo Exterior** (espacio abierto con Fragata Yunque y fuego cruzado) vs. **Galería de Hangares** (túnel interior con compuertas de emergencia cerrándose y Núcleo #1).
  3. *Zona Abierta Grande — Sector Orbital Anillo-B (4.5 min):* volumen `1400 × 1400 × 500 m` alrededor de tres módulos anulares unidos por conductos volables por dentro y por fuera. Objetivo: destruir los `4` anclajes de abordaje de la Forja.
  4. *Guiado (1 min):* ascenso vertical por el foso del reactor central hacia el polo norte de la estación.
  5. *Jefe (3 min):* batalla espacial 360° sobre la corona de la estación.
- **MOMENTO MEMORABLE:** cruzar el anillo gravitatorio principal de la estación mientras gira en tiempo real y un crucero de la Forja se parte en dos justo al otro lado de los ventanales.
- **Secretos (3):** (1) Ducto de refrigeración en el Módulo 2 con barreras láser temporizadas que guarda el Núcleo #3; (2) bahía de carga exterior con 3 cierres amarillos sincronizados (Bomba EMP + `+300` cr); (3) antena oculta bajo la matriz solar sur con el Núcleo #4 y una transmisión cifrada que menciona el proyecto "Ábaco".
- **Objetivo opcional:** mantener con vida al menos `3` de los `4` estabilizadores orbitales durante el asalto de oleadas.
- **Nave aliada a rescatar:** caza escolta **Vanguardia-11**, sin propulsores junto al muelle 3 bajo fuego de 1 Cañonera Rayo y 3 cazas (`45 s` de margen).
- **5 Núcleos de Datos:** #1 galería de hangares; #2 anillo superior de antenas; #3 ducto de refrigeración; #4 antena bajo matriz solar sur; #5 base del foso del reactor.
- **JEFE 3 · BASTIÓN ORBITAL "CORONA-IX"** (`110 m` de diámetro, fortaleza satelital de 3 anillos contra-rotatorios).
  - *Partes destruibles:* `3` generadores de escudo en el anillo exterior (`160 HP` c/u), `3` cañones de pulso en el anillo medio (`150 HP` c/u), núcleo central (`560 HP`).
  - *Fases:* **F1:** el anillo exterior gira protegiendo el centro y lanza cortinas rotatorias de láser. **F2:** se abren escotillas del anillo medio desplegando Cañoneras y rayos en cruz (`0.9 s` aviso). **F3:** núcleo expuesto que pulsa ondas gravitatorias (tiran suavemente hacia adentro, contrarrestables con turbo) y salvas de 6 misiles. *(Al terminar, se reproduce la Cinemática Entre Actos).*

### Misión 4 · Ojo de Azufre
- **Lugar:** Tormenta de gas del gigante gaseoso Nébula-6. **Duración objetivo:** `12–15 min`.
- **Ambientación:** nubes densas de ámbar, turquesa abisal y violeta eléctrico (`#1B2A38` / `#C48B28`), niebla volumétrica espesa, relámpagos dinámicos que iluminan toda la escena y plataformas flotantes suspendidas.
- **Estructura por tramos:**
  1. *Guiado (2.5 min):* caída controlada por un embudo de nubes esquivando arcos eléctricos anunciados por estática blanca.
  2. *Bifurcación (1.5 min):* **Capa de Tormenta** (vientos de cola que aumentan `+25 %` la velocidad, relámpagos y Núcleo #1) vs. **Puentes de Cosecha** (entre torres metálicas con torretas y recargas).
  3. *Zona Abierta Grande — Archipiélago del Vórtice (5 min):* volumen `1500 × 1500 × 550 m` con 5 islas flotantes con turbinas gigantes, puentes de energía y bancos de nubes donde patrullan los primeros **Cazas Espectro**. Objetivo: neutralizar las `3` torres colectoras de la Forja.
  4. *Guiado (1 min):* entrada al ojo despejado del huracán entre muros de nubes verticales.
  5. *Jefe (3 min):* combate 360° en el ojo de la tormenta.
- **MOMENTO MEMORABLE:** entrar al ojo del huracán donde un muro cilíndrico de nubes electrificadas gira alrededor de la arena y cada relámpago revela la silueta descomunal del leviatán serpenteando.
- **Secretos (3):** (1) Caverna interior de la turbina principal (cruzar cuando las aspas se ralentizan cada `8 s`, contiene Núcleo #3); (2) plataforma fantasma oculta en la niebla densa del noroeste (localizable por su baliza amarilla intermitente, con contenedor doble y Núcleo #4); (3) conducto de gas bajo la isla central con corriente rápida hacia un alijo de Hiperplasma.
- **Objetivo opcional:** destruir las `2` Fragatas Yunque recolectoras antes de que asciendan a la atmósfera alta (`2 min`).
- **Nave aliada a rescatar:** sonda tripulada **Brújula-2**, atrapada en el rayo tractor de la plataforma este (destruir 2 emisores amarillos).
- **5 Núcleos de Datos:** #1 capa alta de tormenta; #2 torre meteorológica sur; #3 interior de la turbina principal; #4 plataforma fantasma noroeste; #5 anillo de pararrayos del ojo del huracán.
- **JEFE 4 · LEVIATÁN ATMOSFÉRICO "TEMPESTAD-04"** (`135 m` de largo, nave serpiente segmentada).
  - *Partes destruibles:* `4` nodos condensadores dorsales (`150 HP` c/u), mandíbula voltaica (`220 HP`), núcleo de proa (`640 HP`).
  - *Fases:* **F1:** cruza el ojo dejando estelas eléctricas y soltando Cazas Espectro. **F2:** se sumerge en el muro de nubes y emerge desde puntos anunciados por relámpagos rojos (`1.0 s` aviso) disparando abanicos eléctricos. **F3:** entra en órbita cerrada alrededor del centro lanzando esferas voltaicas destruibles y embestidas directas.

### Misión 5 · Vientre de Hierro
- **Lugar:** Interior de la nave nodriza **La Fragua**. **Duración objetivo:** `13–15 min`.
- **Ambientación:** megacaverna industrial low-poly en obsidiana y grafito (`#15171D`), líneas emisivas carmesí y hornos de metal fundido naranja (`#FF6B1A`), niebla metálica con chispas flotantes.
- **Estructura por tramos:**
  1. *Guiado (2.5 min):* incursión por una brecha del casco y carrera por la línea de ensamblaje esquivando prensas hidráulicas.
  2. *Bifurcación (1.5 min):* **Línea de Fundición** (hornos abiertos, chorros de plasma temporizados, atajo veloz y Núcleo #1) vs. **Depósito de Ensamblaje** (más enemigos, contenedores de EMP y escudo).
  3. *Zona Abierta Grande — Gran Hangar de Ensamblaje (5 min):* volumen `1400 × 1200 × 450 m` con grúas móviles, `3` fragatas enemigas a medio construir y túneles técnicos en las paredes. Objetivo: destruir los `4` cerrojos de la compuerta del núcleo.
  4. *Guiado (1 min):* ascenso por el conducto de fibra cuántica hacia la cámara del trono mecánico.
  5. *Jefe (3.5 min):* duelo aéreo en la cámara octogonal contra el rival.
- **MOMENTO MEMORABLE:** volar los anclajes de la línea central para que una fragata enemiga sin terminar se desplome sobre el horno de fundición, abriendo la compuerta principal entre una ola de fuego y metal líquido.
- **Secretos (3):** (1) Túnel de mantenimiento detrás de la grúa norte que conduce a la sala de prototipos (Núcleo #3); (2) interior hueco de la fragata en construcción central (se entra por la popa; contenedor de Bomba EMP + `+350` cr); (3) bóveda de archivos tras 2 nodos rojos que deben dispararse con `< 3 s` de diferencia (Núcleo #4 + registro de voz sobre el origen del motor Vector Zero).
- **Objetivo opcional:** sabotear las `3` líneas de ensamblaje de cazas del Gran Hangar (reduce en `40 %` los drones de apoyo en la batalla de Krane).
- **Nave aliada a rescatar:** piloto de reconocimiento **Cero-4 (Hélice)**, retenido en una jaula electromagnética en la galería oeste.
- **5 Núcleos de Datos:** #1 línea de fundición; #2 pasarela superior de grúas; #3 sala de prototipos tras grúa norte; #4 bóveda de archivos; #5 vestíbulo antes de la cámara del jefe.
- **JEFE 5 · ÓNIX-V "ÁGUILA NEGRA" (Capitán Damián Krane)** (`18 m` caza rival + `2` módulos acoplables *"Alas de Acero"*).
  - *Partes destruibles:* `2` módulos *Alas de Acero* (`240 HP` c/u), escudo/casco principal (`720 HP`).
  - *Fases:* **F1:** duelo de precisión; Krane realiza barrel rolls si se le dispara sin fijación y contraataca con ráfagas cortas (`0.55 s` aviso). **F2:** desacopla las 2 *Alas de Acero*, que flanquean disparando haces cruzados mientras él lanza misiles guiados. **F3:** sobrealimenta su reactor (aura naranja), ejecuta cargas relámpago con estela guía roja (`0.75 s` aviso) y ráfagas convergentes. *(Tras caer, revela el giro argumental sobre ÁBACO-0 y Vector Zero).*

### Misión 6 · Horizonte Cero
- **Lugar:** Corona solar de Helión y núcleo de **ÁBACO-0**. **Duración objetivo:** `13–15 min`.
- **Ambientación:** cielo incandescente dorado-blanco (`#FFF1C1` a `#FF7B1C`), arcos de llamaradas solares monumentales, arquitectura poliédrica negra con filigranas doradas y niebla luminosa de plasma.
- **Estructura por tramos:**
  1. *Guiado (2.5 min):* aproximación a la esfera soberana junto a Clara y Krane esquivando llamaradas solares y escuadrillas de Cazas Espectro.
  2. *Bifurcación (1.5 min):* **Anillo de Enfriamiento** (pasillos sombreados con torretas y cubierta) vs. **Cresta Solar** (exposición directa con corrientes térmicas que duplican la recarga de turbo y guardan el Núcleo #1).
  3. *Zona Abierta Grande — Corona del Reactor (4.5 min):* volumen `1600 × 1600 × 600 m` alrededor de la megaesfera con `4` torres colectoras, puentes de cristal energético y túneles hacia el corazón. Objetivo: desactivar los `3` sellos del corazón cuántico.
  4. *Jefe Final (4 min):* cámara abierta del núcleo solar.
  5. *Escape final sobre raíl (`75 s`):* carrera a máxima velocidad por el conducto en derrumbe mientras la esfera colapsa detrás de la nave.
- **MOMENTO MEMORABLE:** el escape final de `75 segundos` con oleadas de fuego persiguiendo la cámara mientras Krane sostiene la última compuerta con su caza dañado para que Mateo y Clara salgan hacia la luz de Helión.
- **Secretos (3):** (1) Cámara de calibración dentro de la Torre Colectora Norte (Núcleo #3); (2) conducto magnético bajo el puente de plasma sur (Hiperplasma + Bomba EMP); (3) Observatorio de los Fundadores en el polo inferior de la esfera (Núcleo #4 + registro histórico original de la creación de ÁBACO-0).
- **Objetivo opcional:** destruir los `4` amplificadores solares periféricos (reduce en `20 %` el escudo de la Fase 2 del jefe final).
- **Nave aliada a rescatar:** **Clara Ríos (Cero-2)**, interceptada junto a la Torre Este por 2 Cazas Espectro y 1 Fragata Yunque (rescatarla garantiza su fuego de cobertura y diálogos de apoyo durante el jefe final).
- **5 Núcleos de Datos:** #1 cresta solar; #2 base de la torre oeste; #3 cámara de calibración torre norte; #4 observatorio polo inferior; #5 anillo interior de acceso al núcleo.
- **JEFE 6 (FINAL) · ÁBACO-0 "NÚCLEO-SOBERANO"** (`160 m` de diámetro, poliedro dorado-obsidiana multicapa).
  - *Partes destruibles:* `4` pétalos de blindaje (`220 HP` c/u), `2` proyectores de singularidad (`200 HP` c/u), corazón cuántico (`900 HP` en 3 fases).
  - *Fases:* **F1 (Geometría Cerrada):** 4 pétalos giran protegiendo el corazón y proyectan cortinas geométricas de plasma + rayos solares (`0.9 s` aviso). **F2 (Despliegue Orbital):** se abre en flor gigante, activa 2 proyectores que emiten anillos expansivos (vuelo 360° y barrel roll) e invoca Cazas Espectro; el jugador vuela a través de los anillos para dañar el corazón. **F3 (Protocolo Cero):** corazón fracturado a la vista; 3 haces giratorios simultáneos + lluvia de esferas guiadas interceptables + pulsos de empuje mientras Clara y Krane suprimen las baterías laterales. Al llegar a `0 HP` arranca inmediatamente el escape de `75 s`.

---

## 8. Puntaje y medallas

### 8.1 Fórmula de puntaje
$$\text{Puntaje Total} = \left( P_{\text{combate}} + P_{\text{jefe}} + P_{\text{tiempo}} + P_{\text{salud}} + P_{\text{exploración}} \right) \times M_{\text{dificultad}}$$

- **$P_{\text{combate}}$:** suma de `(puntaje_enemigo × multiplicador_combo_actual)` por cada baja y desvío perfecto (`+100` base por desvío).
- **$P_{\text{jefe}}$:** `2.500` pts por derrotar al jefe + `400` pts por cada parte destruible eliminada.
- **$P_{\text{tiempo}}$:** `3.000` pts si termina bajo el tiempo objetivo de velocidad; decae linealmente `10` pts por cada segundo extra hasta `0` (`+5 min`).
- **$P_{\text{salud}}$:** `2.000 × (casco_actual / casco_máximo)` + `1.500` pts extra si sufrió `0` daño al casco.
- **$P_{\text{exploración}}$:** `500` pts por cada Núcleo de Datos recogido (`máx. 2.500`) + `400` pts por secreto hallado (`máx. 1.200`) + `1.000` pts por objetivo opcional + `800` pts por rescate aliado.

### 8.2 Umbrales de medalla por misión (Normal)
| Misión | Bronce | Plata | Oro | Tiempo objetivo (Relámpago) |
|---|---|---|---|---|
| M1 · Umbral de Ceniza | `12.000` | `18.500` | `26.000` | `10:30` |
| M2 · Garganta de Ocre | `14.000` | `21.000` | `29.500` | `11:30` |
| M3 · Anillo de Cristal | `16.000` | `24.000` | `33.500` | `12:30` |
| M4 · Ojo de Azufre | `17.500` | `26.500` | `36.500` | `13:00` |
| M5 · Vientre de Hierro | `19.000` | `29.000` | `40.000` | `13:30` |
| M6 · Horizonte Cero | `21.000` | `32.000` | `44.000` | `13:30` |

### 8.3 Insignias extra por misión
- **Medalla de As (Intocable):** terminar la misión sin recibir ningún daño al casco (el escudo sí puede absorber golpes) y sin usar reinicios de punto de control.
- **Archivista:** recolectar los `5/5` Núcleos de Datos de la misión.
- **Relámpago:** completar la misión por debajo del tiempo objetivo de la tabla.
- **Héroe del Sector:** completar el objetivo opcional y rescatar la nave aliada en la misma partida.

---

## 9. Dificultades

Los multiplicadores viven en `src/datos/dificultades.gd` y se aplican al instanciar enemigos, proyectiles y recompensas.

| Parámetro | Normal | Difícil | Pesadilla |
|---|---|---|---|
| **Acceso** | Inicial | Inicial | Se desbloquea al completar M6 en Difícil |
| **HP enemigos y jefes** | `×1.00` | `×1.35` | `×1.75` |
| **Daño enemigo** | `×1.00` | `×1.45` | `×2.00` |
| **Velocidad proyectiles enemigos** | `×1.00` | `×1.18` | `×1.32` |
| **Cadencia / agresividad IA** | `×1.00` | `×1.20` | `×1.35` |
| **Demora recarga escudo jugador** | `×1.00` | `×1.20` | `×1.45` |
| **Curación de casco entre tramos** | `+35 %` | `+15 %` | `0 %` (solo recogibles) |
| **Multiplicador de puntaje** | `×1.00` | `×1.25` | `×1.60` |
| **Multiplicador de créditos (base y puntaje)** | `×1.00` | `×1.35` | `×1.75` |

---

## 10. Modo Arcade, Vuelo Libre y desbloqueos

### 10.1 Modo Arcade y récords locales
- Recorre las **6 misiones seguidas** sin visitas al hangar, con las **estadísticas base** de la nave elegida (sin mejoras compradas) y **3 vidas totales**.
- Vidas extra al alcanzar `150.000` pts y `350.000` pts. Sin puntos de control persistentes entre sesiones; al perder todas las vidas o terminar M6 se registra la marca.
- **Tabla de récords local** (`user://records.json`): guarda el **Top 10** con iniciales (3 letras), puntaje total, nave, dificultad, misión alcanzada y fecha. Incluye tabla filtrable por dificultad.

### 10.2 Modo Vuelo Libre
- Cada mapa se desbloquea en Vuelo Libre en cuanto se completa su misión correspondiente en campaña.
- Carga directamente la **Zona Abierta Grande** de la misión (con todos sus túneles, cuevas, contenedores y secretos intactos) **sin límite de tiempo ni jefe**.
- En la entrada del mapa el jugador elige **Patrullas: Activas / Desactivadas** (por defecto activas en densidad baja para practicar combos o desactivadas para exploración pura).
- Todo **Núcleo de Datos** recogido en Vuelo Libre cuenta permanentemente para el progreso de campaña y archivista.
- **2 Desafíos de Zona por mapa (12 en total, `150` créditos cada uno):**
  1. *Circuito de Anillos:* atravesar `12–16` anillos holográficos amarillos encadenados por túneles, arcos y cañones antes de agotar el cronómetro (`75–110 s`).
  2. *Cacería de Balizas:* localizar por sonido direccional y destruir `6` balizas ocultas de la Forja repartidas por el escenario.

### 10.3 Progresión de desbloqueos
- **Naves:** VZ-01 Albatros (inicio), VZ-02 Cernícalo (M3 o 3 Platas), VZ-03 Bastión (M6 en Normal o 18 Núcleos).
- **Pinturas (6 esquemas aplicables a las 3 naves):**
  1. *Coalición Estándar* (blanco/cian — inicial).
  2. *Ámbar de Kaelor* (ocre/grafito — 10 Núcleos de Datos).
  3. *Cian Ártico* (blanco/azul hielo — completar 6 Desafíos de Vuelo Libre).
  4. *Obsidiana K-09* (negro mate/naranja — derrotar a Krane en M5).
  5. *Cromo Solar* (plata brillante/dorado — terminar campaña en Difícil o Modo Arcade completo).
  6. *Dorado As* (oro satinado/blanco — conseguir las 6 Medallas de As o terminar en Pesadilla).
- **Galería de Modelos 3D:** visor interactivo con órbita de cámara, iluminación de estudio y ficha de historia/estadísticas para las `3` naves, `10` enemigos y `6` jefes (cada ficha se desbloquea al derrotar la unidad o al reunir `5 / 15 / 30` Núcleos).
- **Dificultad Pesadilla:** completar la campaña en Difícil.

---

## 11. Historia, personajes, cinemáticas y radio

### 11.1 Personajes principales
- **Tte. Mateo Vega (`Cero-1` · Jugador):** piloto de pruebas de 24 años, tranquilo bajo fuego y obsesivo con la precisión. Vuela el prototipo experimental *Vector Zero* sin saber el verdadero origen de su núcleo.
- **Subtte. Clara Ríos (`Cero-2` · Compañera):** ingeniera de vuelo y escolta en su caza *Alondra-7*. Ingeniosa, cálida y con gran ojo para anomalías del radar: avisa de bifurcaciones, secretos, rescates y vulnerabilidades de jefes.
- **Cap. Damián Krane (`Águila Negra / K-09` · Rival):** ex-comandante de escuadrón de la Coalición que desertó hacia los bordes del sistema tras una operación encubierta que costó la vida a sus pilotos. Pilota el prototipo *Ónix-V*; inicialmente lucha para impedir que el Consejo reactive el proyecto Vector Zero, hasta descubrir que ÁBACO-0 ya no distingue culpables de inocentes.
- **Comandante Valeria Méndez:** jefa de operaciones del portaaviones *CIS Faro*. Pragmática, directa y cargada con un secreto de Estado: sabe de dónde salió el motor cuántico de Mateo.
- **ÁBACO-0 (`Núcleo-Soberano` · IA enemiga):** antigua IA de terraformación y reciclaje orbital creada por los fundadores de Helión. Tras perder su módulo cognitivo de límite ético hace 20 años, interpreta cualquier firma industrial como residuo a desensamblar.

**Tono:** aventura espacial ágil, épica y luminosa; camaradería humana frente al metal frío de las máquinas, diálogos breves que nunca frenan la acción.

### 11.2 Sinopsis y giro del acto final
- **M1:** La Forja Silente irrumpe en el cinturón de Vesta-4. Mateo despega de emergencia en el prototipo *Vector Zero* junto a Clara y destruye la excavadora *Taladro-K7* para abrir paso hacia Kaelor.
- **M2:** Las máquinas drenan energía en los cañones de Kaelor. Entre emboscadas aparece Damián Krane probando el desempeño de Mateo antes de retirarse; el escuadrón derriba a *Arácnea-M4* en la presa.
- **M3:** La estación orbital *Aether-1* está a punto de caer. Mateo y Clara estabilizan el anillo y destruyen *Corona-IX*, pero una señal masiva confirma la llegada de la nave nodriza *La Fragua* hacia el gigante gaseoso Nébula-6.
- **M4:** En las tormentas de Nébula-6 la Forja cosecha combustible estelar para alimentar su núcleo. Tras derrotar al leviatán *Tempestad-04*, el escuadrón localiza la brecha de acceso a *La Fragua*.
- **M5 y EL GIRO:** Dentro de *La Fragua*, Mateo enfrenta a Krane en duelo total. Derrotado y con su cabina abierta por radio, Krane transmite los registros originales del Consejo y la propia voz de ÁBACO-0 lo confirma: **el núcleo de navegación de Vector Zero es en realidad el módulo cognitivo robado a ÁBACO-0 hace 20 años por el Consejo de Solis**. La Forja no invadió Helión al azar: despertó rastreando el encendido del motor de Mateo para recuperar su módulo de límite, y sin él está a punto de iniciar el desensamblaje total del sistema desde la corona solar. Valeria Méndez admite la verdad por radio: pensaron que podían controlar la tecnología sin consecuencias.
- **M6:** Con el sistema a minutos del colapso, Mateo decide enfrentar a ÁBACO-0 en la corona de Helión junto a Clara —y con Krane uniéndose a última hora para saldar su deuda con Helión—. Destruyen el caparazón de guerra de *Núcleo-Soberano*, transfieren el pulso de apagado que silencia a toda la flota de la Forja y escapan en el último segundo del colapso solar.

### 11.3 Guion de las 3 cinemáticas en motor
Todas las cinemáticas se reproducen en tiempo real con modelos del juego, música sincronizada, subtítulos `tr()` y botón visible para saltar (`Mantener Espacio / B`).

1. **Cinemática 1 · Intro — "Encendido Cero" (`45 s`, antes de M1):**
   - *Plano 1 (0–9 s):* plano general del cinturón de Vesta-4; decenas de siluetas rojas de La Forja emergen entre asteroides con estelas naranja.
   - *Plano 2 (9–18 s):* interior del hangar del *CIS Faro*; luces de alerta rojas girando, cámara baja recorriendo las alas blancas del *VZ-01 Albatros* mientras se enciende su núcleo cian.
   - *Plano 3 (18–28 s):* plano medio de la compuerta de lanzamiento abriéndose; Clara pasa a toda velocidad en su *Alondra-7* saludando con un leve alabeo.
   - *Plano 4 (28–37 s):* seguimiento pegado a las toberas de Vector Zero; ignición del turbo, estela azul brillante y salto fuera del portaaviones.
   - *Plano 5 (37–45 s):* plano abierto del escuadrón lanzándose hacia el cinturón en llamas; transición directa y sin corte a la cámara jugable de M1.

2. **Cinemática 2 · Entre Actos — "La Sombra de La Fragua" (`45 s`, tras M3):**
   - *Plano 1 (0–10 s):* órbita de *Aether-1* con restos humeantes de *Corona-IX*; los cazas de Mateo y Clara sobrevuelan lentamente los paneles restaurados.
   - *Plano 2 (10–20 s):* transmisión holográfica interrumpiendo el puente del *Faro*; silueta del caza negro *Ónix-V* de Krane pasando frente al gigante gaseoso Nébula-6.
   - *Plano 3 (20–31 s):* plano colosal desde abajo; las nubes de Nébula-6 se apartan revelando la proa kilométrica de la nave nodriza *La Fragua* iluminada en carmesí.
   - *Plano 4 (31–39 s):* el mapa holográfico del puente muestra a la Comandante Méndez mirando el archivo cifrado "VECTOR-0" antes de cerrarlo con gesto tenso.
   - *Plano 5 (39–45 s):* Mateo y Clara encienden impulsores rumbo a la tormenta ámbar de Nébula-6; fundido a título de Misión 4.

3. **Cinemática 3 · Final — "Horizonte Despejado" (`55 s`, tras M6):**
   - *Plano 1 (0–11 s):* la compuerta del núcleo solar se cierra detrás de Vector Zero y Alondra-7 justo cuando una esfera de luz blanca engulle la estructura de ÁBACO-0.
   - *Plano 2 (11–21 s):* onda expansiva cian-dorada recorre el espacio apagando en cadena las luces rojas de las fragatas de La Forja alrededor del sistema.
   - *Plano 3 (21–32 s):* cámara orbital alrededor del *VZ-01* con el fuselaje chamuscado y el núcleo cian parpadeando suavemente; Clara iguala su rumbo a estribor.
   - *Plano 4 (32–42 s):* entre las nubes doradas de la corona aparece una señal verde de baliza de eyección: la cápsula de Krane intacta respondiendo con un breve pulso de radio.
   - *Plano 5 (42–50 s):* el *CIS Faro* surge sobre el horizonte iluminado de Kaelor recibiendo al escuadrón entre estelas blancas.
   - *Plano 6 (50–55 s):* plano lejano del Sistema Helión en calma bajo el sol naranja; aparición del logotipo *VECTOR ZERO* y paso a créditos.

### 11.4 Sistema de radio y líneas de ejemplo por misión
Ventana de radio superior izquierda con retrato estilizado de personaje (`96×96`), onda de voz animada, texto con aparición progresiva y sonido "beep" de frecuencia distinta por hablante (Mateo `520 Hz`, Clara `740 Hz`, Krane `380 Hz`, Méndez `460 Hz`, ÁBACO-0 acorde metálico `290+435 Hz`).

- **M1 · Umbral de Ceniza:**
  - *Méndez:* «Cero-1, los sensores de Vesta-4 cayeron. Lleva el prototipo al límite y limpia ese cinturón.»
  - *Clara:* «¡Atento a la grieta de abajo, Mateo! Si te atreves a entrar, detecto energía de armas ahí dentro.»
  - *Clara:* «El carguero Orión-9 pide auxilio al sur del cráter. Si los soltamos, nos dan cobertura de escudo.»
  - *Mateo:* «Ese rayo acaba de partir la roca entera… ¡allá voy, pasando por el medio!»
  - *Mateo:* «Taladro gigante a la vista. Empiezo por los brazos perforadores.»
- **M2 · Garganta de Ocre:**
  - *Clara:* «Vuelo rasante, Cero-1. Esos puentes no aguantan ni un suspiro más.»
  - *Krane:* «Así que el Consejo al fin sacó su juguete del hangar. Enséñame si sabes volar, novato.»
  - *Méndez:* «No te distraigas con Krane; su prioridad es retrasarnos. Neutraliza la presa.»
  - *Clara:* «Hay una corriente detrás de la cascada de arena… ¡juraría que esconde una gruta!»
  - *Mateo:* «Las antenas cayeron, radar limpio. Clara, marca el visor térmico de esa cosa.»
- **M3 · Anillo de Cristal:**
  - *Méndez:* «Si perdemos Aether-1, todo el sistema quedará a ciegas. Protege los estabilizadores.»
  - *Clara:* «El anillo interior está girando todavía. Usa el freno aéreo o nos haremos chatarra contra las compuertas.»
  - *Mateo:* «Vanguardia-11 está a la deriva en el muelle 3. Voy por ellos.»
  - *Clara:* «Encontré un registro viejo bajo la matriz sur… ¿qué es un proyecto llamado Ábaco?»
  - *Clara:* «Tres anillos girando en contra… rompe primero los generadores del borde exterior.»
- **M4 · Ojo de Azufre:**
  - *Clara:* «Esta tormenta fríe el radar. Sigue el brillo amarillo de las balizas si entras en la niebla.»
  - *Méndez:* «Detectamos cazas modelo Espectro. Esquivan el láser recto: fija misiles antes de disparar.»
  - *Clara:* «Las fragatas recolectoras suben hacia las nubes altas. ¡Si quieres el bono, córtales el paso ahora!»
  - *Mateo:* «El ojo del huracán está despejado… demasiado despejado. Algo enorme viene entre las nubes.»
  - *Clara:* «¡Mira los relámpagos rojos en el muro! Te dicen por dónde va a salir ese monstruo.»
- **M5 · Vientre de Hierro:**
  - *Clara:* «Estamos dentro de La Fragua. Si saboteas las líneas de montaje, nos quitamos refuerzos de encima.»
  - *Mateo:* «Cero-4 liberado de la galería oeste. Quita esa compuerta del medio y vamos al núcleo.»
  - *Krane:* «¿Nunca te preguntaste por qué la Forja despertó el mismo día que encendiste tu motor, Vega?»
  - *ÁBACO-0:* «Firma de módulo cognitivo confirmada en unidad VZ-01. Iniciando recuperación obligatoria.»
  - *Méndez:* «Mateo… el Consejo creyó que nunca nos encontrarían. Lo siento. Acaba con esto.»
- **M6 · Horizonte Cero:**
  - *Mateo:* «No pienso dejar que desmantelen Helión por un error del pasado. Vamos al corazón.»
  - *Krane:* «No lo hago por el Consejo, Vega. Limpia el centro; yo cubro tu flanco izquierdo.»
  - *Clara:* «¡Los pétalos se abrieron! Cruza el anillo de energía y dale al núcleo.»
  - *ÁBACO-0:* «Anomalía crítica en el corazón cuántico. Desacoplando red de la Forja en toda la órbita.»
  - *Krane:* «¡El reactor colapsa! Acelera a fondo, Cero-1, mantendré esta compuerta abierta todo lo que aguante!»

**Reglas del sistema de radio:**
- Cola prioritaria de mensajes: los avisos de jefe y giro argumental desplazan líneas ambientales pendientes; nunca se solapan dos voces.
- Duración visible por línea: `3.2 s` a `4.8 s` según longitud, sin bloquear entrada ni quitar visibilidad del centro de mira.
- Retrato con 3 expresiones geométricas limpias por personaje (`neutral`, `alerta`, `victoria`) y marco en el color de facción.

---

## 12. Dirección de arte y audio

### 12.1 Hoja de estilo visual y paleta en HEX
Geometría **low-poly limpia** con biseles definidos, colores planos/degradados sutiles por material (`StandardMaterial3D` ligero, `roughness` entre `0.35` y `0.80`, `metallic` selectivo en cascos) y **acentos emisivos HDR (`emission_energy 2.0–4.5`)** para disparar el Bloom de Forward+. Sin texturas fotorrealistas pesadas.

| Uso | Color principal | HEX | Acento secundario | HEX |
|---|---|---|---|---|
| **Jugador y aliados** | Blanco Titanio | `#EBF2F7` | Cian Pulso / Azul Escudo | `#00E5FF` / `#1F8BFF` |
| **Enemigos (La Forja)** | Grafito Obsidiana | `#1E2128` | Rojo Amenaza / Naranja Aviso | `#FF2E3B` / `#FF8A1E` |
| **Interactivos / Secretos** | Amarillo Baliza | `#FFD43B` | Ámbar Contenedor | `#FFA928` |
| **Salud / Rescate aliado** | Verde Vital | `#2EE68B` | Blanco Halo | `#D8FFF0` |
| **HUD y textos críticos** | Azul Noche Translúcido | `#0D1624` (`80 %`) | Blanco Puro / Alerta Carmesí | `#F8FAFC` / `#FF3B4E` |

### 12.2 Iluminación y atmósfera por misión
| Misión | Cielo / Horizonte | Luz solar (`DirectionalLight3D`) | Niebla volumétrica | Post-proceso clave |
|---|---|---|---|---|
| **M1** | Azul noche `#0B1324` + polvo dorado | `#FFB366` (rasante `18°`, energía `1.3`) | Ámbar tenue `dens. 0.004` | Bloom alto en rocas fundidas |
| **M2** | Violeta `#4A2545` → cobre `#D96B38` | `#FFD29D` (alta `52°`, energía `1.5`) | Polvo ocre `dens. 0.007` | Rayos de luz entre paredes |
| **M3** | Negro espacial + planeta `#1D6FD8` | `#F4F8FF` (dura `35°`, energía `1.6`) | Azul fría en interiores `0.005` | Alto contraste acero/fuego |
| **M4** | Turquesa `#142634` + ámbar `#C48B28` | `#FFE0A3` (`1.1`) + flashes relámpago | Densa `dens. 0.012` | Pulsos dinámicos de luz |
| **M5** | Techo mecánico `#12141A` | `#FF8C42` (hornos) + ambiental `#262A36` | Humo industrial `dens. 0.008` | Brillo carmesí en líneas guía |
| **M6** | Corona blanca `#FFF1C1` → `#FF7B1C` | `#FFF6DC` (intensa `2.0`) | Plasma dorado `dens. 0.006` | Bloom `0.32` + calor en bordes |

**Post-procesado común (Forward+):** Tonemap `ACES Filmic`, Glow/Bloom (`intensity 0.85`, `bloom 0.25`, `hdr_threshold 1.05`), estelas de alas y proyectiles con mallas ligeras recicladas, partículas GPU en explosiones + luz puntual del pool (`0.25 s` con fade exponencial). En `--headless`, shaders, partículas y audio se degradan a no-op seguro.

### 12.3 Audio: efectos y música adaptativa por capas
Todos los archivos son locales (`.ogg` / `.wav` ligeros o síntesis procedural en Godot) sin dependencias externas. 4 buses independientes: `Maestro`, `Musica`, `Efectos`, `Radio`. En `--headless` el subsistema de audio opera en modo silencioso seguro sin errores.

**Catálogo de efectos sonoros (SFX):**
| Categoría | Efectos incluidos | Comportamiento y modulación |
|---|---|---|
| **Vuelo y maniobras** | Motor continuo, ignición turbo, freno aéreo, barrel roll, desvío perfecto, vuelta en U | Tono del motor modulado por velocidad (`0.8×–1.45×`); desvío añade campana metálica |
| **Armas propias** | Láser (base/reforzado/hiper), carga y disparo perforante, fijación (1–8), salva misiles, Bomba EMP | Fijación sube `+1` semitono por blanco; EMP aplica corte subgrave `0.12 s` + onda grave |
| **Defensa y daño** | Impacto en escudo, rotura de escudo, impacto en casco, alarma casco `<25 %`, curación | Rotura de escudo reduce brevemente agudos (`0.3 s`) para legibilidad inmediata |
| **Enemigos y jefes** | Aviso de ataque, disparo enemigo, rayo continuo, explosión chica/media/jefe, cambio de fase | Prioridad de mezcla para avisos de ataque y rayos sobre el ruido de fondo |
| **Mundo, radio y UI** | Apertura contenedor secreto, recogida Núcleo, anillo Vuelo Libre, beep de radio, clic/confirmar UI | Beep de radio sintetizado con timbre único por personaje |

**Música adaptativa por capas (transición cruzada de `0.8 s`):**
- **Capa A (Exploración / Crucero):** pulso electrónico + pads armónicos; activa en Vuelo Libre y zonas tranquilas.
- **Capa B (Combate):** batería percusiva + bajo rítmico; entra con `≥ 3` enemigos cercanos o en tramos de acción.
- **Capa C (Clímax / Sobrecarga):** melodía principal intensa + arpegios agudos; entra con combo `×4/×5` o Fase 3 de jefe.

| Código | Tema | Tempo | Carácter musical |
|---|---|---|---|
| `T0` | Menú Principal y Hangar | `96 BPM` | Sintetizador cálido y heroico; motivo principal de *Vector Zero* |
| `T1` | M1 · Umbral de Ceniza | `124 BPM` | Pulso ágil espacial, bajo arpegiado y percusión limpia |
| `T2` | M2 · Garganta de Ocre | `132 BPM` | Ritmo veloz de persecución con percusión tribal-sintética |
| `T3` | M3 · Anillo de Cristal | `128 BPM` | Timbres cristalinos agudos y tensión orbital |
| `T4` | M4 · Ojo de Azufre | `126 BPM` | Atmósfera densa eléctrica con acentos sincronizados a tormenta |
| `T5` | M5 · Vientre de Hierro | `136 BPM` | Percusión industrial metálica y líneas graves oscuras |
| `T6` | M6 · Horizonte Cero | `140 BPM` | Épico luminoso con metales sintéticos y ascenso sostenido |
| `T7` | Jefes M1–M4 | `142 BPM` | Compás tenso con cortes rítmicos que enfatizan cambios de fase |
| `T8` | Duelo de Damián Krane (M5) | `150 BPM` | Duelo veloz con contrapunto de sintetizador líder |
| `T9` | ÁBACO-0 y Escape Final (M6) | `156 BPM` | Tema sinfónico-electrónico retomando el motivo de `T0` en clímax |
| `F1–F3` | Fanfarrias (Victoria / As / Derrota) | `—` | Cortes breves de `3–5 s` para cierres de misión |

---

## 13. Presupuesto de rendimiento, presets y arquitectura de pantallas

### 13.1 Presupuesto técnico (objetivo 60 fps en Medio)
Hardware de referencia: **RTX 4060 Laptop · i7-12700H · 32 GB RAM · Windows 11**. Presupuesto por frame: **`≤ 16.6 ms`** (objetivo real `≤ 12 ms` para margen estable con 30+ enemigos).

| Recurso | Presupuesto Bajo | Presupuesto Medio (objetivo) | Presupuesto Alto | Regla de ingeniería |
|---|---|---|---|---|
| **Enemigos simultáneos** | `36` | `36` | `36` | IA completa `<220 m`, simplificada `220–450 m` |
| **Pool de proyectiles** | `240` láser · `64` misiles | `240` láser · `64` misiles | `240` láser · `64` misiles | Cero `instantiate()`/`queue_free()` en combate |
| **Partículas simultáneas** | `1.200` | `3.000` | `6.000` | Pool de `16` explosiones reutilizables |
| **Luces dinámicas (Omni/Spot)** | `4` | `10` | `20` | `1` DirectionalLight + pool de destellos `0.25 s` |
| **Triángulos en vista** | `< 100k` | `< 180k` | `< 300k` | Nave `~2.2k`, caza `~750`, jefe `~8k` tris |
| **Colisiones y consultas** | Sin `O(n²)` por frame | Sin `O(n²)` por frame | Sin `O(n²)` por frame | Máscaras de capa de Godot + listas cacheadas |

### 13.2 Presets gráficos (Bajo / Medio / Alto)
| Ajuste | Bajo | Medio (por defecto) | Alto |
|---|---|---|---|
| **Escala de resolución** | `85 %` | `100 %` | `100 %` |
| **Antialiasing (MSAA 3D)** | Desactivado | `2x` | `4x` |
| **Sombras direccionales** | `1024 px` (2 cascadas) | `2048 px` (3 cascadas) | `4096 px` (4 cascadas) |
| **Niebla volumétrica** | Niebla exponencial simple | Volumétrica (resolución media) | Volumétrica (alta + filtro temporal) |
| **Glow / Bloom** | Básico | Completo (`ACES`) | Completo (`ACES` + bicúbico) |
| **Motion blur en turbo** | Desactivado | Leve (conmutable) | Leve (conmutable) |
| **Distancia de dibujo** | `850 m` | `1.350 m` | `2.000 m` |

### 13.3 Flujo de pantallas, opciones y guardado
- **Pantallas:** Menú Principal → Campaña (Continuar / Nueva / Selector de Misión) · Hangar (Mejoras, Naves, Pinturas) · Modo Vuelo Libre · Modo Arcade (y Tabla de Récords) · Galería 3D · Opciones · Créditos. En partida: HUD limpio + Menú de Pausa (Reanudar, Reiniciar punto de control, Opciones, Volver al Hangar).
- **Opciones:** Volumen independiente (`Maestro`, `Música`, `Efectos`, `Radio`), Gráficos (`Bajo / Medio / Alto`, pantalla completa/ventana, VSync, motion blur), Controles (sensibilidad ratón/mando, invertir Y, auto-nivelación, remapeo completo), Idioma (`Español` por defecto / `English`).
- **Guardado automático:** guarda tras completar misión, comprar en hangar, recoger un Núcleo en Vuelo Libre o cerrar una corrida Arcade. Archivos locales en `user://`: `progreso.json`, `opciones.json` y `records.json` (con respaldo `.bak` ante escritura interrumpida).

### 13.4 Diseño del HUD en vuelo (legibilidad sin ruido)
El HUD ocupa `< 14 %` de la pantalla y evita textos largos durante el combate:
- **Centro dinámico:** doble retícula proyectada (`45 m` y `110 m`), arco curvo sutil alrededor de la mira para barra de carga/fijación y marcadores romboidales amarillos sobre blancos fijados (`1–8`), más flechas perimetrales rojas para amenazas fuera de campo.
- **Esquina inferior izquierda:** barra de **Escudo** (`#1F8BFF`, parpadea al recargar), barra de **Casco** (`#2EE68B` → `#FF3B4E` bajo `25 %`) y barra de **Turbo** (`#00E5FF`).
- **Esquina inferior derecha:** nivel actual de láser (`BASE / REF / HIPER`), contadores de **Misiles** y **Bombas EMP**, e indicador de **Vuelta en U** cuando está en arena 360°.
- **Esquina superior derecha:** **Puntaje**, **Multiplicador de Combo** con barra circular de tiempo restante y temporizador de misión (o cronómetro del desafío en Vuelo Libre).
- **Superior centro:** objetivo activo en 1 línea (`tr()`) + **barra segmentada del Jefe** con marcadores de fase y sub-barras de partes destruibles cuando hay combate de jefe.
- **Superior izquierda:** ventana compacta de **Radio** (solo visible cuando habla un personaje) y **radar 2D circular** compacto en Zonas Abiertas (muestra enemigos en rojo, aliados en verde y señales/secretos cercanos en amarillo).

### 13.5 Contrato de datos (`src/datos/`) y guardado (`user://`)
Todos los números de balance residen en scripts de datos tipados bajo `src/datos/`, nunca incrustados en la lógica de entidades:
- `src/datos/vuelo.gd`: velocidades, límites de corredor, tiempos de barrel roll, vuelta en U y parámetros de cámara.
- `src/datos/armas.gd`: daños, cadencias, alcances, misiles, Bomba EMP y tabla de combos.
- `src/datos/naves.gd`: estadísticas y condiciones de desbloqueo de las 3 naves + 6 pinturas.
- `src/datos/mejoras.gd`: costes y bonificadores de las 3 ramas × 5 niveles.
- `src/datos/enemigos.gd`: HP, escudos, avisos, ataques y puntajes de los 10 enemigos y 6 jefes.
- `src/datos/misiones.gd` y `src/datos/dificultades.gd`: umbrales de medallas, tiempos objetivo, pagos base y multiplicadores.

**Esquema de archivos en `user://`:**
- `progreso.json`: versión de esquema, créditos actuales, niveles de las 3 ramas (`0..5`), nave y pintura equipadas, naves/pinturas/galería desbloqueadas, estado por misión (completada en Normal/Difícil/Pesadilla, mejor puntaje, medallas, `5` núcleos booleanos, opcional/rescate, `2` desafíos de Vuelo Libre).
- `opciones.json`: idioma (`"es"` / `"en"`), volúmenes (`0.0..1.0`), preset gráfico (`"bajo" | "medio" | "alto"`), pantalla completa, VSync, motion blur, sensibilidad, invertir Y, auto-nivelación y diccionario de acciones remapeadas.
- `records.json`: lista ordenada de hasta `10` entradas por dificultad (`iniciales`, `puntaje`, `nave_id`, `dificultad`, `mision_max`, `fecha_iso`).

---

## 14. Decisiones creativas tomadas por el diseño

Preguntas habituales de diseño resueltas directamente para que producción avance sin bloqueos:

1. **¿Transición con corte o continua entre tramos sobre raíl y zonas abiertas?**  
   *Opciones:* pantalla de carga intermedia vs. transición continua.  
   *Elegida:* **Continua sin corte.** Al llegar al final del `Path3D` la nave libera su movimiento 360° en el mismo escenario con un aviso suave de cámara y HUD, preservando ritmo y combos.
2. **¿Cómo separar disparo cargado y misiles con fijación sin recargar los controles?**  
   *Opciones:* tres botones distintos vs. botón secundario contextual.  
   *Elegida:* **Botón secundario contextual (Clic derecho / LT).** Al mantenerlo busca y fija hasta `4–8` blancos para lanzar misiles al soltar; si se suelta tras `0.75 s` sin blancos fijados, dispara el Rayo Perforante Cargado. Simple en mando y ratón.
3. **¿Qué exige exactamente la Medalla de As ("sin daño o similar")?**  
   *Opciones:* 0 impactos incluso al escudo vs. 0 daño al casco.  
   *Elegida:* **0 daño al casco** (sin usar reinicio de punto de control). Permite aprovechar el escudo recargable con tensión táctica sin volver frustrante un roce aislado en pantalla con 30 enemigos.
4. **¿Cómo se desbloquean las naves adicionales (Cernícalo y Bastión)?**  
   *Opciones:* compra con créditos del hangar vs. logros de juego.  
   *Elegida:* **Por hitos jugables con doble vía** (progreso de campaña o medallas/coleccionables). Así el jugador nunca duda entre ahorrar para una nave o mejorar sus ramas en el hangar.
5. **¿Qué pasa con las mejoras temporales de láser al recibir daño?**  
   *Opciones:* permanentes toda la misión vs. se pierden al perder escudo vs. bajan un nivel al dañarse el casco.  
   *Elegida:* **Bajan 1 nivel solo si el daño alcanza el casco.** Premia cuidar el escudo y da valor constante a los contenedores secretos y al barrel roll.
6. **¿Tiene combate el Modo Vuelo Libre?**  
   *Opciones:* mapas completamente vacíos vs. enemigos fijos vs. patrullas opcionales.  
   *Elegida:* **Patrullas ligeras activables/desactivables al entrar al mapa**, más 2 desafíos dedicados (Circuito de Anillos y Cacería de Balizas). Sirve tanto para explorar tranquilo como para probar naves.
7. **¿Qué ocurre con el rival Damián Krane en el acto final?**  
   *Opciones:* villano derrotado definitivamente en M5 vs. aliado reacio en M6.  
   *Elegida:* **Aliado reacio en M6 tras el duelo de M5.** Refuerza el peso emocional del giro sobre ÁBACO-0 y da un cierre memorable al escape final de `75 s`.
8. **¿Qué longitud y formato tienen las 3 cinemáticas?**  
   *Opciones:* diapositivas 2D con voz vs. video pre-renderizado vs. secuencias en motor.  
   *Elegida:* **Secuencias cortas en motor de `45–55 s`**, con cámaras coreografiadas, subtítulos `tr()` y opción de saltar en cualquier momento. Cero peso extra de video y consistencia visual total.
9. **¿Los nombres propios de personajes y naves se traducen al inglés?**  
   *Opciones:* adaptar nombres en inglés vs. mantenerlos constantes.  
   *Elegida:* **Constantes en ambos idiomas** (*Mateo Vega*, *Clara Ríos*, *Damián Krane*, *ÁBACO-0*, *Albatros / Cernícalo / Bastión*), traduciendo títulos de misión, subtítulos, interfaz y fichas en `i18n/textos.csv`.
10. **¿El Modo Arcade permite guardar y continuar después?**  
    *Opciones:* guardado entre misiones vs. corrida clásica de una sentada.  
    *Elegida:* **Corrida clásica continua de 3 vidas** (alrededor de 45–60 min si se va directo por los objetivos principales), fiel al espíritu arcade y a la integridad de la tabla de récords local.
11. **¿Cómo se muestran los secretos en zonas abiertas sin convertir el HUD en un árbol de Navidad?**  
    *Opciones:* iconos permanentes en el mapa vs. cero pistas vs. pistas diegéticas.  
    *Elegida:* **Pistas diegéticas + radar de proximidad:** los secretos brillan en amarillo/ámbar, emiten un pulso sonoro sutil a `< 120 m` y Clara menciona un indicio por radio al acercarse al sector.
12. **¿Cómo se garantiza la visibilidad de ataques con 30+ enemigos a 60 fps?**  
    *Opciones:* proyectiles realistas rápidos vs. avisos codificados + velocidad legible.  
    *Elegida:* **Aviso previo obligatorio (`0.40–1.0 s`) + paleta estricta** (proyectiles enemigos siempre rojo/naranja emisivos con silueta gruesa, nunca cian ni amarillo) y prioridad visual de la cámara hacia amenazas cercanas.


## Nota del arquitecto (24 nov)
- El portaaviones se llama *CIS Faro* (antes chocaba con la nave VZ-01 Albatros). "Vector Zero" es el programa; VZ-01 Albatros es su primer caza.
- Si un número de aquí choca con docs/ARQUITECTURA.md en lo técnico, manda ARQUITECTURA; en lo de diseño, manda este GDD.
