// Fondo de las pantallas de menú (fase 13): azul noche con resplandor arriba, rejilla holográfica muy tenue que se
// desvanece hacia los bordes, banda de escaneo lenta, viñeta y algo de grano (evita bandas en el degradado).
// Todo en GPU con TIME: la CPU no redibuja nada. Sin pantalla (headless) no se dibuja.
shader_type canvas_item;

uniform vec4 base : source_color = vec4(0.020, 0.035, 0.071, 1.0);
uniform vec4 resplandor : source_color = vec4(0.0, 0.42, 0.62, 1.0);
uniform vec4 acento : source_color = vec4(0.0, 0.898, 1.0, 1.0);
uniform float opacidad = 1.0;
uniform float rejilla = 1.0;
uniform vec2 tam = vec2(1920.0, 1080.0);

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec2 px = uv * tam;
	vec3 c = base.rgb;
	// Resplandor arriba a la izquierda y otro tenue abajo a la derecha.
	float r1 = 1.0 - smoothstep(0.0, 0.95, distance(uv, vec2(0.28, -0.08)));
	float r2 = 1.0 - smoothstep(0.0, 0.8, distance(uv, vec2(0.95, 1.1)));
	c += resplandor.rgb * (0.16 * r1 * r1 + 0.07 * r2 * r2);
	// Rejilla en perspectiva suave: líneas cada 64 px que se apagan lejos del centro.
	vec2 g = abs(fract(px / 64.0 - 0.5) - 0.5) * 64.0;
	float linea = 1.0 - smoothstep(0.0, 1.2, min(g.x, g.y));
	float cruce = (1.0 - smoothstep(0.0, 2.0, g.x)) * (1.0 - smoothstep(0.0, 2.0, g.y));
	float caida = 1.0 - smoothstep(0.15, 0.85, distance(uv, vec2(0.5, 0.45)));
	c += acento.rgb * (0.022 * linea + 0.06 * cruce) * caida * rejilla;
	// Banda de escaneo que baja despacio y líneas finas.
	float banda = fract(TIME * 0.045);
	float b = exp(-pow((uv.y - banda) * 18.0, 2.0));
	c += acento.rgb * 0.025 * b;
	c *= 0.96 + 0.04 * sin(px.y * 2.094);
	// Viñeta y grano.
	float v = smoothstep(1.15, 0.35, length((uv - 0.5) * vec2(1.25, 1.0)));
	c *= mix(0.55, 1.0, v);
	c += (azar(px + fract(TIME) * 13.0) - 0.5) * 0.012;
	COLOR = vec4(c, opacidad);
}
