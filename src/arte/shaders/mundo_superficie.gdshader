// Superficie de los mundos (fase 12): detalle procedural en espacio de mundo para la geometría low-poly (sin texturas):
// variación de tono por ruido, grietas, estratos, paneles con juntas y luces, musgo en las caras de arriba y relieve por
// derivadas (bump) que no cambia la silueta facetada. El detalle se desvanece con la distancia (sin parpadeo lejano).
// Lo configura Materiales.mundo(id). Estilos: 0 roca · 1 estratos · 2 paneles · 3 roca con vetas incandescentes ·
// 4 roca con musgo/cubierta arriba · 5 pulido (obsidiana/poliedro) con filos.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 color_base : source_color = vec3(0.4);
uniform vec3 color_b : source_color = vec3(0.25);
uniform vec3 color_c : source_color = vec3(0.3, 0.35, 0.2);
uniform float aspereza = 0.8;
uniform float metal = 0.0;
uniform int estilo = 0;
uniform float escala = 0.08;
uniform float relieve = 1.0;
uniform float grietas = 0.35;
uniform float panel = 8.0;
uniform float estrato = 10.0;
uniform vec3 emision_color : source_color = vec3(1.0, 0.45, 0.1);
uniform float emision_fuerza = 0.0;
uniform float detalle_lejos = 900.0;
// Calidad del shader de superficie (v1.4 Iris Xe): 0 bajo · 1 medio · 2 alto/ultra.
uniform int calidad_sup = 2;

