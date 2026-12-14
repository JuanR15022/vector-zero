// Obstáculos destructibles (v1.2): el tono del material del mundo, pero surcado por una red de grietas que brillan y
// laten (color propio de cada mundo, HDR para el glow) y un halo en el borde que se ve de lejos. Cuanto más dañado
// (instance uniform `dano`, 0 a 1), más fuerte y más rápido late: a punto de romperse "arde". Lo configura
// Materiales.destructible(); el resto de la geometría del mundo (mundo_superficie) no brilla ni late, así que se
// distingue a simple vista lo que se rompe de lo que no.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 color_base : source_color = vec3(0.4);
uniform vec3 color_b : source_color = vec3(0.25);
uniform vec3 grieta_color : source_color = vec3(0.45, 0.9, 1.0);
uniform float aspereza = 0.85;
uniform float metal = 0.0;
uniform float escala = 0.09;
uniform float latido = 1.7;
uniform float brillo_dano = 1.8;
uniform float energia = 3.2;
instance uniform float dano : hint_range(0.0, 1.0) = 0.0;

varying vec3 pos_mundo;
varying float fase;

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

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 o = MODEL_MATRIX[3].xyz;
	fase = fract(sin(dot(o, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	vec3 p = pos_mundo * escala;
	float n = ruido(p) * 0.65 + ruido(p * 2.1 + vec3(3.3)) * 0.35;
	vec3 col = mix(color_b, color_base, smoothstep(0.2, 0.8, n));
	// Red de grietas: dos escalas de líneas de nivel del ruido (anchas y finas) y manchas de brillo suave entre ellas.
	float g1 = 1.0 - smoothstep(0.0, 0.06, abs(ruido(p * 3.0 + vec3(4.1)) - 0.5));
	float g2 = 1.0 - smoothstep(0.0, 0.045, abs(ruido(p * 7.0 + vec3(11.7)) - 0.5));
	float grieta = clamp(g1 + g2 * 0.8, 0.0, 1.0);
	float mancha = smoothstep(0.55, 0.9, ruido(p * 1.3 + vec3(8.2)));
	// Latido: más rápido y más fuerte cuanto más dañado.
	float ritmo = 6.2831853 / max(latido, 0.2) * (1.0 + 2.0 * dano);
	float pulso = 0.45 + 0.55 * (0.5 + 0.5 * sin(TIME * ritmo + fase * 6.2831853));
	float fuerza = 1.0 + brillo_dano * dano;
	// Halo en el borde (se ve de lejos aunque las grietas sean finas).
	float borde = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	ALBEDO = col * (1.0 - grieta * 0.65);
	ROUGHNESS = clamp(aspereza + (n - 0.5) * 0.2, 0.05, 1.0);
	METALLIC = metal;
	EMISSION = grieta_color * energia * (grieta * 0.9 + mancha * 0.12 + borde * 0.3) * pulso * fuerza;
}
