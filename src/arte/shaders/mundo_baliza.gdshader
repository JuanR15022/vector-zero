// Luces de navegación y de alerta de los mundos (fase 12): emisivas que parpadean (destello corto) o laten, cada
// instancia con su fase (según su posición en el mundo), así las filas de balizas no se encienden todas a la vez.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;

uniform vec3 color : source_color = vec3(1.0, 0.2, 0.15);
uniform float energia = 6.0;
uniform float periodo = 1.6;
// 0 = destello corto (navegación) · 1 = latido suave (alerta, energía).
uniform int modo = 0;
uniform float minimo = 0.06;

varying float fase;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	fase = fract(sin(dot(o, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	float t = fract(TIME / periodo + fase);
	float k;
	if (modo == 0) {
		k = smoothstep(0.0, 0.03, t) * (1.0 - smoothstep(0.08, 0.16, t));
	} else {
		k = 0.5 + 0.5 * sin(t * 6.2831853);
		k *= k;
	}
	k = max(k, minimo);
	// Sin sombreado: el color HDR (> 1) es lo que ve el glow.
	ALBEDO = color * energia * k;
}