varying vec3 pos_mundo;
varying vec3 normal_mundo;

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float hash12(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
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
	float v = 0.5 * ruido(p);
	v += 0.25 * ruido(p * 2.03 + vec3(1.7, 9.2, 3.1));
	if (calidad_sup <= 1) {
		return v / 0.75;
	}
	v += 0.125 * ruido(p * 4.01 + vec3(5.3, 2.8, 7.7));
	return v / 0.875;
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float distancia = length(VERTEX);
	float detalle = 1.0 - smoothstep(detalle_lejos * 0.3, detalle_lejos, distancia);
	vec3 p = pos_mundo * escala;
	// Corte temprano lejano: variación tonal con 1 octava sin grietas ni derivadas de relieve.
	if (detalle < 0.01) {
		float n_lejos = ruido(p);
		vec3 col_lejos = mix(color_b, color_base, smoothstep(0.2, 0.8, n_lejos));
		if (estilo == 1) {
			float idx_l = floor(pos_mundo.y / estrato);
			col_lejos = mix(color_base, color_b, smoothstep(0.15, 0.85, hash12(vec2(idx_l, 3.7)))) * (0.88 + 0.24 * n_lejos);
		} else if (estilo == 4) {
			col_lejos = mix(col_lejos, color_c * (0.85 + 0.3 * n_lejos), smoothstep(0.25, 0.75, normal_mundo.y));
		}
		ALBEDO = col_lejos;
		ROUGHNESS = clamp(aspereza + (n_lejos - 0.5) * 0.25, 0.05, 1.0);
		METALLIC = metal;
		EMISSION = vec3(0.0);
	} else {
		float n = fbm(p);
		vec3 col = mix(color_b, color_base, smoothstep(0.2, 0.8, n));
		float h = n;
		float brillo = 0.0;
		if (estilo == 1) {
			// Estratos: bandas horizontales de grosor variable y onduladas, cada una con su tono; solo algunas juntas marcan
			// un surco, y chorreones verticales de erosión rompen la regularidad.
			float onda = (ruido(pos_mundo * 0.012) - 0.5) * 2.4 + (n - 0.5) * 0.7;
			float y = pos_mundo.y / estrato + onda;
			float idx = floor(y);
			float banda = fract(y);
			float tono = hash12(vec2(idx, 3.7));
			col = mix(color_base, color_b, smoothstep(0.15, 0.85, tono));
			col = mix(col, color_c, smoothstep(0.7, 0.95, hash12(vec2(idx, 9.1))) * 0.55);
			col *= 0.88 + 0.24 * n;
			float marcada = step(0.55, hash12(vec2(idx, 1.3)));
			float surco = 1.0 - (1.0 - smoothstep(0.0, 0.06, banda)) * marcada;
			col *= mix(0.72, 1.0, mix(1.0, surco, detalle));
			if (calidad_sup > 0 && detalle > 0.25) {
				float chorreon = ruido(vec3(pos_mundo.x * 0.35, pos_mundo.y * 0.015, pos_mundo.z * 0.35));
				col *= 0.86 + 0.14 * smoothstep(0.2, 0.8, chorreon);
			}
			h = n * 0.7 + surco * 0.35;
		} else if (estilo == 2) {
			// Paneles: juntas en la rejilla del eje dominante, tono por panel, remaches de luz en algunos.
			vec3 an = abs(normal_mundo);
			vec2 uv = an.x > an.y && an.x > an.z ? pos_mundo.zy : (an.y > an.z ? pos_mundo.xz : pos_mundo.xy);
			vec2 q = uv / vec2(panel, panel * 0.5);
			vec2 celda = floor(q);
			vec2 f = fract(q);
			float borde = min(min(f.x, 1.0 - f.x) * panel, min(f.y, 1.0 - f.y) * panel * 0.5);
			float junta = 1.0 - smoothstep(0.06, 0.22, borde);
			float tono = hash12(celda);
			col = mix(color_base, color_b, tono * 0.55) * (0.92 + 0.16 * n);
			col *= 1.0 - junta * 0.5 * detalle;
			h = (1.0 - junta) * 0.5 + n * 0.15;
			float luz = step(0.988, hash12(celda + 17.0)) * (1.0 - smoothstep(0.06, 0.1, length((f - 0.5) * vec2(1.0, 0.5))));
			brillo = luz * detalle;
		} else if (estilo == 5) {
			// Pulido: casi negro con reflejos; trazas finas y rectas tipo circuito que brillan en algunas celdas.
			col = mix(color_b, color_base, n);
			vec3 an5 = abs(normal_mundo);
			vec2 uv5 = an5.x > an5.y && an5.x > an5.z ? pos_mundo.zy : (an5.y > an5.z ? pos_mundo.xz : pos_mundo.xy);
			vec2 q5 = uv5 / 9.0;
			vec2 celda5 = floor(q5);
			vec2 f5 = fract(q5);
			float azar5 = hash12(celda5);
			float traza = azar5 > 0.5 ? 1.0 - smoothstep(0.0, 0.035, abs(f5.y - 0.5)) : 1.0 - smoothstep(0.0, 0.035, abs(f5.x - 0.5));
			traza *= step(0.62, hash12(celda5 + 5.0));
			float nodo = 1.0 - smoothstep(0.05, 0.09, length(f5 - 0.5));
			brillo = max(traza, nodo * step(0.8, azar5)) * detalle * grietas;
			h = n * 0.4 - traza * 0.2;
		} else {
			// Roca (0, 3, 4): manchas, grietas oscuras (o incandescentes en el estilo 3).
			float g = ruido(p * 3.1 + vec3(4.1));
			float grieta = 1.0 - smoothstep(0.0, 0.045, abs(g - 0.5));
			grieta *= smoothstep(0.35, 0.65, n);
			if (calidad_sup > 0 && detalle >= 0.4) {
				col *= 0.9 + 0.2 * ruido(p * 7.0);
			}
			col *= 1.0 - grieta * grietas * detalle;
			h = n - grieta * 0.25;
			if (estilo == 3) {
				// Vetas finas y entrecortadas (no lazos cerrados): reutiliza `n` para la máscara ancha.
				float veta = 1.0 - smoothstep(0.0, 0.016, abs(ruido(p * 1.9 + vec3(9.3)) - 0.5));
				veta *= smoothstep(0.48, 0.68, n) * smoothstep(0.3, 0.6, g);
				brillo = veta;
				col = mix(col, color_b * 0.6, veta);
			} else if (estilo == 4) {
				float arriba = smoothstep(0.25, 0.75, normal_mundo.y + (ruido(p * 2.0) - 0.5) * 0.7);
				col = mix(col, color_c * (0.85 + 0.3 * n), arriba);
				h += arriba * 0.2;
			}
		}
		ALBEDO = col;
		ROUGHNESS = clamp(aspereza + (n - 0.5) * 0.25, 0.05, 1.0);
		METALLIC = metal;
		EMISSION = emision_color * emision_fuerza * brillo;
		// Relieve por derivadas de pantalla (Mikkelsen): omitido en preset bajo o lejos donde no aporta.
		if (calidad_sup > 0 && detalle >= 0.15) {
			float hb = h * relieve * detalle;
			vec3 dpdx = dFdx(VERTEX);
			vec3 dpdy = dFdy(VERTEX);
			float dhx = dFdx(hb);
			float dhy = dFdy(hb);
			vec3 r1 = cross(dpdy, NORMAL);
			vec3 r2 = cross(NORMAL, dpdx);
			float det = dot(dpdx, r1);
			vec3 grad = sign(det) * (dhx * r1 + dhy * r2);
			NORMAL = normalize(abs(det) * NORMAL - grad);
		}
	}
}
