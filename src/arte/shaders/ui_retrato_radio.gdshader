// Retrato de radio del HUD (fase 11): scanlines, ruido leve, barra de refresco, aberración cromática, estática al
// abrir/cerrar el canal (`estatica`), brillo al hablar (`habla`) y fallos de señal si el hablante está herido (`dano`).
// Solo 2D (canvas_item). Sin pantalla (headless) no se dibuja: no hace falta nada especial.
shader_type canvas_item;

uniform float estatica : hint_range(0.0, 1.0) = 0.0;
uniform float habla : hint_range(0.0, 1.0) = 0.0;
uniform float dano : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tinte : source_color = vec4(0.0, 0.9, 1.0, 1.0);
uniform float lineas = 38.0;

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float fila = floor(uv.y * lineas);
	// Filas desplazadas: mucho con estática, a ratos si hay daño.
	float tic = floor(TIME * 20.0);
	float fallo = dano * step(0.93, azar(vec2(floor(TIME * 6.0), floor(fila / 6.0))));
	float empuje = (azar(vec2(fila, tic)) - 0.5) * (0.09 * estatica + 0.05 * fallo);
	uv.x += empuje;
	float ab = 0.003 + 0.012 * estatica + 0.006 * fallo;
	vec4 base = texture(TEXTURE, uv);
	float r = texture(TEXTURE, uv + vec2(ab, 0.0)).r;
	float b = texture(TEXTURE, uv - vec2(ab, 0.0)).b;
	vec3 c = vec3(r, base.g, b);
	// Scanlines y barra de refresco que baja despacio.
	c *= 0.84 + 0.16 * sin(uv.y * lineas * 6.2831853);
	float barra = 1.0 - smoothstep(0.0, 0.05, abs(fract(TIME * 0.32) - uv.y));
	c += tinte.rgb * 0.08 * barra;
	// Ruido leve siempre; estática fuerte al abrir/cerrar.
	float n = azar(floor(uv * vec2(120.0, 120.0)) + fract(TIME * 17.0));
	c += (n - 0.5) * (0.05 + 0.06 * dano);
	c = mix(c, vec3(n) * 0.85 + tinte.rgb * 0.15, clamp(estatica, 0.0, 1.0) * 0.85);
	// Brillo del color del hablante al sonar cada sílaba.
	c += tinte.rgb * habla * 0.14;
	float alfa = texture(TEXTURE, UV).a;
	COLOR = vec4(c, alfa) * vec4(1.0, 1.0, 1.0, COLOR.a / max(texture(TEXTURE, UV).a, 0.001));
}
