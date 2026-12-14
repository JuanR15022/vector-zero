// Humo suave (billboard de un MultiMesh): translúcido, bordes difusos por ruido y sin silueta de disco.
// COLOR: tono y alfa por instancia. INSTANCE_CUSTOM.x: semilla.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform;

varying float semilla;

float hash(vec2 p) {
	vec3 v = fract(vec3(p.xyx) * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 par = mix(vec2(hash(i), hash(i + vec2(0, 1))),
	               vec2(hash(i + vec2(1, 0)), hash(i + vec2(1, 1))), f.x);
	return mix(par.x, par.y, f.y);
}

void vertex() {
	semilla = INSTANCE_CUSTOM.x;
	float giro = semilla * 6.283185;
	vec2 eje = vec2(cos(giro), sin(giro));
	vec2 punto = mat2(eje, vec2(-eje.y, eje.x)) * VERTEX.xy;
	vec2 escala = vec2(length(MODELVIEW_MATRIX[0].xyz), length(MODELVIEW_MATRIX[1].xyz));
	VERTEX = vec3(punto * escala, 0.0) + MODELVIEW_MATRIX[3].xyz;
}

void fragment() {
	vec2 centro = UV * 2.0 - 1.0;
	vec2 p = centro * 2.2 + semilla * 17.0 + vec2(0.0, TIME * 0.35);
	float nube = ruido(p) * 0.65 + ruido(p * 2.6 + 3.1) * 0.35;
	float r = length(centro) * (0.85 + 0.3 * ruido(p * 0.7 + 9.0)) + (0.5 - nube) * 0.7;
	// Caída gaussiana: sin borde duro, la mancha se funde con el fondo.
	float silueta = exp(-r * r * 3.2) * (1.0 - smoothstep(0.75, 1.0, length(centro)));
	ALBEDO = COLOR.rgb * (0.8 + nube * 0.4);
	ALPHA = COLOR.a * silueta * smoothstep(0.15, 0.85, nube);
}
