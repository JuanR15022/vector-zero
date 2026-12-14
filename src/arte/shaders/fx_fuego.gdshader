// Llama de explosión (billboard de un MultiMesh). Mezcla alfa premultiplicada: mientras está caliente suma luz
// (casi aditiva, emisión HDR > 1 para que el glow la recoja) y al enfriarse se vuelve humo gris translúcido que tapa.
// INSTANCE_CUSTOM: x = semilla, y = edad 0..1, z = calor inicial (0..1.2), w = tipo (0 llama, 1 destello del núcleo).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled;

varying vec4 datos;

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

// Rampa de cuerpo negro estilizada: rojo oscuro -> naranja -> amarillo -> blanco.
vec3 rampa(float t) {
	vec3 c = mix(vec3(0.32, 0.03, 0.01), vec3(1.0, 0.26, 0.03), smoothstep(0.0, 0.3, t));
	c = mix(c, vec3(1.0, 0.68, 0.16), smoothstep(0.3, 0.62, t));
	return mix(c, vec3(1.0, 0.96, 0.86), smoothstep(0.62, 0.92, t));
}

void vertex() {
	datos = INSTANCE_CUSTOM;
	float giro = datos.x * 6.283185 + datos.y * (datos.x - 0.5) * 1.4;
	vec2 eje = vec2(cos(giro), sin(giro));
	vec2 punto = mat2(eje, vec2(-eje.y, eje.x)) * VERTEX.xy;
	float escala = length(MODELVIEW_MATRIX[0].xyz);
	VERTEX = vec3(punto * escala, 0.0) + MODELVIEW_MATRIX[3].xyz;
}

void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	float edad = datos.y;
	float borde_quad = 1.0 - smoothstep(0.82, 1.0, r);
	if (datos.w > 0.5) {
		// Destello del núcleo: punto blanco que quema y halo cálido, muy corto.
		float vida = (1.0 - edad) * (1.0 - edad);
		float nucleo = exp(-r * r * 16.0);
		float halo = exp(-r * r * 3.5);
		ALBEDO = (vec3(1.0, 0.93, 0.8) * nucleo * 6.0 + vec3(1.0, 0.45, 0.12) * halo * 0.9) * vida * borde_quad;
		ALPHA = 0.0;
	} else {
		vec2 p = c * 1.9 + vec2(datos.x * 37.1, datos.x * 21.7);
		float n = ruido(p + vec2(0.0, edad * 1.6)) * 0.62 + ruido(p * 2.3 - vec2(edad * 2.1, 0.0)) * 0.26
			+ ruido(p * 5.1) * 0.12;
		// Forma algodonosa con borde difuso (fresnel de billboard: densidad que cae hacia el borde).
		float forma = 1.0 - smoothstep(0.2, 0.98, r + (n - 0.5) * 0.62);
		float dens = forma * (0.5 + 0.7 * n);
		// Erosión: el umbral de disolución avanza con la vida y abre huecos por ruido.
		float umbral = smoothstep(0.08, 1.0, edad) * 0.62;
		float masa = smoothstep(umbral, umbral + 0.2, dens) * borde_quad;
		// Temperatura: alta al principio y en el centro denso; se enfría con la edad.
		// El centro de cada llama quema más que el borde (se enfría de fuera hacia dentro).
		float t = clamp(datos.z * (1.05 - edad * 1.9) - r * 0.55 + (n - 0.5) * 0.5, 0.0, 1.0);
		float fuego = smoothstep(0.03, 0.3, t);
		vec3 luz = rampa(t) * mix(0.9, 6.0, t * t * t) * fuego;
		// Humo: gris translúcido, un poco más claro arriba del penacho y teñido por el fuego que se apaga.
		float humo_a = masa * (1.0 - fuego) * 0.42 * (1.0 - smoothstep(0.55, 1.0, edad));
		vec3 humo = mix(vec3(0.13, 0.12, 0.12), vec3(0.3, 0.27, 0.25), n) + vec3(0.35, 0.1, 0.02) * smoothstep(0.0, 0.12, t);
		float llama_a = masa * fuego;
		ALBEDO = luz * llama_a + humo * humo_a;
		ALPHA = clamp(humo_a + llama_a * 0.38, 0.0, 1.0);
	}
}
