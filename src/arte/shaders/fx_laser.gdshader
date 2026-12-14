// Brillo de haz (material_overlay sobre una caja alargada en Z: bala láser o rayo). Convierte la caja en una tira que
// mira a la cámara, un poco por delante del haz, con núcleo claro que quema en HDR y halo emisivo que se apaga al borde.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, fog_disabled;

uniform vec3 color_nucleo : source_color = vec3(1.0, 0.86, 0.62);
uniform vec3 color_halo : source_color = vec3(1.0, 0.3, 0.08);
uniform float ancho_halo = 4.0;
uniform float fuerza = 1.0;

varying float lado;
varying float largo;

void vertex() {
	lado = VERTEX.x > 0.0 ? 1.0 : -1.0;
	largo = VERTEX.z > 0.0 ? 1.0 : -1.0;
	vec3 eje = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
	float largo_eje = max(length(eje), 0.0001);
	eje /= largo_eje;
	float medio = abs(VERTEX.x) * length(MODELVIEW_MATRIX[0].xyz);
	vec3 centro = (MODELVIEW_MATRIX * vec4(0.0, 0.0, VERTEX.z, 1.0)).xyz;
	vec3 lateral = cross(eje, centro);
	lateral = length(lateral) > 0.0001 ? normalize(lateral) : vec3(1.0, 0.0, 0.0);
	vec3 hacia_camara = normalize(-centro);
	VERTEX = centro + lateral * lado * medio * ancho_halo + eje * largo * medio * ancho_halo * 0.35
		+ hacia_camara * medio * 2.2;
}

void fragment() {
	float d = abs(lado);
	float punta = 1.0 - smoothstep(0.55, 1.0, abs(largo));
	float nucleo = 1.0 - smoothstep(0.0, 0.2, d);
	float halo = (1.0 - d) * (1.0 - d);
	ALBEDO = (color_nucleo * nucleo * 3.2 + color_halo * halo * 1.6) * fuerza * punta;
}
