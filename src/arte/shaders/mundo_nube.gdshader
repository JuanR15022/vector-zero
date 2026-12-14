// Bancos de nubes, polvo y gas de los mundos (fase 12): sin bordes duros. La malla facetada se dibuja con normales
// suaves (elipsoide), la opacidad cae hacia la silueta y se erosiona con ruido que se mueve; luz del sol con dispersión
// hacia delante y núcleo en sombra. Se desvanece cuando la cámara se acerca o entra (nunca tapa a la nave ni a los
// enemigos de golpe) y donde corta con la geometría (fundido suave por profundidad).
// v1.2: en el renderizador de Compatibilidad (OpenGL) no se usa la textura de profundidad (no hay fundido por profundidad:
// solo el de la distancia a la cámara); el resto es idéntico.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled;

uniform vec3 color_luz : source_color = vec3(0.9, 0.7, 0.45);
uniform vec3 color_sombra : source_color = vec3(0.25, 0.22, 0.25);
uniform float opacidad = 0.5;
uniform vec3 sol_dir = vec3(0.3, 0.6, 0.4);
uniform float escala_ruido = 0.012;
uniform float velocidad = 0.02;
uniform float cerca_inicio = 25.0;
uniform float cerca_fin = 140.0;
uniform float suavizado = 30.0;
uniform float emision = 0.0;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D profundidad : hint_depth_texture, filter_linear;
#endif

varying vec3 pos_mundo;
varying vec3 normal_mundo;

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
	// Normal de elipsoide (suave) en vez de la de cada faceta.
	NORMAL = normalize(VERTEX);
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 v = normalize(-VERTEX);
	float frente = clamp(dot(normalize(NORMAL), v), 0.0, 1.0);
	float d = length(VERTEX);
	vec3 deriva = vec3(TIME * velocidad, TIME * velocidad * 0.3, -TIME * velocidad * 0.6);
	vec3 p = pos_mundo * escala_ruido + deriva;
	float n = d > 300.0 ? ruido(p) : (ruido(p) * 0.65 + ruido(p * 2.3 + vec3(3.1)) * 0.35);
	// Centro denso, borde deshilachado.
	float cuerpo = smoothstep(0.12, 0.95, frente);
	cuerpo *= cuerpo;
	float a = opacidad * cuerpo * smoothstep(0.25, 0.8, n + frente * 0.4);
	// Cámara cerca o dentro: se abre.
	a *= smoothstep(cerca_inicio, cerca_fin, d);
	// Fundido donde toca la geometría.
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	float z = textureLod(profundidad, SCREEN_UV, 0.0).r;
	vec4 vista = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	vista.xyz /= vista.w;
	a *= clamp((VERTEX.z - vista.z) / suavizado, 0.0, 1.0);
#endif
	// Luz: cara al sol iluminada, cara opuesta en sombra; brillo a contraluz (dispersión hacia delante).
	vec3 sol = normalize(sol_dir);
	float luz = clamp(dot(normal_mundo, sol) * 0.5 + 0.5, 0.0, 1.0);
	vec3 vista_mundo = normalize((INV_VIEW_MATRIX * vec4(v, 0.0)).xyz);
	float contraluz = pow(clamp(dot(-vista_mundo, sol), 0.0, 1.0), 6.0) * (1.0 - frente);
	vec3 col = mix(color_sombra, color_luz, luz * (0.75 + 0.25 * n)) + color_luz * contraluz * 0.8;
	col *= 1.0 + emision;
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
