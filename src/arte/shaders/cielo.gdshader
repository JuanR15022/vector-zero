// Cielo de VECTOR ZERO (fase 4A, capas y acabado en la fase 12): gradiente cenit/horizonte/suelo con bruma en el
// horizonte, estrellas, nebulosa por ruido, hasta 3 capas de nubes (planetas: techos de nubes en perspectiva, con mar
// de nubes abajo si se pide; espacio: velos de polvo con franjas oscuras) que derivan a distinta velocidad (parallax de
// profundidad), y un cuerpo grande (planeta, luna o sol) con terminador suave, atmósfera del lado del sol, anillo
// opcional y giro lento. El sol de la luz principal se dibuja como disco con halo. Lo configura src/mundo/cielo.gd.
shader_type sky;
render_mode use_debanding;

uniform vec3 color_cenit : source_color = vec3(0.04, 0.07, 0.14);
uniform vec3 color_horizonte : source_color = vec3(0.2, 0.18, 0.2);
uniform vec3 color_suelo : source_color = vec3(0.02, 0.025, 0.04);
uniform float estrellas = 1.0;
uniform vec3 nebulosa_a : source_color = vec3(0.3, 0.1, 0.4);
uniform vec3 nebulosa_b : source_color = vec3(0.1, 0.3, 0.5);
uniform float nebulosa_fuerza = 0.4;
uniform vec3 cuerpo_dir = vec3(0.4, 0.25, -1.0);
uniform float cuerpo_radio = 0.0;
uniform vec3 cuerpo_color : source_color = vec3(0.6, 0.55, 0.5);
uniform vec3 cuerpo_color_b : source_color = vec3(0.3, 0.28, 0.26);
uniform float cuerpo_bandas = 0.0;
uniform float cuerpo_emision = 0.0;
uniform vec3 cuerpo_atmosfera : source_color = vec3(0.4, 0.6, 1.0);
uniform float cuerpo_anillo = 0.0;
uniform float giro = 0.003;
uniform float sol_tamano = 0.035;
uniform float sol_fuerza = 1.0;
uniform float brillo = 1.0;
// Fase 12: capas de nubes / polvo.
uniform int nubes_capas = 0;
uniform vec3 nubes_luz : source_color = vec3(0.9, 0.7, 0.5);
uniform vec3 nubes_sombra : source_color = vec3(0.2, 0.15, 0.2);
uniform float nubes_cobertura = 0.45;
uniform float nubes_escala = 1.0;
uniform float nubes_velocidad = 0.005;
uniform float nubes_abajo = 0.0;
uniform float nubes_polvo = 0.0;
uniform float nubes_fuerza = 0.7;
// Calidad del cielo (v1.4 Iris Xe): 0 bajo · 1 medio · 2 alto/ultra.
uniform int calidad_cielo = 2;

float hash12(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float ruido2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x);
	float b = mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x);
	return mix(a, b, f.y);
}

float fbm2(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	int octavas = calidad_cielo <= 1 ? 2 : 4;
	for (int i = 0; i < 4; i++) {
		if (i >= octavas) {
			break;
		}
		v += a * ruido2(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v * (calidad_cielo <= 1 ? 1.25 : 1.0);
}

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x), mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x), mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

float fbm(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	int octavas = calidad_cielo <= 1 ? 2 : 4;
	for (int i = 0; i < 4; i++) {
		if (i >= octavas) {
			break;
		}
		v += a * ruido(p);
		p = p * 2.03 + vec3(1.7, 9.2, 3.1);
		a *= 0.5;
	}
	return v * (calidad_cielo <= 1 ? 1.25 : 1.0);
}

vec3 rotar_y(vec3 v, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(c * v.x + s * v.z, v.y, -s * v.x + c * v.z);
}

// Una capa de techo de nubes en perspectiva (plano a la altura `alto`): devuelve (densidad, luz).
vec2 techo(vec3 dir, float alto, float escala, vec2 deriva, vec3 sol) {
	float y = max(abs(dir.y), 0.015);
	vec2 uv = dir.xz / y * alto * escala + deriva;
	float n = fbm2(uv + vec2(alto * 7.0, alto * 3.1));
	float densidad = smoothstep(1.0 - nubes_cobertura - 0.1, 1.0 - nubes_cobertura + 0.25, n);
	// Luz: más clara donde la nube se adelgaza hacia el sol (borde plateado).
	float luz;
	if (calidad_cielo == 0) {
		luz = clamp(0.45 + 0.4 * max(dot(normalize(vec3(dir.x, 0.0, dir.z)), normalize(vec3(sol.x, 0.0, sol.z))), 0.0), 0.0, 1.0);
	} else {
		float hacia_sol = calidad_cielo == 1 ? (ruido2(uv + vec2(alto * 7.0, alto * 3.1) + sol.xz * 0.35) * 0.85) : fbm2(uv + vec2(alto * 7.0, alto * 3.1) + sol.xz * 0.35);
		luz = clamp(0.55 + (n - hacia_sol) * 3.0, 0.0, 1.0);
	}
	return vec2(densidad, luz);
}

