shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;

uniform vec4 tinte : source_color = vec4(1.0);
uniform float energia = 1.0;
uniform bool halo = false;
varying vec3 chorro;

float hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 a = mix(vec2(hash(i), hash(i + vec3(0, 0, 1))),
	             vec2(hash(i + vec3(1, 0, 0)), hash(i + vec3(1, 0, 1))), f.x);
	vec2 b = mix(vec2(hash(i + vec3(0, 1, 0)), hash(i + vec3(0, 1, 1))),
	             vec2(hash(i + vec3(1, 1, 0)), hash(i + vec3(1, 1, 1))), f.x);
	vec2 pares = mix(a, b, f.y);
	return mix(pares.x, pares.y, f.z);
}

void vertex() {
	// El cilindro nace en Y inferior. Orientar su base en la tobera (+Z del modelo).
	chorro = vec3(VERTEX.x, -VERTEX.z, VERTEX.y + 0.5);
	vec3 forma = chorro;
	if (halo) {
		forma *= vec3(2.2, 2.2, 1.32);
	}
	VERTEX = forma;
	NORMAL = vec3(NORMAL.x, -NORMAL.z, NORMAL.y);
}

void fragment() {
	float z = clamp(chorro.z, 0.0, 1.0);
	float turbulencia = ruido(chorro * vec3(5.0, 5.0, 10.0) - vec3(0.0, 0.0, TIME * 16.0));
	float cola = 1.0 - smoothstep(0.12, 1.0, z);
	float calor = (1.0 - smoothstep(0.0, 0.62, z)) * mix(0.68, 1.0, turbulencia);
	float perfil = max(dot(normalize(NORMAL), VIEW), 0.0);
	vec3 tono = tinte.rgb * COLOR.rgb;
	vec3 blanco = mix(vec3(0.82, 0.95, 1.0), tono, 0.10);
	ALBEDO = mix(tono, blanco, halo ? calor * 0.25 : calor);
	EMISSION = ALBEDO * energia * COLOR.a * (halo ? 0.65 : 2.9);
	ALPHA = cola * mix(0.55, 1.0, turbulencia) * (halo ? 0.30 * perfil : 0.86);
}