void sky() {
	vec3 dir = EYEDIR;
	float h = dir.y;
	vec3 sol = LIGHT0_ENABLED ? LIGHT0_DIRECTION : vec3(0.0, 1.0, 0.0);
	vec3 col = mix(color_horizonte, color_cenit, smoothstep(0.0, 0.65, h));
	col = mix(col, color_suelo, smoothstep(0.0, -0.4, h));
	// Bruma del horizonte, más clara hacia el sol.
	float hacia_sol_h = pow(max(dot(normalize(vec3(dir.x, 0.0001, dir.z)), normalize(vec3(sol.x, 0.0001, sol.z))), 0.0), 3.0);
	col += color_horizonte * exp(-abs(h) * 9.0) * (0.12 + 0.25 * hacia_sol_h);
	// Nebulosa.
	float n = fbm(dir * 2.4 + vec3(0.0, TIME * 0.002, 0.0));
	float n2 = fbm(dir * 5.1 + vec3(7.3));
	col += mix(nebulosa_a, nebulosa_b, n2) * smoothstep(0.42, 0.78, n) * nebulosa_fuerza;
	// Estrellas (celdas de dirección; titilan un poco; varios tamaños y temperaturas).
	vec3 c = dir * 260.0;
	vec3 celda = floor(c);
	float s = hash13(celda);
	if (s > 0.982) {
		float d = length(fract(c) - 0.5);
		float titila = 0.75 + 0.25 * sin(TIME * (1.0 + s * 4.0) + s * 40.0);
		vec3 tono = mix(vec3(1.0, 0.85, 0.7), vec3(0.75, 0.85, 1.0), hash13(celda + 3.0));
		col += tono * smoothstep(0.32, 0.0, d) * (s - 0.982) * 55.0 * titila * estrellas * smoothstep(-0.1, 0.2, h);
	}
	// Capas de polvo (espacio): velos que siguen una franja inclinada, con vetas oscuras; cada capa deriva a su ritmo.
	int max_capas = calidad_cielo == 0 ? 1 : (calidad_cielo == 1 ? 2 : 3);
	int capas_efectivas = min(nubes_capas, max_capas);
	if (capas_efectivas > 0 && nubes_polvo > 0.5) {
		vec3 plano = normalize(vec3(0.25, 1.0, 0.18));
		for (int i = 0; i < 3; i++) {
			if (i >= capas_efectivas) {
				break;
			}
			float fi = float(i);
			vec3 d = rotar_y(dir, TIME * nubes_velocidad * (1.0 + fi * 0.8) + fi * 1.9);
			float banda = exp(-pow(dot(d, plano) / (0.22 + fi * 0.12), 2.0));
			float velo = fbm(d * (2.2 + fi * 1.7) * nubes_escala + vec3(fi * 4.3));
			float veta = fbm(d * (6.0 + fi * 3.0) * nubes_escala + vec3(9.1 + fi));
			float densidad = banda * smoothstep(1.0 - nubes_cobertura - 0.15, 1.0, velo);
			float luz = pow(max(dot(d, sol), 0.0), 2.0);
			vec3 tinte = mix(nubes_sombra, nubes_luz, 0.35 + 0.65 * luz);
			col = mix(col, col * 0.55, banda * smoothstep(0.55, 0.8, veta) * 0.6 * nubes_fuerza);
			col += tinte * densidad * nubes_fuerza * (0.55 - fi * 0.12);
		}
	}
	// Sol de la luz principal.
	if (LIGHT0_ENABLED) {
		float sa = dot(dir, LIGHT0_DIRECTION);
		float disco = smoothstep(cos(sol_tamano), cos(sol_tamano * 0.85), sa);
		col += LIGHT0_COLOR * sol_fuerza * (disco * 6.0 + pow(max(sa, 0.0), 90.0) * 0.8 + pow(max(sa, 0.0), 8.0) * 0.12);
	}
	// Cuerpo grande (planeta, luna o sol) con giro lento.
	if (cuerpo_radio > 0.0) {
		vec3 cd = normalize(rotar_y(normalize(cuerpo_dir), TIME * giro));
		float coseno = dot(dir, cd);
		float ang = acos(clamp(coseno, -1.0, 1.0));
		float borde = ang / cuerpo_radio;
		vec3 t = normalize(cross(cd, vec3(0.0, 1.0, 0.001)));
		vec3 b = cross(t, cd);
		float sr = sin(cuerpo_radio);
		vec2 uv = vec2(dot(dir, t), dot(dir, b)) / sr;
		float z = sqrt(max(0.0, 1.0 - dot(uv, uv)));
		vec3 normal = normalize(uv.x * t + uv.y * b - z * cd);
		vec3 luz_dir = sol;
		float ndl = dot(normal, luz_dir);
		// Terminador suave (luz que envuelve un poco por la atmósfera).
		float lambert = smoothstep(-0.12, 0.45, ndl);
		// Atmósfera: halo por fuera del borde, fuerte del lado del sol y casi nulo en el lado de noche.
		float lado_sol = max(dot(normalize(dir - cd), luz_dir), 0.0);
		float halo = exp(-max(borde - 1.0, 0.0) * 11.0) * step(1.0, borde);
		col += cuerpo_atmosfera * halo * (0.08 + 0.92 * lado_sol) * (cuerpo_emision > 0.0 ? 2.5 : 0.75);
		// Anillo (plano inclinado que pasa por el centro del cuerpo), con divisiones suaves.
		if (cuerpo_anillo > 0.0) {
			vec3 nr = normalize(b * 0.95 + t * 0.2 + cd * 0.25);
			float den = dot(dir, nr);
			if (abs(den) > 0.0001) {
				float dist = dot(cd, nr) / den;
				float rr = length(dir * dist - cd) / sr;
				float delante = step(dist, coseno) + step(1.0, borde);
				float bordes = smoothstep(1.35, 1.48, rr) * (1.0 - smoothstep(2.05, 2.3, rr));
				float divisiones = 0.45 + 0.55 * smoothstep(0.25, 0.75, ruido(vec3(rr * 14.0, 0.0, 0.0)));
				divisiones *= 1.0 - 0.7 * (1.0 - smoothstep(0.0, 0.04, abs(rr - 1.78)));
				float banda = bordes * divisiones;
				vec3 anillo_col = mix(cuerpo_color, cuerpo_color_b, 0.5 + 0.5 * ruido(vec3(rr * 30.0, 1.0, 0.0)));
				float luz_anillo = 0.3 + 0.7 * lambert;
				col = mix(col, anillo_col * luz_anillo, banda * cuerpo_anillo * 0.85 * min(delante, 1.0) * step(0.0, dist));
			}
		}
		if (borde < 1.0) {
			float lat = asin(clamp(dot(normal, b), -1.0, 1.0));
			float lon = atan(dot(normal, t), -dot(normal, cd)) + TIME * giro * 6.0;
			vec3 esfera = vec3(cos(lon) * cos(lat), sin(lat), sin(lon) * cos(lat));
			float ruido_sup = fbm(esfera * 3.0);
			float detalle = fbm(esfera * 9.0 + vec3(3.3));
			float mezcla;
			if (cuerpo_bandas > 0.0) {
				// Gigante gaseoso: bandas turbulentas con remolinos.
				mezcla = 0.5 + 0.5 * sin(lat * cuerpo_bandas + ruido_sup * 4.0 + detalle * 1.5);
			} else {
				// Rocoso/oceánico: masas definidas y vetas de nubes.
				mezcla = smoothstep(0.42, 0.58, ruido_sup) * 0.75 + smoothstep(0.55, 0.75, detalle) * 0.35;
			}
			vec3 sup = mix(cuerpo_color_b, cuerpo_color, clamp(mezcla, 0.0, 1.0));
			vec3 cuerpo;
			if (cuerpo_emision > 0.0) {
				// Sol: granulado brillante y oscurecimiento hacia el borde.
				cuerpo = sup * cuerpo_emision * (0.45 + 0.55 * pow(z, 0.6)) * (0.75 + 0.5 * detalle);
			} else {
				float rim = pow(1.0 - z, 2.5);
				vec3 dia = sup * (0.03 + lambert * 1.1);
				// Franja del terminador teñida por la atmósfera.
				float terminador = exp(-pow(ndl * 6.0, 2.0)) * 0.35;
				cuerpo = dia + cuerpo_atmosfera * (rim * (0.1 + lambert * 0.9) + terminador * 0.5);
			}
			float alfa = smoothstep(1.0, 0.985, borde);
			col = mix(col, cuerpo, alfa);
		}
	}
	// Techos de nubes (planetas): hasta 3 capas en perspectiva arriba y, si se pide, un mar de nubes abajo. Se pintan
	// delante del cuerpo celeste (están en la atmósfera) y se funden con la bruma del horizonte.
	if (capas_efectivas > 0 && nubes_polvo < 0.5) {
		float arriba = smoothstep(0.0, 0.06, h);
		float abajo = smoothstep(0.0, -0.06, h) * nubes_abajo;
		if (arriba + abajo > 0.0) {
			for (int i = 0; i < 3; i++) {
				if (i >= capas_efectivas) {
					break;
				}
				float fi = float(i);
				float alto = 1.0 + fi * 0.9;
				vec2 deriva = vec2(TIME * nubes_velocidad * (1.6 - fi * 0.45), TIME * nubes_velocidad * 0.4 * (fi - 1.0));
				vec2 capa = techo(dir, alto, 0.55 * nubes_escala / alto, deriva + vec2(fi * 13.1), sol);
				float horizonte = exp(-abs(h) * (3.0 + fi * 2.0));
				vec3 tinte = mix(nubes_sombra, nubes_luz, capa.y);
				tinte = mix(tinte, color_horizonte, horizonte * 0.7);
				// A contraluz del sol: borde brillante.
				tinte += nubes_luz * pow(max(dot(dir, sol), 0.0), 12.0) * 0.6;
				float fuerza = capa.x * nubes_fuerza * (arriba + abajo) * (1.0 - horizonte * 0.6) * (1.0 - fi * 0.18);
				col = mix(col, tinte, clamp(fuerza, 0.0, 1.0));
			}
		}
	}
	COLOR = col * brillo;
}
